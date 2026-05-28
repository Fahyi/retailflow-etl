"""Tests for the load module."""

import os
import sqlite3

import pandas as pd
import pytest

from etl.load import init_db, load_all


class TestInitDb:
    def test_creates_all_tables(self, tmp_db_path):
        """init_db should create all 6 required tables."""
        init_db(tmp_db_path)

        conn = sqlite3.connect(tmp_db_path)
        cursor = conn.execute(
            "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;"
        )
        tables = {row[0] for row in cursor.fetchall()}
        conn.close()

        expected = {
            "orders_clean",
            "sales_by_month",
            "sales_by_product",
            "sales_by_category",
            "sales_by_customer",
            "etl_log",
        }
        assert expected.issubset(tables)

    def test_enables_wal_mode(self, tmp_db_path):
        """init_db should enable WAL journal mode."""
        init_db(tmp_db_path)

        conn = sqlite3.connect(tmp_db_path)
        result = conn.execute("PRAGMA journal_mode;").fetchone()[0]
        conn.close()

        assert result == "wal"

    def test_idempotent(self, tmp_db_path):
        """Calling init_db twice should not raise errors."""
        init_db(tmp_db_path)
        init_db(tmp_db_path)  # Should not fail


class TestLoadAll:
    @pytest.fixture
    def sample_load_data(self):
        """Provide sample DataFrames for loading."""
        orders_clean = pd.DataFrame({
            "order_id": ["O001", "O002", "O003"],
            "customer_id": ["C001", "C002", "C001"],
            "customer_name": ["Andi", "Siti", "Andi"],
            "email": ["andi@test.com", "siti@test.com", "andi@test.com"],
            "product_id": ["P001", "P002", "P001"],
            "product_name": ["Mouse", "Keyboard", "Mouse"],
            "category": ["Electronics", "Electronics", "Electronics"],
            "quantity": [2, 1, 3],
            "price": [29.99, 89.99, 29.99],
            "total_amount": [59.98, 89.99, 89.97],
            "order_date": ["2024-11-15", "2024-11-20", "2024-12-01"],
            "status": ["completed", "completed", "shipped"],
        })

        monthly = pd.DataFrame({
            "year_month": ["2024-11", "2024-12"],
            "total_revenue": [149.97, 89.97],
            "order_count": [2, 1],
        })

        product = pd.DataFrame({
            "product_id": ["P001", "P002"],
            "product_name": ["Mouse", "Keyboard"],
            "total_revenue": [149.95, 89.99],
            "total_quantity": [5, 1],
        })

        category = pd.DataFrame({
            "category": ["Electronics"],
            "total_revenue": [239.94],
        })

        customer = pd.DataFrame({
            "customer_id": ["C001", "C002"],
            "customer_name": ["Andi", "Siti"],
            "order_count": [2, 1],
            "total_spent": [149.95, 89.99],
        })

        extract_log = {
            "orders_extracted": 10,
            "products_extracted": 3,
            "customers_extracted": 5,
        }

        transform_stats = {
            "duplicates_removed": 2,
            "cancelled_filtered": 3,
            "invalid_rows": 2,
        }

        return {
            "orders_clean": orders_clean,
            "monthly": monthly,
            "product": product,
            "category": category,
            "customer": customer,
            "extract_log": extract_log,
            "transform_stats": transform_stats,
        }

    def test_loads_all_data(self, tmp_db_path, sample_load_data):
        """load_all should insert data into all tables."""
        log_entry = load_all(
            tmp_db_path,
            sample_load_data["orders_clean"],
            sample_load_data["monthly"],
            sample_load_data["product"],
            sample_load_data["category"],
            sample_load_data["customer"],
            sample_load_data["extract_log"],
            sample_load_data["transform_stats"],
        )

        assert log_entry["status"] == "success"
        assert log_entry["final_loaded"] == 3

        # Verify row counts in database
        conn = sqlite3.connect(tmp_db_path)
        assert conn.execute("SELECT COUNT(*) FROM orders_clean").fetchone()[0] == 3
        assert conn.execute("SELECT COUNT(*) FROM sales_by_month").fetchone()[0] == 2
        assert conn.execute("SELECT COUNT(*) FROM sales_by_product").fetchone()[0] == 2
        assert conn.execute("SELECT COUNT(*) FROM sales_by_category").fetchone()[0] == 1
        assert conn.execute("SELECT COUNT(*) FROM sales_by_customer").fetchone()[0] == 2
        assert conn.execute("SELECT COUNT(*) FROM etl_log").fetchone()[0] == 1
        conn.close()

    def test_truncate_and_reload(self, tmp_db_path, sample_load_data):
        """Running load_all twice should replace data, not append it."""
        # First load
        load_all(
            tmp_db_path,
            sample_load_data["orders_clean"],
            sample_load_data["monthly"],
            sample_load_data["product"],
            sample_load_data["category"],
            sample_load_data["customer"],
            sample_load_data["extract_log"],
            sample_load_data["transform_stats"],
        )

        # Second load
        load_all(
            tmp_db_path,
            sample_load_data["orders_clean"],
            sample_load_data["monthly"],
            sample_load_data["product"],
            sample_load_data["category"],
            sample_load_data["customer"],
            sample_load_data["extract_log"],
            sample_load_data["transform_stats"],
        )

        conn = sqlite3.connect(tmp_db_path)
        # Data tables should have same counts (truncated + reloaded)
        assert conn.execute("SELECT COUNT(*) FROM orders_clean").fetchone()[0] == 3
        # But etl_log should have 2 entries (appended, not truncated)
        assert conn.execute("SELECT COUNT(*) FROM etl_log").fetchone()[0] == 2
        conn.close()

    def test_log_entry_records_stats(self, tmp_db_path, sample_load_data):
        """The ETL log entry should accurately record extraction and transform stats."""
        log_entry = load_all(
            tmp_db_path,
            sample_load_data["orders_clean"],
            sample_load_data["monthly"],
            sample_load_data["product"],
            sample_load_data["category"],
            sample_load_data["customer"],
            sample_load_data["extract_log"],
            sample_load_data["transform_stats"],
        )

        assert log_entry["orders_extracted"] == 10
        assert log_entry["products_extracted"] == 3
        assert log_entry["customers_extracted"] == 5
        assert log_entry["duplicates_removed"] == 2
        assert log_entry["cancelled_filtered"] == 3
        assert log_entry["invalid_rows"] == 2
        assert log_entry["final_loaded"] == 3
        assert log_entry["status"] == "success"
        assert log_entry["error_message"] is None
        assert log_entry["run_timestamp"] is not None

    def test_log_persists_on_empty_data(self, tmp_db_path):
        """Loading empty DataFrames should still succeed and log correctly."""
        empty_orders = pd.DataFrame(columns=[
            "order_id", "customer_id", "customer_name", "email",
            "product_id", "product_name", "category",
            "quantity", "price", "total_amount", "order_date", "status",
        ])
        empty_monthly = pd.DataFrame(columns=["year_month", "total_revenue", "order_count"])
        empty_product = pd.DataFrame(columns=["product_id", "product_name", "total_revenue", "total_quantity"])
        empty_category = pd.DataFrame(columns=["category", "total_revenue"])
        empty_customer = pd.DataFrame(columns=["customer_id", "customer_name", "order_count", "total_spent"])

        log_entry = load_all(
            tmp_db_path,
            empty_orders, empty_monthly, empty_product,
            empty_category, empty_customer,
            {"orders_extracted": 0, "products_extracted": 0, "customers_extracted": 0},
            {"duplicates_removed": 0, "cancelled_filtered": 0, "invalid_rows": 0},
        )

        assert log_entry["status"] == "success"
        assert log_entry["final_loaded"] == 0
