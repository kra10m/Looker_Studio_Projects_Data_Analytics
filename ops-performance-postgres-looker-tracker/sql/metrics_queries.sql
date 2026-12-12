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
