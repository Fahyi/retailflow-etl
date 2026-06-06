"""Golden-path tests for the bundled sample data."""

from pathlib import Path
import sqlite3

from etl.extract import extract_all
from etl.transform import transform_all
from etl.load import load_all
from database.db import get_dashboard_summary


SAMPLE_DIR = Path(__file__).resolve().parents[1] / "sample_data"


def test_sample_data_golden_metrics(tmp_db_path):
    """The portfolio demo data should produce stable, documented metrics."""
    dataframes, extract_log = extract_all(
        str(SAMPLE_DIR / "orders.csv"),
        str(SAMPLE_DIR / "products.csv"),
        str(SAMPLE_DIR / "customers.csv"),
    )
    orders_clean, aggregations, transform_stats = transform_all(
        dataframes["orders"],
        dataframes["products"],
        dataframes["customers"],
    )

    log_entry = load_all(
        db_path=tmp_db_path,
        orders_clean_df=orders_clean,
        monthly_df=aggregations["by_month"],
        product_df=aggregations["by_product"],
        category_df=aggregations["by_category"],
        customer_df=aggregations["by_customer"],
        extract_log=extract_log,
        transform_stats=transform_stats,
    )

    assert extract_log["orders_extracted"] == 539
    assert extract_log["products_extracted"] == 20
    assert extract_log["customers_extracted"] == 50
    assert transform_stats["duplicates_removed"] == 10
    assert transform_stats["cancelled_filtered"] == 55
    assert transform_stats["invalid_rows"] == 14
    assert log_entry["final_loaded"] == 460

    summary = get_dashboard_summary(tmp_db_path)
    assert summary["total_orders"] == 460
    assert summary["total_revenue"] == 61409.59
    assert summary["average_order_value"] == 133.5

    conn = sqlite3.connect(tmp_db_path)
    try:
        top_product = conn.execute(
            """
            SELECT product_name, ROUND(total_revenue, 2), total_quantity
            FROM sales_by_product
            ORDER BY total_revenue DESC
            LIMIT 1
            """
        ).fetchone()
        monthly_periods = conn.execute("SELECT COUNT(*) FROM sales_by_month").fetchone()[0]
    finally:
        conn.close()

    assert top_product == ("Noise Cancelling Headphones", 14476.48, 77)
    assert monthly_periods == 8
