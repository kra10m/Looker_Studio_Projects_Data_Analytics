-- 1. Overall Capacity & Throughput Summary (Page 3 KPIs)
SELECT
    COUNT(*) AS total_mandays,
    COUNT(*) * 850 AS target_volume,
    SUM(tasks_completed) AS actual_volume,
    (COUNT(*) * 850) - SUM(tasks_completed) AS throughput_deficit_buffer,
    ROUND(SUM(tasks_completed)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS overall_ajpd,
    ROUND(SUM(active_hours)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS overall_ut
FROM daily_production_logs;

-- 2. Lead-Wise Production & Backlog Summary (Pages 1 & 3)
SELECT
    lead_name,
    COUNT(*) AS mandays,
    SUM(tasks_completed) AS actual_volume,
    COUNT(*) * 850 AS target_volume,
    (COUNT(*) * 850) - SUM(tasks_completed) AS throughput_deficit_buffer,
    ROUND(SUM(tasks_completed)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS ajpd,
    ROUND(SUM(active_hours)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS ut,
    SUM(fast_cases_under_10s) AS fast_cases_under_10s,
    SUM(slow_cases_over_300s) AS slow_cases_over_300s
FROM daily_production_logs
GROUP BY lead_name
ORDER BY ajpd DESC;

-- 3. Evaluator-Wise Scorecard & Hours Variance (Pages 2 & 3)
SELECT
    evaluator_id,
    evaluator_name,
    lead_name,
    task_stream,
    COUNT(*) AS mandays,
    SUM(tasks_completed) AS actual_volume,
    COUNT(*) * 850 AS target_volume,
    (COUNT(*) * 850) - SUM(tasks_completed) AS deficit_buffer,
    ROUND(SUM(tasks_completed)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS ajpd,
    ROUND(SUM(active_hours)::NUMERIC / NULLIF(COUNT(*), 0), 2) AS ut,
    ROUND((COUNT(*) * 7.0)::NUMERIC, 1) AS target_hours,
    ROUND((SUM(active_hours) - (COUNT(*) * 7.0))::NUMERIC, 2) AS hours_variance
FROM daily_production_logs
GROUP BY evaluator_id, evaluator_name, lead_name, task_stream
ORDER BY deficit_buffer DESC, evaluator_id ASC;

-- 4. Lead-Wise Rework Lift & Slow-Case Ratio (Joined Production + QA)
WITH joined_logs AS (
    SELECT
        p.log_date,
        p.week_label,
        p.evaluator_id,
        p.evaluator_name,
        p.lead_name,
        p.task_stream,
        p.tasks_completed,
        p.active_hours,
        p.slow_cases_over_300s,
        q.audited_items,
        q.pre_revert_correct,
        q.post_revert_correct
    FROM daily_production_logs p
    LEFT JOIN qa_audits q
        ON p.evaluator_id = q.evaluator_id
       AND p.log_date = q.audit_date
       AND p.task_stream = q.task_stream
)
SELECT
    lead_name,
    SUM(tasks_completed) AS actual_volume,
    SUM(slow_cases_over_300s) AS slow_cases_over_300s,
    ROUND(
        (SUM(slow_cases_over_300s)::NUMERIC / NULLIF(SUM(tasks_completed), 0)) * 100,
        2
    ) AS slow_case_pct,
    ROUND(
        (SUM(pre_revert_correct)::NUMERIC / NULLIF(SUM(audited_items), 0)) * 100,
        2
    ) AS pre_revert_quality_pct,
    ROUND(
        (SUM(post_revert_correct)::NUMERIC / NULLIF(SUM(audited_items), 0)) * 100,
        2
    ) AS post_revert_quality_pct,
    ROUND(
        (
            (SUM(post_revert_correct)::NUMERIC / NULLIF(SUM(audited_items), 0))
            - (SUM(pre_revert_correct)::NUMERIC / NULLIF(SUM(audited_items), 0))
        ) * 100,
        2
    ) AS rework_lift_pct_pts
FROM joined_logs
GROUP BY lead_name
ORDER BY rework_lift_pct_pts DESC, slow_case_pct DESC;

-- 5. Pace, Hours-Adjusted Capacity & Risk Tier (Synced with scripts/check_ops_data.py & Backlog View)
WITH eval_summary AS (
    SELECT
        evaluator_id,
        evaluator_name,
        lead_name,
        task_stream,
        COUNT(DISTINCT log_date) AS active_days,
        SUM(tasks_completed) AS total_tasks,
        SUM(active_hours) AS total_hours,
        (850 * COUNT(DISTINCT log_date)) - SUM(tasks_completed) AS deficit
    FROM daily_production_logs
    GROUP BY evaluator_id, evaluator_name, lead_name, task_stream
)
SELECT
    evaluator_id,
    evaluator_name,
    lead_name,
    task_stream,
    active_days,
    total_tasks,
    total_hours,
    deficit,
    ROUND((total_tasks::NUMERIC / NULLIF(active_days, 0)) - 850, 2) AS pace_gap_vs_benchmark,
    ROUND(
        (total_hours - (7.0 * active_days))::NUMERIC
        * (total_tasks::NUMERIC / NULLIF(total_hours, 0)),
        2
    ) AS hours_adjusted_capacity_gap,
    CASE
        WHEN deficit <= 0 THEN 0
        WHEN (total_tasks::NUMERIC / NULLIF(active_days, 0)) <= 0 THEN NULL
        ELSE ROUND(deficit::NUMERIC / (total_tasks::NUMERIC / active_days), 2)
    END AS projected_days_to_clear_deficit,
    CASE
        WHEN deficit > 150 THEN 'High Risk'
        WHEN deficit > 0 THEN 'Watch'
        ELSE 'On Track'
    END AS risk_tier
FROM eval_summary
ORDER BY deficit DESC, evaluator_id ASC;
