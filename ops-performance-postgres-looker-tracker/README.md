# Operations and Quality Performance Tracker

A 3-page operational intelligence dashboard built in **Google Looker Studio** on a dual-source architecture combining **PostgreSQL** (`ops_performance_db`) and **Google Sheets** (`Ops_Quality_And_Targets_2026`). Designed for local, low-footprint execution and reproducible portfolio archiving, it brings daily task throughput, active utilization, pre/post-revert audit quality, rubric item pass rates, and backlog/hours variance into one place.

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
- **Page 2, `Scorecard View`:** Granular performance view with filters (`Date range`, `Lead`, `Evaluator`, `Task`), a `Lead Wise AJPD` line chart, a single-color `Question Accuracy` column chart (`Q01`–`Q11` with question labels underneath), and an evaluator scorecard table with conditional formatting highlighting SLA performance.
- **Page 3, `Backlog View`:** Capacity and workload view with team KPIs (`Total Mandays`, `Target Volume`, `Actual Volume`, `Throughput Deficit`), a `Lead Wise Volume : Actual vs Target` combo chart, and an `Evaluator Backlog & Hours Variance` table highlighting volume deficits and hour variances.

---

## Data Architecture

```text
+-----------------------------------+       +-----------------------------------+
|      Local PostgreSQL (D:\4)      |       |     Google Sheets Workbook        |
|  ops_performance_db               |       |  Ops_Quality_And_Targets_2026     |
|   └── daily_production_logs       |       |   ├── qa_audits                   |
+-----------------+-----------------+       |   ├── sla_targets                 |
                  |                         |   └── question_summary            |
                  | ngrok tcp 5432          +-----------------+-----------------+
                  v                                           |
        (Public TCP Endpoint)                                 |
                  |                                           |
                  +---------------------+---------------------+
                                        |
                                        v
                     +------------------------------------+
                     |   Looker Studio: Production + QA   |
                     |   Blend (Left Outer Join on:       |
                     |    evaluator_id, date, task_stream)|
                     +-----------------+------------------+
                                       |
         +-----------------------------+-----------------------------+
         |                             |                             |
         v                             v                             v
+-----------------+           +-----------------+           +-----------------+
| Project Summary |           |  Scorecard View |           |   Backlog View  |
+-----------------+           +-----------------+           +-----------------+
```

### Source Components

- **PostgreSQL (`ops_performance_db` → `daily_production_logs`):** Stores daily production logs (`log_date`, `week_label`, `evaluator_id`, `evaluator_name`, `evaluator_handle`, `lead_name`, `task_stream`, `tasks_completed`, `active_hours`, `fast_cases_under_10s`, `slow_cases_over_300s`) with unique constraints and indexes defined in [`sql/schema.sql`](sql/schema.sql).
- **Local `ngrok` TCP Tunnel (`ngrok tcp 5432`):** Exposes the local PostgreSQL port (`5432`) to Looker Studio without needing a cloud database instance.
- **Google Sheets (`Ops_Quality_And_Targets_2026`):**
  - `qa_audits`: Audit counts (`audited_items`, `pre_revert_correct`, `post_revert_correct`) and binary question pass flags (`q01_pass`–`q11_pass`).
  - `sla_targets`: Stream-level targets (`daily_task_target`, `daily_hour_target`, `quality_target_pct`, `max_slow_case_ratio_pct`).
  - `question_summary`: Two-column rollup (`Question`, `Pass Rate`) averaging `q01_pass`–`q11_pass` for uniform single-color bar charting with `Q01`–`Q11` labels along the X-axis.
- **Blended Data Source (`Production + QA Blend`):** Joins `daily_production_logs` (left) with `qa_audits` (right) using a **Left outer** join on `evaluator_id`, `log_date` = `audit_date`, and `task_stream` so production rows are preserved even without a matching audit entry. See [`docs/data_blend_spec.md`](docs/data_blend_spec.md) for full details.

---

## Calculated Fields & Metrics

All blended metric formulas, aggregations, formatting rules, and benchmark conventions (`850` daily tasks per manday, `7.0` active hours per manday, and `95%` quality target) are documented in [`docs/calculated_fields.md`](docs/calculated_fields.md), and SQL equivalents are provided in [`sql/metrics_queries.sql`](sql/metrics_queries.sql).

---

## Repository Structure

```text
ops-performance-postgres-looker-tracker/
├── README.md                                  # Project overview, architecture, and setup guide
├── .gitignore                                 # Ignores secrets, local dumps, tunnel configs, and IDE files
├── Operations_and_Quality_Performance_Tracker.pdf  # Exported 3-page Looker Studio report
├── sql/
│   ├── schema.sql                             # Table definition, constraints, and indexes
│   ├── seed_data.sql                          # Sample production log rows (18 mandays across 6 evaluators)
│   └── metrics_queries.sql                    # SQL queries for KPIs, lead/evaluator views, and backlog
├── data/
│   ├── qa_audits_sample.csv                   # Sample QA audit & q01_pass–q11_pass dataset
│   ├── sla_targets_sample.csv                 # Sample SLA target benchmarks by task stream
│   └── question_summary_sample.csv            # Sample Q01–Q11 pass rate summary for bar charting
└── docs/
    ├── data_blend_spec.md                     # Join keys, source tables, and page-level mapping
    └── calculated_fields.md                   # Formulas and display formats for all calculated metrics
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
   - Populate `qa_audits`, `sla_targets`, and `question_summary` using the schemas and sample data in [`data/`](data/).

4. **Connect and blend in Looker Studio:**
   - Add `daily_production_logs` (PostgreSQL) and the Google Sheets tabs as data sources.
   - Create `Production + QA Blend` per [`docs/data_blend_spec.md`](docs/data_blend_spec.md) and configure calculated metrics per [`docs/calculated_fields.md`](docs/calculated_fields.md).
   - Export a PDF/screenshot backup whenever updating the report so static artifacts remain available offline.

---

## Limitations & Future Improvements

- **Ephemeral local tunnel dependency:** Live PostgreSQL refreshes in Looker Studio require the local database and `ngrok` TCP tunnel to be running (and port updates if restarted). Static PDF/image exports bridge offline viewing.
- **Static `question_summary` tab:** The helper tab pre-aggregates `q01_pass`–`q11_pass` across `qa_audits`, so it does not dynamically slice by interactive page filters the way a live multi-metric or unpivoted source would.
- **Future enhancements:** Automate scheduled refreshes or containerize the database setup, add multi-week historical trends as more weeks of data accumulate, and expand drill-downs for individual evaluator coaching notes.
