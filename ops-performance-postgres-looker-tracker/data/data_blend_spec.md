# Production + QA Blend Specification

## Blended Data Source Name
`Production + QA Blend`

## Source Tables
1. **Left Table (Primary):** `daily_production_logs` (PostgreSQL — `ops_performance_db`, exposed via local `ngrok tcp 5432` tunnel)
  - **Dimensions:** `log_date`, `week_label`, `evaluator_id`, `evaluator_name`, `evaluator_handle`, `lead_name`, `task_stream`
  - **Metrics:** `tasks_completed`, `active_hours`, `fast_cases_under_10s`, `slow_cases_over_300s`
2. **Right Table (Secondary):** `qa_audits` (Google Sheets — `Ops_Quality_And_Targets_2026`)
  - **Dimensions:** `audit_date`, `evaluator_id`, `task_stream`
  - **Metrics:** `audited_items`, `pre_revert_correct`, `post_revert_correct`, `q01_pass` through `q11_pass`

## Join Configuration
- **Join Operator:** `Left outer` (retains all daily production rows even when a record has no corresponding QA audit row)
- **Join Conditions:**
  - `daily_production_logs.evaluator_id` = `qa_audits.evaluator_id`
  - `daily_production_logs.log_date` = `qa_audits.audit_date`
  - `daily_production_logs.task_stream` = `qa_audits.task_stream`

## Supporting Google Sheets Tabs
- `sla_targets`: Stream-level SLA benchmarks (`task_stream`, `daily_task_target`, `daily_hour_target`, `quality_target_pct`, `max_slow_case_ratio_pct`)
- `question_summary`: Legacy two-column rollup (`Question`, `Pass Rate`) averaging `q01_pass`–`q11_pass` (`I2:I` through `S2:S` in `qa_audits`)
- `qa_question_long` (**Standalone Looker Studio Source — Do Not Blend**): Unpivoted `Q01`–`Q11` rows generated from `qa_audits` (`audit_date`, `evaluator_id`, `task_stream`, `question_code`, `is_pass`) via `LET` / `MAKEARRAY` / `TOCOL`. Kept separate from `Production + QA Blend` to prevent an 11x row fan-out across volume, hours, and deficit metrics.

## Pace & Backlog Risk Model Notes
- **Backlog View Blend Exposure:** Calculated risk metrics (`Pace Gap vs Benchmark`, `Hours-Adjusted Capacity Gap`, `Projected Days to Clear Deficit`) rely on production-only blend fields (`850` tasks/manday, `7.0` active hours/manday) when QA fields such as `post_revert_correct` are not exposed on the blend.
- **CLI & Dashboard Parity:** Conditional formatting on `Deficit` in `Evaluator Backlog & Hours Variance` mirrors `scripts/check_ops_data.py` (`Deficit > 150` = High Risk, `Deficit > 0` = Watch, `Deficit <= 0` = On Track).

## Page-Level Usage Summary
- **Page 1 (`Project Summary`):** Top KPI cards (`Catalog Stream Quality`, `Pre Revert Quality`, `Post Revert Quality`, `AJPD`, `UT`), filters (`Date range`, `week_label`, `lead_name`, `task_stream`), `Lead Wise Metrics` table, and `Lead Wise Quality : Post Revert` / `Pre Revert` line charts
- **Page 2 (`Scorecard View`):** Filters (`Date range`, `lead_name`, `evaluator_name`, `task_stream`), `Lead Wise AJPD` line chart, `Question Accuracy` column chart (`Q01`–`Q11` backed by standalone `qa_question_long`, `is_pass` averaged as Percent), and evaluator-level scorecard table with conditional formatting
- **Page 3 (`Backlog View`):** Capacity & backlog KPI cards (`Total Mandays`, `Target Volume`, `Actual Volume`, `Throughput Deficit`), `Lead Wise Volume : Actual vs Target` combo chart, and `Evaluator Backlog & Hours Variance` table (`Pace Gap vs Benchmark`, `Hours-Adjusted Capacity Gap`, `Projected Days to Clear Deficit`, and CLI-synced `Deficit` conditional formatting)
