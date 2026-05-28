# Product Requirements Document (PRD)
## RetailFlow ETL — Hybrid E-Commerce Sales ETL Dashboard

**Version:** 2.0  
**Status:** Revised Draft  
**Last Updated:** May 2026  
**Author:** Portfolio Project  
**Change Summary:** Revised from v1.0 — MVP scope split into Core and Plus tiers; Apple Foundation Models made optional; price column rationale clarified; Data Preview redesigned as POST endpoints and moved to MVP Plus; FastAPI startup assumption made explicit; invalid row highlighting moved to Future Enhancements.

---

## Table of Contents

1. [Product Overview](#1-product-overview)
2. [Background and Problem Statement](#2-background-and-problem-statement)
3. [Goals and Objectives](#3-goals-and-objectives)
4. [Target Users](#4-target-users)
5. [User Pain Points](#5-user-pain-points)
6. [Proposed Solution](#6-proposed-solution)
7. [Scope of MVP](#7-scope-of-mvp)
8. [Out of Scope for MVP](#8-out-of-scope-for-mvp)
9. [User Stories](#9-user-stories)
10. [Functional Requirements](#10-functional-requirements)
11. [Non-Functional Requirements](#11-non-functional-requirements)
12. [ETL Requirements](#12-etl-requirements)
13. [Dashboard Requirements](#13-dashboard-requirements)
14. [AI Insight Requirements](#14-ai-insight-requirements)
15. [API Requirements](#15-api-requirements)
16. [Data Model Overview](#16-data-model-overview)
17. [User Flow](#17-user-flow)
18. [System Architecture](#18-system-architecture)
19. [Success Metrics](#19-success-metrics)
20. [Future Enhancements](#20-future-enhancements)
21. [Risks and Assumptions](#21-risks-and-assumptions)
22. [Suggested Development Roadmap](#22-suggested-development-roadmap)

---

## 1. Product Overview

**Product Name:** RetailFlow ETL

**Product Type:** Hybrid desktop application combining a Python ETL pipeline backend with a SwiftUI native dashboard frontend.

**One-Line Description:**  
RetailFlow ETL is a tool that helps small e-commerce sellers automatically process raw sales CSV files, clean and transform the data, and view actionable business insights through a native macOS dashboard.

**Core Value Proposition:**  
Instead of manually copying, filtering, and calculating data in Excel or Google Sheets, sellers can import their raw CSV files once and immediately see clean, visual business insights — saving time and reducing human error.

**Version Strategy:**  
This PRD defines two implementation tiers: **MVP Core** (the minimum working product) and **MVP Plus / Post-MVP** (enhancements built on top of the working core). This split ensures the project is completable and portfolio-ready before optional features are added.

---

## 2. Background and Problem Statement

Small e-commerce sellers — whether selling on Tokopedia, Shopee, Shopify, or any local marketplace — receive periodic sales exports in CSV format. These files typically contain raw order data: order IDs, customer names, products purchased, quantities, prices, and statuses.

The current reality for most small sellers is:

- They download CSV files from their e-commerce platform.
- They open the file in Microsoft Excel or Google Sheets.
- They manually clean the data — deleting cancelled orders, fixing date formats, removing duplicates.
- They manually write formulas to calculate revenue, total orders, and product performance.
- They repeat this process every week or month.

This workflow is **time-consuming**, **repetitive**, and **error-prone**. A single missed cancelled order or a wrong formula can distort the entire business picture.

RetailFlow ETL solves this by automating the full pipeline: from raw CSV import → data cleaning and transformation → structured storage → visual dashboard. AI-generated business narrative is an optional enhancement added in a later phase.

---

## 3. Goals and Objectives

### Primary Goals

- **Automate** the data cleaning and transformation process so sellers do not need to manually process CSVs.
- **Visualize** key business metrics through a clean, native SwiftUI dashboard.
- **Reduce** the time it takes a seller to go from raw data to a business metric view.

### Objectives

| # | Objective | Tier | Measurement |
|---|-----------|------|-------------|
| 1 | Users can import three CSV files and run the ETL pipeline successfully. | MVP Core | ETL pipeline completes without errors on valid input files. |
| 2 | Dashboard displays accurate business metrics after ETL. | MVP Core | Metrics match expected values from sample data. |
| 3 | ETL Log shows a complete audit trail of all transformation steps. | MVP Core | All log fields are populated and returned by the API. |
| 4 | Data Preview page displays raw imported data after ETL run. | MVP Plus | First 50 rows render correctly for each CSV type. |
| 5 | AI Insight section generates at least one meaningful plain-language insight. | MVP Plus | Insight text is displayed after ETL completes. |
| 6 | The project is presentable as a portfolio piece on GitHub. | MVP Core | Code is clean, documented, and split into logical modules. |

---

## 4. Target Users

### Primary User

**Small E-Commerce Sellers**

- Individuals or micro-businesses selling products on platforms like Tokopedia, Shopee, Bukalapak, Shopify, WooCommerce, or similar.
- Manage their own sales reports without a dedicated data analyst.
- Technical comfort level: basic to intermediate (knows how to export CSVs, comfortable using desktop apps).
- Device: macOS (the SwiftUI dashboard is a native macOS app).

### Secondary User

**Portfolio Reviewers / Hiring Engineers**

- Software engineers or technical hiring managers who review GitHub projects.
- They evaluate code quality, architecture decisions, and documentation.
- They expect a clean separation of concerns, readable code, and a well-structured README.

---

## 5. User Pain Points

| Pain Point | Description |
|-----------|-------------|
| Manual data cleaning | Sellers spend 30–60 minutes per week removing duplicates, fixing dates, and filtering cancelled orders manually. |
| Formula errors | Excel and Google Sheets formulas can silently produce wrong results if data shape changes. |
| No unified view | Revenue, product performance, and customer data live in separate sheets or files with no unified dashboard. |
| No historical trends | Without automated storage, comparing this month vs last month requires manual effort. |
| No business narrative | Raw numbers do not tell sellers what action to take next. |
| Steep BI tool learning curve | Tools like Tableau or Power BI are too complex and expensive for small sellers. |

---

## 6. Proposed Solution

RetailFlow ETL is a hybrid application with two main components:

**1. Python ETL Backend**

A Python pipeline that:
- Reads three CSV files: `orders.csv`, `products.csv`, and `customers.csv`.
- Validates file structure and required columns.
- Cleans the data (removes duplicates, handles missing values, filters cancelled orders, standardizes date formats).
- Joins orders with product and customer data.
- Calculates `total_amount = quantity × price` using the transaction price recorded in `orders.csv`.
- Aggregates data by month, product, category, and customer.
- Stores all processed data in a local SQLite database.
- Exposes the processed data via a FastAPI REST API running on `localhost`.

**2. SwiftUI Dashboard (macOS Native App)**

A native macOS app that:
- Provides a file import screen for selecting the three CSV files.
- Triggers the ETL pipeline via an HTTP API call.
- Shows an ETL log with audit details of what was processed.
- Renders business metric cards and charts using Swift Charts.
- (MVP Plus) Displays raw data preview after ETL.
- (MVP Plus) Displays AI-generated insights using a rule-based generator or Apple Foundation Models.

**How the two components connect:**  
The Python backend runs as a local FastAPI server started manually from a terminal. The SwiftUI app communicates with it over `localhost` via HTTP. This cleanly separates ETL logic from UI logic. SwiftUI performs a health check on launch and shows "Backend not connected" if the server is not reachable.

---

## 7. Scope of MVP

This section defines what is in scope for each implementation tier.

---

### 7.1 MVP Core — Minimum Working Product

MVP Core is the first fully functional version of the app. It must be completable and portfolio-ready on its own, without depending on any of the MVP Plus features.

**Backend (Python + FastAPI)**
- Read and validate `orders.csv`, `products.csv`, and `customers.csv`.
- Validate that all required columns are present; return a clear error if any are missing.
- Remove duplicate orders (by `order_id`).
- Handle missing values in critical columns (drop affected rows).
- Filter cancelled transactions (by `status` field).
- Standardize `order_date` to `YYYY-MM-DD` format.
- Join orders with product data (add `product_name`, `category`).
- Join orders with customer data (add `customer_name`, `email`).
- Calculate `total_amount = quantity × price` (using transaction price from `orders.csv`).
- Aggregate data by month, product, category, and customer.
- Load all processed data into SQLite.
- Record an ETL log entry (row counts, status, timestamp).
- Expose all dashboard data and ETL log via FastAPI endpoints.

**Frontend (SwiftUI)**
- Import Data Page: file picker for three CSVs, file status display, Run ETL button.
- ETL Log Page: display pipeline audit trail from API.
- Dashboard Page: metric cards (Total Revenue, Total Orders, Average Order Value) and Swift Charts (Monthly Sales Trend, Sales by Category, Top 5 Products, Top 5 Customers).
- Backend health check on launch with "Backend not connected" error state.

---

### 7.2 MVP Plus / Post-MVP — Enhancements

These features are built after MVP Core is complete, tested, and portfolio-ready. They are not required for the first working version.

| Feature | Description |
|---------|-------------|
| Data Preview Page | Display the first 50 rows of each CSV file after ETL, fetched via backend POST endpoints. |
| Invalid Row Summary | Show a count of invalid/excluded rows in the Data Preview (no row-level highlighting yet). |
| AI Insight — Rule-Based | Generate a plain-language business insight using a string template built from dashboard metrics. No external model required. |
| AI Insight — Apple Foundation Models | Optional upgrade: use the on-device FoundationModels framework to generate richer insights. Only implemented if the development environment supports it. |
| Regenerate Insight Button | Allow the user to manually re-trigger insight generation. |
| Chart Animations | Add entry animations to Swift Charts visualizations. |
| Auto-Start Backend | Launch the FastAPI backend automatically from within the SwiftUI app using a subprocess call (removes the need for manual terminal startup). |
| Custom CSV Column Mapping | Allow users to map their CSV column names to the app's expected schema via a UI configuration screen. |
| PDF / Excel Export | Export dashboard reports as a downloadable PDF or Excel file. |

---

## 8. Out of Scope for MVP

The following features are explicitly excluded from both MVP Core and MVP Plus for this portfolio project:

- User authentication and login.
- Multi-user or cloud sync support.
- Real-time data ingestion (live API connection to Tokopedia, Shopify, etc.).
- Windows or Linux support (macOS only).
- Dark mode or custom theme UI.
- Localization (English only).
- Scheduled automatic ETL runs (e.g., run every Monday).
- Row-level invalid data highlighting in the Data Preview table.
- Inventory alert notifications.
- iOS companion app.

---

## 9. User Stories

### Import & ETL (MVP Core)

| ID | As a... | I want to... | So that... |
|----|---------|--------------|------------|
| US-01 | Small seller | Upload my orders.csv, products.csv, and customers.csv | The app can process my raw sales data. |
| US-02 | Small seller | See the status of each uploaded file (selected / missing) | I know if my files are ready before running ETL. |
| US-03 | Small seller | Click a button to run the ETL pipeline | The app automatically cleans and loads my data. |
| US-04 | Small seller | See a clear error message if my CSV is missing required columns | I know what to fix before retrying. |

### ETL Log (MVP Core)

| ID | As a... | I want to... | So that... |
|----|---------|--------------|------------|
| US-05 | Small seller | See how many rows were extracted from my files | I know the pipeline ran on the right amount of data. |
| US-06 | Small seller | See how many duplicate orders were removed | I can trust the cleaned data does not have redundant entries. |
| US-07 | Small seller | See how many cancelled orders were filtered | I know my revenue figures exclude cancellations. |
| US-08 | Small seller | See the ETL success or failure status with a timestamp | I know when the pipeline ran and whether it completed correctly. |

### Dashboard (MVP Core)

| ID | As a... | I want to... | So that... |
|----|---------|--------------|------------|
| US-09 | Small seller | See my total revenue | I know how much money my store made. |
| US-10 | Small seller | See my total number of orders | I can track sales volume. |
| US-11 | Small seller | See my average order value | I understand my typical customer spend. |
| US-12 | Small seller | See a monthly sales trend chart | I can spot growth or decline patterns over time. |
| US-13 | Small seller | See sales broken down by category | I understand which product categories perform best. |
| US-14 | Small seller | See my top 5 products by revenue | I know what to prioritize and restock. |
| US-15 | Small seller | See my top 5 most active customers | I can identify my most loyal buyers. |

### Data Preview (MVP Plus)

| ID | As a... | I want to... | So that... |
|----|---------|--------------|------------|
| US-16 | Small seller | See a preview of the first 50 rows of each imported file | I can verify the right data was loaded. |
| US-17 | Small seller | See a summary of how many rows were excluded during ETL | I understand how much of my data was cleaned out. |

### AI Insights (MVP Plus)

| ID | As a... | I want to... | So that... |
|----|---------|--------------|------------|
| US-18 | Small seller | See a plain-language summary of my sales performance | I can understand my business without reading raw numbers. |
| US-19 | Small seller | See a product or category recommendation | I know which areas need attention or promotion. |
| US-20 | Small seller | Tap "Regenerate Insight" to refresh the business narrative | I can get a fresh view of my data on demand. |

---

## 10. Functional Requirements

### MVP Core

**FR-01: File Import**
- The app must allow the user to select three CSV files using the native macOS file picker: `orders.csv`, `products.csv`, and `customers.csv`.
- The app must display the filename and status (selected / not selected) for each file.
- The Run ETL button must be disabled if any required file has not been selected.

**FR-02: ETL Trigger**
- The app must send an HTTP POST request to `POST /etl/run` with the file paths of the three CSVs.
- The app must show a loading indicator while the ETL pipeline is running.
- On completion, the app must show a success or error notification.
- On error, the app must display the error message returned by the API (e.g., "Missing required column: order_id").

**FR-03: Backend Health Check**
- On app launch, the SwiftUI app must perform a GET request to `GET /health`.
- If the backend is not reachable, the app must display a "Backend not connected. Please start the FastAPI server and relaunch." message.
- The app must not crash if the backend is unreachable.

**FR-04: ETL Log**
- The app must display the latest ETL log from the API, including: run timestamp, rows extracted per file, duplicate rows removed, cancelled orders filtered, invalid rows excluded, final rows loaded, and ETL status (success / error).
- If ETL failed, the error message must be displayed.

**FR-05: Dashboard Metrics**
- The app must display the following metric cards: Total Revenue, Total Orders, Average Order Value.
- The app must display the following charts using Swift Charts:
  - Monthly Sales Trend (line or bar chart).
  - Sales by Category (bar chart).
  - Top 5 Products by Revenue (horizontal bar chart).
  - Top 5 Most Active Customers (list or bar chart).
- All charts must handle empty datasets gracefully with a "No data available" placeholder.

**FR-06: API Integration**
- All data displayed in SwiftUI must be fetched from FastAPI endpoints over `localhost`.
- SwiftUI must not perform any ETL logic directly.
- API errors must be caught and displayed as user-facing error messages.

---

### MVP Plus

**FR-07: Data Preview**
- The app must include a Data Preview page accessible after a successful ETL run.
- The page must allow the user to view raw data for each of the three CSVs via a tabbed interface.
- Each tab must fetch and display up to 50 rows by sending a POST request to the corresponding preview endpoint with the file path.
- The page must display a summary row count (total rows vs. rows excluded during ETL).

**FR-08: AI Insight — Rule-Based**
- After a successful ETL run, the app must display a plain-language business insight in the Insight section.
- For MVP Plus, the insight must be generated using a rule-based string template (no external AI model required).
- The template must incorporate: Total Revenue, Total Orders, Top Product Name and Revenue, Top Category, and month-over-month revenue change.

**FR-09: AI Insight — Apple Foundation Models (Optional Enhancement)**
- If Apple Foundation Models (FoundationModels framework) is available on the device, the app may use it as the AI engine in place of the rule-based generator.
- The app must always fall back to the rule-based generator if Foundation Models are unavailable.
- The app must remain fully functional without Foundation Models.

**FR-10: Regenerate Insight**
- The user must be able to tap a "Regenerate Insight" button to re-trigger insight generation without re-running ETL.

---

## 11. Non-Functional Requirements

### NFR-01: Performance
- ETL pipeline must process up to 10,000 order rows in under 10 seconds on a standard MacBook.
- Dashboard data must load within 2 seconds of API response.

### NFR-02: Reliability
- If a CSV file is missing required columns, the ETL pipeline must return a descriptive error and abort cleanly — not silently produce wrong results.
- All SQLite writes must be wrapped in a transaction. On failure, the transaction must roll back, leaving the database in its previous state.

### NFR-03: Maintainability
- Python backend code must be split into separate modules: `extract.py`, `transform.py`, `load.py`, `api/routes.py`, and `database/db.py`.
- SwiftUI code must follow the MVVM (Model-View-ViewModel) pattern.
- All non-obvious logic must include inline comments.

### NFR-04: Portability
- The Python backend must run on any machine with Python 3.10+ and the dependencies in `requirements.txt` installed.
- The SwiftUI app targets macOS 14 (Sonoma) or later.
- The project must include sample CSV files so reviewers can test the app without preparing their own data.

### NFR-05: Portfolio Readiness
- The GitHub repository must include a `README.md` with: project description, architecture overview, tech stack, setup instructions for both backend and frontend, sample screenshots, and known limitations.
- Code must be consistently formatted and free of debug print statements in production.

### NFR-06: Security (Minimal for MVP)
- No authentication is required.
- FastAPI must bind to `127.0.0.1` only (not exposed to external network).
- No sensitive user data is collected or transmitted outside the local machine.

---

## 12. ETL Requirements

### 12.1 Extract

| ID | Requirement |
|----|-------------|
| ETL-E-01 | Read `orders.csv` from the file path provided in the API request body. |
| ETL-E-02 | Read `products.csv` from the file path provided in the API request body. |
| ETL-E-03 | Read `customers.csv` from the file path provided in the API request body. |
| ETL-E-04 | Validate that `orders.csv` contains all required columns: `order_id`, `customer_id`, `product_id`, `quantity`, `price`, `order_date`, `status`. |
| ETL-E-05 | Validate that `products.csv` contains all required columns: `product_id`, `product_name`, `category`. |
| ETL-E-06 | Validate that `customers.csv` contains all required columns: `customer_id`, `customer_name`, `email`. |
| ETL-E-07 | If any required column is missing from any file, abort ETL immediately and return a descriptive error listing the missing column(s) and which file they belong to. |
| ETL-E-08 | Log the number of raw rows extracted from each file before any transformation. |

### 12.2 Transform

| ID | Requirement |
|----|-------------|
| ETL-T-01 | Remove duplicate rows based on `order_id`. Log how many duplicates were removed. |
| ETL-T-02 | Drop rows where any of the following critical fields are null or empty: `order_id`, `customer_id`, `product_id`, `quantity`, `price`. Log how many rows were excluded for this reason. |
| ETL-T-03 | Filter out rows where `status` equals `cancelled` (case-insensitive match). Log how many rows were filtered. |
| ETL-T-04 | Standardize `order_date` to `YYYY-MM-DD` format. Rows with unparseable dates must be excluded and logged. |
| ETL-T-05 | Join `orders` with `products` on `product_id` to add `product_name` and `category` columns. Orders with no matching product record should be excluded and logged. |
| ETL-T-06 | Join `orders` with `customers` on `customer_id` to add `customer_name` and `email` columns. Orders with no matching customer record should be excluded and logged. |
| ETL-T-07 | Calculate `total_amount = quantity × price`. The `price` value used must come from the `orders.csv` column, which represents the transaction price at the time of purchase (see Section 16 for rationale). |
| ETL-T-08 | Aggregate monthly sales: group by year-month (e.g., `"2024-01"`), sum `total_amount`, count orders. |
| ETL-T-09 | Aggregate by product: group by `product_id` and `product_name`, sum `total_amount`, sum `quantity`. |
| ETL-T-10 | Aggregate by category: group by `category`, sum `total_amount`. |
| ETL-T-11 | Aggregate by customer: group by `customer_id` and `customer_name`, count orders, sum `total_amount`. |

### 12.3 Load

| ID | Requirement |
|----|-------------|
| ETL-L-01 | Store the cleaned, joined order rows into the SQLite table `orders_clean`. |
| ETL-L-02 | Store monthly aggregation results into the SQLite table `sales_by_month`. |
| ETL-L-03 | Store product aggregation results into the SQLite table `sales_by_product`. |
| ETL-L-04 | Store category aggregation results into the SQLite table `sales_by_category`. |
| ETL-L-05 | Store customer aggregation results into the SQLite table `sales_by_customer`. |
| ETL-L-06 | Store the ETL run log (timestamp, row counts, status, error message if any) into the SQLite table `etl_log`. |
| ETL-L-07 | Each ETL run must truncate and reload all data tables to ensure freshness. The previous run's data must not persist alongside new data. |
| ETL-L-08 | All database writes must be wrapped in a single transaction. If any write fails, the entire transaction must roll back and the error must be recorded in `etl_log`. |

---

## 13. Dashboard Requirements

### Metric Cards

| Metric | Calculation | Source Table |
|--------|-------------|--------------|
| Total Revenue | `SUM(total_amount)` | `orders_clean` |
| Total Orders | `COUNT(order_id)` | `orders_clean` |
| Average Order Value | `Total Revenue ÷ Total Orders` | Computed from above |

### Charts

| Chart | Type | Source Table | Notes |
|-------|------|--------------|-------|
| Monthly Sales Trend | Line chart or Bar chart | `sales_by_month` | X-axis: year-month, Y-axis: revenue |
| Sales by Category | Bar chart | `sales_by_category` | Sorted by revenue descending |
| Top 5 Products by Revenue | Horizontal bar chart | `sales_by_product` | Top 5 by `total_revenue` |
| Top 5 Most Active Customers | Bar chart or list | `sales_by_customer` | Top 5 by `order_count` |

### Chart Requirements (MVP Core)

- All charts must be built using Swift Charts.
- Charts must include axis labels and a chart title.
- Charts must display a "No data available" placeholder if the dataset is empty.

### Chart Requirements (MVP Plus)

- Charts should animate on load (entry animation).

---

## 14. AI Insight Requirements

> **Important:** AI Insight is a **MVP Plus** feature. It is not required for MVP Core. The app must be fully functional and portfolio-ready without it.

### AI-01: Implementation Tiers

| Tier | Implementation | Required? |
|------|---------------|-----------|
| MVP Core | No AI insight feature | — |
| MVP Plus (Phase 1) | Rule-based string template using dashboard metrics | Yes for MVP Plus |
| MVP Plus (Phase 2, Optional) | Apple Foundation Models on-device inference | Optional — only if dev environment supports it |

### AI-02: Rule-Based Insight Generator

The rule-based generator must construct an insight paragraph from the following dashboard values:
- Total Revenue and Total Orders for the current dataset.
- Top Product Name and its total revenue.
- Top Category Name and its total revenue.
- Month-over-month revenue change (current month vs. previous month), expressed as a percentage.

**Example output:**
> "Your store recorded 342 orders with total revenue of $14,820. Your best-selling product is the Wireless Mouse, contributing $4,200 in revenue. Electronics is your top category. Compared to last month, revenue grew by 12%."

### AI-03: Apple Foundation Models (Optional Enhancement)

- If the FoundationModels framework is available on the device (macOS 26+ or equivalent), it may be used as an optional upgrade over the rule-based generator.
- The SwiftUI app must check for Foundation Models availability at runtime before using it.
- If unavailable, the app must silently fall back to the rule-based generator without showing an error.
- This feature must be developed only after the rule-based generator is working and tested.

### AI-04: Input Context for Foundation Models

If Foundation Models are used, the following context must be passed in the prompt:
- Total Revenue, Total Orders, Average Order Value.
- Top 3 Products by Revenue (name and amount).
- Top Category by Revenue (name and amount).
- Month-over-month revenue change.

### AI-05: Regenerate Insight (MVP Plus)

- A "Regenerate Insight" button must be available in the Insight view.
- Tapping it must re-run the insight generator (rule-based or Foundation Models) using the current dashboard data, without re-running the ETL pipeline.

---

## 15. API Requirements

The FastAPI backend must expose the following endpoints. All responses must be in JSON format. The backend must bind to `127.0.0.1` (localhost only).

### Health Check

| Method | Endpoint | Description | Response |
|--------|----------|-------------|----------|
| GET | `/health` | Returns server status. Used by SwiftUI on launch to verify backend connectivity. | `{ "status": "ok" }` |

### ETL Endpoints

| Method | Endpoint | Description | Request Body | Response |
|--------|----------|-------------|--------------|----------|
| POST | `/etl/run` | Trigger the full ETL pipeline. | `{ "orders_path": str, "products_path": str, "customers_path": str }` | `{ "status": "success" \| "error", "message": str }` |
| GET | `/etl/log` | Return the most recent ETL log entry. | None | ETL log object (see Data Model, Section 16) |

### Dashboard Endpoints

| Method | Endpoint | Description | Response |
|--------|----------|-------------|----------|
| GET | `/dashboard/summary` | Returns Total Revenue, Total Orders, Average Order Value. | Summary object |
| GET | `/dashboard/sales-by-month` | Returns monthly aggregated sales. | Array of `{ year_month, total_revenue, order_count }` |
| GET | `/dashboard/sales-by-product` | Returns product aggregations sorted by revenue. | Array of `{ product_id, product_name, total_revenue, total_quantity }` |
| GET | `/dashboard/sales-by-category` | Returns category aggregations sorted by revenue. | Array of `{ category, total_revenue }` |
| GET | `/dashboard/top-customers` | Returns top customers sorted by order count. | Array of `{ customer_id, customer_name, order_count, total_spent }` |

### Data Preview Endpoints (MVP Plus)

> These endpoints are part of MVP Plus and are not required for MVP Core.  
> Because the backend must know the file path to read raw data for preview, preview uses POST requests — not GET — so the file path can be passed in the request body. Preview data is read directly from the original CSV files, not from SQLite.  
> An alternative approach (previewing data locally in SwiftUI without hitting the backend) is possible but not preferred for this project. Using backend-based preview maintains architectural consistency: all data access goes through FastAPI.

| Method | Endpoint | Description | Request Body | Response |
|--------|----------|-------------|--------------|----------|
| POST | `/preview/orders` | Return the first 50 rows of the raw orders CSV. | `{ "orders_path": str }` | `{ "rows": [...], "total_count": int, "excluded_count": int }` |
| POST | `/preview/products` | Return the first 50 rows of the raw products CSV. | `{ "products_path": str }` | `{ "rows": [...], "total_count": int }` |
| POST | `/preview/customers` | Return the first 50 rows of the raw customers CSV. | `{ "customers_path": str }` | `{ "rows": [...], "total_count": int }` |

> **Note on `excluded_count`:** For the orders preview, the backend should compare total raw rows in the CSV against the final rows loaded in `orders_clean` after ETL, and return the difference as `excluded_count`. This lets the SwiftUI app display a summary like "342 of 380 rows loaded (38 excluded)."

### Error Handling

- All endpoints must return appropriate HTTP status codes: `200 OK`, `400 Bad Request`, `422 Unprocessable Entity`, `500 Internal Server Error`.
- All error responses must include a `detail` field with a human-readable message.
- Example: `{ "detail": "Missing required columns in orders.csv: ['order_id', 'price']" }`

---

## 16. Data Model Overview

### Design Decision: Why `price` Lives in `orders.csv`

In RetailFlow ETL, `price` is stored in `orders.csv` rather than `products.csv`. This is an intentional design decision:

- `price` in `orders.csv` represents the **transaction price at the time of purchase**.
- Product prices change frequently due to discounts, flash sales, promotions, and seasonal pricing.
- If `price` were stored only in `products.csv` (the current product price), it would overwrite the historical transaction price and make past revenue calculations inaccurate.
- Storing `price` per order ensures that revenue calculations always reflect what the customer actually paid — not the current listed price.
- `total_amount = quantity × price` is therefore calculated using the per-order transaction price.

`products.csv` intentionally contains only `product_id`, `product_name`, and `category` — metadata that describes the product, not its price.

---

### Input CSV Schemas

**orders.csv**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| order_id | String | Yes | Unique order identifier |
| customer_id | String | Yes | Foreign key to customers |
| product_id | String | Yes | Foreign key to products |
| quantity | Integer | Yes | Number of units ordered |
| price | Float | Yes | Transaction price per unit at time of purchase |
| order_date | String | Yes | Date of the order (any parseable format; standardized to YYYY-MM-DD) |
| status | String | Yes | Order status (e.g., completed, cancelled, shipped) |

**products.csv**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| product_id | String | Yes | Unique product identifier |
| product_name | String | Yes | Display name of the product |
| category | String | Yes | Product category (e.g., Electronics, Fashion) |

**customers.csv**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| customer_id | String | Yes | Unique customer identifier |
| customer_name | String | Yes | Full name of the customer |
| email | String | Yes | Customer email address |

---

### SQLite Database Tables

**orders_clean**

| Column | Type | Description |
|--------|------|-------------|
| order_id | TEXT PRIMARY KEY | Unique order identifier |
| customer_id | TEXT | Customer reference |
| customer_name | TEXT | Joined from customers.csv |
| email | TEXT | Joined from customers.csv |
| product_id | TEXT | Product reference |
| product_name | TEXT | Joined from products.csv |
| category | TEXT | Joined from products.csv |
| quantity | INTEGER | Units ordered |
| price | REAL | Transaction price per unit (from orders.csv) |
| total_amount | REAL | quantity × price |
| order_date | TEXT | Standardized date (YYYY-MM-DD) |
| status | TEXT | Order status |

**sales_by_month**

| Column | Type | Description |
|--------|------|-------------|
| year_month | TEXT PRIMARY KEY | e.g., "2024-01" |
| total_revenue | REAL | SUM of total_amount |
| order_count | INTEGER | COUNT of orders |

**sales_by_product**

| Column | Type | Description |
|--------|------|-------------|
| product_id | TEXT PRIMARY KEY | Product identifier |
| product_name | TEXT | Product display name |
| total_revenue | REAL | SUM of total_amount |
| total_quantity | INTEGER | SUM of quantity sold |

**sales_by_category**

| Column | Type | Description |
|--------|------|-------------|
| category | TEXT PRIMARY KEY | Category name |
| total_revenue | REAL | SUM of total_amount |

**sales_by_customer**

| Column | Type | Description |
|--------|------|-------------|
| customer_id | TEXT PRIMARY KEY | Customer identifier |
| customer_name | TEXT | Customer full name |
| order_count | INTEGER | COUNT of orders placed |
| total_spent | REAL | SUM of total_amount |

**etl_log**

| Column | Type | Description |
|--------|------|-------------|
| id | INTEGER PRIMARY KEY AUTOINCREMENT | Log entry ID |
| run_timestamp | TEXT | ISO 8601 timestamp of the ETL run |
| orders_extracted | INTEGER | Raw row count from orders.csv |
| products_extracted | INTEGER | Raw row count from products.csv |
| customers_extracted | INTEGER | Raw row count from customers.csv |
| duplicates_removed | INTEGER | Duplicate order rows removed |
| cancelled_filtered | INTEGER | Cancelled order rows filtered |
| invalid_rows | INTEGER | Rows excluded due to missing/invalid data |
| final_loaded | INTEGER | Rows successfully written to orders_clean |
| status | TEXT | "success" or "error" |
| error_message | TEXT | Error detail if status is "error"; NULL if success |

---

## 17. User Flow

### MVP Core Flow

```
[Launch SwiftUI App]
     │
     ▼
[Health Check → GET /health]
     ├── [Fail] → Show "Backend not connected" screen. App stops here.
     └── [Pass] → Continue to Import Data Page
     │
     ▼
[Import Data Page]
  ├── User selects orders.csv   → status: ✓ Selected
  ├── User selects products.csv → status: ✓ Selected
  ├── User selects customers.csv → status: ✓ Selected
  └── Run ETL button becomes active
     │
     ▼
[User taps "Run ETL"]
     │
  [Loading indicator: "Processing your data..."]
     │
  [POST /etl/run → FastAPI Backend]
     │
  [ETL Pipeline Executes]
  ├── Extract (read CSVs, validate columns)
  ├── Transform (clean, join, calculate, aggregate)
  └── Load (write to SQLite, record log)
     │
     ├──── [Error] → Show error alert with detail message. User stays on Import page.
     │
     └──── [Success] → Navigate to ETL Log Page
     │
     ▼
[ETL Log Page]
  ├── Rows extracted (per file)
  ├── Duplicates removed
  ├── Cancelled orders filtered
  ├── Invalid rows excluded
  ├── Final rows loaded
  └── Status: ✓ Success  |  Timestamp
     │
     ▼
[Dashboard Page]  (via tab/navigation)
  ├── Total Revenue card
  ├── Total Orders card
  ├── Average Order Value card
  ├── Monthly Sales Trend chart
  ├── Sales by Category chart
  ├── Top 5 Products chart
  └── Top 5 Customers chart
```

### MVP Plus Additional Flow (after MVP Core is complete)

```
[After ETL Success]
     │
     ▼
[Data Preview Page]  (new tab)
  ├── Tab: Orders  → POST /preview/orders  → Show 50 rows + excluded count
  ├── Tab: Products → POST /preview/products → Show 50 rows
  └── Tab: Customers → POST /preview/customers → Show 50 rows
     │
     ▼
[AI Insight Section]  (in Dashboard or separate tab)
  ├── Rule-based generator reads dashboard metrics
  ├── Constructs insight paragraph
  ├── Displays insight text
  └── "Regenerate Insight" button
       └── (Optional) Apple Foundation Models used if available
```

---

## 18. System Architecture

### Overview

RetailFlow ETL follows a **client-server architecture** where:

- The **Python backend** is a local FastAPI server, started manually from the terminal before the SwiftUI app is launched.
- The **SwiftUI frontend** is a native macOS app that communicates with the backend over `localhost` HTTP.
- **SQLite** is the local data store, accessed exclusively by the Python backend.
- **Apple Foundation Models** (MVP Plus, optional) run entirely on-device and are accessed only by the SwiftUI app.

```
┌──────────────────────────────────────────────────────────────────┐
│                          macOS Machine                            │
│                                                                   │
│  ┌────────────────────────────┐    ┌───────────────────────────┐  │
│  │       SwiftUI App          │    │     Python Backend         │  │
│  │   (Native macOS App)       │    │  (FastAPI on localhost)    │  │
│  │                            │    │                            │  │
│  │  ImportDataView            │    │  extract.py                │  │
│  │  ETLLogView            ◄───┼────┼► transform.py              │  │
│  │  DashboardView         HTTP│    │  load.py                   │  │
│  │  DataPreviewView*      REST│    │  api/routes.py             │  │
│  │  InsightView*              │    │  database/db.py            │  │
│  │                            │    │           │                │  │
│  │  ViewModels (MVVM)         │    │           ▼                │  │
│  │  APIService (URLSession)   │    │      retailflow.db         │  │
│  │                            │    │      (SQLite)              │  │
│  │  FoundationModels*         │    │                            │  │
│  │  (on-device, optional)     │    │                            │  │
│  └────────────────────────────┘    └───────────────────────────┘  │
│                                                                   │
│  * = MVP Plus features                                            │
└──────────────────────────────────────────────────────────────────┘
```

### Backend Startup (MVP Core)

The FastAPI backend is started manually by the developer/user from the terminal before launching the SwiftUI app:

```bash
cd retailflow-etl/backend
source venv/bin/activate
uvicorn main:app --host 127.0.0.1 --port 8000
```

The SwiftUI app performs a health check on `GET /health` at launch. If the backend is not reachable, the app shows a "Backend not connected" screen and does not attempt further API calls.

> Auto-starting the backend from within SwiftUI (using a subprocess call) is a **Post-MVP** feature and must not be implemented until MVP Core is complete.

### Project Directory Structure

```
retailflow-etl/
├── backend/
│   ├── main.py                  # FastAPI app entry point, CORS, startup
│   ├── etl/
│   │   ├── __init__.py
│   │   ├── extract.py           # Read CSVs, validate required columns
│   │   ├── transform.py         # Clean, join, calculate, aggregate
│   │   └── load.py              # Write to SQLite, record ETL log
│   ├── api/
│   │   ├── __init__.py
│   │   └── routes.py            # All FastAPI route definitions
│   ├── models/
│   │   └── schemas.py           # Pydantic request/response models
│   ├── database/
│   │   └── db.py                # SQLite connection, table creation
│   ├── retailflow.db            # SQLite database (auto-created on first ETL run)
│   ├── requirements.txt         # Python dependencies
│   └── sample_data/
│       ├── orders.csv           # Sample data for testing (~500 rows)
│       ├── products.csv
│       └── customers.csv
├── frontend/
│   └── RetailFlowApp/           # Xcode SwiftUI project
│       ├── App/
│       │   └── RetailFlowApp.swift
│       ├── Views/
│       │   ├── ImportDataView.swift
│       │   ├── ETLLogView.swift
│       │   ├── DashboardView.swift
│       │   ├── DataPreviewView.swift   # MVP Plus
│       │   └── InsightView.swift       # MVP Plus
│       ├── ViewModels/
│       │   ├── ImportViewModel.swift
│       │   ├── DashboardViewModel.swift
│       │   ├── PreviewViewModel.swift  # MVP Plus
│       │   └── InsightViewModel.swift  # MVP Plus
│       ├── Models/
│       │   └── APIModels.swift         # Codable structs for API responses
│       └── Services/
│           └── APIService.swift        # URLSession HTTP client
└── README.md
```

### Technology Stack Summary

| Layer | Technology | Tier | Purpose |
|-------|-----------|------|---------|
| ETL Pipeline | Python 3.10+ | MVP Core | Orchestrates Extract, Transform, Load |
| Data Processing | Pandas | MVP Core | CSV reading, cleaning, joining, aggregating |
| Local Database | SQLite | MVP Core | Stores cleaned and aggregated data |
| Backend API | FastAPI | MVP Core | Exposes processed data to SwiftUI over HTTP |
| Frontend UI | SwiftUI | MVP Core | Native macOS dashboard app |
| Data Visualization | Swift Charts | MVP Core | Business metric charts |
| Rule-Based Insights | String templates (Swift) | MVP Plus | Plain-language business summary without external AI |
| AI Insights | Apple Foundation Models | MVP Plus (Optional) | On-device LLM for richer narrative insights |

---

## 19. Success Metrics

| Metric | Target | Tier | How to Measure |
|--------|--------|------|----------------|
| ETL pipeline success rate | 100% on valid input | MVP Core | Test with sample CSVs of various sizes (100, 1,000, 10,000 rows) |
| ETL validation accuracy | Correct rejection of all invalid files | MVP Core | Test with CSVs missing each required column |
| ETL processing time | < 10 seconds for 10,000 rows | MVP Core | Benchmark with time measurement in Python |
| Dashboard data load time | < 2 seconds after ETL | MVP Core | Measure from API response to chart render |
| Error handling coverage | All invalid inputs produce clear, descriptive error messages | MVP Core | Test with missing columns, empty files, wrong date formats |
| AI insight generation time | Insight displayed within 3 seconds | MVP Plus | Measure from ETL complete to text display |
| Portfolio readiness | README includes architecture, setup guide, screenshots | MVP Core | Review against a documentation checklist |

---

## 20. Future Enhancements

These features are planned for versions beyond MVP Plus:

| Feature | Description |
|---------|-------------|
| Auto-Start Backend | Launch the FastAPI backend automatically from SwiftUI using a subprocess, removing the manual terminal step. |
| Live E-Commerce API Integration | Connect directly to Shopify, Tokopedia, or Shopee APIs to pull data without CSV export. |
| Scheduled ETL Runs | Let users schedule automatic ETL runs (e.g., every Monday at 8am using macOS launchd or cron). |
| Multi-Period Comparison | Allow users to compare two custom date ranges side by side on the dashboard. |
| Custom Column Mapping UI | Allow users to map their CSV column names to the app's expected schema via a configuration screen. |
| Row-Level Invalid Data Highlighting | In the Data Preview table, visually highlight individual rows that were excluded due to missing or invalid values. |
| PDF / Excel Export | Export dashboard reports as a downloadable PDF or Excel file. |
| iCloud Sync | Sync the SQLite database to iCloud so the dashboard is accessible across multiple Macs. |
| Multi-User Support | Add basic authentication so different users can maintain separate datasets. |
| iOS Companion App | Build a lightweight iOS version of the dashboard for on-the-go access. |
| Inventory Restock Alerts | Alert the user when a top-selling product's sales velocity exceeds a configured threshold. |
| Cloud LLM Integration | Use an external API (e.g., OpenAI, Anthropic Claude) as an alternative AI insight engine. |

---

## 21. Risks and Assumptions

### Risks

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| R-01 | Apple Foundation Models unavailable on dev device | Medium | Low (MVP Plus only) | Rule-based fallback always runs first. Foundation Models are an optional enhancement. |
| R-02 | CSV files from real platforms have different column names than expected | High | High | Document the required schema clearly. Provide sample CSVs in the repo. Consider custom column mapping in a future phase. |
| R-03 | SQLite concurrency issues if ETL runs while SwiftUI reads | Low | Medium | Enable WAL (Write-Ahead Logging) mode in SQLite to allow concurrent reads during writes. |
| R-04 | SwiftUI app launched before FastAPI backend is started | Medium | High | Health check on launch prevents crashes. Clear "Backend not connected" message guides the user. |
| R-05 | Large CSV files (50,000+ rows) slow down the ETL pipeline | Low | Medium | Pandas is efficient for this range. Chunked processing can be added if performance becomes an issue. |
| R-06 | Developer unfamiliar with SwiftUI or Swift Charts introduces layout bugs | Medium | Low | Keep UI simple for MVP Core. Use built-in chart types from Swift Charts without heavy customization. |

### Assumptions

| # | Assumption |
|---|------------|
| A-01 | The user is running macOS 14 (Sonoma) or later. |
| A-02 | The user has Python 3.10+ and `pip` installed on their machine. |
| A-03 | The CSV files follow the column schemas defined in Section 16. Sample CSVs are provided in the repository for testing. |
| A-04 | **The FastAPI backend must be started manually from the terminal before launching the SwiftUI app.** This is a known limitation of MVP Core. The SwiftUI app will show "Backend not connected" if the server is not running. Auto-start is a Post-MVP feature. |
| A-05 | All data is stored locally on the user's machine. No internet connection is required for any MVP Core or MVP Plus feature (excluding optional Foundation Models which require on-device model availability). |
| A-06 | Apple Foundation Models (FoundationModels framework) may require macOS 26 or later and is device-dependent. The app does not require it to function. |
| A-07 | The portfolio reviewer has access to a macOS machine to run the SwiftUI app. The backend can be demonstrated on any machine with Python 3.10+. |

---

## 22. Suggested Development Roadmap

The roadmap is organized in phases. MVP Core phases must be completed and working before any MVP Plus phase begins.

---

### Phase 1 — Python ETL Foundation (Week 1–2)
**Tier: MVP Core**

- Set up Python project with virtual environment and `requirements.txt`.
- Implement `extract.py`: read three CSVs, validate required columns, return structured error if columns are missing.
- Implement `transform.py`: remove duplicates, handle nulls, filter cancelled orders, standardize dates, join tables, calculate `total_amount`, produce all four aggregations.
- Implement `load.py`: define SQLite schema, write cleaned and aggregated data inside a transaction, roll back on failure.
- Create sample CSV files (~500 rows) with realistic mock data in `backend/sample_data/`.
- Write basic tests for each ETL function using the sample CSVs.

**Deliverable:** A runnable CLI script (`python run_etl.py --orders ... --products ... --customers ...`) that produces a populated `retailflow.db`.

---

### Phase 2 — FastAPI Backend (Week 3)
**Tier: MVP Core**

- Set up FastAPI with `main.py`, configure CORS to allow `localhost` origins.
- Implement `database/db.py` for SQLite connection management and table creation.
- Define Pydantic schemas in `models/schemas.py` for all request bodies and responses.
- Implement all MVP Core routes in `api/routes.py`:
  - `GET /health`
  - `POST /etl/run`
  - `GET /etl/log`
  - `GET /dashboard/summary`
  - `GET /dashboard/sales-by-month`
  - `GET /dashboard/sales-by-product`
  - `GET /dashboard/sales-by-category`
  - `GET /dashboard/top-customers`
- Test all endpoints using Postman or `httpx` with the sample CSVs.

**Deliverable:** Running FastAPI server on `localhost:8000` with all MVP Core endpoints returning correct JSON.

---

### Phase 3 — SwiftUI App Foundation (Week 4)
**Tier: MVP Core**

- Create Xcode project targeting macOS 14+.
- Implement `APIService.swift` with URLSession-based HTTP methods (GET, POST).
- Define `APIModels.swift` with Codable structs matching all API response shapes.
- Build `ImportDataView`: macOS file picker for three CSVs, file status labels, Run ETL button (disabled until all files selected), loading state.
- Implement `ImportViewModel`: stores file paths, calls `POST /etl/run`, handles success and error states.
- Build health check logic: on app launch, call `GET /health`. If it fails, show "Backend not connected" screen.

**Deliverable:** SwiftUI app that selects files, runs ETL, and shows success or error feedback.

---

### Phase 4 — ETL Log and Dashboard (Week 5–6)
**Tier: MVP Core**

- Build `ETLLogView`: fetch `GET /etl/log` and display all log fields in a structured layout.
- Build `DashboardView` with metric cards (Total Revenue, Total Orders, Average Order Value).
- Integrate Swift Charts:
  - Monthly Sales Trend (line or bar chart from `sales_by_month`).
  - Sales by Category (bar chart from `sales_by_category`).
  - Top 5 Products (horizontal bar chart from `sales_by_product`).
  - Top 5 Customers (bar chart or list from `sales_by_customer`).
- Build `DashboardViewModel`: fetch all dashboard endpoints and expose data to the view.
- Add empty state placeholders to all charts.

**Deliverable:** Fully working MVP Core — import files, run ETL, view log, view dashboard. This version is portfolio-ready.

---

### Phase 5 — Portfolio Polish (Week 7)
**Tier: MVP Core — Polish**

- Write comprehensive `README.md`: project overview, architecture diagram, tech stack, step-by-step setup instructions (backend + frontend), screenshots, known limitations.
- Add inline code comments throughout ETL modules and ViewModels.
- Remove all debug print statements and `TODO` comments.
- Run the full flow end-to-end with sample data and verify all metrics match expected values.
- Push the clean, tagged `v1.0` release to GitHub.

**Deliverable:** GitHub-ready MVP Core with clean code, documentation, and sample data.

---

### Phase 6 — Data Preview Page (Week 8)
**Tier: MVP Plus**

- Add MVP Plus preview endpoints to the backend: `POST /preview/orders`, `POST /preview/products`, `POST /preview/customers`.
- Build `DataPreviewView` in SwiftUI: tabbed layout for the three file types.
- Each tab calls the corresponding preview endpoint with the file path and displays up to 50 rows in a scrollable table.
- Display a row summary: "X of Y rows loaded (Z excluded)."
- Build `PreviewViewModel` to manage the three preview states.

**Deliverable:** Data Preview page showing raw data with exclusion summary.

---

### Phase 7 — AI Insight (Rule-Based) (Week 9)
**Tier: MVP Plus**

- Build `InsightViewModel`: fetch dashboard summary data, compute month-over-month change, construct insight string using a template.
- Build `InsightView`: display the insight paragraph and a "Regenerate Insight" button.
- Connect Regenerate button to re-run the template generator without re-triggering ETL.

**Deliverable:** AI Insight section displaying a rule-based plain-language business summary.

---

### Phase 8 — Apple Foundation Models (Optional) (Week 10+)
**Tier: MVP Plus — Optional Enhancement**

- Research FoundationModels framework availability on the current macOS version.
- If available, implement model session setup and prompt construction in `InsightViewModel`.
- Replace the rule-based output with the Foundation Models response when available.
- Ensure silent fallback to the rule-based generator when Foundation Models are not available.
- Test on a supported device before committing.

**Deliverable:** Insight section using on-device LLM when available, with automatic fallback.

---

AI Provider Configuration

Users can choose the AI provider used for Business Insight and RetailFlow Assistant.

Supported providers:
1. Ollama Local
2. OpenRouter Cloud

Ollama is used for local/private AI inference.
OpenRouter is used for cloud-based access to multiple AI models.

The system must keep rule-based fallback if the selected provider fails.
The system must apply guardrails before sending questions to any AI provider.
API keys must not be stored in frontend code or committed to GitHub.



*End of PRD — RetailFlow ETL v2.0*
