-- Seed data for daily_production_logs (3 reporting days x 6 evaluators = 18 mandays)
-- Total tasks: 15,330 | Target @ 850/manday: 15,300 | Net Deficit: -30 | Total Hours: 125.50

TRUNCATE TABLE daily_production_logs RESTART IDENTITY;

INSERT INTO daily_production_logs (
    log_date, week_label, evaluator_id, evaluator_name, evaluator_handle,
    lead_name, task_stream, tasks_completed, active_hours,
    fast_cases_under_10s, slow_cases_over_300s
) VALUES
    -- EV-101 | Kabir Sharma (Lead: Aarav Mehta | Studio Core | Total: 2,735 tasks, 21.65 hrs)
    ('2026-12-07', 'W50', 'EV-101', 'Kabir Sharma', 'ksharma', 'Aarav Mehta', 'Studio Core', 905, 7.20, 0, 18),
    ('2026-12-08', 'W50', 'EV-101', 'Kabir Sharma', 'ksharma', 'Aarav Mehta', 'Studio Core', 915, 7.25, 0, 17),
    ('2026-12-09', 'W50', 'EV-101', 'Kabir Sharma', 'ksharma', 'Aarav Mehta', 'Studio Core', 915, 7.20, 0, 17),

    -- EV-102 | Ananya Iyer (Lead: Aarav Mehta | Studio Core | Total: 2,585 tasks, 21.20 hrs)
    ('2026-12-07', 'W50', 'EV-102', 'Ananya Iyer', 'aiyer', 'Aarav Mehta', 'Studio Core', 855, 7.05, 0, 18),
    ('2026-12-08', 'W50', 'EV-102', 'Ananya Iyer', 'aiyer', 'Aarav Mehta', 'Studio Core', 865, 7.10, 0, 18),
    ('2026-12-09', 'W50', 'EV-102', 'Ananya Iyer', 'aiyer', 'Aarav Mehta', 'Studio Core', 865, 7.05, 0, 17),

    -- EV-103 | Devansh Joshi (Lead: Priya Nair | Studio Core | Total: 2,635 tasks, 21.55 hrs)
    ('2026-12-07', 'W50', 'EV-103', 'Devansh Joshi', 'djoshi', 'Priya Nair', 'Studio Core', 875, 7.15, 1, 24),
    ('2026-12-08', 'W50', 'EV-103', 'Devansh Joshi', 'djoshi', 'Priya Nair', 'Studio Core', 880, 7.20, 0, 24),
    ('2026-12-09', 'W50', 'EV-103', 'Devansh Joshi', 'djoshi', 'Priya Nair', 'Studio Core', 880, 7.20, 0, 24),

    -- EV-104 | Meera Kulkarni (Lead: Priya Nair | Catalog Stream | Total: 2,480 tasks, 20.40 hrs)
    ('2026-12-07', 'W50', 'EV-104', 'Meera Kulkarni', 'mkulkarni', 'Priya Nair', 'Catalog Stream', 825, 6.80, 1, 25),
    ('2026-12-08', 'W50', 'EV-104', 'Meera Kulkarni', 'mkulkarni', 'Priya Nair', 'Catalog Stream', 825, 6.80, 0, 25),
    ('2026-12-09', 'W50', 'EV-104', 'Meera Kulkarni', 'mkulkarni', 'Priya Nair', 'Catalog Stream', 830, 6.80, 0, 24),

    -- EV-105 | Vikram Rao (Lead: Rohan Kapoor | Studio Core | Total: 2,370 tasks, 19.35 hrs)
    ('2026-12-07', 'W50', 'EV-105', 'Vikram Rao', 'vrao', 'Rohan Kapoor', 'Studio Core', 790, 6.45, 1, 41),
    ('2026-12-08', 'W50', 'EV-105', 'Vikram Rao', 'vrao', 'Rohan Kapoor', 'Studio Core', 790, 6.45, 1, 40),
    ('2026-12-09', 'W50', 'EV-105', 'Vikram Rao', 'vrao', 'Rohan Kapoor', 'Studio Core', 790, 6.45, 1, 41),

    -- EV-106 | Nandini Bose (Lead: Sneha Verma | Catalog Stream | Total: 2,525 tasks, 21.35 hrs)
    ('2026-12-07', 'W50', 'EV-106', 'Nandini Bose', 'nbose', 'Sneha Verma', 'Catalog Stream', 840, 7.10, 0, 17),
    ('2026-12-08', 'W50', 'EV-106', 'Nandini Bose', 'nbose', 'Sneha Verma', 'Catalog Stream', 840, 7.10, 0, 17),
    ('2026-12-09', 'W50', 'EV-106', 'Nandini Bose', 'nbose', 'Sneha Verma', 'Catalog Stream', 845, 7.15, 0, 17);
