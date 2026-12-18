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
- **Question Accuracy (`qa_question_long` — Standalone Source)**
  - **Data Source:** `qa_question_long` (unpivoted `Q01`–`Q11` from `qa_audits`, kept standalone to avoid row fan-out in `Production + QA Blend`)
  - **Dimension:** `question_code` (sorted ascending: `Q01`–`Q11`)
  - **Metric:** `is_pass`
  - **Aggregation:** `Average` *(not `Sum` — avoids raw pass counts)*
  - **Format:** Percent (1–2 decimals)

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

## Pace & Backlog Risk Model (`Backlog View` — Production Fields)
*(These fields use production-only metrics from the blend so they remain valid even if QA fields like `post_revert_correct` are not exposed on the blend.)*

- **Pace Gap vs Benchmark**
  - **Formula:** `(SUM(tasks_completed) / COUNT_DISTINCT(log_date)) - 850`
  - **Aggregation:** `Auto` *(or `AVG` in row-level tables; already aggregated internally)*
  - **Format:** Number (1 decimal) — positive means ahead of the `850`/day pace; negative means behind.
- **Hours-Adjusted Capacity Gap**
  - **Formula:** `(SUM(active_hours) - (7 * COUNT_DISTINCT(log_date))) * (SUM(tasks_completed) / NULLIF(SUM(active_hours), 0))`
  - **Aggregation:** `SUM` *(additive task-count impact across rows)*
  - **Format:** Number (0–1 decimals) — estimates tasks gained or lost due to active-hours variance vs. `7.0` hrs/day.
- **Projected Days to Clear Deficit**
  - **Formula:**
    ```text
    CASE
      WHEN ((850 * COUNT_DISTINCT(log_date)) - SUM(tasks_completed)) <= 0 THEN 0
      WHEN (SUM(tasks_completed) / COUNT_DISTINCT(log_date)) <= 0 THEN NULL
      ELSE ((850 * COUNT_DISTINCT(log_date)) - SUM(tasks_completed)) / (SUM(tasks_completed) / COUNT_DISTINCT(log_date))
    END
    ```
  - **Aggregation:** `Auto` *(or `AVG` in row-level tables)*
  - **Format:** Number (2 decimals) — keeps small recovery windows visible (e.g., `0.03`, `0.01`, `0.08`).
- **Risk Tier / Conditional Formatting Rules (Synced with `scripts/check_ops_data.py`)**
  - Because `CASE` expressions using `SUM`/`COUNT_DISTINCT` behave as aggregated metrics in Looker Studio (defaulting to `CTD` counts if added as a metric), visual triage is applied via **Conditional Formatting** on `Deficit` in the **Evaluator Backlog & Hours Variance** table:
    - **High Risk (Red):** `Deficit > 150`
    - **Watch (Amber/Light Red):** `Deficit > 0`
    - **On Track (Green):** `Deficit <= 0`
  - **Optional Numeric `Risk Level` Metric:**
    ```text
    CASE
      WHEN Deficit > 150 THEN 2
      WHEN Deficit > 0 THEN 1
      ELSE 0
    END
    ```
    *(Format: Number, 0 decimals — `2` = High Risk, `1` = Watch, `0` = On Track.)*

## Looker Studio Notes
- If Looker Studio rejects `NULLIF(x, 0)` inside a blended calculated field, replace it with `CASE WHEN x = 0 THEN NULL ELSE x END`.
- Keep `qa_question_long` standalone rather than joining it into `Production + QA Blend` to prevent an 11x row fan-out across volume and hours metrics.
