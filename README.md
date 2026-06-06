# RetailFlow ETL

> A native macOS e-commerce analytics dashboard powered by a Python ETL pipeline, FastAPI, SQLite, and SwiftUI.

Import raw CSV sales data → automatically clean, transform, and load → explore business metrics through interactive charts and guided business insights — all running locally on your Mac.

---

## Problem

Small e-commerce sellers receive periodic sales exports in CSV format from platforms like Shopify, Tokopedia, or Shopee. Turning that raw data into actionable business insights typically means:

- Manually cleaning data in spreadsheets (removing duplicates, fixing dates, filtering cancelled orders)
- Writing fragile formulas that break when data shape changes
- No unified view across revenue, products, and customers
- Repeating this process every week or month

**RetailFlow ETL automates the entire pipeline** — from raw CSV import to a polished analytics dashboard — in a single desktop application.

---

## Portfolio Demo Snapshot

The bundled sample data produces a stable end-to-end demo:

| Metric | Verified Sample Result |
|--------|------------------------|
| Raw orders extracted | 539 |
| Clean orders loaded | 460 |
| Total revenue | $61,409.59 |
| Average order value | $133.50 |
| Monthly periods | 8 |
| Top product | Noise Cancelling Headphones ($14,476.48 revenue, 77 units) |
| Data removed | 10 duplicates, 55 cancelled orders, 14 invalid rows |

This is the core portfolio story: messy marketplace exports become clean, auditable sales analytics with a native macOS interface.

---

## Solution

RetailFlow ETL is a hybrid desktop application with two components:

1. **Python Backend** — A FastAPI server that runs the ETL pipeline (Extract → Transform → Load), stores results in SQLite, and exposes processed data via REST endpoints.
2. **SwiftUI Frontend** — A native macOS app that provides file import, ETL monitoring, interactive dashboards with Swift Charts, and a conversational AI assistant.

The two components communicate over `localhost` HTTP. The backend must be started manually before launching the SwiftUI app.

---

## Key Features

| Feature | Description |
|---------|-------------|
| **CSV Import** | Native macOS file picker plus one-click sample data loading for portfolio demos |
| **Automated ETL** | Removes duplicates, handles missing values, filters cancelled orders, standardizes dates, joins tables, calculates revenue |
| **SQLite Storage** | Transactional writes with rollback safety and WAL mode for concurrent reads |
| **Dashboard** | Metric cards (Total Revenue, Total Orders, AOV) and 4 interactive Swift Charts |
| **Data Preview** | View first 50 rows of each CSV with validation metadata |
| **ETL Log** | Full audit trail: extraction counts, transformation stats, load status |
| **AI Assistant** | Guided insight panel with 7 analysis topics, deterministic fallback, and optional Apple Foundation Models support |
| **Business Insight** | Auto-generated plain-language summary of sales performance on the dashboard |
| **Guardrails** | Blocks unsupported questions (profit margin, costs, inventory, off-topic) |
| **Health Check** | Graceful "Backend not connected" screen if server is down |

---

## Tech Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| Frontend | SwiftUI (macOS 14+) | Native desktop UI |
| Charts | Swift Charts | Interactive data visualization |
| Architecture | MVVM | Clean separation of concerns |
| Backend | Python 3.10+, FastAPI | REST API and ETL orchestration |
| ETL | pandas | CSV reading, cleaning, joining, aggregating |
| Database | SQLite (WAL mode) | Local structured data storage |
| API Protocol | REST / JSON | Communication over localhost |
| AI (on-device) | Apple Foundation Models | Optional on-device AI for richer insights when available |
| AI (fallback) | Rule-based templates | Deterministic insight generation |

---

## System Architecture

```mermaid
graph TB
    subgraph mac["macOS"]
        subgraph frontend["SwiftUI App"]
            Import["Import Data"]
            Log["ETL Log"]
            Preview["Data Preview"]
            Dashboard["Dashboard + Insight"]
            Assistant["AI Assistant"]
            API["APIService<br/>(URLSession)"]
            Guard["Guardrail"]
            FM["Foundation Models"]
            RB["Rule-Based Fallback"]
        end

        subgraph backend["Python Backend"]
            FastAPI["FastAPI Server<br/>localhost:8000"]
            Extract["extract.py"]
            Transform["transform.py"]
            Load["load.py"]
            DB["SQLite<br/>retailflow.db"]
        end

        Import --> API
        Log --> API
        Preview --> API
        Dashboard --> API
        Assistant --> Guard
        Guard --> FM
        FM -.->|unavailable| RB
        API <-->|HTTP/JSON| FastAPI
        FastAPI --> Extract
        Extract --> Transform
        Transform --> Load
        Load --> DB
        FastAPI --> DB
    end
```

---

## ETL Pipeline

The ETL pipeline processes three CSV files through a strict sequence:

| Phase | Step | Description |
|-------|------|-------------|
| **Extract** | Read CSVs | Parse `orders.csv`, `products.csv`, `customers.csv` |
| | Validate | Check all required columns exist; abort with error if missing |
| **Transform** | Deduplicate | Remove duplicate orders by `order_id` |
| | Clean nulls | Drop rows with missing critical fields |
| | Validate numerics | Drop rows with invalid quantity or price values |
| | Filter cancelled | Exclude orders with `status = "cancelled"` |
| | Standardize dates | Parse all date formats to `YYYY-MM-DD` |
| | Join products | Add `product_name` and `category` from products table |
| | Join customers | Add `customer_name` and `email` from customers table |
| | Calculate revenue | Compute `total_amount = quantity × price` |
| | Aggregate | Group by month, product, category, and customer |
| **Load** | Write to SQLite | Truncate and reload all tables in a single transaction |
| | Log | Record extraction counts, transformation stats, and status |

> **Note:** The `price` column lives in `orders.csv` (not `products.csv`) because it represents the transaction price at the time of purchase, which may differ from the current listed price due to discounts or promotions.

---

## Dashboard Metrics

| Metric | Calculation |
|--------|-------------|
| Total Revenue | `SUM(total_amount)` across all clean orders |
| Total Orders | `COUNT(order_id)` of clean orders |
| Average Order Value | `Total Revenue ÷ Total Orders` |

### Charts

- **Monthly Sales Trend** — Line chart showing revenue over time
- **Sales by Category** — Bar chart comparing category performance
- **Top 5 Products** — Horizontal bar chart of highest-revenue products
- **Top 5 Customers** — Bar chart of most active customers by order count

---

## AI Assistant

The RetailFlow Assistant is a guided insight panel that generates data-grounded business analysis. Instead of a general chatbot, it provides 7 predefined analysis topics — each producing a concise, guardrailed response based only on available dashboard metrics.

### How It Works

1. **Guardrail Check** — Each topic is first validated against data availability. Questions about unsupported data (profit, costs, inventory) or off-topic subjects are immediately blocked with an explanation.
2. **Optional Apple Foundation Models** — If available on the device (macOS 26+), on-device AI can generate contextual, natural-language responses grounded in the full dashboard data context.
3. **Rule-Based Fallback** — When Foundation Models are unavailable, a deterministic template engine produces structured insights using the same data. Fallback responses are labeled as "Summary" (not "AI") to avoid misleading users.

### Guided Topics

| Topic | What It Analyzes |
|-------|-----------------|
| 📊 Sales Summary | Total revenue, orders, AOV, and revenue trend |
| 🏆 Top Products | Best-selling products by revenue and quantity |
| 📈 Monthly Trend | Revenue changes over time with month-over-month comparison |
| 👥 Top Customers | Most active buyers by order count and spending |
| 📦 Category Performance | Product category comparison by revenue |
| 🔍 Data Quality | ETL pipeline results, data retention rate, excluded rows |
| 💡 What to Focus On | Key business insight and one actionable recommendation |

### Guardrails

The assistant explicitly refuses questions about:

| Blocked Topic | Reason |
|---------------|--------|
| Profit margin, net/gross profit | No cost data in the dataset |
| COGS, expenses, ad spend | No expense tracking |
| Shipping cost, tax, marketplace fees | Not captured in CSV schema |
| Inventory, stock, supplier | No inventory data |
| Predictions, forecasts | No predictive model available |
| Weather, politics, jokes, code | Out of scope for a retail assistant |

When blocked, the assistant explains what data is available instead.


---

## Screenshots

Screenshots are stored in `docs/screenshots/`. See [docs/SCREENSHOT_GUIDE.md](docs/SCREENSHOT_GUIDE.md) before refreshing them for a portfolio recording.

| Screen | Preview |
|--------|---------|
| Import Data | ![Import Page](docs/screenshots/import-page.png) |
| Dashboard | ![Dashboard](docs/screenshots/dashboard.png) |
| Data Preview | ![Data Preview](docs/screenshots/data-preview.png) |
| Assistant | ![Assistant](docs/screenshots/assistant.png) |

---

## Project Structure

```
RetailFlowETL/
├── backend/
│   ├── main.py                          # FastAPI entry point + CORS
│   ├── api/
│   │   └── routes.py                    # All API endpoint definitions
│   ├── models/
│   │   └── schemas.py                   # Pydantic request/response models
│   ├── database/
│   │   └── db.py                        # SQLite read queries
│   ├── etl/
│   │   ├── extract.py                   # CSV reading + column validation
│   │   ├── transform.py                 # Clean, join, calculate, aggregate
│   │   └── load.py                      # SQLite writes + ETL log
│   ├── tests/                           # pytest test suite
│   ├── sample_data/                     # Ready-to-use test CSVs
│   │   ├── orders.csv                   # 539 orders with dirty data
│   │   ├── products.csv                 # 20 products, 5 categories
│   │   └── customers.csv               # 50 customers
│   ├── run_etl.py                       # CLI entry point
│   └── requirements.txt
├── frontend/
│   ├── RetailFlowApp/
│   │   ├── App/RetailFlowApp.swift       # App entry point + health check
│   │   ├── Views/
│   │   │   ├── ImportDataView.swift      # CSV file selection
│   │   │   ├── ETLLogView.swift          # Pipeline audit trail
│   │   │   ├── DataPreviewView.swift     # Raw data preview
│   │   │   ├── DashboardView.swift       # Charts + metrics + insight
│   │   │   └── AssistantView.swift       # Guided insight panel
│   │   ├── ViewModels/                   # MVVM view models
│   │   ├── Models/
│   │   │   ├── APIModels.swift           # Codable API response structs
│   │   │   ├── BusinessContext.swift     # Structured data context for AI
│   │   │   ├── AssistantTopic.swift      # Guided topic definitions + prompts
│   │   │   ├── InsightResult.swift       # Insight result model
│   │   │   ├── ChatMessage.swift         # Chat message model (legacy)
│   │   │   └── Color+Extensions.swift    # Platform color helpers
│   │   └── Services/
│   │       ├── APIService.swift          # URLSession HTTP client
│   │       ├── BusinessContextBuilder.swift # Data context assembler
│   │       ├── AssistantGuardrail.swift   # Prompt safety filter
│   │       ├── FoundationModelService.swift # Apple Foundation Models
│   │       └── RuleBasedFallbackService.swift # Deterministic fallback
│   ├── project.yml                       # XcodeGen specification
│   └── RetailFlowApp.xcodeproj/
├── docs/
│   ├── ARCHITECTURE.md
│   ├── API.md
│   ├── PORTFOLIO_CASE_STUDY.md
│   ├── RELEASE_CHECKLIST.md
│   ├── SCREENSHOT_GUIDE.md
│   └── screenshots/
├── PRD.md                                # Full product requirements
├── DEMO.md                               # Demo walkthrough guide
└── README.md
```

---

## Sample Data

The `backend/sample_data/` directory includes pre-built CSV files for testing:

| File | Rows | Contents |
|------|------|----------|
| `orders.csv` | 539 | Includes duplicates, cancelled orders, missing values, and mixed date formats |
| `products.csv` | 20 | 5 categories: Electronics, Fashion, Home & Kitchen, Books, Sports |
| `customers.csv` | 50 | Complete customer records with names and emails |

After ETL processing, the bundled sample data loads 460 clean orders into the dashboard with $61,409.59 total revenue and $133.50 average order value.

### CSV Schema

The ETL pipeline expects these exact column names (case-insensitive):

**orders.csv:** `order_id`, `customer_id`, `product_id`, `quantity`, `price`, `order_date`, `status`

**products.csv:** `product_id`, `product_name`, `category`

**customers.csv:** `customer_id`, `customer_name`, `email`

---

## Getting Started

### Prerequisites

- **macOS 14 (Sonoma)** or later
- **Python 3.10+** with pip
- **Xcode 15+** with Swift Charts support

### 1. Clone and Install

```bash
git clone https://github.com/Fahyi/retailflow-etl.git
cd retailflow-etl

# Install Python dependencies
cd backend
pip install -r requirements.txt
```

### 2. Start the Backend

```bash
cd backend
python3 -m uvicorn main:app --host 127.0.0.1 --port 8000
```

The server runs at `http://127.0.0.1:8000`. Visit `/docs` for interactive Swagger documentation.

> **Important:** The backend must be running before you launch the SwiftUI app.

### 3. Open the SwiftUI App

```bash
cd frontend
open RetailFlowApp.xcodeproj
```

Select the **RetailFlowApp_macOS** scheme in Xcode and press **⌘R** to build and run.

---

## Full Demo Walkthrough

1. **Start backend** → `cd backend && python3 -m uvicorn main:app --host 127.0.0.1 --port 8000`
2. **Run SwiftUI app** → ⌘R in Xcode (scheme: `RetailFlowApp_macOS`)
3. **Import tab** → Click "Use Sample Data" or select the 3 sample CSVs from `backend/sample_data/`
4. **Run ETL** → Click "Run ETL" → see success alert
5. **ETL Log tab** → Review extraction, transformation, and load stats
6. **Data Preview tab** → Browse first 50 rows of each CSV with validation info
7. **Dashboard tab** → View metric cards, 4 charts, and auto-generated business insight
8. **Assistant tab** → Select topics like "Sales Summary", "Top Products", or "What to Focus On" to generate data-grounded insights

For a detailed demo script, see [DEMO.md](DEMO.md).

---

## Running Tests

```bash
cd backend
python3 -m pytest tests/ -v
```

For a portfolio-ready local verification pass, run:

```bash
./scripts/verify.sh
```

This runs the backend test suite, executes the bundled sample ETL into a temporary SQLite database, checks the golden sample metrics (`460` clean orders and `$61,409.59` revenue), and builds the macOS app in Debug and Release when Xcode is available.

The repository also includes GitHub Actions backend CI in `.github/workflows/backend-ci.yml`.

### Testing API with curl

```bash
# Health check
curl http://127.0.0.1:8000/health

# Get canonical sample CSV paths
curl http://127.0.0.1:8000/sample-data/paths

# Run ETL (use absolute paths)
curl -X POST http://127.0.0.1:8000/etl/run \
  -H "Content-Type: application/json" \
  -d '{
    "orders_path": "/full/path/to/backend/sample_data/orders.csv",
    "products_path": "/full/path/to/backend/sample_data/products.csv",
    "customers_path": "/full/path/to/backend/sample_data/customers.csv"
  }'

# Dashboard summary
curl http://127.0.0.1:8000/dashboard/summary
```

---

## API Documentation

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Backend health check |
| GET | `/sample-data/paths` | Canonical sample CSV paths |
| POST | `/etl/run` | Run full ETL pipeline |
| GET | `/etl/log` | Latest ETL log entry |
| GET | `/dashboard/summary` | Revenue, orders, AOV |
| GET | `/dashboard/sales-by-month` | Monthly sales trend |
| GET | `/dashboard/sales-by-product` | Product revenue data |
| GET | `/dashboard/sales-by-category` | Category revenue data |
| GET | `/dashboard/top-customers` | Top customers by orders |
| POST | `/preview/orders` | Preview orders CSV |
| POST | `/preview/products` | Preview products CSV |
| POST | `/preview/customers` | Preview customers CSV |

Full API documentation with request/response examples: [docs/API.md](docs/API.md)

Architecture deep-dive: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

Portfolio case study: [docs/PORTFOLIO_CASE_STUDY.md](docs/PORTFOLIO_CASE_STUDY.md)

Release/demo checklist: [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md)

Screenshot guide: [docs/SCREENSHOT_GUIDE.md](docs/SCREENSHOT_GUIDE.md)

---

## Known Limitations

| Limitation | Reason |
|-----------|--------|
| macOS only | SwiftUI app targets macOS 14+; iOS would require multipart file upload instead of local file paths |
| Manual backend startup | The FastAPI server must be started from terminal before the app; auto-start is a future enhancement |
| No profit/margin metrics | The dataset does not include COGS, expenses, tax, shipping cost, or inventory data |
| Fixed CSV schema | Column names must match the expected schema; custom column mapping is not yet supported |
| No authentication | Designed as a local-only tool; backend binds to `127.0.0.1` only |
| No real-time data | Requires manual CSV import; no live API connection to e-commerce platforms |

---

## Future Improvements

- [ ] **iOS Companion App** — Lightweight dashboard for on-the-go access (requires multipart upload)
- [ ] **AI Availability Polish** — Surface clearer runtime availability details for Apple Foundation Models
- [ ] **Auto-Start Backend** — Launch FastAPI from within the SwiftUI app
- [ ] **Chart Animations** — Entry animations for Swift Charts
- [ ] **PDF/Excel Export** — Export dashboard reports
- [ ] **Custom Column Mapping** — Map arbitrary CSV column names to the expected schema
- [ ] **Multi-Period Comparison** — Compare two date ranges side by side
- [ ] **Scheduled ETL Runs** — Automatic periodic pipeline execution
- [ ] **Live Platform Integration** — Direct API connection to Shopify, Tokopedia, etc.

---

## Portfolio Note

This project was built as a portfolio piece demonstrating:

- **Full-stack architecture** — Python backend + native macOS frontend
- **ETL engineering** — Real data pipeline with validation, cleaning, and transformation
- **API design** — RESTful endpoints with Pydantic schemas and proper error handling
- **Native app development** — SwiftUI with MVVM, Swift Charts, and async/await
- **AI integration** — Local guided business insights with guardrailed prompts, data grounding, optional Apple Foundation Models support, and deterministic fallback
- **Software engineering** — Modular codebase, automated tests, and comprehensive documentation

See [PRD.md](PRD.md) for the full product requirements document.

---

## License

This project is a portfolio piece. See [PRD.md](PRD.md) for full product requirements.
