"""
RetailFlow ETL — FastAPI Application Entry Point

Configures CORS for localhost origins (SwiftUI app), includes all API
routes, and binds to 127.0.0.1 only (not exposed to external network).

Run with:
    cd backend
    uvicorn main:app --host 127.0.0.1 --port 8000 --reload
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from api.routes import router

app = FastAPI(
    title="RetailFlow ETL API",
    description=(
        "Backend API for RetailFlow ETL — a hybrid e-commerce sales ETL dashboard. "
        "Processes raw CSV files, cleans and transforms data, stores results in SQLite, "
        "and exposes business metrics via REST endpoints."
    ),
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost",
        "http://localhost:8000",
        "http://127.0.0.1",
        "http://127.0.0.1:8000",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(router)
