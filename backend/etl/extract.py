"""
Extract module — reads CSV files and validates required columns.

Each CSV is read into a Pandas DataFrame. If any required column is
missing, a ValueError is raised immediately with a descriptive message
listing the missing columns and the file they belong to.
"""

import os
from pathlib import Path

import pandas as pd
from typing import Dict, Any, Tuple


MAX_CSV_BYTES = int(os.getenv("RETAILFLOW_MAX_CSV_BYTES", str(50 * 1024 * 1024)))


# Required columns per CSV file (from PRD Section 12.1)
ORDERS_REQUIRED_COLUMNS = [
    "order_id", "customer_id", "product_id",
    "quantity", "price", "order_date", "status",
]

PRODUCTS_REQUIRED_COLUMNS = [
    "product_id", "product_name", "category",
]

CUSTOMERS_REQUIRED_COLUMNS = [
    "customer_id", "customer_name", "email",
]


def validate_csv_file(file_path: str, file_label: str) -> Path:
    """Validate that an input path points to a readable CSV within size limits."""
    path = Path(file_path)

    if not path.is_file():
        raise FileNotFoundError(file_path)

    if path.suffix.lower() != ".csv":
        raise ValueError(f"{file_label} must be a .csv file")

    if path.stat().st_size > MAX_CSV_BYTES:
        max_mb = MAX_CSV_BYTES // (1024 * 1024)
        raise ValueError(f"{file_label} exceeds the {max_mb} MB CSV size limit")

    return path


def extract_csv(
    file_path: str,
    required_columns: list[str],
    file_label: str,
) -> pd.DataFrame:
    """
    Read a single CSV file and validate that all required columns are present.

    Args:
        file_path: Path to the CSV file.
        required_columns: List of column names that must exist in the file.
        file_label: Human-readable label for error messages (e.g., "orders.csv").

    Returns:
        A Pandas DataFrame with the CSV contents.

    Raises:
        FileNotFoundError: If the file does not exist.
        ValueError: If any required columns are missing from the file.
    """
    path = validate_csv_file(file_path, file_label)
    df = pd.read_csv(path)

    df.columns = df.columns.str.strip().str.lower()

    actual_columns = set(df.columns)
    missing = [col for col in required_columns if col not in actual_columns]

    if missing:
        raise ValueError(
            f"Missing required columns in {file_label}: {missing}"
        )

    return df


def extract_all(
    orders_path: str,
    products_path: str,
    customers_path: str,
) -> Tuple[Dict[str, pd.DataFrame], Dict[str, Any]]:
    """
    Extract all three CSV files and return their DataFrames with row counts.

    Args:
        orders_path: Path to orders.csv.
        products_path: Path to products.csv.
        customers_path: Path to customers.csv.

    Returns:
        A tuple of:
        - dict with keys "orders", "products", "customers" → DataFrames
        - dict with extraction stats: orders_extracted, products_extracted,
          customers_extracted (raw row counts before any transformation)

    Raises:
        FileNotFoundError: If any file does not exist.
        ValueError: If any file is missing required columns.
    """
    orders_df = extract_csv(orders_path, ORDERS_REQUIRED_COLUMNS, "orders.csv")
    products_df = extract_csv(products_path, PRODUCTS_REQUIRED_COLUMNS, "products.csv")
    customers_df = extract_csv(customers_path, CUSTOMERS_REQUIRED_COLUMNS, "customers.csv")

    dataframes = {
        "orders": orders_df,
        "products": products_df,
        "customers": customers_df,
    }

    log = {
        "orders_extracted": len(orders_df),
        "products_extracted": len(products_df),
        "customers_extracted": len(customers_df),
    }

    return dataframes, log
