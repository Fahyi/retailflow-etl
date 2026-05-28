"""
Shared pytest fixtures for RetailFlow ETL tests.

Provides sample DataFrames, temporary CSV files, and a temporary
database path for use across all test modules.
"""

import os
import tempfile

import pandas as pd
import pytest


@pytest.fixture
def sample_orders_df():
    """A small orders DataFrame with known data for testing transformations."""
    return pd.DataFrame({
        "order_id": ["O001", "O002", "O003", "O004", "O005", "O006", "O007", "O008",
                      "O001",  # duplicate
                      "O009", "O010", "O011"],
        "customer_id": ["C001", "C002", "C001", "C003", "C004", "C005", "C006", "C007",
                         "C001",  # duplicate row
                         "C008", "C999",  # C999 = non-existent customer
                         "C001"],  # O011: has empty quantity
        "product_id": ["P001", "P002", "P001", "P003", "P001", "P999", "P002", "P003",
                        "P001",  # duplicate row
                        "P001", "P002",  # P999 = non-existent product (O006)
                        "P001"],  # O011
        "quantity": [2, 1, 3, 1, 2, 1, 4, 1,
                      2,  # duplicate row
                      1, 2,  # O009 has valid quantity now
                      ""],  # O011: empty quantity = invalid
        "price": [29.99, 89.99, 29.99, 49.99, 29.99, 19.99, 89.99, 49.99,
                   29.99,  # duplicate row
                   29.99, 89.99, 29.99],
        "order_date": [
            "2024-11-15", "2024-11-20", "2024-12-01", "2024-12-10",
            "2025-01-05", "2025-01-15", "01/20/2025", "2025-02-10",
            "2024-11-15",  # duplicate row
            "not-a-date", "2025-03-01",  # O009: unparseable date
            "2025-03-15",  # O011: valid date but empty quantity
        ],
        "status": [
            "completed", "completed", "shipped", "completed",
            "completed", "completed", "Cancelled", "completed",
            "completed",  # duplicate row
            "completed", "completed", "completed",
        ],
    })


@pytest.fixture
def sample_products_df():
    """A small products DataFrame for testing joins."""
    return pd.DataFrame({
        "product_id": ["P001", "P002", "P003"],
        "product_name": ["Wireless Mouse", "Mechanical Keyboard", "USB-C Hub"],
        "category": ["Electronics", "Electronics", "Electronics"],
    })


@pytest.fixture
def sample_customers_df():
    """A small customers DataFrame for testing joins."""
    return pd.DataFrame({
        "customer_id": ["C001", "C002", "C003", "C004", "C005", "C006", "C007", "C008"],
        "customer_name": [
            "Andi Pratama", "Siti Rahma", "Budi Santoso", "Dewi Lestari",
            "Riko Fajar", "Maya Putri", "Hendra Wijaya", "Rina Susanti",
        ],
        "email": [
            "andi@email.com", "siti@email.com", "budi@email.com", "dewi@email.com",
            "riko@email.com", "maya@email.com", "hendra@email.com", "rina@email.com",
        ],
    })


@pytest.fixture
def tmp_db_path():
    """Provide a temporary database path that is cleaned up after the test."""
    fd, path = tempfile.mkstemp(suffix=".db")
    os.close(fd)
    yield path
    if os.path.exists(path):
        os.remove(path)


@pytest.fixture
def tmp_csv_dir():
    """Provide a temporary directory for CSV files, cleaned up after tests."""
    with tempfile.TemporaryDirectory() as tmpdir:
        yield tmpdir


@pytest.fixture
def valid_csv_files(tmp_csv_dir, sample_products_df, sample_customers_df):
    """
    Write valid CSV files to a temp directory and return their paths.

    Uses a clean orders DataFrame (no dirty data) for focused extraction testing.
    """
    orders_df = pd.DataFrame({
        "order_id": ["O001", "O002", "O003"],
        "customer_id": ["C001", "C002", "C003"],
        "product_id": ["P001", "P002", "P003"],
        "quantity": [2, 1, 3],
        "price": [29.99, 89.99, 49.99],
        "order_date": ["2024-11-15", "2024-12-01", "2025-01-05"],
        "status": ["completed", "completed", "shipped"],
    })

    orders_path = os.path.join(tmp_csv_dir, "orders.csv")
    products_path = os.path.join(tmp_csv_dir, "products.csv")
    customers_path = os.path.join(tmp_csv_dir, "customers.csv")

    orders_df.to_csv(orders_path, index=False)
    sample_products_df.to_csv(products_path, index=False)
    sample_customers_df.to_csv(customers_path, index=False)

    return {
        "orders": orders_path,
        "products": products_path,
        "customers": customers_path,
    }
