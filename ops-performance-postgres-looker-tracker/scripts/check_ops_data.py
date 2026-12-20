import csv
import io
import os
import sys
import urllib.request
import psycopg2

PG_HOST = os.getenv("PGHOST", "localhost")
PG_PORT = int(os.getenv("PGPORT", "5432"))
PG_DB = os.getenv("PGDATABASE", "ops_performance_db")
PG_USER = os.getenv("PGUSER", "postgres")
PG_PASSWORD = os.getenv("PGPASSWORD", "")

QA_AUDITS_CSV_URL = os.getenv("QA_AUDITS_CSV_URL", "")
SLA_TARGETS_CSV_URL = os.getenv("SLA_TARGETS_CSV_URL", "")


def fetch_csv_rows(url: str) -> list[dict]:
    with urllib.request.urlopen(url, timeout=15) as resp:
        text = resp.read().decode("utf-8")
    return list(csv.DictReader(io.StringIO(text)))


def main() -> int:
    issues = []
    conn = psycopg2.connect(
        host=PG_HOST,
        port=PG_PORT,
        dbname=PG_DB,
        user=PG_USER,
        password=PG_PASSWORD,
    )
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*), MAX(log_date) FROM daily_production_logs;")
            row_count, max_date = cur.fetchone()
            print(f"[INFO] daily_production_logs: {row_count} rows | latest log_date: {max_date}")
            if not row_count:
                issues.append("FAIL: daily_production_logs is empty.")

            cur.execute(
                """
                SELECT evaluator_id, log_date, task_stream, tasks_completed, active_hours,
                       fast_cases_under_10s, slow_cases_over_300s
                FROM daily_production_logs
                WHERE tasks_completed < 0
                   OR active_hours < 0
                   OR (tasks_completed > 0 AND active_hours = 0)
                   OR (fast_cases_under_10s + slow_cases_over_300s > tasks_completed);
                """
            )
            bad_prod = cur.fetchall()
            if bad_prod:
                issues.append(f"FAIL: {len(bad_prod)} suspicious production rows found.")
            else:
                print("[PASS] Production row bounds and hour/case sanity checks.")

            cur.execute(
                "SELECT DISTINCT evaluator_id, log_date::text, task_stream FROM daily_production_logs;"
            )
            prod_keys = set(cur.fetchall())
            prod_streams = {k[2] for k in prod_keys}

            cur.execute(
                """
                SELECT evaluator_id,
                       task_stream,
                       COUNT(DISTINCT log_date) AS active_days,
                       SUM(tasks_completed) AS total_tasks,
                       SUM(active_hours) AS total_hours,
                       (850 * COUNT(DISTINCT log_date)) - SUM(tasks_completed) AS deficit
                FROM daily_production_logs
                GROUP BY evaluator_id, task_stream
                HAVING (850 * COUNT(DISTINCT log_date)) - SUM(tasks_completed) > 0
                    OR SUM(active_hours) < (7.0 * COUNT(DISTINCT log_date))
                ORDER BY deficit DESC;
                """
            )
            risk_rows = cur.fetchall()
    finally:
        conn.close()

    if SLA_TARGETS_CSV_URL:
        sla_rows = fetch_csv_rows(SLA_TARGETS_CSV_URL)
        target_streams = {
            r.get("task_stream", "").strip() for r in sla_rows if r.get("task_stream")
        }
        missing_streams = prod_streams - target_streams
        if missing_streams:
            issues.append(
                f"WARN: Streams in Postgres missing from sla_targets: {sorted(missing_streams)}"
            )
        else:
            print("[PASS] All production task streams exist in sla_targets.")
    else:
        print("[SKIP] SLA_TARGETS_CSV_URL not set.")

    if QA_AUDITS_CSV_URL:
        qa_rows = fetch_csv_rows(QA_AUDITS_CSV_URL)
        orphan_count = 0
        bad_audit_count = 0
        for r in qa_rows:
            eval_id = (r.get("evaluator_id") or "").strip()
            audit_date = (r.get("audit_date") or "").strip()
            stream = (r.get("task_stream") or "").strip()
            if (eval_id, audit_date, stream) not in prod_keys:
                orphan_count += 1
            try:
                audited = float(r.get("audited_items") or 0)
                pre = float(r.get("pre_revert_correct") or 0)
                post = float(r.get("post_revert_correct") or 0)
                if pre > audited or post > audited or audited < 0:
                    bad_audit_count += 1
            except ValueError:
                bad_audit_count += 1
        if bad_audit_count:
            issues.append(f"FAIL: {bad_audit_count} invalid QA audit count rows.")
        else:
            print("[PASS] QA audit count bounds.")
        if orphan_count:
            issues.append(
                f"WARN: {orphan_count} QA audit rows have no matching production log key."
            )
        else:
            print("[PASS] All QA audit rows match daily_production_logs keys.")
    else:
        print("[SKIP] QA_AUDITS_CSV_URL not set.")

    if risk_rows:
        print(f"[INFO] Pace/hours watch items: {len(risk_rows)}")
        for ev_id, stream, days, tasks, hrs, deficit in risk_rows:
            tier = "High Risk" if deficit > 150 else "Watch"
            print(
                f"  - {tier}: {ev_id} | {stream} | days={days} | tasks={tasks} | hrs={hrs} | deficit={deficit}"
            )
    else:
        print("[PASS] All evaluator/stream pairs meet 850/day and 7.0h/day benchmarks.")

    if issues:
        print("\n--- FINDINGS ---")
        for item in issues:
            print(item)
        return 1
    print("\nAll data quality checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
