#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DB="${TMPDIR:-/tmp}/retailflow-verify.db"

rm -f "${TMP_DB}" "${TMP_DB}-wal" "${TMP_DB}-shm"

echo "== Portfolio asset check =="
required_docs=(
  "README.md"
  "DEMO.md"
  "PRD.md"
  "docs/API.md"
  "docs/ARCHITECTURE.md"
  "docs/PORTFOLIO_CASE_STUDY.md"
  "docs/RELEASE_CHECKLIST.md"
  "docs/SCREENSHOT_GUIDE.md"
)

for doc in "${required_docs[@]}"; do
  if [[ ! -s "${ROOT_DIR}/${doc}" ]]; then
    echo "Missing required document: ${doc}"
    exit 1
  fi
done

required_screenshots=(
  "docs/screenshots/import-page.png"
  "docs/screenshots/dashboard.png"
  "docs/screenshots/data-preview.png"
  "docs/screenshots/assistant.png"
)

for screenshot in "${required_screenshots[@]}"; do
  if [[ ! -s "${ROOT_DIR}/${screenshot}" ]]; then
    echo "Missing required screenshot: ${screenshot}"
    exit 1
  fi
done

if grep -q "Add your own screenshots" "${ROOT_DIR}/README.md"; then
  echo "README still contains screenshot placeholder text."
  exit 1
fi

echo "Portfolio docs and screenshots are present."
echo

echo "== Backend tests =="
cd "${ROOT_DIR}/backend"
python3 -m pytest

echo
echo "== Sample ETL smoke test =="
python3 run_etl.py \
  --orders sample_data/orders.csv \
  --products sample_data/products.csv \
  --customers sample_data/customers.csv \
  --db "${TMP_DB}"

echo
echo "== Golden metric check =="
python3 - "${TMP_DB}" <<'PY'
import sqlite3
import sys

db_path = sys.argv[1]
conn = sqlite3.connect(db_path)
try:
    revenue, orders = conn.execute(
        "SELECT ROUND(SUM(total_amount), 2), COUNT(*) FROM orders_clean"
    ).fetchone()
finally:
    conn.close()

assert orders == 460, f"expected 460 clean orders, got {orders}"
assert revenue == 61409.59, f"expected revenue 61409.59, got {revenue}"
print(f"Verified sample metrics: {orders} clean orders, ${revenue:,.2f} revenue")
PY

if command -v xcodebuild >/dev/null 2>&1; then
  DERIVED_DATA="${TMPDIR:-/tmp}/RetailFlowVerifyDerivedData"

  run_xcode_build() {
    local configuration="$1"
    local log_file="${TMPDIR:-/tmp}/retailflow-xcode-${configuration}.log"

    echo
    echo "== macOS ${configuration} build =="
    if xcodebuild \
      -project "${ROOT_DIR}/frontend/RetailFlowApp.xcodeproj" \
      -scheme RetailFlowApp_macOS \
      -destination platform=macOS \
      -configuration "${configuration}" \
      -derivedDataPath "${DERIVED_DATA}" \
      CODE_SIGNING_ALLOWED=NO \
      build > "${log_file}" 2>&1; then
      echo "RetailFlowApp_macOS ${configuration} build succeeded."
    else
      cat "${log_file}"
      exit 1
    fi
  }

  run_xcode_build Debug
  run_xcode_build Release
else
  echo
  echo "Skipping macOS build: xcodebuild is not available."
fi

echo
echo "Verification complete."
