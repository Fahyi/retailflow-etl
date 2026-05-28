# Demo Guide

A step-by-step walkthrough for demonstrating RetailFlow ETL.

---

## Overview

This demo shows the full flow of RetailFlow ETL: starting the backend, importing sample CSV data, running the ETL pipeline, reviewing results across the dashboard, and interacting with the AI assistant.

**Time required:** 3–5 minutes for full demo, 1–2 minutes for a quick video recording.

---

## Step 1: Start the Backend

Open a terminal and run:

```bash
cd backend
pip install -r requirements.txt   # first time only
python3 -m uvicorn main:app --host 127.0.0.1 --port 8000
```

You should see:

```
INFO:     Uvicorn running on http://127.0.0.1:8000 (Press CTRL+C to quit)
```

Verify it's running:

```bash
curl http://127.0.0.1:8000/health
# → {"status":"ok","message":"RetailFlow ETL backend is running"}
```

---

## Step 2: Launch the SwiftUI App

Open the Xcode project:

```bash
cd frontend
open RetailFlowApp.xcodeproj
```

1. Select the **RetailFlowApp_macOS** scheme in Xcode.
2. Press **⌘R** to build and run.
3. The app performs a health check. If the backend is running, you'll see the tabbed interface. If not, you'll see a "Backend Not Connected" screen with a retry button.

---

## Step 3: Import Sample Data

1. Navigate to the **Import Data** tab.
2. Click **Select File** for each CSV type and choose from `backend/sample_data/`:
   - **Orders CSV** → `orders.csv` (539 rows with dirty data)
   - **Products CSV** → `products.csv` (20 products across 5 categories)
   - **Customers CSV** → `customers.csv` (50 customers)
3. Each file shows a green checkmark once selected.
4. The **Run ETL** button becomes active when all three files are selected.

---

## Step 4: Run ETL

1. Click **Run ETL**.
2. A loading indicator appears: "Processing your data..."
3. On success, you'll see an alert: "ETL pipeline completed successfully. X rows loaded."

---

## Step 5: Explore the Results

### ETL Log Tab

Navigate to **ETL Log** to see the pipeline audit trail:

- **Extraction:** Row counts for each CSV file
- **Transformation:** Duplicates removed, cancelled orders filtered, invalid rows excluded
- **Load:** Final rows loaded and success status
- **Timestamp:** When the pipeline ran

### Data Preview Tab

Navigate to **Data Preview** to browse raw CSV data:

- Switch between **Orders**, **Products**, and **Customers** tabs
- Each tab shows the first 50 rows in a scrollable table
- Validation metadata shows missing columns and invalid row counts

### Dashboard Tab

Navigate to **Dashboard** to see business metrics:

- **Metric Cards:** Total Revenue, Total Orders, Average Order Value
- **Monthly Sales Trend:** Line chart showing revenue over time
- **Sales by Category:** Bar chart comparing category performance
- **Top 5 Products:** Horizontal bar chart of highest-revenue products
- **Top 5 Customers:** Bar chart of most active customers
- **Business Insight:** Auto-generated summary of sales performance

### Assistant Tab

Navigate to **Assistant** to chat with the AI:

Try these suggested questions:

| Question | Expected Response |
|----------|-------------------|
| "What is my total revenue?" | Returns the total revenue figure from your data |
| "How many orders do I have?" | Returns the total order count |
| "What is my best-selling product?" | Names the top product by revenue |
| "Which category performs best?" | Names the top category by revenue |
| "What product should I restock based on sales?" | Suggests the best-selling product |
| "Did revenue increase this month?" | Summarizes available trend data |

#### Testing the Guardrail

Try asking: **"What is my profit margin?"**

The assistant will respond:

> "I'm sorry, but I don't have access to your costs, expenses, or inventory data yet. I can only answer questions based on your revenue, orders, and products."

This demonstrates the guardrail system. RetailFlow does not have cost, expense, or inventory data, so the assistant correctly refuses to answer rather than providing inaccurate information.

Other blocked questions to try:
- "What are my expenses?" → blocked (no expense data)
- "Tell me a joke" → blocked (off-topic)
- "What's the weather today?" → blocked (off-topic)

---

## Quick Video Script (1–2 minutes)

Use this script for recording a portfolio demo video:

### Scene 1: Backend (10 seconds)
> "RetailFlow ETL uses a Python FastAPI backend. Let me start it up."

Show the terminal starting uvicorn.

### Scene 2: App Launch (5 seconds)
> "The SwiftUI app connects to the backend automatically."

Show the app opening with the health check passing.

### Scene 3: Import (15 seconds)
> "I'll import three CSV files — orders, products, and customers — from our sample data."

Select each file and show the green checkmarks.

### Scene 4: Run ETL (10 seconds)
> "The ETL pipeline cleans the data: removing duplicates, filtering cancelled orders, standardizing dates, and joining tables."

Click Run ETL and show the success alert.

### Scene 5: ETL Log (10 seconds)
> "The ETL log shows exactly what happened — 539 orders extracted, duplicates removed, cancelled orders filtered, and 460-plus clean rows loaded."

Show the ETL Log tab.

### Scene 6: Dashboard (20 seconds)
> "The dashboard shows total revenue, total orders, and average order value. We have monthly trends, category breakdowns, and top products — all built with Swift Charts."

Scroll through the dashboard showing each chart.

### Scene 7: Assistant (15 seconds)
> "The AI assistant answers questions about my data. Let me ask about my best-selling product... and now if I ask about profit margin, the guardrail correctly refuses because we don't have cost data."

Show a successful question and a blocked question.

### Scene 8: Wrap-up (5 seconds)
> "RetailFlow ETL — Python ETL, FastAPI, SQLite, and SwiftUI, all working together."

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "Backend not connected" | Make sure the FastAPI server is running on port 8000 |
| Build fails in Xcode | Select the `RetailFlowApp_macOS` scheme, not `RetailFlowApp_iOS` |
| No data on dashboard | Run ETL first from the Import Data tab |
| File picker doesn't show CSVs | Make sure you're selecting `.csv` files |
| ETL returns column error | Check that your CSV columns match the expected schema (see README) |
