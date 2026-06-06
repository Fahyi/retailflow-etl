# Screenshot and Demo Asset Guide

Use this guide when refreshing `docs/screenshots/` or recording a short portfolio video.

## Required Screenshots

Capture the app at a wide desktop size so charts and tables have room to breathe. Recommended minimum capture size: `1600 x 1000`.

| File | Screen | Capture State |
|------|--------|---------------|
| `docs/screenshots/import-page.png` | Import Data | Backend connected, **Use Sample Data** action visible |
| `docs/screenshots/data-preview.png` | Data Preview | Orders tab selected, preview loaded, validation summary visible |
| `docs/screenshots/dashboard.png` | Dashboard | ETL completed, metric cards and Pipeline Quality panel visible |
| `docs/screenshots/assistant.png` | Assistant | Data loaded, guided topic grid visible |

## Preparation

From the project root:

```bash
./scripts/verify.sh
```

Start the backend:

```bash
cd backend
python3 -m uvicorn main:app --host 127.0.0.1 --port 8000
```

Launch the app in Xcode using the `RetailFlowApp_macOS` scheme.

## Capture Flow

1. Open **Import Data**.
2. Click **Use Sample Data**.
3. Run ETL and confirm `460 rows loaded`.
4. Open **Data Preview**, choose **Orders**, and load preview data.
5. Open **Dashboard** and confirm:
   - Total revenue: `$61,409.59`
   - Total orders: `460`
   - Average order value: `$133.50`
   - Pipeline Quality: `539` extracted and `460` loaded
6. Open **Assistant** and confirm the guided topic grid is available.
7. For video recordings, choose **Data Quality** or **Top Products** and wait for the insight.

## Quality Bar

- No placeholder screens.
- No backend error or loading state.
- No truncated button labels.
- Screenshots should show real data from the bundled sample dataset.
- README screenshot order should match the demo story: Import, Dashboard, Data Preview, Assistant.

## Video Structure

Target length: 60 to 90 seconds.

1. Backend starts and health check passes.
2. Sample data loads with one click.
3. ETL completes and the audit numbers appear.
4. Dashboard shows verified sample metrics.
5. Assistant answers one grounded topic.
6. Close with the stack: Python ETL, FastAPI, SQLite, SwiftUI.
