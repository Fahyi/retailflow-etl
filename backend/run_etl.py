#!/usr/bin/env python3
"""
RetailFlow ETL — CLI Runner

Usage:
    python run_etl.py --orders path/to/orders.csv \
                      --products path/to/products.csv \
                      --customers path/to/customers.csv \
                      [--db path/to/retailflow.db]

Runs the full Extract → Transform → Load pipeline and prints a summary.
"""

import argparse
import sys
import os

from etl.extract import extract_all
from etl.transform import transform_all
from etl.load import load_all


DEFAULT_DB_PATH = os.path.join(os.path.dirname(__file__), "retailflow.db")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="RetailFlow ETL — Process e-commerce CSV files into SQLite."
    )
    parser.add_argument(
        "--orders", required=True, help="Path to orders.csv"
    )
    parser.add_argument(
        "--products", required=True, help="Path to products.csv"
    )
    parser.add_argument(
        "--customers", required=True, help="Path to customers.csv"
    )
    parser.add_argument(
        "--db", default=DEFAULT_DB_PATH, help="Path to SQLite database (default: retailflow.db)"
    )

    args = parser.parse_args()

    print("=" * 60)
    print("  RetailFlow ETL Pipeline")
    print("=" * 60)

    # --- EXTRACT ---
    print("\n📥 EXTRACT")
    print(f"   Orders:    {args.orders}")
    print(f"   Products:  {args.products}")
    print(f"   Customers: {args.customers}")

    try:
        dataframes, extract_log = extract_all(
            args.orders, args.products, args.customers
        )
    except (FileNotFoundError, ValueError) as e:
        print(f"\n❌ EXTRACTION FAILED: {e}")
        return 1

    print(f"   → Orders extracted:    {extract_log['orders_extracted']} rows")
    print(f"   → Products extracted:  {extract_log['products_extracted']} rows")
    print(f"   → Customers extracted: {extract_log['customers_extracted']} rows")

    # --- TRANSFORM ---
    print("\n🔄 TRANSFORM")

    orders_clean, aggregations, transform_stats = transform_all(
        dataframes["orders"],
        dataframes["products"],
        dataframes["customers"],
    )

    print(f"   → Duplicates removed:         {transform_stats.get('duplicates_removed', 0)}")
    print(f"   → Invalid nulls dropped:      {transform_stats.get('invalid_nulls_dropped', 0)}")
    print(f"   → Invalid numerics dropped:   {transform_stats.get('invalid_numeric_dropped', 0)}")
    print(f"   → Cancelled orders filtered:  {transform_stats.get('cancelled_filtered', 0)}")
    print(f"   → Unparseable dates dropped:  {transform_stats.get('unparseable_dates_dropped', 0)}")
    print(f"   → Unmatched products dropped:  {transform_stats.get('unmatched_products_dropped', 0)}")
    print(f"   → Unmatched customers dropped: {transform_stats.get('unmatched_customers_dropped', 0)}")
    print(f"   → Total invalid rows:         {transform_stats.get('invalid_rows', 0)}")
    print(f"   → Clean orders remaining:     {len(orders_clean)}")

    # --- LOAD ---
    print(f"\n💾 LOAD → {args.db}")

    log_entry = load_all(
        db_path=args.db,
        orders_clean_df=orders_clean,
        monthly_df=aggregations["by_month"],
        product_df=aggregations["by_product"],
        category_df=aggregations["by_category"],
        customer_df=aggregations["by_customer"],
        extract_log=extract_log,
        transform_stats=transform_stats,
    )

    # --- SUMMARY ---
    print("\n" + "=" * 60)
    if log_entry["status"] == "success":
        print(f"  ✅ ETL COMPLETED SUCCESSFULLY")
        print(f"     Timestamp:   {log_entry['run_timestamp']}")
        print(f"     Rows loaded: {log_entry['final_loaded']}")
        print(f"     Database:    {args.db}")

        # Show aggregation summaries
        print(f"\n  📊 Aggregation Summary:")
        print(f"     Monthly periods:  {len(aggregations['by_month'])}")
        print(f"     Products:         {len(aggregations['by_product'])}")
        print(f"     Categories:       {len(aggregations['by_category'])}")
        print(f"     Customers:        {len(aggregations['by_customer'])}")
    else:
        print(f"  ❌ ETL FAILED")
        print(f"     Error: {log_entry.get('error_message', 'Unknown error')}")

    print("=" * 60)

    return 0 if log_entry["status"] == "success" else 1


if __name__ == "__main__":
    sys.exit(main())
