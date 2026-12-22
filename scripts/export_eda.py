"""Run the Phase 2 EDA queries on genai.eda_slim and save the results to data/ as CSV.

Each query is dry-run first and capped with maximum_bytes_billed, so it cannot overspend the sandbox quota.
Usage: python scripts/export_eda.py [eda_01_landscape ...]   (no arguments = all eda_0*.sql)
"""
import sys
from pathlib import Path

from google.cloud import bigquery

ROOT = Path(__file__).resolve().parent.parent
PROJECT = "advanced-computational-methods"
MAX_BYTES = 4 * 1024**3  # 4 GB cap per query (each scans about 2 GB)

client = bigquery.Client(project=PROJECT)
names = sys.argv[1:] or sorted(p.stem for p in (ROOT / "sql").glob("eda_0*.sql"))
(ROOT / "data").mkdir(exist_ok=True)

for name in names:
    sql = (ROOT / "sql" / f"{name}.sql").read_text()
    dry = client.query(sql, job_config=bigquery.QueryJobConfig(dry_run=True, use_query_cache=False))
    print(f"{name}: dry run {dry.total_bytes_processed / 1e9:.2f} GB")
    job = client.query(sql, job_config=bigquery.QueryJobConfig(maximum_bytes_billed=MAX_BYTES))
    df = job.to_dataframe(create_bqstorage_client=False)
    out = ROOT / "data" / f"{name}.csv"
    df.to_csv(out, index=False)
    print(f"{name}: {len(df):,} rows, billed {job.total_bytes_billed / 1e9:.2f} GB -> {out.relative_to(ROOT)}")
