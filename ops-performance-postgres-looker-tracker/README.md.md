# Operations and Quality Performance Tracker

A 3-page operational intelligence dashboard built in **Google Looker Studio** on a dual-source architecture combining **PostgreSQL** (`ops_performance_db`) and **Google Sheets** (`Ops_Quality_And_Targets_2026`). Designed for local, low-footprint execution and reproducible portfolio archiving, it brings daily task throughput, active utilization, pre/post-revert audit quality, filter-responsive rubric pass rates (`Q01`–`Q11`), and automated pace/backlog risk triage into one place.

---

## Problem Statement

Operational tracking often breaks across disconnected tools:

- **Fragmented data sources:** Daily production volume and handling-time flags live in a relational database, while QA rubric audits, revert outcomes, and SLA targets live in spreadsheets, making cross-functional review manual and error-prone.
- **Hidden trade-offs between speed and quality:** High daily task counts (`AJPD`) or long hours (`UT`) can mask slipping quality (`Pre Revert` / `Post Revert`), weak rubric items (`Q01`–`Q11`), or slow outlier cases (`>300s`).
- **Unprioritized backlog and capacity drift:** Team-wide totals can look healthy on average while specific evaluators or streams accumulate throughput deficits (`Deficit / Buffer`) or under-utilized hours (`Hours Variance`).
- **Heavy local setups:** Running full cloud stacks or large local images for lightweight analytics wastes disk space and complicates quick local reproduction.

---

## What It Does

This tracker gives team leads, quality reviewers, and operations managers a three-stage view from high-level summary to individual accountability and capacity planning:

- **Page 1, `Project Summary`:** Executive snapshot featuring top KPI scorecards (`Catalog Quality`, `Pre Revert`, `Post Revert`, `AJPD`, `UT`), dynamic filter controls (`Date range`, `Week`, `Lead`, `Task`), a lead-level metrics table (`AJPD`, `UT`, `<10s cases`, `>300s cases`), and lead-wise `Post Revert` and `Pre Revert` quality trend lines.
- **Page 2, `Scorecard View`:** Granular performance view with filters (`Date range`, `Lead`, `Evaluator`, `Task`), a `Lead Wise AJPD` line chart, a filter-responsive single-color `Question Accuracy` column chart (`Q01`–`Q11` backed by standalone `qa_question_long` with `is_pass` averaged as Percent), and an evaluator scorecard table with conditional formatting highlighting SLA performance.
- **Page 3, `Backlog View`:** Capacity and workload view with team KPIs (`Total Mandays`, `Target Volume`, `Actual Volume`, `Throughput Deficit`), a `Lead Wise Volume : Actual vs Target` combo chart, and an `Evaluator Backlog & Hours Variance` table featuring **Pace Gap vs Benchmark**, **Hours-Adjusted Capacity Gap**, **Projected Days to Clear Deficit**, and CLI-synced conditional formatting on `Deficit` (`> 150` High Risk, `> 0` Watch, `<= 0` On Track).

---

## Data Architecture

```text
+-----------------------------------+       +-----------------------------------+
|      Local PostgreSQL (D:\4)      |       |     Google Sheets Workbook        |
|  ops_performance_db               |       |  Ops_Quality_And_Targets_2026     |
|   └── daily_production_logs       |       |   ├── qa_audits                   |
+-----------------+-----------------+       |   ├── sla_targets                 |
                  |                         |   ├── question_summary (legacy)   |
                  | ngrok tcp 5432          |   └── qa_question_long (Q01–Q11)  |
                  v                         +--------+----------------+---------+
        (Public TCP Endpoint)                        |                |
                  |                                  |                | (Standalone:
                  +----------------+-----------------+                |  no blend fan-out)
                                   |                                  |
                                   v                                  v
                +------------------------------------+     +--------------------+
                |   Looker Studio: Production + QA   |     | Scorecard View:    |
                |   Blend (Left Outer Join on:       |     | Question Accuracy  |
                |    evaluator_id, date, task_stream)|     | (Q01–Q11, AVG %)   |
                +-----------------+------------------+     +--------------------+
                                  |
         +------------------------+------------------------+
         |                        |                        |
         v                        v                        v
+-----------------+      +-----------------+      +-----------------+
| Project Summary |      |  Scorecard View |      |   Backlog View  |
+-----------------+      +-----------------+      +-----------------+
```

### Source Components

- **PostgreSQL (`ops_performance_db` → `daily_production_logs`):** Stores daily production logs (`log_date`, `week_label`, `evaluator_id`, `evaluator_name`, `evaluator_handle`, `lead_name`, `task_stream`, `tasks_completed`, `active_hours`, `fast_cases_under_10s`, `slow_cases_over_300s`) with unique constraints and indexes defined in [`sql/schema.sql`](sql/schema.sql).
- **Local `ngrok` TCP Tunnel (`ngrok tcp 5432`):** Exposes the local PostgreSQL port (`5432`) to Looker Studio without needing a cloud database instance.
- **Google Sheets (`Ops_Quality_And_Targets_2026`):**
  - `qa_audits`: Audit counts (`audited_items`, `pre_revert_correct`, `post_revert_correct`) and binary question pass flags (`q01_pass`–`q11_pass`).
  - `sla_targets`: Stream-level targets (`daily_task_target`, `daily_hour_target`, `quality_target_pct`, `max_slow_case_ratio_pct`).
  - `qa_question_long` *(Standalone Looker Studio source)*: Unpivoted `Q01`–`Q11` rows generated from `qa_audits` (`audit_date`, `evaluator_id`, `task_stream`, `question_code`, `is_pass`) via `LET` / `MAKEARRAY` / `TOCOL`. Kept separate from `Production + QA Blend` to avoid an 11x row fan-out across volume, hours, and deficit metrics.
  - `question_summary`: Legacy static rollup (`Question`, `Pass Rate`) retained for reference.
- **Blended Data Source (`Production + QA Blend`):** Joins `daily_production_logs` (left) with `qa_audits` (right) using a **Left outer** join on `evaluator_id`, `log_date` = `audit_date`, and `task_stream` so production rows are preserved even without a matching audit entry. See [`data/data_blend_spec.md`](data/data_blend_spec.md) for full details.

---

## Calculated Fields, Risk Model & Data Quality CLI

- **Calculated Fields:** All blended metric formulas, aggregations (`Auto` / `SUM`), display formats, and benchmark conventions (`850` daily tasks/manday, `7.0` active hours/manday, `95%` quality target) are documented in [`data/calculated_fields.md`](data/calculated_fields.md).
- **SQL Parity:** All KPI, rework-lift, slow-case ratio, and risk-tier queries are maintained in [`sql/metrics_queries.sql`](sql/metrics_queries.sql).
- **Automated Validator (`scripts/check_ops_data.py`):** Runs bounds/sanity checks against `daily_production_logs`, optional CSV checks for `sla_targets` (`SLA_TARGETS_CSV_URL`) and `qa_audits` (`QA_AUDITS_CSV_URL`), and prints pace/hours risk flags matching **Backlog View**:
  - **High Risk:** `Deficit > 150`
  - **Watch:** `Deficit > 0`
  - **On Track:** `Deficit <= 0`

---

## Repository Structure

```text
ops-performance-postgres-looker-tracker/
├── README.md                                  # Project overview, architecture, and setup guide
├── .gitignore                                 # Ignores secrets, local dumps, tunnel configs, and IDE files
├── Operations_and_Quality_Performance_Tracker.pdf  # Exported 3-page Looker Studio report
├── scripts/
│   └── check_ops_data.py                      # Postgres/Sheets data quality & risk-tier validator CLI
├── sql/
│   ├── schema.sql                             # Table definition, constraints, and indexes
│   ├── seed_data.sql                          # Sample production log rows (18 mandays across 6 evaluators)
│   └── metrics_queries.sql                    # SQL queries for KPIs, rework lift, backlog & risk tiers
├── data/
│   ├── data_blend_spec.md                     # Join keys, standalone sources, and page-level mapping
│   ├── calculated_fields.md                   # Formulas, aggregations, and conditional formatting rules
│   ├── qa_audits_sample.csv                   # Sample QA audit & q01_pass–q11_pass dataset
│   ├── sla_targets_sample.csv                 # Sample SLA target benchmarks by task stream
│   └── question_summary_sample.csv            # Legacy Q01–Q11 pass rate summary sample
└── assets/                                    # Exported dashboard screenshots
```

---

## Setup & Reproduction Guide

1. **Initialize PostgreSQL and load seed data:**
   - Ensure your local PostgreSQL service is running and the `ops_performance_db` database exists.
   - Execute [`sql/schema.sql`](sql/schema.sql) followed by [`sql/seed_data.sql`](sql/seed_data.sql), and optionally test with [`sql/metrics_queries.sql`](sql/metrics_queries.sql).

2. **Start the `ngrok` TCP tunnel:**
   - Run `ngrok tcp 5432` and note the generated forwarding host and port (`tcp://<host>:<port> -> localhost:5432`).
   - *Note on free/ephemeral tunnels:* Restarting `ngrok` can assign a new port. Update the PostgreSQL connection settings in Looker Studio if the forwarding address changes.

3. **Prepare Google Sheets (`Ops_Quality_And_Targets_2026`):**
   - Populate `qa_audits` and `sla_targets` using the schemas and sample data in [`data/`](data/).
   - Create `qa_question_long` and unpivot `qa_audits` (`Q01`–`Q11`) using the `LET` / `MAKEARRAY` / `TOCOL` formula.

4. **Connect and blend in Looker Studio:**
   - Add `daily_production_logs` (PostgreSQL), `qa_audits`, and standalone `qa_question_long` as data sources.
   - Create `Production + QA Blend` per [`data/data_blend_spec.md`](data/data_blend_spec.md) and configure calculated metrics and conditional formatting per [`data/calculated_fields.md`](data/calculated_fields.md).
   - Wire the **Question Accuracy** column chart directly to `qa_question_long` (`Dimension: question_code`, `Metric: AVG(is_pass)` as Percent).

5. **Run the data quality check:**
   ```bash
   python scripts/check_ops_data.py
   ```
   *(Optionally set `SLA_TARGETS_CSV_URL` and `QA_AUDITS_CSV_URL` environment variables to include Google Sheets parity checks.)*

---

## Limitations & Future Improvements

- **Ephemeral local tunnel dependency:** Live PostgreSQL refreshes in Looker Studio require the local database and `ngrok` TCP tunnel to be running (and port updates if restarted). Static PDF/image exports bridge offline viewing.
- **Standalone `qa_question_long` filter scope:** Keeping `qa_question_long` unblended prevents row fan-out in `Production + QA Blend`, though filters on `lead_name` or `evaluator_name` only slice `Question Accuracy` if also mapped to `qa_question_long`.
- **Future enhancements:** Automate scheduled checks/refreshes or containerize the database setup, add multi-week historical trends as more weeks of data accumulate, and expand evaluator coaching notes.