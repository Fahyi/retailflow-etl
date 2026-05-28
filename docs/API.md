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
  "message": "ETL pipeline completed successfully. 462 rows loaded."
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `400` | File not found | `{"detail": "File not found for orders_path: /bad/path.csv"}` |
| `422` | Missing required columns | `{"detail": "Missing required columns in orders.csv: ['order_id', 'price']"}` |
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
  "duplicates_removed": 30,
  "cancelled_filtered": 25,
  "invalid_rows": 22,
  "final_loaded": 462,
  "status": "success",
  "error_message": null
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `404` | No ETL runs yet | `{"detail": "No ETL log entries found. Run the ETL pipeline first."}` |

---

## Dashboard Endpoints

### `GET /dashboard/summary`

Returns key business metrics computed from the cleaned order data.

**Response:** `200 OK`

```json
{
  "total_revenue": 24531.47,
  "total_orders": 462,
  "average_order_value": 53.1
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
    "year_month": "2025-01",
    "total_revenue": 3420.50,
    "order_count": 65
  },
  {
    "year_month": "2025-02",
    "total_revenue": 4102.30,
    "order_count": 78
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
    "product_id": "P001",
    "product_name": "Wireless Mouse",
    "total_revenue": 4200.00,
    "total_quantity": 120
  },
  {
    "product_id": "P005",
    "product_name": "USB-C Hub",
    "total_revenue": 3850.00,
    "total_quantity": 95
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
    "total_revenue": 12500.00
  },
  {
    "category": "Fashion",
    "total_revenue": 5200.00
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
    "customer_id": "C001",
    "customer_name": "John Smith",
    "order_count": 15,
    "total_spent": 820.50
  },
  {
    "customer_id": "C012",
    "customer_name": "Jane Doe",
    "order_count": 12,
    "total_spent": 654.30
  }
]
```

---

## Preview Endpoints

Preview endpoints read directly from the original CSV files (not from SQLite) and return the first 50 rows with validation metadata.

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
  "invalid_rows_count": 12
}
```

**Error Responses:**

| Status | Condition | Example |
|--------|-----------|---------|
| `400` | File not found | `{"detail": "File not found for orders_path: /bad/path.csv"}` |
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
  "invalid_rows_count": 0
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
      "customer_name": "John Smith",
      "email": "john@example.com"
    }
  ],
  "total_rows": 50,
  "preview_rows": 50,
  "columns": ["customer_id", "customer_name", "email"],
  "missing_required_columns": [],
  "invalid_rows_count": 0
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
| `500` | Internal server error (unexpected pipeline failure) |

---

## Testing with curl

```bash
# Health check
curl http://127.0.0.1:8000/health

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
