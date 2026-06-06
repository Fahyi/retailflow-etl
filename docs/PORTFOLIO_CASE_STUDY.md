# RetailFlow ETL Portfolio Case Study

Use this page as the written case study for a portfolio website, GitHub README highlight, or interview walkthrough.

## One-Line Pitch

RetailFlow ETL is a native macOS analytics app that turns messy e-commerce CSV exports into clean, auditable sales dashboards using Python ETL, FastAPI, SQLite, SwiftUI, Swift Charts, and guided business insights.

## Problem

Small e-commerce sellers often receive sales exports as CSV files. Before they can understand revenue, product performance, customer behavior, or data quality, they have to clean duplicates, cancelled orders, invalid rows, inconsistent dates, and lookup-table joins manually.

The core problem: raw exports are easy to download but hard to trust.

## Solution

RetailFlow ETL packages the full workflow into a local desktop app:

1. Load orders, products, and customers CSV files.
2. Run a deterministic ETL pipeline.
3. Store clean data and aggregate tables in SQLite.
4. Review pipeline quality and dashboard metrics.
5. Ask guided, guardrailed business questions grounded in the loaded data.

The project is intentionally local-first. FastAPI runs on `127.0.0.1`, SwiftUI talks to it over JSON, and no customer data leaves the machine.

## Verified Demo Dataset

The bundled sample data creates a repeatable portfolio demo:

| Metric | Result |
|--------|--------|
| Raw orders extracted | 539 |
| Clean orders loaded | 460 |
| Total revenue | $61,409.59 |
| Average order value | $133.50 |
| Monthly periods | 8 |
| Top product | Noise Cancelling Headphones |
| Data removed | 10 duplicates, 55 cancelled orders, 14 invalid rows |

This gives the demo a concrete before-and-after story: 539 messy raw orders become 460 clean records with traceable exclusions.

## Architecture

```mermaid
graph LR
    CSV["CSV Exports"] --> ETL["Python ETL"]
    ETL --> API["FastAPI"]
    API --> DB["SQLite"]
    API --> UI["SwiftUI macOS App"]
    UI --> Charts["Swift Charts Dashboard"]
    UI --> Assistant["Guided Assistant"]
```

Key decisions:

- **Python for ETL:** pandas keeps CSV parsing, cleaning, joins, and aggregations concise and testable.
- **FastAPI boundary:** SwiftUI never reaches into SQLite directly, so backend behavior is testable through HTTP.
- **SQLite storage:** local persistence is simple, portable, and enough for portfolio-scale analytics.
- **SwiftUI frontend:** the app feels native on macOS and uses Swift Charts for dashboard visualization.
- **Guided assistant:** predefined topics keep AI output grounded in available metrics and prevent unsupported profit, cost, inventory, or forecast claims.

## Engineering Highlights

- Strong CSV validation with explicit required columns.
- File-size and file-extension checks before reading CSVs.
- Duplicate dimension key detection before joins.
- Numeric validation for quantity and price fields.
- `merge(validate="many_to_one")` join guarantees for product and customer dimensions.
- Transactional SQLite load with ETL audit log.
- Shared SwiftUI `AppSession` so Import, Preview, Log, Dashboard, and Assistant stay in sync.
- One-click sample data loading for smooth portfolio demos.
- Backend pytest coverage plus golden metric checks.
- CI workflow for backend tests and sample ETL smoke test.

## Demo Flow

1. Start FastAPI.
2. Launch the macOS app.
3. Click **Use Sample Data**.
4. Run ETL.
5. Show the Pipeline Quality panel.
6. Show the dashboard revenue and product/category charts.
7. Open Assistant and select **Top Products** or **Data Quality**.

## Tradeoffs

| Tradeoff | Current Choice | Reason |
|----------|----------------|--------|
| Backend startup | Manual terminal command | Keeps the architecture clear and avoids app-bundling complexity |
| Data source | CSV only | Focuses the project on ETL quality and dashboard UX |
| Auth | None | Local-only app bound to `127.0.0.1` |
| AI | Guided topics | Prevents unsupported open-ended claims |
| Loading model | Truncate and reload | Keeps data freshness simple and avoids stale records |

## What I Would Build Next

- Auto-start the FastAPI backend from the macOS app.
- Add custom CSV column mapping.
- Add exportable PDF or Excel reports.
- Add date-range comparison.
- Package the app with Developer ID signing and notarization.

## Interview Talking Points

- The project separates ETL, API, persistence, and UI into clear boundaries.
- The dashboard is not just a chart demo; it is backed by a reproducible data pipeline.
- The assistant is deliberately constrained because the dataset does not include profit, cost, inventory, or forecasting inputs.
- The golden sample metrics turn demo correctness into something testable, not subjective.
