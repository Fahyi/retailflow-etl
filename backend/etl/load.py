"""
Load module — creates SQLite schema and writes cleaned/aggregated data.

All writes happen inside a single transaction. If any write fails, the
entire transaction is rolled back and the error is recorded in etl_log.
Uses WAL mode for better concurrency with potential concurrent reads.
"""

import sqlite3
from datetime import datetime, timezone
from typing import Dict, Any, Optional

import pandas as pd


# SQL statements for table creation
CREATE_TABLES_SQL = """
CREATE TABLE IF NOT EXISTS orders_clean (
    order_id TEXT PRIMARY KEY,
    customer_id TEXT,
    customer_name TEXT,
    email TEXT,
    product_id TEXT,
    product_name TEXT,
    category TEXT,
    quantity INTEGER,
    price REAL,
    total_amount REAL,
    order_date TEXT,
    status TEXT
);

CREATE TABLE IF NOT EXISTS sales_by_month (
    year_month TEXT PRIMARY KEY,
    total_revenue REAL,
    order_count INTEGER
);

CREATE TABLE IF NOT EXISTS sales_by_product (
    product_id TEXT PRIMARY KEY,
    product_name TEXT,
    total_revenue REAL,
    total_quantity INTEGER
);

CREATE TABLE IF NOT EXISTS sales_by_category (
    category TEXT PRIMARY KEY,
    total_revenue REAL
);

CREATE TABLE IF NOT EXISTS sales_by_customer (
    customer_id TEXT PRIMARY KEY,
    customer_name TEXT,
    order_count INTEGER,
    total_spent REAL
);

CREATE TABLE IF NOT EXISTS etl_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    run_timestamp TEXT,
    orders_extracted INTEGER,
    products_extracted INTEGER,
    customers_extracted INTEGER,
    duplicates_removed INTEGER,
    cancelled_filtered INTEGER,
    invalid_rows INTEGER,
    final_loaded INTEGER,
    status TEXT,
    error_message TEXT
);
"""


def init_db(db_path: str) -> None:
    """
    Create the SQLite database and all required tables.

    Enables WAL (Write-Ahead Logging) mode for better concurrent read
    performance while the SwiftUI app queries during a potential ETL run.
    """
    conn = sqlite3.connect(db_path)
    try:
        conn.execute("PRAGMA journal_mode=WAL;")
        conn.executescript(CREATE_TABLES_SQL)
        conn.commit()
    finally:
        conn.close()


def _build_log_entry(
    extract_log: Dict[str, int],
    transform_stats: Dict[str, Any],
    final_loaded: int,
    status: str,
    error_message: Optional[str] = None,
) -> Dict[str, Any]:
    """Build a complete ETL log entry dict from extraction and transformation stats."""
    return {
        "run_timestamp": datetime.now(timezone.utc).isoformat(),
        "orders_extracted": extract_log.get("orders_extracted", 0),
        "products_extracted": extract_log.get("products_extracted", 0),
        "customers_extracted": extract_log.get("customers_extracted", 0),
        "duplicates_removed": transform_stats.get("duplicates_removed", 0),
        "cancelled_filtered": transform_stats.get("cancelled_filtered", 0),
        "invalid_rows": transform_stats.get("invalid_rows", 0),
        "final_loaded": final_loaded,
        "status": status,
        "error_message": error_message,
    }


def load_all(
    db_path: str,
    orders_clean_df: pd.DataFrame,
    monthly_df: pd.DataFrame,
    product_df: pd.DataFrame,
    category_df: pd.DataFrame,
    customer_df: pd.DataFrame,
    extract_log: Dict[str, int],
    transform_stats: Dict[str, Any],
) -> Dict[str, Any]:
    """
    Load all processed data into SQLite inside a single transaction.

    Steps:
    1. Truncate all data tables (not etl_log)
    2. Insert cleaned orders into orders_clean
    3. Insert each aggregation into its respective table
    4. Record a success ETL log entry
    5. On failure: rollback data writes and record an error log entry

    Args:
        db_path: Path to the SQLite database file.
        orders_clean_df: Cleaned and joined orders DataFrame.
        monthly_df: Monthly aggregation DataFrame.
        product_df: Product aggregation DataFrame.
        category_df: Category aggregation DataFrame.
        customer_df: Customer aggregation DataFrame.
        extract_log: Dict with extraction row counts.
        transform_stats: Dict with transformation statistics.

    Returns:
        The ETL log entry dict (status will be "success" or "error").
    """
    init_db(db_path)

    conn = sqlite3.connect(db_path)
    final_loaded = len(orders_clean_df)

    try:
        cursor = conn.cursor()

        # Truncate all data tables (fresh reload per PRD ETL-L-07)
        cursor.execute("DELETE FROM orders_clean;")
        cursor.execute("DELETE FROM sales_by_month;")
        cursor.execute("DELETE FROM sales_by_product;")
        cursor.execute("DELETE FROM sales_by_category;")
        cursor.execute("DELETE FROM sales_by_customer;")

        orders_clean_df.to_sql(
            "orders_clean", conn, if_exists="append", index=False
        )

        monthly_df.to_sql(
            "sales_by_month", conn, if_exists="append", index=False
        )
        product_df.to_sql(
            "sales_by_product", conn, if_exists="append", index=False
        )
        category_df.to_sql(
            "sales_by_category", conn, if_exists="append", index=False
        )
        customer_df.to_sql(
            "sales_by_customer", conn, if_exists="append", index=False
        )

        conn.commit()

        log_entry = _build_log_entry(
            extract_log, transform_stats, final_loaded, "success"
        )

    except Exception as e:
        conn.rollback()
        log_entry = _build_log_entry(
            extract_log, transform_stats, 0, "error", str(e)
        )

    # Always write the log entry (even on error, this should persist)
    try:
        _insert_log_entry(conn, log_entry)
    finally:
        conn.close()

    return log_entry


def _insert_log_entry(conn: sqlite3.Connection, log_entry: Dict[str, Any]) -> None:
    """Insert a single ETL log entry into the etl_log table."""
    conn.execute(
        """
        INSERT INTO etl_log (
            run_timestamp, orders_extracted, products_extracted,
            customers_extracted, duplicates_removed, cancelled_filtered,
            invalid_rows, final_loaded, status, error_message
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            log_entry["run_timestamp"],
            log_entry["orders_extracted"],
            log_entry["products_extracted"],
            log_entry["customers_extracted"],
            log_entry["duplicates_removed"],
            log_entry["cancelled_filtered"],
            log_entry["invalid_rows"],
            log_entry["final_loaded"],
            log_entry["status"],
            log_entry["error_message"],
        ),
    )
    conn.commit()
