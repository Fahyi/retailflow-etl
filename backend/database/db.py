"""
Database query module — provides read access to the SQLite database.

All dashboard and ETL log queries are centralized here so that the API
routes remain thin. The ETL write operations stay in etl/load.py; this
module handles read-only access for the FastAPI endpoints.
"""

import sqlite3
from typing import Any, Dict, List, Optional


def _get_connection(db_path: str) -> sqlite3.Connection:
    """Create a SQLite connection with row_factory for dict-like access."""
    conn = sqlite3.connect(db_path)
    conn.row_factory = sqlite3.Row
    return conn


def get_latest_etl_log(db_path: str) -> Optional[Dict[str, Any]]:
    """
    Fetch the most recent ETL log entry.

    Returns:
        A dict with all etl_log columns, or None if no log entries exist.
    """
    conn = _get_connection(db_path)
    try:
        row = conn.execute(
            "SELECT * FROM etl_log ORDER BY id DESC LIMIT 1"
        ).fetchone()
        return dict(row) if row else None
    finally:
        conn.close()


def get_dashboard_summary(db_path: str) -> Dict[str, Any]:
    """
    Compute dashboard summary metrics from orders_clean.

    Returns:
        Dict with total_revenue, total_orders, and average_order_value.
        Returns zeros if the table is empty.
    """
    conn = _get_connection(db_path)
    try:
        row = conn.execute(
            """
            SELECT
                COALESCE(SUM(total_amount), 0) AS total_revenue,
                COUNT(order_id) AS total_orders
            FROM orders_clean
            """
        ).fetchone()

        total_revenue = row["total_revenue"]
        total_orders = row["total_orders"]
        avg_order_value = (
            round(total_revenue / total_orders, 2) if total_orders > 0 else 0.0
        )

        return {
            "total_revenue": round(total_revenue, 2),
            "total_orders": total_orders,
            "average_order_value": avg_order_value,
        }
    finally:
        conn.close()


def get_sales_by_month(db_path: str) -> List[Dict[str, Any]]:
    """Fetch all monthly sales aggregations, sorted by year_month."""
    conn = _get_connection(db_path)
    try:
        rows = conn.execute(
            "SELECT year_month, total_revenue, order_count "
            "FROM sales_by_month ORDER BY year_month"
        ).fetchall()
        return [dict(row) for row in rows]
    finally:
        conn.close()


def get_sales_by_product(db_path: str) -> List[Dict[str, Any]]:
    """Fetch all product aggregations, sorted by revenue descending."""
    conn = _get_connection(db_path)
    try:
        rows = conn.execute(
            "SELECT product_id, product_name, total_revenue, total_quantity "
            "FROM sales_by_product ORDER BY total_revenue DESC"
        ).fetchall()
        return [dict(row) for row in rows]
    finally:
        conn.close()


def get_sales_by_category(db_path: str) -> List[Dict[str, Any]]:
    """Fetch all category aggregations, sorted by revenue descending."""
    conn = _get_connection(db_path)
    try:
        rows = conn.execute(
            "SELECT category, total_revenue "
            "FROM sales_by_category ORDER BY total_revenue DESC"
        ).fetchall()
        return [dict(row) for row in rows]
    finally:
        conn.close()


def get_top_customers(db_path: str) -> List[Dict[str, Any]]:
    """Fetch all customer aggregations, sorted by order count descending."""
    conn = _get_connection(db_path)
    try:
        rows = conn.execute(
            "SELECT customer_id, customer_name, order_count, total_spent "
            "FROM sales_by_customer ORDER BY order_count DESC"
        ).fetchall()
        return [dict(row) for row in rows]
    finally:
        conn.close()
