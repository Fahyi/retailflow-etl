# Architecture

Technical architecture documentation for RetailFlow ETL.

---

## High-Level Overview

RetailFlow ETL follows a **client-server architecture** where both components run locally on the same macOS machine:

- **Python Backend** — A FastAPI server that orchestrates the ETL pipeline, stores data in SQLite, and exposes REST endpoints.
- **SwiftUI Frontend** — A native macOS app that provides the user interface, fetches data from the backend, and handles on-device AI features.
- **SQLite** — The local data store, accessed exclusively by the Python backend.
- **On-Device AI** — Apple Foundation Models (optional) and a rule-based fallback, both running in the SwiftUI process.

```mermaid
graph LR
    subgraph macOS["Local Machine"]
        subgraph SwiftUI["SwiftUI App (macOS 14+)"]
            Views["Views<br/>Import · Log · Preview · Dashboard · Assistant"]
            VMs["ViewModels<br/>(MVVM)"]
            Services["Services<br/>APIService · Guardrail · AI"]
        end

        subgraph Backend["Python Backend"]
            API["FastAPI<br/>localhost:8000"]
            ETL["ETL Pipeline<br/>extract → transform → load"]
            DB["SQLite<br/>retailflow.db"]
        end

        Views --> VMs
        VMs --> Services
        Services <-->|HTTP/JSON| API
        API --> ETL
        ETL --> DB
        API --> DB
    end
```

---

## Backend Responsibilities

The Python backend is the single source of truth for all data operations:

| Responsibility | Module | Description |
|----------------|--------|-------------|
| API Server | `main.py` | FastAPI app with CORS for localhost origins |
| Route Handling | `api/routes.py` | All endpoint definitions and request validation |
| Schema Validation | `models/schemas.py` | Pydantic models for request/response shapes |
| CSV Extraction | `etl/extract.py` | Read CSVs, normalize column names, validate required columns |
| Data Transformation | `etl/transform.py` | Clean, join, calculate, and aggregate data |
| Data Loading | `etl/load.py` | Write to SQLite in a single transaction with rollback |
| Database Queries | `database/db.py` | Read-only queries for dashboard and log endpoints |

### Why the backend owns all data access

The SwiftUI app never reads from SQLite directly. All data flows through FastAPI endpoints. This design:

1. **Separates concerns** — ETL logic stays in Python; UI logic stays in Swift.
2. **Prevents file locking** — SQLite concurrent access from two processes can cause issues. A single backend process with WAL mode handles this cleanly.
3. **Makes the API testable** — Every data operation can be tested independently via HTTP.
4. **Enables future flexibility** — The backend could be swapped to PostgreSQL or deployed to a server without changing the frontend.

---

## Frontend Responsibilities

The SwiftUI app handles all user interaction and presentation:

| Responsibility | Module | Description |
|----------------|--------|-------------|
| App Entry | `RetailFlowApp.swift` | Health check on launch, tab navigation, shared `AppSession` state |
| File Import | `ImportDataView` + `ImportViewModel` | macOS file picker, one-click sample data loading, app-managed CSV copy, ETL trigger |
| ETL Monitoring | `ETLLogView` + `ETLLogViewModel` | Display pipeline audit trail |
| Data Preview | `DataPreviewView` + `DataPreviewViewModel` | Browse selected CSV data using shared import state |
| Dashboard | `DashboardView` + `DashboardViewModel` | Metric cards, Swift Charts, business insight |
| AI Assistant | `AssistantView` + `AssistantViewModel` | Guided topic interface with guardrails |
| HTTP Client | `APIService` | URLSession-based REST client |
| Prompt Safety | `AssistantGuardrail` | Blocks unsupported questions before AI processing |
| On-Device AI | `FoundationModelService` | Apple Foundation Models integration |
| Fallback AI | `RuleBasedFallbackService` | Deterministic rule-based responses |

### MVVM Pattern

Every screen follows the Model-View-ViewModel pattern:

```
View (SwiftUI)  →  ViewModel (@MainActor, ObservableObject)  →  Service (APIService, AI)
```

- **Views** declare the UI layout and bind to ViewModel published properties.
- **ViewModels** manage state, call services, and expose computed properties.
- **Services** handle HTTP requests and AI inference.
- **AppSession** shares selected CSV paths, sample-data state, latest ETL status, and latest ETL log across tabs. User-selected CSVs are copied into Application Support before the backend receives a path, while the demo sample loader asks FastAPI for canonical `backend/sample_data/` paths.

---

## Database Schema

SQLite stores six tables. The ETL pipeline writes to all tables; the API reads from them.

```mermaid
erDiagram
    orders_clean {
        TEXT order_id PK
        TEXT customer_id
        TEXT customer_name
        TEXT email
        TEXT product_id
        TEXT product_name
        TEXT category
        INTEGER quantity
        REAL price
        REAL total_amount
        TEXT order_date
        TEXT status
    }

    sales_by_month {
        TEXT year_month PK
        REAL total_revenue
        INTEGER order_count
    }

    sales_by_product {
        TEXT product_id PK
        TEXT product_name
        REAL total_revenue
        INTEGER total_quantity
    }

    sales_by_category {
        TEXT category PK
        REAL total_revenue
    }

    sales_by_customer {
        TEXT customer_id PK
        TEXT customer_name
        INTEGER order_count
        REAL total_spent
    }

    etl_log {
        INTEGER id PK
        TEXT run_timestamp
        INTEGER orders_extracted
        INTEGER products_extracted
        INTEGER customers_extracted
        INTEGER duplicates_removed
        INTEGER cancelled_filtered
        INTEGER invalid_rows
        INTEGER final_loaded
        TEXT status
        TEXT error_message
    }
```

Each ETL run truncates and reloads all data tables (except `etl_log`) to ensure data freshness. The `etl_log` table accumulates entries across runs for audit history.

---

## ETL Pipeline Detail

```mermaid
flowchart TD
    A["CSV Files<br/>orders · products · customers"] --> B["Extract<br/>Read + validate columns"]
    B -->|missing columns| ERR["❌ Abort with error"]
    B --> C["Remove Duplicates<br/>by order_id"]
    C --> D["Drop Invalid Rows<br/>null/empty critical fields"]
    D --> E["Filter Cancelled<br/>status ≠ cancelled"]
    E --> F["Standardize Dates<br/>→ YYYY-MM-DD"]
    F --> G["Join Products<br/>+ product_name, category"]
    G --> H["Join Customers<br/>+ customer_name, email"]
    H --> I["Calculate Revenue<br/>total_amount = qty × price"]
    I --> J["Aggregate<br/>by month · product · category · customer"]
    J --> K["Load to SQLite<br/>single transaction"]
    K -->|success| LOG["✅ Log: success"]
    K -->|failure| ROLL["↩️ Rollback + Log: error"]
```

Key design decisions:

- **Transaction safety** — All writes happen in a single SQLite transaction. If any write fails, the entire transaction rolls back, and an error is recorded in the ETL log.
- **WAL mode** — SQLite uses Write-Ahead Logging for better concurrent read performance while the SwiftUI app queries during a potential ETL run.
- **Truncate-and-reload** — Each run fully replaces data tables rather than upserting. This ensures data freshness and avoids stale records from previous runs.

---

## API Communication Flow

```mermaid
sequenceDiagram
    participant App as SwiftUI App
    participant API as FastAPI
    participant DB as SQLite

    App->>API: GET /health
    API-->>App: {"status": "ok"}

    App->>API: GET /sample-data/paths
    API-->>App: {orders_path, products_path, customers_path}

    App->>API: POST /etl/run {paths}
    API->>API: Extract → Transform → Load
    API->>DB: Write tables (transaction)
    API-->>App: {"status": "success"}

    App->>API: GET /dashboard/summary
    API->>DB: SELECT from orders_clean
    API-->>App: {revenue, orders, aov}

    App->>API: GET /dashboard/sales-by-month
    API->>DB: SELECT from sales_by_month
    API-->>App: [{year_month, revenue, count}, ...]
```

---

## AI Assistant Flow

```mermaid
flowchart TD
    USER["User sends message"] --> GUARD["Guardrail Check"]
    GUARD -->|blocked term found| REFUSE["Return refusal message<br/>(explains what data is available)"]
    GUARD -->|passes| CONTEXT["Fetch dashboard context<br/>from API"]
    CONTEXT --> FM["Try Apple Foundation Models"]
    FM -->|available| REPLY["Return AI response"]
    FM -->|unavailable| RULE["Rule-Based Fallback"]
    RULE --> REPLY2["Return deterministic response"]
```

### Guardrail Design

The guardrail runs **before** any AI processing. This is intentional:

1. **Performance** — Blocked prompts return immediately without fetching data or invoking AI.
2. **Consistency** — The same prompts are always blocked regardless of which AI tier handles them.
3. **Safety** — The AI model never receives prompts about unsupported topics, preventing hallucinated answers about profit margins or costs.

### Why the AI assistant should not answer unsupported financial metrics

The dataset contains only: `order_id`, `customer_id`, `product_id`, `quantity`, `price`, `order_date`, `status`, `product_name`, `category`, `customer_name`, `email`.

It does **not** contain: COGS, expenses, profit margin, tax, shipping cost, ad spend, inventory levels, or supplier information.

If the assistant attempted to answer questions about these topics, it would have to fabricate data. The guardrail prevents this by rejecting such questions upfront and explaining what data is actually available.

---

## Why SwiftUI Does Not Access SQLite Directly

| Concern | Direct Access | Via FastAPI |
|---------|--------------|-------------|
| File locking | Risk of conflicts between Python writes and Swift reads | Backend manages all access |
| Code duplication | Would need SQL queries in both Python and Swift | Queries centralized in `database/db.py` |
| Testing | Harder to test; need SQLite in Swift tests | Test API endpoints with HTTP |
| Future migration | Locked to SQLite | Can swap database without frontend changes |
| Cross-platform | SQLite path differs on iOS vs macOS | API is platform-agnostic |

---

## Future Architecture Improvements

| Improvement | Description |
|-------------|-------------|
| **Auto-start backend** | Launch FastAPI from SwiftUI using `Process()`, removing manual terminal step |
| **iOS support** | Multipart file upload for CSV import since iOS doesn't expose local file paths |
| **Cloud deployment** | Deploy backend to a cloud server with authentication |
| **WebSocket updates** | Real-time ETL progress updates instead of polling |
| **Database migration** | PostgreSQL or cloud database for multi-device sync |
| **Plugin AI providers** | Configurable external LLM providers (OpenRouter, Ollama) |
