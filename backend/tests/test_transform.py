"""Tests for the transform module."""

import pandas as pd
import pytest

from etl.transform import (
    remove_duplicates,
    drop_invalid_rows,
    validate_numeric_fields,
    filter_cancelled,
    standardize_dates,
    join_products,
    join_customers,
    calculate_total_amount,
    aggregate_by_month,
    aggregate_by_product,
    aggregate_by_category,
    aggregate_by_customer,
    transform_all,
)


class TestRemoveDuplicates:
    def test_removes_duplicate_order_ids(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O001", "O003"],
            "value": [10, 20, 10, 30],
        })
        stats = {}
        result = remove_duplicates(df, stats)
        assert len(result) == 3
        assert stats["duplicates_removed"] == 1

    def test_no_duplicates_returns_same(self):
        df = pd.DataFrame({"order_id": ["O001", "O002", "O003"], "value": [1, 2, 3]})
        stats = {}
        result = remove_duplicates(df, stats)
        assert len(result) == 3
        assert stats["duplicates_removed"] == 0


class TestDropInvalidRows:
    def test_drops_rows_with_empty_critical_fields(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003"],
            "customer_id": ["C001", "", "C003"],
            "product_id": ["P001", "P002", "P003"],
            "quantity": [2, 1, 3],
            "price": [10.0, 20.0, 30.0],
        })
        stats = {}
        result = drop_invalid_rows(df, stats)
        assert len(result) == 2
        assert stats["invalid_nulls_dropped"] == 1

    def test_drops_rows_with_null_values(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "customer_id": ["C001", "C002"],
            "product_id": ["P001", None],
            "quantity": [2, 1],
            "price": [10.0, 20.0],
        })
        stats = {}
        result = drop_invalid_rows(df, stats)
        assert len(result) == 1
        assert stats["invalid_nulls_dropped"] == 1

    def test_all_valid_rows_unchanged(self):
        df = pd.DataFrame({
            "order_id": ["O001"],
            "customer_id": ["C001"],
            "product_id": ["P001"],
            "quantity": [2],
            "price": [10.0],
        })
        stats = {}
        result = drop_invalid_rows(df, stats)
        assert len(result) == 1
        assert stats["invalid_nulls_dropped"] == 0

    def test_drops_whitespace_only_critical_fields(self):
        df = pd.DataFrame({
            "order_id": ["O001", "   "],
            "customer_id": ["C001", "C002"],
            "product_id": ["P001", "P002"],
            "quantity": [2, 1],
            "price": [10.0, 20.0],
        })
        stats = {}
        result = drop_invalid_rows(df, stats)
        assert len(result) == 1
        assert stats["invalid_nulls_dropped"] == 1


class TestValidateNumericFields:
    def test_drops_bad_numeric_values(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003", "O004", "O005", "O006"],
            "quantity": ["2", "abc", "0", "-1", "1.5", "3"],
            "price": ["10.0", "20.0", "30.0", "40.0", "50.0", "free"],
        })
        stats = {}
        result = validate_numeric_fields(df, stats)
        assert list(result["order_id"]) == ["O001"]
        assert list(result["quantity"]) == [2]
        assert list(result["price"]) == [10.0]
        assert stats["invalid_numeric_dropped"] == 5

    def test_allows_zero_price_promotions(self):
        df = pd.DataFrame({
            "order_id": ["O001"],
            "quantity": ["1"],
            "price": ["0"],
        })
        stats = {}
        result = validate_numeric_fields(df, stats)
        assert len(result) == 1
        assert result["price"].iloc[0] == 0.0
        assert stats["invalid_numeric_dropped"] == 0


class TestFilterCancelled:
    def test_filters_cancelled_case_insensitive(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003", "O004"],
            "status": ["completed", "Cancelled", "shipped", "CANCELLED"],
        })
        stats = {}
        result = filter_cancelled(df, stats)
        assert len(result) == 2
        assert stats["cancelled_filtered"] == 2

    def test_no_cancelled_returns_all(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "status": ["completed", "shipped"],
        })
        stats = {}
        result = filter_cancelled(df, stats)
        assert len(result) == 2
        assert stats["cancelled_filtered"] == 0


class TestStandardizeDates:
    def test_standard_format_preserved(self):
        df = pd.DataFrame({
            "order_date": ["2024-11-15", "2024-12-01"],
        })
        stats = {}
        result = standardize_dates(df, stats)
        assert list(result["order_date"]) == ["2024-11-15", "2024-12-01"]
        assert stats["unparseable_dates_dropped"] == 0

    def test_mm_dd_yyyy_format_parsed(self):
        df = pd.DataFrame({"order_date": ["01/20/2025"]})
        stats = {}
        result = standardize_dates(df, stats)
        assert result["order_date"].iloc[0] == "2025-01-20"

    def test_unparseable_dates_dropped(self):
        df = pd.DataFrame({"order_date": ["2024-11-15", "not-a-date", "garbage"]})
        stats = {}
        result = standardize_dates(df, stats)
        assert len(result) == 1
        assert stats["unparseable_dates_dropped"] == 2

    def test_empty_dataframe(self):
        df = pd.DataFrame({"order_date": []})
        stats = {}
        result = standardize_dates(df, stats)
        assert len(result) == 0


class TestJoinProducts:
    def test_inner_join_adds_columns(self, sample_products_df):
        orders = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "product_id": ["P001", "P002"],
        })
        stats = {}
        result = join_products(orders, sample_products_df, stats)
        assert "product_name" in result.columns
        assert "category" in result.columns
        assert len(result) == 2
        assert stats["unmatched_products_dropped"] == 0

    def test_unmatched_products_excluded(self, sample_products_df):
        orders = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "product_id": ["P001", "P999"],  # P999 doesn't exist
        })
        stats = {}
        result = join_products(orders, sample_products_df, stats)
        assert len(result) == 1
        assert stats["unmatched_products_dropped"] == 1

    def test_trims_product_ids_before_join(self, sample_products_df):
        orders = pd.DataFrame({
            "order_id": ["O001"],
            "product_id": [" P001 "],
        })
        stats = {}
        result = join_products(orders, sample_products_df, stats)
        assert len(result) == 1
        assert result["product_name"].iloc[0] == "Wireless Mouse"

    def test_duplicate_product_ids_raise_error(self):
        orders = pd.DataFrame({
            "order_id": ["O001"],
            "product_id": ["P001"],
        })
        products = pd.DataFrame({
            "product_id": ["P001", "P001"],
            "product_name": ["Mouse", "Keyboard"],
            "category": ["Electronics", "Electronics"],
        })
        with pytest.raises(ValueError, match="Duplicate product_id"):
            join_products(orders, products, {})


class TestJoinCustomers:
    def test_inner_join_adds_columns(self, sample_customers_df):
        orders = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "customer_id": ["C001", "C002"],
        })
        stats = {}
        result = join_customers(orders, sample_customers_df, stats)
        assert "customer_name" in result.columns
        assert "email" in result.columns
        assert len(result) == 2

    def test_unmatched_customers_excluded(self, sample_customers_df):
        orders = pd.DataFrame({
            "order_id": ["O001", "O002"],
            "customer_id": ["C001", "C999"],
        })
        stats = {}
        result = join_customers(orders, sample_customers_df, stats)
        assert len(result) == 1
        assert stats["unmatched_customers_dropped"] == 1

    def test_trims_customer_ids_before_join(self, sample_customers_df):
        orders = pd.DataFrame({
            "order_id": ["O001"],
            "customer_id": [" C001 "],
        })
        stats = {}
        result = join_customers(orders, sample_customers_df, stats)
        assert len(result) == 1
        assert result["customer_name"].iloc[0] == "Andi Pratama"

    def test_duplicate_customer_ids_raise_error(self):
        orders = pd.DataFrame({
            "order_id": ["O001"],
            "customer_id": ["C001"],
        })
        customers = pd.DataFrame({
            "customer_id": ["C001", "C001"],
            "customer_name": ["Andi", "Siti"],
            "email": ["andi@example.com", "siti@example.com"],
        })
        with pytest.raises(ValueError, match="Duplicate customer_id"):
            join_customers(orders, customers, {})


class TestCalculateTotalAmount:
    def test_total_amount_calculated(self):
        df = pd.DataFrame({"quantity": [2, 3], "price": [10.0, 20.0]})
        result = calculate_total_amount(df)
        assert list(result["total_amount"]) == [20.0, 60.0]

    def test_handles_string_numeric_values(self):
        df = pd.DataFrame({"quantity": ["2", "3"], "price": ["10.0", "20.0"]})
        result = calculate_total_amount(df)
        assert list(result["total_amount"]) == [20.0, 60.0]


class TestAggregateByMonth:
    def test_groups_by_year_month(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003"],
            "order_date": ["2024-11-15", "2024-11-20", "2024-12-01"],
            "total_amount": [100.0, 200.0, 300.0],
        })
        result = aggregate_by_month(df)
        assert len(result) == 2
        nov = result[result["year_month"] == "2024-11"]
        assert nov["total_revenue"].iloc[0] == 300.0
        assert nov["order_count"].iloc[0] == 2


class TestAggregateByProduct:
    def test_groups_by_product(self):
        df = pd.DataFrame({
            "product_id": ["P001", "P001", "P002"],
            "product_name": ["Mouse", "Mouse", "Keyboard"],
            "total_amount": [100.0, 150.0, 200.0],
            "quantity": [2, 3, 1],
        })
        result = aggregate_by_product(df)
        assert len(result) == 2
        mouse = result[result["product_id"] == "P001"]
        assert mouse["total_revenue"].iloc[0] == 250.0
        assert mouse["total_quantity"].iloc[0] == 5


class TestAggregateByCategory:
    def test_groups_by_category(self):
        df = pd.DataFrame({
            "category": ["Electronics", "Electronics", "Fashion"],
            "total_amount": [100.0, 200.0, 150.0],
        })
        result = aggregate_by_category(df)
        assert len(result) == 2
        elec = result[result["category"] == "Electronics"]
        assert elec["total_revenue"].iloc[0] == 300.0


class TestAggregateByCustomer:
    def test_groups_by_customer(self):
        df = pd.DataFrame({
            "order_id": ["O001", "O002", "O003"],
            "customer_id": ["C001", "C001", "C002"],
            "customer_name": ["Andi", "Andi", "Siti"],
            "total_amount": [100.0, 200.0, 150.0],
        })
        result = aggregate_by_customer(df)
        assert len(result) == 2
        andi = result[result["customer_id"] == "C001"]
        assert andi["order_count"].iloc[0] == 2
        assert andi["total_spent"].iloc[0] == 300.0


class TestTransformAll:
    def test_full_pipeline(self, sample_orders_df, sample_products_df, sample_customers_df):
        """Test the full transform pipeline with the sample fixture data."""
        orders_clean, aggregations, stats = transform_all(
            sample_orders_df, sample_products_df, sample_customers_df
        )

        # Duplicates: O001 appears twice → 1 removed
        assert stats["duplicates_removed"] == 1

        # Invalid nulls: 1 row with empty quantity
        assert stats["invalid_nulls_dropped"] >= 1

        # Cancelled: 1 row with "Cancelled" status
        assert stats["cancelled_filtered"] >= 1

        # Unparseable dates: 1 row with "not-a-date"
        assert stats["unparseable_dates_dropped"] >= 1

        # Unmatched products: 1 row with P999
        assert stats["unmatched_products_dropped"] >= 1

        # Unmatched customers: 1 row with C999
        assert stats["unmatched_customers_dropped"] >= 1

        # Clean orders should be fewer than raw orders
        assert len(orders_clean) < len(sample_orders_df)
        assert len(orders_clean) > 0

        # All aggregations should exist
        assert "by_month" in aggregations
        assert "by_product" in aggregations
        assert "by_category" in aggregations
        assert "by_customer" in aggregations

        # total_amount column should exist
        assert "total_amount" in orders_clean.columns
        assert orders_clean["total_amount"].notna().all()

        # Dates should be in YYYY-MM-DD format
        for date_val in orders_clean["order_date"]:
            assert len(date_val) == 10
            assert date_val[4] == "-" and date_val[7] == "-"
