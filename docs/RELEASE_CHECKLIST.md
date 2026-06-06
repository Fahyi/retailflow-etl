# Release Checklist

Use this checklist before recording a portfolio demo or preparing a local release build.

## Local Verification

Run from the project root:

```bash
./scripts/verify.sh
```

The script verifies:

- Backend test suite passes.
- Bundled sample ETL completes successfully.
- Golden sample metrics match the documented portfolio demo:
  - 460 clean orders
  - $61,409.59 total revenue
- macOS Debug build succeeds when Xcode is available.
- macOS Release build succeeds when Xcode is available.

## Manual Demo Pass

Before recording, review:

- [Portfolio case study](PORTFOLIO_CASE_STUDY.md) for the story and talking points.
- [Screenshot guide](SCREENSHOT_GUIDE.md) for required capture states.

1. Start the backend:

   ```bash
   cd backend
   python3 -m uvicorn main:app --host 127.0.0.1 --port 8000
   ```

2. Launch `RetailFlowApp_macOS` in Xcode.
3. Confirm the backend health screen connects successfully.
4. Click **Use Sample Data** and confirm all three CSV slots are selected.
5. Run ETL and confirm the success message says `460 rows loaded`.
6. Open ETL Log and confirm:
   - 539 orders extracted
   - 10 duplicates removed
   - 55 cancelled orders filtered
   - 14 invalid rows excluded
   - 460 final rows loaded
7. Open Data Preview and confirm each selected file can be previewed without reselecting from scratch.
8. Open Dashboard and confirm:
   - Total revenue: `$61,409.59`
   - Total orders: `460`
   - Average order value: `$133.50`
   - Pipeline Quality shows `539` extracted and `460` loaded
9. Open Assistant and generate at least:
   - Sales Summary
   - Top Products
   - Data Quality

## Distribution Notes

The current project is portfolio-demo ready, not notarized consumer distribution.
Before distributing the `.app` outside the development machine, add:

- Developer ID signing.
- Hardened runtime.
- Notarization.
- Stapling.
- `spctl --assess` verification on the packaged app.
