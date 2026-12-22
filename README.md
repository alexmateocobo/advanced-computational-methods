# Advanced Computational Methods: GenAI patent landscape

BigQuery project: `advanced-computational-methods`. Source data: `patents-public-data.patents.publications` (Google Patents Public Data). The GenAI sets reimplement the WIPO Patent Landscape Report on Generative AI (2024), Appendix A.4.

## Repository layout

| Path | Content |
|---|---|
| `sql/` | BigQuery SQL, run in order Q1 to Q4 |
| `notebook/` | Analysis notebooks |
| `data/` | Local exports (not produced by the SQL itself) |
| `requirements.txt` | Pinned Python environment (`python3.11 -m venv .venv`, `pip install -r requirements.txt`) |

## BigQuery dataset: `advanced-computational-methods.genai` (location `US`)

Created by the first `CREATE SCHEMA` statement in `sql/q1_cpc_set.sql` or `sql/eda_slim.sql`. Granularity of every table: one row per patent publication (not per family). Utility models (`application_kind = 'U'`) are excluded.

### Tables

#### `q1_cpc_set` (built by `sql/q1_cpc_set.sql`)

Pure classification set: publications carrying any CPC symbol of the WIPO Branch B pool. `G06N3/0475` (Branch D) falls inside that pool, so the core flag is a subset of the pool flag.

| Column | Type | Description |
|---|---|---|
| `publication_number` | STRING | Publication identifier |
| `family_id` | STRING | DOCDB simple family id (`-1` or empty when unknown) |
| `country_code` | STRING | Publication office |
| `priority_date` | INTEGER | Earliest priority date, YYYYMMDD (0 when unknown) |
| `cpc_genai_core` | BOOLEAN | Carries `G06N3/0475` (generative networks), WIPO Branch D |
| `cpc_wipo_pool` | BOOLEAN | Carries any Branch B class (all neural networks, NLP, speech synthesis, etc.). Not a GenAI set on its own: valid only combined with keywords (Q2) |

#### `q2_genai_set` (built by `sql/q2_cpc_keyword_set.sql`)

The analysis set: union of the four WIPO "Generative AI total" branches, with one flag per branch. Text columns are used for matching and then discarded.

| Column | Type | Description |
|---|---|---|
| `publication_number` | STRING | Publication identifier |
| `family_id` | STRING | DOCDB simple family id |
| `country_code` | STRING | Publication office |
| `priority_date` | INTEGER | YYYYMMDD |
| `publication_date` | INTEGER | YYYYMMDD |
| `assignee_harmonized` | ARRAY<STRUCT<name, country_code>> | Harmonised applicants |
| `branch_a` | BOOLEAN | GenAI phrases alone (generative AI, ChatGPT, VAE, GAN, diffusion, autoregressive model) |
| `branch_b` | BOOLEAN | Branch B CPC pool AND a broader phrase list (GAN, VAE, GenAI, GPT 3/4, NeRF, stable diffusion) |
| `branch_c` | BOOLEAN | Modality NEAR5 "generat*" AND an architecture term (transformer, autoencoder, LLM, GAN, diffusion) |
| `branch_d` | BOOLEAN | `G06N3/0475` alone; recovers non-English families that no keyword can reach |

A row exists if at least one branch flag is true. Text searched: English title and abstract.

#### `eda_slim` (built by `sql/eda_slim.sql`)

Slim table for CPC exploratory analysis, so exploration does not rescan the 20 GB+ public table. Built once (about 12.6 M rows, 2.3 GB). Filter: patents only (no utility models), priority date 2010 or later, at least one CPC code in sections G06, G10L, G16H, H04L, H04N or G05B.

| Column | Type | Description |
|---|---|---|
| `publication_number` | STRING | Publication identifier |
| `family_id` | STRING | DOCDB simple family id |
| `country_code` | STRING | Publication office |
| `priority_date` | INTEGER | YYYYMMDD |
| `cpc_codes` | ARRAY<STRING> | All CPC symbols of the publication (not only the filtered sections) |

Expires 60 days after creation (sandbox default); re-run `sql/eda_slim.sql` to rebuild.

#### Region tables (built from `eda_slim`)

| Table | Built by | Content |
|---|---|---|
| `region_map` | `sql/eda_geo_slim.sql` | 33 rows, country/office code to region: US, CN, JP, KR, TW, UK, EU27; EP -> EPO and WO -> PCT (origin unresolved); all other codes are "Other" |
| `eda_slim_origin` | `sql/eda_origin.sql` | One row per publication: `origin_office` (office of the earliest priority claim; the publishing office if no claim) and `from_claim` |
| `eda_slim_geo` | `sql/eda_geo_slim.sql`, then `sql/eda_origin.sql` | One row per publication: `office`, `origin_office`, `from_claim`, `applicant_countries`, `inventor_countries`, `subclasses` (distinct 4-character CPC subclasses), flags `has_g06n`, `has_core` (G06N3/0475), `in_pool` (WIPO Branch B pool) |

Region = office of the **first filing** (a proxy for where the invention originates, not the applicant's nationality). The harmonised applicant and inventor country columns are kept but are sparse after 2013 (none for CN and JP publications), so they are not used. Family origin = most frequent first-filing office among its members, preferring national offices over EP and WO. Run order: `eda_slim.sql`, `eda_geo_slim.sql`, `eda_origin.sql`, then the region queries.

### Result queries (no table is stored)

| File | Output |
|---|---|
| `sql/q3_families_per_year.sql` | One row per priority year 2014 to 2025: distinct GenAI families and split by source (`with_g06n3_0475`, `keyword_only`, `cpc_only`), `period` pre/post ChatGPT |
| `sql/eda_06_region_trend.sql` to `eda_09_origin_coverage.sql` | Region of first filing: families per year and region, region by CPC subclass, where each region's families are published, and origin coverage |
| `sql/eda_10_region_g06n.sql` | Region of first filing by CPC symbol inside G06N, two periods (for the within-G06N specialisation heatmap) |
| `sql/q4_hhi_by_applicant.sql` | Per priority year: HHI (0 to 10,000), equivalent number of firms, number of applicants, top 5 shares. Fractional counting, applicant = upper-cased `assignee_harmonized.name` |

### Lineage

```
patents-public-data.patents.publications
        ├── eda_slim -> genai.eda_slim      (CPC EDA)
        ├── Q1 -> genai.q1_cpc_set        (CPC check query)
        └── Q2 -> genai.q2_genai_set
                    ├── Q3 -> families per priority year
                    └── Q4 -> HHI per priority year
```

### Conventions and caveats

- Family key: `family_id`; if `-1` or empty the publication is its own family (`pub:<publication_number>`).
- Family priority year: earliest non-zero `priority_date` among members.
- Priority years 2024 and 2025 are truncated by the 18-month publication lag.
- `G06N3/0475` exists from CPC 2023.01; Branch D undercounts before 2023 (incomplete back-reclassification).
- Branch C and the bare "autoregressive model" term are broad (electrical transformers, signal processing): inspect a sample of `branch_c`-only hits before freezing the dataset.
- Not reproduced from WIPO: EconSight technology tags, JP F-term 5L096/HA11, the claims field. Regex word windows approximate NEARn/SEQ2. Recall is therefore narrower and counts will not match WIPO exactly.
- HHI is understated: applicant names are not consolidated to the ultimate owner.
- No agentic-AI component in the WIPO query; it needs a separate keyword block.
- The SQL has not yet been executed against BigQuery; expect minor fixes on the first run.
- BigQuery sandbox: 1 TB/month query processing (Q1 scans about 20 GB), 10 GB storage, tables expire after 60 days.

## Working within the BigQuery sandbox quota

The sandbox allows 1 TB/month of query processing and 10 GB of storage. A query on `patents.publications` scans about 20 GB or more, and `LIMIT` does not reduce that (cost depends on the columns read, not the rows returned).

- Scan the big table as rarely as possible. Materialise a slim table once (`genai.eda_slim`) and run all exploration on it.
- Dry-run every query first (`bq query --dry_run --use_legacy_sql=false --project_id=advanced-computational-methods < sql/<file>.sql`). It is free and reports bytes processed.
- Set `maximum_bytes_billed` in the Python client (`bigquery.QueryJobConfig(maximum_bytes_billed=...)`) so a query cannot overspend.
- Select only the columns you need; avoid `SELECT *`.
- Use the console Preview tab to look at a table; it costs nothing.
- Aggregate in BigQuery, export the small result to `data/`, and do charts and further analysis in pandas.
- Keep `cpc`-only work on the slim table; only text matching (Q2) needs the full table.
- Remember the 10 GB storage cap and the 60-day table expiry: re-create tables rather than relying on them long term.
