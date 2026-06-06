"""
Pydantic schemas for API request and response models.

All request bodies and response shapes are defined here so that FastAPI
auto-generates accurate OpenAPI documentation and validates payloads.
"""

from typing import List, Optional

from pydantic import BaseModel, Field



class ETLRunRequest(BaseModel):
    """Request body for POST /etl/run."""
    orders_path: str = Field(
        ..., description="Absolute path to orders.csv", examples=["/path/to/orders.csv"]
    )
    products_path: str = Field(
        ..., description="Absolute path to products.csv", examples=["/path/to/products.csv"]
    )
    customers_path: str = Field(
        ..., description="Absolute path to customers.csv", examples=["/path/to/customers.csv"]
    )



class HealthResponse(BaseModel):
    """Response for GET /health."""
    status: str = Field(..., examples=["ok"])
    message: str = Field(..., examples=["RetailFlow ETL backend is running"])


class ETLRunResponse(BaseModel):
    """Response for POST /etl/run."""
    status: str = Field(..., description="'success' or 'error'", examples=["success"])
    message: str = Field(..., examples=["ETL pipeline completed successfully. 460 rows loaded."])


class SampleDataPathsResponse(BaseModel):
    """Response for GET /sample-data/paths."""
    orders_path: str = Field(..., description="Absolute path to sample orders.csv")
    products_path: str = Field(..., description="Absolute path to sample products.csv")
    customers_path: str = Field(..., description="Absolute path to sample customers.csv")


class ETLLogResponse(BaseModel):
    """Response for GET /etl/log — the most recent ETL log entry."""
    id: int
    run_timestamp: str
    orders_extracted: int
    products_extracted: int
    customers_extracted: int
    duplicates_removed: int
    cancelled_filtered: int
    invalid_rows: int
    final_loaded: int
    status: str
    error_message: Optional[str] = None


class DashboardSummaryResponse(BaseModel):
    """Response for GET /dashboard/summary."""
    total_revenue: float
    total_orders: int
    average_order_value: float


class SalesByMonthItem(BaseModel):
    """A single month's aggregated sales data."""
    year_month: str
    total_revenue: float
    order_count: int


class SalesByProductItem(BaseModel):
    """A single product's aggregated sales data."""
    product_id: str
    product_name: str
    total_revenue: float
    total_quantity: int


class SalesByCategoryItem(BaseModel):
    """A single category's aggregated sales data."""
    category: str
    total_revenue: float


class TopCustomerItem(BaseModel):
    """A single customer's aggregated activity data."""
    customer_id: str
    customer_name: str
    order_count: int
    total_spent: float



class PreviewOrdersRequest(BaseModel):
    """Request body for POST /preview/orders."""
    orders_path: str = Field(..., description="Absolute path to orders.csv")


class PreviewProductsRequest(BaseModel):
    """Request body for POST /preview/products."""
    products_path: str = Field(..., description="Absolute path to products.csv")


class PreviewCustomersRequest(BaseModel):
    """Request body for POST /preview/customers."""
    customers_path: str = Field(..., description="Absolute path to customers.csv")


class PreviewValidationIssue(BaseModel):
    """A validation issue tied to a row included in the preview window."""
    row_index: int = Field(..., description="Zero-based CSV data row index")
    row_number: int = Field(..., description="One-based CSV data row number")
    columns: List[str] = Field(..., description="Columns involved in this row's validation issues")
    reasons: List[str] = Field(..., description="Human-readable validation reasons")


class PreviewResponse(BaseModel):
    """Response for POST /preview/* endpoints."""
    rows: List[dict] = Field(..., description="First 50 rows of the CSV as list of dicts")
    total_rows: int = Field(..., description="Total number of rows in the CSV")
    preview_rows: int = Field(..., description="Number of rows returned in preview (≤ 50)")
    columns: List[str] = Field(..., description="Column names in the CSV")
    missing_required_columns: List[str] = Field(
        ..., description="Required columns that are missing from the CSV"
    )
    invalid_rows_count: int = Field(
        ..., description="Number of rows with invalid required, numeric, or date values"
    )
    invalid_preview_rows: List[PreviewValidationIssue] = Field(
        default_factory=list,
        description="Validation issues for invalid rows included in the returned preview rows"
    )


class ErrorResponse(BaseModel):
    """Standard error response shape."""
    detail: str = Field(..., examples=["Missing required columns in orders.csv: ['order_id', 'price']"])
