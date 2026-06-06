"""
Tests for the FastAPI API endpoints.

Uses FastAPI's TestClient (httpx-backed) to test all endpoints without
starting a real server. Tests use a temporary database and CSV files to
ensure isolation from the production database.
"""

import os
import tempfile
import sqlite3

import pandas as pd
import pytest
from fastapi.testclient import TestClient

# Patch the DB_PATH before importing the app, so all routes use a temp DB
import api.routes as routes_module

_temp_db_fd, _temp_db_path = tempfile.mkstemp(suffix=".db")
os.close(_temp_db_fd)
routes_module.DB_PATH = _temp_db_path

from main import app  # noqa: E402 — must import after patching DB_PATH


client = TestClient(app)


@pytest.fixture(autouse=True)
def clean_db():
    """Reset the test database before each test."""
    # Remove and recreate the temp database
    if os.path.exists(_temp_db_path):
        os.remove(_temp_db_path)
    # Also remove WAL/SHM files
    for suffix in ["-wal", "-shm"]:
        wal_path = _temp_db_path + suffix
        if os.path.exists(wal_path):
            os.remove(wal_path)
    yield
    # Cleanup after all tests finish is handled by module-level teardown


@pytest.fixture
def sample_csv_dir():
    """Create temporary CSV files for ETL testing."""
    with tempfile.TemporaryDirectory() as tmpdir:
        orders_df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003", "O004", "O005"],
            "customer_id": ["C001", "C002", "C001", "C003", "C002"],
            "product_id": ["P001", "P002", "P001", "P003", "P002"],
            "quantity": [2, 1, 3, 1, 2],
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


def _run_etl(csv_dir: str) -> dict:
    """Helper to run ETL via the API endpoint."""
    response = client.post("/etl/run", json={
        "orders_path": os.path.join(csv_dir, "orders.csv"),
        "products_path": os.path.join(csv_dir, "products.csv"),
        "customers_path": os.path.join(csv_dir, "customers.csv"),
    })
    return response



class TestHealthCheck:
    def test_returns_ok(self):
        response = client.get("/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "ok"
        assert "running" in data["message"].lower()


class TestSampleDataPaths:
    def test_returns_existing_sample_csv_paths(self):
        response = client.get("/sample-data/paths")
        assert response.status_code == 200

        data = response.json()
        for key in ["orders_path", "products_path", "customers_path"]:
            assert data[key].endswith(".csv")
            assert os.path.isfile(data[key])



class TestETLRun:
    def test_successful_etl_run(self, sample_csv_dir):
        response = _run_etl(sample_csv_dir)
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "success"
        assert "rows loaded" in data["message"]

    def test_missing_file_returns_400(self, sample_csv_dir):
        response = client.post("/etl/run", json={
            "orders_path": "/nonexistent/orders.csv",
            "products_path": os.path.join(sample_csv_dir, "products.csv"),
            "customers_path": os.path.join(sample_csv_dir, "customers.csv"),
        })
        assert response.status_code == 400
        assert "File not found" in response.json()["detail"]

    def test_missing_columns_returns_422(self, sample_csv_dir):
        # Create a CSV missing required columns
        bad_orders = pd.DataFrame({
            "order_id": ["O001"],
            "customer_id": ["C001"],
            # Missing: product_id, quantity, price, order_date, status
        })
        bad_path = os.path.join(sample_csv_dir, "bad_orders.csv")
        bad_orders.to_csv(bad_path, index=False)

        response = client.post("/etl/run", json={
            "orders_path": bad_path,
            "products_path": os.path.join(sample_csv_dir, "products.csv"),
            "customers_path": os.path.join(sample_csv_dir, "customers.csv"),
        })
        assert response.status_code == 422
        assert "Missing required columns" in response.json()["detail"]

    def test_non_csv_etl_input_returns_422(self, sample_csv_dir):
        bad_path = os.path.join(sample_csv_dir, "orders.txt")
        with open(bad_path, "w") as f:
            f.write("order_id\nO001\n")

        response = client.post("/etl/run", json={
            "orders_path": bad_path,
            "products_path": os.path.join(sample_csv_dir, "products.csv"),
            "customers_path": os.path.join(sample_csv_dir, "customers.csv"),
        })
        assert response.status_code == 422
        assert "must be a .csv file" in response.json()["detail"]

    def test_duplicate_dimension_keys_return_422(self, sample_csv_dir):
        bad_products = pd.DataFrame({
            "product_id": ["P001", "P001"],
            "product_name": ["Wireless Mouse", "Conflicting Mouse"],
            "category": ["Electronics", "Accessories"],
        })
        bad_path = os.path.join(sample_csv_dir, "bad_products.csv")
        bad_products.to_csv(bad_path, index=False)

        response = client.post("/etl/run", json={
            "orders_path": os.path.join(sample_csv_dir, "orders.csv"),
            "products_path": bad_path,
            "customers_path": os.path.join(sample_csv_dir, "customers.csv"),
        })
        assert response.status_code == 422
        assert "Duplicate product_id" in response.json()["detail"]

    def test_missing_request_body_returns_422(self):
        """Pydantic validation: omitting required fields returns 422."""
        response = client.post("/etl/run", json={})
        assert response.status_code == 422



class TestETLLog:
    def test_no_log_returns_404(self):
        response = client.get("/etl/log")
        assert response.status_code == 404

    def test_log_after_etl_run(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/etl/log")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "success"
        assert data["orders_extracted"] == 5
        assert data["products_extracted"] == 3
        assert data["customers_extracted"] == 3
        assert data["final_loaded"] > 0
        assert data["run_timestamp"] is not None



class TestDashboardSummary:
    def test_empty_database_returns_zeros(self):
        response = client.get("/dashboard/summary")
        assert response.status_code == 200
        data = response.json()
        assert data["total_revenue"] == 0
        assert data["total_orders"] == 0
        assert data["average_order_value"] == 0

    def test_summary_after_etl(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/summary")
        assert response.status_code == 200
        data = response.json()
        assert data["total_revenue"] > 0
        assert data["total_orders"] > 0
        assert data["average_order_value"] > 0



class TestDashboardEndpoints:
    def test_sales_by_month_empty(self):
        response = client.get("/dashboard/sales-by-month")
        assert response.status_code == 200
        assert response.json() == []

    def test_sales_by_month_with_data(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/sales-by-month")
        assert response.status_code == 200
        data = response.json()
        assert len(data) > 0
        # Verify structure
        item = data[0]
        assert "year_month" in item
        assert "total_revenue" in item
        assert "order_count" in item

    def test_sales_by_product_with_data(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/sales-by-product")
        assert response.status_code == 200
        data = response.json()
        assert len(data) > 0
        item = data[0]
        assert "product_id" in item
        assert "product_name" in item
        assert "total_revenue" in item
        assert "total_quantity" in item

    def test_sales_by_category_with_data(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/sales-by-category")
        assert response.status_code == 200
        data = response.json()
        assert len(data) > 0
        item = data[0]
        assert "category" in item
        assert "total_revenue" in item

    def test_top_customers_with_data(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/top-customers")
        assert response.status_code == 200
        data = response.json()
        assert len(data) > 0
        item = data[0]
        assert "customer_id" in item
        assert "customer_name" in item
        assert "order_count" in item
        assert "total_spent" in item

    def test_products_sorted_by_revenue_desc(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/sales-by-product")
        data = response.json()
        revenues = [item["total_revenue"] for item in data]
        assert revenues == sorted(revenues, reverse=True)

    def test_customers_sorted_by_order_count_desc(self, sample_csv_dir):
        _run_etl(sample_csv_dir)
        response = client.get("/dashboard/top-customers")
        data = response.json()
        counts = [item["order_count"] for item in data]
        assert counts == sorted(counts, reverse=True)



def teardown_module():
    """Clean up temp database file after all tests."""
    for path in [_temp_db_path, _temp_db_path + "-wal", _temp_db_path + "-shm"]:
        if os.path.exists(path):
            os.remove(path)
