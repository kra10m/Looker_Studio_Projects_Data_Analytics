# Looker Studio Calculated Fields Reference

Because Looker Studio requires chart- or metric-level calculated fields on blended sources, add these expressions as calculated metrics (with the specified display format) across `Project Summary`, `Scorecard View`, and `Backlog View`.

## Quality Metrics (Format: Percent)
- **Pre Revert Quality**
  - **Formula:** `SUM(pre_revert_correct) / SUM(audited_items)`
  - **Purpose:** Measures first-pass quality accuracy before rework/reverts.
- **Post Revert Quality**
  - **Formula:** `SUM(post_revert_correct) / SUM(audited_items)`
  - **Purpose:** Measures final quality accuracy after rework/reverts (benchmarked against `0.95` / `95%`).
- **Catalog Stream Quality**
  - **Formula:** `SUM(post_revert_correct) / SUM(audited_items)`
  - **Chart Filter:** `task_stream = "Catalog Stream"`

## Throughput & Utilization Metrics
- **AJPD (Average Jobs Per Day)**
  - **Formula:** `SUM(tasks_completed) / COUNT_DISTINCT(log_date)`
  - **Format:** Number (1–2 decimals)
- **UT (Utilization / Average Active Hours)**
  - **Formula:** `SUM(active_hours) / COUNT_DISTINCT(log_date)`
  - **Format:** Number (2 decimals)

## Capacity, Backlog & Variance Metrics (Format: Number)
- **Total Mandays (Team / Multi-Evaluator Rollup)**
  - **Formula:** `COUNT(evaluator_id)`
  - **Format:** Number (0 decimals) — counts evaluator-days across the selected slice (e.g., `18` across 6 evaluators over 3 days).
- **Mandays (Per-Evaluator / Distinct Date Count)**
  - **Formula:** `COUNT_DISTINCT(log_date)`
  - **Format:** Number (0 decimals)
- **Target Volume**
  - **Formula:** `850 * COUNT(evaluator_id)` *(or `850 * COUNT_DISTINCT(log_date)` inside evaluator-level rows)*
  - **Format:** Number (0 decimals)
- **Actual Volume**
  - **Formula:** `SUM(tasks_completed)`
  - **Format:** Number (0 decimals)
- **Throughput Deficit / Buffer**
  - **Formula:** `(850 * COUNT(evaluator_id)) - SUM(tasks_completed)` *(or `(850 * COUNT_DISTINCT(log_date)) - SUM(tasks_completed)` per evaluator row)*
  - **Format:** Number (0 decimals) — positive values indicate remaining backlog deficit; negative values indicate surplus buffer ahead of target.
- **Target Hours**
  - **Formula:** `7 * COUNT_DISTINCT(log_date)`
  - **Format:** Number (1 decimal)
- **Hours Variance**
  - **Formula:** `SUM(active_hours) - (7 * COUNT_DISTINCT(log_date))`
  - **Format:** Number (2 decimals)
