"""
API routes — all FastAPI endpoint definitions for RetailFlow ETL.

Routes are organized into five groups:
- Health check
- Sample data discovery
- ETL operations (run pipeline, get log)
- Dashboard data (summary, sales by month/product/category, top customers)
- Data preview (raw CSV preview with validation metadata)

All routes use the Pydantic schemas from models/schemas.py and the
database query functions from database/db.py. ETL execution delegates
to the Phase 1 pipeline modules (etl/extract, etl/transform, etl/load).
"""

import os
from typing import Dict, List

import pandas as pd

from fastapi import APIRouter, HTTPException

from models.schemas import (
    HealthResponse,
    ETLRunRequest,
    ETLRunResponse,
    SampleDataPathsResponse,
    ETLLogResponse,
    DashboardSummaryResponse,
    SalesByMonthItem,
    SalesByProductItem,
    SalesByCategoryItem,
    TopCustomerItem,
    PreviewOrdersRequest,
    PreviewProductsRequest,
    PreviewCustomersRequest,
    PreviewResponse,
    PreviewValidationIssue,
    ErrorResponse,
)
from database.db import (
    get_latest_etl_log,
    get_dashboard_summary,
    get_sales_by_month,
    get_sales_by_product,
    get_sales_by_category,
    get_top_customers,
)
from etl.extract import (
    extract_all,
    validate_csv_file,
    ORDERS_REQUIRED_COLUMNS,
    PRODUCTS_REQUIRED_COLUMNS,
    CUSTOMERS_REQUIRED_COLUMNS,
)
from etl.transform import transform_all
from etl.load import load_all, init_db


DB_PATH = os.path.join(os.path.dirname(os.path.dirname(__file__)), "retailflow.db")
SAMPLE_DATA_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "sample_data")

router = APIRouter()




@router.get(
    "/health",
    response_model=HealthResponse,
    summary="Health check",
    description="Verify that the backend server is running. Used by the SwiftUI app on launch.",
)
def health_check():
    return HealthResponse(
        status="ok",
        message="RetailFlow ETL backend is running",
    )




@router.post(
    "/etl/run",
    response_model=ETLRunResponse,
    responses={
        400: {"model": ErrorResponse, "description": "Invalid file paths or missing CSV files"},
        422: {"model": ErrorResponse, "description": "Missing required columns in CSV"},
        500: {"model": ErrorResponse, "description": "Unexpected ETL error"},
    },
    summary="Run ETL pipeline",
    description="Trigger the full Extract → Transform → Load pipeline with the provided CSV file paths.",
)
def run_etl(request: ETLRunRequest):
    paths = {
        "orders_path": request.orders_path,
        "products_path": request.products_path,
        "customers_path": request.customers_path,
    }
    for label, path in paths.items():
        if not os.path.isfile(path):
            raise HTTPException(
                status_code=400,
                detail=f"File not found for {label}: {path}",
            )

    try:
        dataframes, extract_log = extract_all(
            request.orders_path,
            request.products_path,
            request.customers_path,
        )
    except ValueError as e:
        # Missing required columns
        raise HTTPException(status_code=422, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Extraction error: {e}")

    try:
        orders_clean, aggregations, transform_stats = transform_all(
            dataframes["orders"],
            dataframes["products"],
            dataframes["customers"],
        )
    except ValueError as e:
        raise HTTPException(status_code=422, detail=f"Transformation validation error: {e}")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Transformation error: {e}")

    try:
        log_entry = load_all(
            db_path=DB_PATH,
            orders_clean_df=orders_clean,
            monthly_df=aggregations["by_month"],
            product_df=aggregations["by_product"],
            category_df=aggregations["by_category"],
            customer_df=aggregations["by_customer"],
            extract_log=extract_log,
            transform_stats=transform_stats,
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Load error: {e}")

    if log_entry["status"] == "error":
        raise HTTPException(
            status_code=500,
            detail=f"ETL failed during load: {log_entry.get('error_message', 'Unknown error')}",
        )

    return ETLRunResponse(
        status="success",
        message=f"ETL pipeline completed successfully. {log_entry['final_loaded']} rows loaded.",
    )


@router.get(
    "/sample-data/paths",
    response_model=SampleDataPathsResponse,
    responses={
        500: {"model": ErrorResponse, "description": "Sample CSV files are missing"},
    },
    summary="Get bundled sample CSV paths",
    description="Return absolute paths to the canonical portfolio demo CSV files.",
)
def get_sample_data_paths():
    sample_paths = {
        "orders_path": os.path.join(SAMPLE_DATA_DIR, "orders.csv"),
        "products_path": os.path.join(SAMPLE_DATA_DIR, "products.csv"),
        "customers_path": os.path.join(SAMPLE_DATA_DIR, "customers.csv"),
    }
    missing = [path for path in sample_paths.values() if not os.path.isfile(path)]
    if missing:
        raise HTTPException(
            status_code=500,
            detail=f"Sample CSV files missing: {', '.join(missing)}",
        )

    return SampleDataPathsResponse(**sample_paths)


@router.get(
    "/etl/log",
    response_model=ETLLogResponse,
    responses={
        404: {"model": ErrorResponse, "description": "No ETL log entries found"},
    },
    summary="Get latest ETL log",
    description="Return the most recent ETL pipeline run log entry.",
)
def get_etl_log():
    init_db(DB_PATH)

    log = get_latest_etl_log(DB_PATH)
    if log is None:
        raise HTTPException(
            status_code=404,
            detail="No ETL log entries found. Run the ETL pipeline first.",
        )
    return ETLLogResponse(**log)




@router.get(
    "/dashboard/summary",
    response_model=DashboardSummaryResponse,
    summary="Dashboard summary metrics",
    description="Returns Total Revenue, Total Orders, and Average Order Value.",
)
def dashboard_summary():
    init_db(DB_PATH)
    data = get_dashboard_summary(DB_PATH)
    return DashboardSummaryResponse(**data)


@router.get(
    "/dashboard/sales-by-month",
    response_model=List[SalesByMonthItem],
    summary="Monthly sales trend",
    description="Returns monthly aggregated sales data, sorted chronologically.",
)
def dashboard_sales_by_month():
    init_db(DB_PATH)
    rows = get_sales_by_month(DB_PATH)
    return [SalesByMonthItem(**row) for row in rows]


@router.get(
    "/dashboard/sales-by-product",
    response_model=List[SalesByProductItem],
    summary="Sales by product",
    description="Returns product aggregations sorted by revenue descending.",
)
def dashboard_sales_by_product():
    init_db(DB_PATH)
    rows = get_sales_by_product(DB_PATH)
    return [SalesByProductItem(**row) for row in rows]


@router.get(
    "/dashboard/sales-by-category",
    response_model=List[SalesByCategoryItem],
    summary="Sales by category",
    description="Returns category aggregations sorted by revenue descending.",
)
def dashboard_sales_by_category():
    init_db(DB_PATH)
    rows = get_sales_by_category(DB_PATH)
    return [SalesByCategoryItem(**row) for row in rows]


@router.get(
    "/dashboard/top-customers",
    response_model=List[TopCustomerItem],
    summary="Top customers",
    description="Returns customer aggregations sorted by order count descending.",
)
def dashboard_top_customers():
    init_db(DB_PATH)
    rows = get_top_customers(DB_PATH)
    return [TopCustomerItem(**row) for row in rows]




def _preview_csv(
    file_path: str,
    required_columns: List[str],
    path_label: str,
    max_rows: int = 50,
    validate_order_fields: bool = False,
) -> PreviewResponse:
    """
    Read a CSV file and return a preview with validation metadata.

    Shared logic for all three preview endpoints. Reads the file, checks
    for missing required columns, counts rows with null/empty values in
    required columns, and returns the first `max_rows` rows.
    """
    try:
        csv_path = validate_csv_file(file_path, path_label)
    except FileNotFoundError:
        raise HTTPException(
            status_code=400,
            detail=f"File not found for {path_label}: {file_path}",
        )
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))

    try:
        df = pd.read_csv(csv_path)
    except Exception as e:
        raise HTTPException(
            status_code=400,
            detail=f"Failed to read {path_label}: {e}",
        )

    df.columns = df.columns.str.strip().str.lower()
    total_rows = len(df)
    columns = list(df.columns)

    actual_columns = set(df.columns)
    missing = [col for col in required_columns if col not in actual_columns]

    invalid_rows_count, invalid_preview_rows = _collect_preview_validation_issues(
        df=df,
        required_columns=required_columns,
        max_rows=max_rows,
        validate_order_fields=validate_order_fields,
    )

    preview_df = df.head(max_rows)
    rows = preview_df.where(preview_df.notna(), None).to_dict(orient="records")

    return PreviewResponse(
        rows=rows,
        total_rows=total_rows,
        preview_rows=len(rows),
        columns=columns,
        missing_required_columns=missing,
        invalid_rows_count=invalid_rows_count,
        invalid_preview_rows=invalid_preview_rows,
    )


def _is_blank_value(value) -> bool:
    return pd.isna(value) or str(value).strip() == ""


def _collect_preview_validation_issues(
    df: pd.DataFrame,
    required_columns: List[str],
    max_rows: int,
    validate_order_fields: bool,
) -> tuple[int, List[PreviewValidationIssue]]:
    """
    Return row-level validation issues for preview metadata.

    The count covers the whole CSV; detailed issues are limited to rows
    returned by the preview payload so the response remains compact.
    """
    issue_by_index: Dict[int, Dict[str, List[str]]] = {}

    def add_issue(row_index: int, column: str, reason: str) -> None:
        row_issues = issue_by_index.setdefault(row_index, {"columns": [], "reasons": []})
        if column not in row_issues["columns"]:
            row_issues["columns"].append(column)
        if reason not in row_issues["reasons"]:
            row_issues["reasons"].append(reason)

    present_required = [col for col in required_columns if col in df.columns]
    for column in present_required:
        blank_mask = df[column].apply(_is_blank_value)
        for row_index in df.index[blank_mask]:
            add_issue(int(row_index), column, f"{column} is required")

    if validate_order_fields:
        _add_order_field_issues(df, add_issue)

    invalid_preview_rows = [
        PreviewValidationIssue(
            row_index=row_index,
            row_number=row_index + 1,
            columns=issues["columns"],
            reasons=issues["reasons"],
        )
        for row_index, issues in sorted(issue_by_index.items())
        if row_index < max_rows
    ]

    return len(issue_by_index), invalid_preview_rows


def _add_order_field_issues(df: pd.DataFrame, add_issue) -> None:
    if "quantity" in df.columns:
        quantity = pd.to_numeric(df["quantity"], errors="coerce")
        for row_index, value in df["quantity"].items():
            if _is_blank_value(value):
                continue
            numeric_value = quantity.loc[row_index]
            if (
                pd.isna(numeric_value)
                or numeric_value <= 0
                or numeric_value % 1 != 0
            ):
                add_issue(
                    int(row_index),
                    "quantity",
                    "quantity must be a positive whole number",
                )

    if "price" in df.columns:
        price = pd.to_numeric(df["price"], errors="coerce")
        for row_index, value in df["price"].items():
            if _is_blank_value(value):
                continue
            numeric_value = price.loc[row_index]
            if pd.isna(numeric_value) or numeric_value < 0:
                add_issue(
                    int(row_index),
                    "price",
                    "price must be a valid non-negative number",
                )

    if "order_date" in df.columns:
        parsed_dates = pd.to_datetime(df["order_date"], errors="coerce", format="mixed")
        for row_index, value in df["order_date"].items():
            if _is_blank_value(value):
                continue
            if pd.isna(parsed_dates.loc[row_index]):
                add_issue(
                    int(row_index),
                    "order_date",
                    "order_date is not a valid date",
                )


@router.post(
    "/preview/orders",
    response_model=PreviewResponse,
    responses={
        400: {"model": ErrorResponse, "description": "File not found or unreadable"},
    },
    summary="Preview orders CSV",
    description="Return the first 50 rows of the raw orders CSV with validation metadata.",
)
def preview_orders(request: PreviewOrdersRequest):
    return _preview_csv(
        file_path=request.orders_path,
        required_columns=ORDERS_REQUIRED_COLUMNS,
        path_label="orders_path",
        validate_order_fields=True,
    )


@router.post(
    "/preview/products",
    response_model=PreviewResponse,
    responses={
        400: {"model": ErrorResponse, "description": "File not found or unreadable"},
    },
    summary="Preview products CSV",
    description="Return the first 50 rows of the raw products CSV with validation metadata.",
)
def preview_products(request: PreviewProductsRequest):
    return _preview_csv(
        file_path=request.products_path,
        required_columns=PRODUCTS_REQUIRED_COLUMNS,
        path_label="products_path",
    )


@router.post(
    "/preview/customers",
    response_model=PreviewResponse,
    responses={
        400: {"model": ErrorResponse, "description": "File not found or unreadable"},
    },
    summary="Preview customers CSV",
    description="Return the first 50 rows of the raw customers CSV with validation metadata.",
)
def preview_customers(request: PreviewCustomersRequest):
    return _preview_csv(
        file_path=request.customers_path,
        required_columns=CUSTOMERS_REQUIRED_COLUMNS,
        path_label="customers_path",
    )
