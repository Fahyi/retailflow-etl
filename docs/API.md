# API Documentation

Complete reference for the RetailFlow ETL backend API.

**Base URL:** `http://127.0.0.1:8000`

**Interactive Docs:** `http://127.0.0.1:8000/docs` (Swagger UI)

---

## Health Check

### `GET /health`

Verify the backend server is running. Used by the SwiftUI app on launch.

**Response:** `200 OK`

```json
{
  "status": "ok",
  "message": "RetailFlow ETL backend is running"
}
```

---

## ETL Endpoints

### `POST /etl/run`

Trigger the full Extract → Transform → Load pipeline.

**Request Body:**

```json
{
  "orders_path": "/absolute/path/to/orders.csv",
  "products_path": "/absolute/path/to/products.csv",
  "customers_path": "/absolute/path/to/customers.csv"
}
```

All three paths are required and must be absolute file system paths.

**Response:** `200 OK`

```json
{
  "status": "success",
  "message": "ETL pipeline completed successfully. 460 rows loaded."
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `400` | File not found | `{"detail": "File not found for orders_path: /bad/path.csv"}` |
| `422` | Non-CSV file | `{"detail": "orders.csv must be a .csv file"}` |
| `422` | Missing required columns | `{"detail": "Missing required columns in orders.csv: ['order_id', 'price']"}` |
| `422` | Transformation validation error | `{"detail": "Transformation validation error: Duplicate product_id values in products.csv: P001. Each product_id must map to exactly one row."}` |
| `500` | Unexpected pipeline error | `{"detail": "Transformation error: ..."}` |

---

### `GET /etl/log`

Return the most recent ETL pipeline run log entry.

**Response:** `200 OK`

```json
{
  "id": 1,
  "run_timestamp": "2026-05-27T12:00:00+00:00",
  "orders_extracted": 539,
  "products_extracted": 20,
  "customers_extracted": 50,
  "duplicates_removed": 10,
  "cancelled_filtered": 55,
  "invalid_rows": 14,
  "final_loaded": 460,
  "status": "success",
  "error_message": null
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `404` | No ETL runs yet | `{"detail": "No ETL log entries found. Run the ETL pipeline first."}` |

---

## Sample Data Endpoint

### `GET /sample-data/paths`

Return absolute paths to the canonical sample CSV files used by the portfolio demo. The SwiftUI app uses this endpoint for the **Use Sample Data** button.

**Response:** `200 OK`

```json
{
  "orders_path": "/absolute/path/to/backend/sample_data/orders.csv",
  "products_path": "/absolute/path/to/backend/sample_data/products.csv",
  "customers_path": "/absolute/path/to/backend/sample_data/customers.csv"
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `500` | Sample files missing | `{"detail": "Sample CSV files missing: /path/to/orders.csv"}` |

---

## Dashboard Endpoints

### `GET /dashboard/summary`

Returns key business metrics computed from the cleaned order data.

**Response:** `200 OK`

```json
{
  "total_revenue": 61409.59,
  "total_orders": 460,
  "average_order_value": 133.5
}
```

Returns zeros if no data has been loaded.

---

### `GET /dashboard/sales-by-month`

Returns monthly aggregated sales data, sorted chronologically.

**Response:** `200 OK`

```json
[
  {
    "year_month": "2024-10",
    "total_revenue": 7131.53,
    "order_count": 55
  },
  {
    "year_month": "2024-11",
    "total_revenue": 5699.15,
    "order_count": 44
  }
]
```

Returns an empty array if no data has been loaded.

---

### `GET /dashboard/sales-by-product`

Returns product aggregations sorted by revenue descending.

**Response:** `200 OK`

```json
[
  {
    "product_id": "P005",
    "product_name": "Noise Cancelling Headphones",
    "total_revenue": 14476.48,
    "total_quantity": 77
  },
  {
    "product_id": "P002",
    "product_name": "Mechanical Keyboard",
    "total_revenue": 5778.00,
    "total_quantity": 69
  }
]
```

---

### `GET /dashboard/sales-by-category`

Returns category aggregations sorted by revenue descending.

**Response:** `200 OK`

```json
[
  {
    "category": "Electronics",
    "total_revenue": 29012.02
  },
  {
    "category": "Fashion",
    "total_revenue": 12143.05
  }
]
```

---

### `GET /dashboard/top-customers`

Returns customer aggregations sorted by order count descending.

**Response:** `200 OK`

```json
[
  {
    "customer_id": "C019",
    "customer_name": "Bayu Aditya",
    "order_count": 16,
    "total_spent": 1659.57
  },
  {
    "customer_id": "C045",
    "customer_name": "Hendri Saputra",
    "order_count": 15,
    "total_spent": 2846.51
  }
]
```

---

## Preview Endpoints

Preview endpoints read directly from the original CSV files (not from SQLite) and return the first 50 rows with validation metadata.
For orders, validation also flags malformed quantity, price, and date values so the UI can highlight the exact preview rows that need attention.

### `POST /preview/orders`

**Request Body:**

```json
{
  "orders_path": "/absolute/path/to/orders.csv"
}
```

**Response:** `200 OK`

```json
{
  "rows": [
    {
      "order_id": "ORD-0001",
      "customer_id": "C012",
      "product_id": "P003",
      "quantity": 2,
      "price": 49.99,
      "order_date": "2025-01-15",
      "status": "completed"
    }
  ],
  "total_rows": 539,
  "preview_rows": 50,
  "columns": ["order_id", "customer_id", "product_id", "quantity", "price", "order_date", "status"],
  "missing_required_columns": [],
  "invalid_rows_count": 12,
  "invalid_preview_rows": [
    {
      "row_index": 31,
      "row_number": 32,
      "columns": ["order_date"],
      "reasons": ["order_date is not a valid date"]
    }
  ]
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `400` | File not found | `{"detail": "File not found for orders_path: /bad/path.csv"}` |
| `400` | Non-CSV file or file too large | `{"detail": "orders_path must be a .csv file"}` |
| `400` | Unreadable file | `{"detail": "Failed to read orders_path: ..."}` |

---

### `POST /preview/products`

**Request Body:**

```json
{
  "products_path": "/absolute/path/to/products.csv"
}
```

**Response:** `200 OK`

```json
{
  "rows": [
    {
      "product_id": "P001",
      "product_name": "Wireless Mouse",
      "category": "Electronics"
    }
  ],
  "total_rows": 20,
  "preview_rows": 20,
  "columns": ["product_id", "product_name", "category"],
  "missing_required_columns": [],
  "invalid_rows_count": 0,
  "invalid_preview_rows": []
}
```

---

### `POST /preview/customers`

**Request Body:**

```json
{
  "customers_path": "/absolute/path/to/customers.csv"
}
```

**Response:** `200 OK`

```json
{
  "rows": [
    {
      "customer_id": "C001",
      "customer_name": "Andi Pratama",
      "email": "andi@email.com"
    }
  ],
  "total_rows": 50,
  "preview_rows": 50,
  "columns": ["customer_id", "customer_name", "email"],
  "missing_required_columns": [],
  "invalid_rows_count": 0,
  "invalid_preview_rows": []
}
```

---

## Error Response Format

All error responses follow the same structure:

```json
{
  "detail": "Human-readable error message"
}
```

### HTTP Status Codes

| Code | Meaning |
|------|---------|
| `200` | Success |
| `400` | Bad request (missing file, unreadable CSV) |
| `404` | Resource not found (no ETL log entries) |
| `422` | Validation error (missing required CSV columns) |
| `500` | Internal server error (unexpected pipeline failure or missing sample files) |

---

## Testing with curl

```bash
# Health check
curl http://127.0.0.1:8000/health

# Sample CSV paths
curl http://127.0.0.1:8000/sample-data/paths

# Run ETL
curl -X POST http://127.0.0.1:8000/etl/run \
  -H "Content-Type: application/json" \
  -d '{
    "orders_path": "'$(pwd)'/sample_data/orders.csv",
    "products_path": "'$(pwd)'/sample_data/products.csv",
    "customers_path": "'$(pwd)'/sample_data/customers.csv"
  }'

# Get ETL log
curl http://127.0.0.1:8000/etl/log

# Dashboard summary
curl http://127.0.0.1:8000/dashboard/summary

# Monthly sales
curl http://127.0.0.1:8000/dashboard/sales-by-month

# Sales by product
curl http://127.0.0.1:8000/dashboard/sales-by-product

# Sales by category
curl http://127.0.0.1:8000/dashboard/sales-by-category

# Top customers
curl http://127.0.0.1:8000/dashboard/top-customers

# Preview orders
curl -X POST http://127.0.0.1:8000/preview/orders \
  -H "Content-Type: application/json" \
  -d '{"orders_path": "'$(pwd)'/sample_data/orders.csv"}'
```
