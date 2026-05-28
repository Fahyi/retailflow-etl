"""
Transform module — cleans, joins, calculates, and aggregates order data.

Each transformation step operates on a DataFrame and updates a stats dict
used for the ETL log. The orchestrator function `transform_all` runs all
steps in the correct sequence and returns the cleaned data plus aggregations.
"""

import pandas as pd
from typing import Dict, Any, Tuple


def remove_duplicates(df: pd.DataFrame, stats: Dict[str, int]) -> pd.DataFrame:
    """Remove duplicate orders by order_id, keeping the first occurrence."""
    before = len(df)
    df = df.drop_duplicates(subset=["order_id"], keep="first")
    stats["duplicates_removed"] = before - len(df)
    return df


def drop_invalid_rows(df: pd.DataFrame, stats: Dict[str, int]) -> pd.DataFrame:
    """
    Drop rows where any critical field is null or empty string.

    Critical fields: order_id, customer_id, product_id, quantity, price.
    """
    critical_fields = ["order_id", "customer_id", "product_id", "quantity", "price"]

    before = len(df)

    # Make a copy to avoid SettingWithCopyWarning when modifying columns
    df = df.copy()

    # Replace empty strings with NaN so dropna catches them
    for col in critical_fields:
        df[col] = df[col].replace("", pd.NA)

    df = df.dropna(subset=critical_fields)
    stats["invalid_nulls_dropped"] = before - len(df)
    return df


def filter_cancelled(df: pd.DataFrame, stats: Dict[str, int]) -> pd.DataFrame:
    """Filter out orders with status 'cancelled' (case-insensitive)."""
    before = len(df)
    mask = df["status"].str.lower().str.strip() != "cancelled"
    df = df[mask]
    stats["cancelled_filtered"] = before - len(df)
    return df


def standardize_dates(df: pd.DataFrame, stats: Dict[str, int]) -> pd.DataFrame:
    """
    Parse order_date into YYYY-MM-DD format.

    Rows with unparseable dates are dropped and counted in stats.
    Pandas' flexible date parser handles common formats: YYYY-MM-DD,
    MM/DD/YYYY, and textual formats like 'Mon DD, YYYY'.
    """
    before = len(df)

    df = df.copy()
    df["order_date"] = pd.to_datetime(df["order_date"], format="mixed", errors="coerce")

    # Drop rows with unparseable dates (NaT)
    df = df.dropna(subset=["order_date"])
    stats["unparseable_dates_dropped"] = before - len(df)

    # Format to YYYY-MM-DD string
    df["order_date"] = df["order_date"].dt.strftime("%Y-%m-%d")

    return df


def join_products(
    df: pd.DataFrame, products_df: pd.DataFrame, stats: Dict[str, int]
) -> pd.DataFrame:
    """
    Inner join orders with products on product_id.

    Adds product_name and category columns. Orders with no matching
    product record are excluded and counted.
    """
    before = len(df)
    df = df.merge(
        products_df[["product_id", "product_name", "category"]],
        on="product_id",
        how="inner",
    )
    stats["unmatched_products_dropped"] = before - len(df)
    return df


def join_customers(
    df: pd.DataFrame, customers_df: pd.DataFrame, stats: Dict[str, int]
) -> pd.DataFrame:
    """
    Inner join orders with customers on customer_id.

    Adds customer_name and email columns. Orders with no matching
    customer record are excluded and counted.
    """
    before = len(df)
    df = df.merge(
        customers_df[["customer_id", "customer_name", "email"]],
        on="customer_id",
        how="inner",
    )
    stats["unmatched_customers_dropped"] = before - len(df)
    return df


def calculate_total_amount(df: pd.DataFrame) -> pd.DataFrame:
    """Add total_amount column = quantity × price (transaction price from orders.csv)."""
    df = df.copy()
    df["quantity"] = pd.to_numeric(df["quantity"], errors="coerce")
    df["price"] = pd.to_numeric(df["price"], errors="coerce")
    df["total_amount"] = df["quantity"] * df["price"]
    return df


def aggregate_by_month(df: pd.DataFrame) -> pd.DataFrame:
    """
    Group by year-month, sum total_amount, count orders.

    Returns DataFrame with columns: year_month, total_revenue, order_count.
    """
    df_copy = df.copy()
    df_copy["year_month"] = df_copy["order_date"].str[:7]  # "YYYY-MM"

    agg = (
        df_copy.groupby("year_month")
        .agg(
            total_revenue=("total_amount", "sum"),
            order_count=("order_id", "count"),
        )
        .reset_index()
        .sort_values("year_month")
    )
    return agg


def aggregate_by_product(df: pd.DataFrame) -> pd.DataFrame:
    """
    Group by product_id and product_name, sum total_amount and quantity.

    Returns DataFrame with columns: product_id, product_name, total_revenue, total_quantity.
    """
    agg = (
        df.groupby(["product_id", "product_name"])
        .agg(
            total_revenue=("total_amount", "sum"),
            total_quantity=("quantity", "sum"),
        )
        .reset_index()
        .sort_values("total_revenue", ascending=False)
    )
    return agg


def aggregate_by_category(df: pd.DataFrame) -> pd.DataFrame:
    """
    Group by category, sum total_amount.

    Returns DataFrame with columns: category, total_revenue.
    """
    agg = (
        df.groupby("category")
        .agg(total_revenue=("total_amount", "sum"))
        .reset_index()
        .sort_values("total_revenue", ascending=False)
    )
    return agg


def aggregate_by_customer(df: pd.DataFrame) -> pd.DataFrame:
    """
    Group by customer_id and customer_name, count orders, sum total_amount.

    Returns DataFrame with columns: customer_id, customer_name, order_count, total_spent.
    """
    agg = (
        df.groupby(["customer_id", "customer_name"])
        .agg(
            order_count=("order_id", "count"),
            total_spent=("total_amount", "sum"),
        )
        .reset_index()
        .sort_values("order_count", ascending=False)
    )
    return agg


def transform_all(
    orders_df: pd.DataFrame,
    products_df: pd.DataFrame,
    customers_df: pd.DataFrame,
) -> Tuple[pd.DataFrame, Dict[str, pd.DataFrame], Dict[str, Any]]:
    """
    Orchestrate all transformation steps in sequence.

    Args:
        orders_df: Raw orders DataFrame from extract.
        products_df: Raw products DataFrame from extract.
        customers_df: Raw customers DataFrame from extract.

    Returns:
        A tuple of:
        - orders_clean: The cleaned, joined, enriched orders DataFrame
        - aggregations: dict with keys "by_month", "by_product", "by_category",
          "by_customer" → aggregation DataFrames
        - stats: dict with all transformation statistics for the ETL log
    """
    stats: Dict[str, Any] = {}

    df = remove_duplicates(orders_df, stats)

    df = drop_invalid_rows(df, stats)

    df = filter_cancelled(df, stats)

    df = standardize_dates(df, stats)

    df = join_products(df, products_df, stats)

    df = join_customers(df, customers_df, stats)

    df = calculate_total_amount(df)

    # Compute total invalid rows (sum of all exclusions except duplicates and cancellations)
    stats["invalid_rows"] = (
        stats.get("invalid_nulls_dropped", 0)
        + stats.get("unparseable_dates_dropped", 0)
        + stats.get("unmatched_products_dropped", 0)
        + stats.get("unmatched_customers_dropped", 0)
    )

    aggregations = {
        "by_month": aggregate_by_month(df),
        "by_product": aggregate_by_product(df),
        "by_category": aggregate_by_category(df),
        "by_customer": aggregate_by_customer(df),
    }

    return df, aggregations, stats
