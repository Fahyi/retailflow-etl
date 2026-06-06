"""
Tests for the Data Preview API endpoints.

Tests the POST /preview/orders, /preview/products, and /preview/customers
endpoints using temporary CSV files with controlled data.

Note: Uses the same DB_PATH as test_api.py since they share the same
FastAPI app instance. Preview endpoints don't touch the database so
this is safe.
"""

import os
import tempfile

import pandas as pd
import pytest
from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


@pytest.fixture
def sample_csv_dir():
    """Create temporary CSV files for preview testing."""
    with tempfile.TemporaryDirectory() as tmpdir:
        # Valid orders with one row having empty quantity
        orders_df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003", "O004", "O005"],
            "customer_id": ["C001", "C002", "C001", "C003", "C002"],
            "product_id": ["P001", "P002", "P001", "P003", "P002"],
            "quantity": [2, 1, 3, "", 2],
            "price": [29.99, 89.99, 29.99, 49.99, 89.99],
            "order_date": ["2024-11-15", "2024-11-20", "2024-12-01", "2024-12-10", "2025-01-05"],
            "status": ["completed", "completed", "shipped", "completed", "cancelled"],
        })
        products_df = pd.DataFrame({
            "product_id": ["P001", "P002", "P003"],
            "product_name": ["Wireless Mouse", "Mechanical Keyboard", "USB-C Hub"],
            "category": ["Electronics", "Electronics", "Electronics"],
        })
        customers_df = pd.DataFrame({
            "customer_id": ["C001", "C002", "C003"],
            "customer_name": ["Andi Pratama", "Siti Rahma", "Budi Santoso"],
            "email": ["andi@email.com", "siti@email.com", "budi@email.com"],
        })

        orders_df.to_csv(os.path.join(tmpdir, "orders.csv"), index=False)
        products_df.to_csv(os.path.join(tmpdir, "products.csv"), index=False)
        customers_df.to_csv(os.path.join(tmpdir, "customers.csv"), index=False)

        yield tmpdir


@pytest.fixture
def bad_orders_csv(sample_csv_dir):
    """Create an orders CSV missing required columns."""
    bad_df = pd.DataFrame({
        "order_id": ["O001", "O002"],
        "customer_id": ["C001", "C002"],
        # Missing: product_id, quantity, price, order_date, status
    })
    path = os.path.join(sample_csv_dir, "bad_orders.csv")
    bad_df.to_csv(path, index=False)
    return path



class TestPreviewOrders:
    def test_valid_orders(self, sample_csv_dir):
        path = os.path.join(sample_csv_dir, "orders.csv")
        response = client.post("/preview/orders", json={"orders_path": path})
        assert response.status_code == 200
        data = response.json()
        assert data["total_rows"] == 5
        assert data["preview_rows"] == 5
        assert data["missing_required_columns"] == []
        assert len(data["rows"]) == 5
        assert "order_id" in data["columns"]
        assert data["invalid_rows_count"] == 1  # one row with empty quantity
        assert data["invalid_preview_rows"] == [
            {
                "row_index": 3,
                "row_number": 4,
                "columns": ["quantity"],
                "reasons": ["quantity is required"],
            }
        ]

    def test_missing_file_returns_400(self):
        response = client.post("/preview/orders", json={"orders_path": "/nonexistent.csv"})
        assert response.status_code == 400
        assert "File not found" in response.json()["detail"]

    def test_non_csv_file_returns_400(self, sample_csv_dir):
        path = os.path.join(sample_csv_dir, "orders.txt")
        with open(path, "w") as f:
            f.write("order_id\nO001\n")

        response = client.post("/preview/orders", json={"orders_path": path})
        assert response.status_code == 400
        assert "must be a .csv file" in response.json()["detail"]

    def test_missing_columns_detected(self, bad_orders_csv):
        response = client.post("/preview/orders", json={"orders_path": bad_orders_csv})
        assert response.status_code == 200
        data = response.json()
        missing = data["missing_required_columns"]
        assert "product_id" in missing
        assert "quantity" in missing
        assert "price" in missing

    def test_whitespace_only_required_field_counts_as_invalid(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            orders_df = pd.DataFrame({
                "order_id": ["O001", "   "],
                "customer_id": ["C001", "C002"],
                "product_id": ["P001", "P002"],
                "quantity": [1, 2],
                "price": [9.99, 19.99],
                "order_date": ["2024-01-01", "2024-01-02"],
                "status": ["completed", "completed"],
            })
            path = os.path.join(tmpdir, "orders.csv")
            orders_df.to_csv(path, index=False)

            response = client.post("/preview/orders", json={"orders_path": path})
            data = response.json()
            assert data["invalid_rows_count"] == 1
            assert data["invalid_preview_rows"][0]["columns"] == ["order_id"]

    def test_malformed_order_fields_return_row_level_issues(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            orders_df = pd.DataFrame({
                "order_id": ["O001", "O002", "O003"],
                "customer_id": ["C001", "C002", "C003"],
                "product_id": ["P001", "P002", "P003"],
                "quantity": ["2.5", "abc", "1"],
                "price": [29.99, -1, 12.50],
                "order_date": ["2024-01-01", "not-a-date", "2024-01-03"],
                "status": ["completed", "completed", "completed"],
            })
            path = os.path.join(tmpdir, "orders.csv")
            orders_df.to_csv(path, index=False)

            response = client.post("/preview/orders", json={"orders_path": path})
            data = response.json()

            assert data["invalid_rows_count"] == 2
            assert data["invalid_preview_rows"][0]["row_number"] == 1
            assert data["invalid_preview_rows"][0]["columns"] == ["quantity"]
            assert data["invalid_preview_rows"][1]["row_number"] == 2
            assert set(data["invalid_preview_rows"][1]["columns"]) == {
                "quantity",
                "price",
                "order_date",
            }

    def test_max_50_rows(self):
        """Preview should return at most 50 rows even for large files."""
        with tempfile.TemporaryDirectory() as tmpdir:
            big_df = pd.DataFrame({
                "order_id": [f"O{i:04d}" for i in range(100)],
                "customer_id": ["C001"] * 100,
                "product_id": ["P001"] * 100,
                "quantity": [1] * 100,
                "price": [9.99] * 100,
                "order_date": ["2024-01-01"] * 100,
                "status": ["completed"] * 100,
            })
            path = os.path.join(tmpdir, "big_orders.csv")
            big_df.to_csv(path, index=False)

            response = client.post("/preview/orders", json={"orders_path": path})
            data = response.json()
            assert data["total_rows"] == 100
            assert data["preview_rows"] == 50
            assert len(data["rows"]) == 50



class TestPreviewProducts:
    def test_valid_products(self, sample_csv_dir):
        path = os.path.join(sample_csv_dir, "products.csv")
        response = client.post("/preview/products", json={"products_path": path})
        assert response.status_code == 200
        data = response.json()
        assert data["total_rows"] == 3
        assert data["preview_rows"] == 3
        assert data["missing_required_columns"] == []
        assert data["invalid_rows_count"] == 0

    def test_missing_file_returns_400(self):
        response = client.post("/preview/products", json={"products_path": "/nonexistent.csv"})
        assert response.status_code == 400



class TestPreviewCustomers:
    def test_valid_customers(self, sample_csv_dir):
        path = os.path.join(sample_csv_dir, "customers.csv")
        response = client.post("/preview/customers", json={"customers_path": path})
        assert response.status_code == 200
        data = response.json()
        assert data["total_rows"] == 3
        assert data["preview_rows"] == 3
        assert data["missing_required_columns"] == []
        assert data["invalid_rows_count"] == 0
        assert "customer_id" in data["columns"]

    def test_missing_file_returns_400(self):
        response = client.post("/preview/customers", json={"customers_path": "/nonexistent.csv"})
        assert response.status_code == 400



class TestPreviewValidation:
    def test_empty_body_returns_422(self):
        response = client.post("/preview/orders", json={})
        assert response.status_code == 422

    def test_wrong_field_name_returns_422(self):
        response = client.post("/preview/orders", json={"file_path": "/some.csv"})
        assert response.status_code == 422
