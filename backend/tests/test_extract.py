"""Tests for the extract module."""

import os

import pandas as pd
import pytest

from etl.extract import extract_csv, extract_all


class TestExtractCsv:
    """Tests for the extract_csv function."""

    def test_valid_csv_returns_dataframe(self, valid_csv_files):
        """Extracting a valid CSV returns a DataFrame with all rows."""
        df = extract_csv(
            valid_csv_files["orders"],
            ["order_id", "customer_id", "product_id", "quantity", "price", "order_date", "status"],
            "orders.csv",
        )
        assert isinstance(df, pd.DataFrame)
        assert len(df) == 3

    def test_missing_column_raises_value_error(self, tmp_csv_dir):
        """Missing a required column raises ValueError with descriptive message."""
        # Create a CSV missing the 'price' column
        df = pd.DataFrame({
            "order_id": ["O001"],
            "customer_id": ["C001"],
            "product_id": ["P001"],
            "quantity": [2],
            "order_date": ["2024-01-01"],
            "status": ["completed"],
        })
        path = os.path.join(tmp_csv_dir, "bad_orders.csv")
        df.to_csv(path, index=False)

        with pytest.raises(ValueError, match="Missing required columns"):
            extract_csv(
                path,
                ["order_id", "customer_id", "product_id", "quantity", "price", "order_date", "status"],
                "orders.csv",
            )

    def test_missing_multiple_columns_lists_all(self, tmp_csv_dir):
        """All missing columns are listed in the error message."""
        df = pd.DataFrame({"order_id": ["O001"], "status": ["completed"]})
        path = os.path.join(tmp_csv_dir, "sparse.csv")
        df.to_csv(path, index=False)

        with pytest.raises(ValueError) as exc_info:
            extract_csv(
                path,
                ["order_id", "customer_id", "product_id", "quantity", "price", "order_date", "status"],
                "orders.csv",
            )
        # Check that multiple missing columns are mentioned
        msg = str(exc_info.value)
        assert "customer_id" in msg
        assert "product_id" in msg
        assert "price" in msg

    def test_file_not_found_raises_error(self):
        """A non-existent file raises FileNotFoundError."""
        with pytest.raises(FileNotFoundError):
            extract_csv("/nonexistent/path.csv", ["col_a"], "test.csv")

    def test_non_csv_file_raises_value_error(self, tmp_csv_dir):
        """Only .csv files are accepted as ETL inputs."""
        path = os.path.join(tmp_csv_dir, "orders.txt")
        with open(path, "w") as f:
            f.write("order_id\nO001\n")

        with pytest.raises(ValueError, match="must be a .csv file"):
            extract_csv(path, ["order_id"], "orders.csv")

    def test_column_names_are_normalized(self, tmp_csv_dir):
        """Column names with whitespace/uppercase are normalized."""
        df = pd.DataFrame({
            " Product_ID ": ["P001"],
            " Product_Name ": ["Widget"],
            " Category ": ["Test"],
        })
        path = os.path.join(tmp_csv_dir, "messy_products.csv")
        df.to_csv(path, index=False)

        result = extract_csv(path, ["product_id", "product_name", "category"], "products.csv")
        assert "product_id" in result.columns
        assert "product_name" in result.columns


class TestExtractAll:
    """Tests for the extract_all function."""

    def test_returns_all_dataframes_and_log(self, valid_csv_files):
        """extract_all returns a dict of 3 DataFrames and a log with row counts."""
        dataframes, log = extract_all(
            valid_csv_files["orders"],
            valid_csv_files["products"],
            valid_csv_files["customers"],
        )

        assert set(dataframes.keys()) == {"orders", "products", "customers"}
        assert isinstance(dataframes["orders"], pd.DataFrame)
        assert log["orders_extracted"] == 3
        assert log["products_extracted"] == 3
        assert log["customers_extracted"] == 8  # from fixture

    def test_aborts_on_first_invalid_file(self, valid_csv_files, tmp_csv_dir):
        """If any file is invalid, extract_all raises immediately."""
        # Create products.csv missing 'category' column
        bad_products = pd.DataFrame({
            "product_id": ["P001"],
            "product_name": ["Widget"],
        })
        bad_path = os.path.join(tmp_csv_dir, "bad_products.csv")
        bad_products.to_csv(bad_path, index=False)

        with pytest.raises(ValueError, match="Missing required columns in products.csv"):
            extract_all(
                valid_csv_files["orders"],
                bad_path,
                valid_csv_files["customers"],
            )
