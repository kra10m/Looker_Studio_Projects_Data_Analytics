-- Database: ops_performance_db
-- Table: daily_production_logs

CREATE TABLE IF NOT EXISTS daily_production_logs (
    log_id              SERIAL PRIMARY KEY,
    log_date            DATE NOT NULL,
    week_label          VARCHAR(20) NOT NULL,
    evaluator_id        VARCHAR(20) NOT NULL,
    evaluator_name      VARCHAR(100) NOT NULL,
    evaluator_handle    VARCHAR(60),
    lead_name           VARCHAR(100) NOT NULL,
    task_stream         VARCHAR(50) NOT NULL,
    tasks_completed     INTEGER NOT NULL CHECK (tasks_completed >= 0),
    active_hours        NUMERIC(6, 2) NOT NULL CHECK (active_hours >= 0),
    fast_cases_under_10s  INTEGER NOT NULL DEFAULT 0 CHECK (fast_cases_under_10s >= 0),
    slow_cases_over_300s  INTEGER NOT NULL DEFAULT 0 CHECK (slow_cases_over_300s >= 0),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_daily_prod_eval_date_stream UNIQUE (log_date, evaluator_id, task_stream)
);

CREATE INDEX IF NOT EXISTS idx_daily_prod_log_date ON daily_production_logs (log_date);
CREATE INDEX IF NOT EXISTS idx_daily_prod_evaluator ON daily_production_logs (evaluator_id);
CREATE INDEX IF NOT EXISTS idx_daily_prod_lead ON daily_production_logs (lead_name);
CREATE INDEX IF NOT EXISTS idx_daily_prod_stream ON daily_production_logs (task_stream);
