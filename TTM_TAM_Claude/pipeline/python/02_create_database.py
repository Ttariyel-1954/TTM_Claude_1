"""
═══════════════════════════════════════════════════════════
02_create_database.py
PostgreSQL bazasını yaradır (yoxdursa) və schema/cədvəl/
indeks/trigger/view skriptlərini icra edir.
═══════════════════════════════════════════════════════════
"""
import sys
import argparse
import subprocess
from pathlib import Path
import psycopg2
from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

from config import (DB_NAME, DB_HOST, DB_PORT, DB_USER, DB_PASSWORD,
                    SQL_DIR, get_logger)

log = get_logger("create_db")

# Yüklənmə qaydası
SQL_FILES = [
    "01_database.sql",
    "02_schemas.sql",
    "03_period.sql",
    "04_ref_tables.sql",
    "05_hr_tables.sql",
    "06_payroll_tables.sql",
    "07_audit_api.sql",
    "08_triggers_functions.sql",
    "09_views.sql",
    "10_seeds.sql",
]

def db_exists(dbname: str) -> bool:
    """Verilənlər bazası mövcuddurmu?"""
    conn = psycopg2.connect(dbname="postgres", host=DB_HOST, port=DB_PORT,
                             user=DB_USER, password=DB_PASSWORD)
    try:
        cur = conn.cursor()
        cur.execute("SELECT 1 FROM pg_database WHERE datname = %s", (dbname,))
        return cur.fetchone() is not None
    finally:
        conn.close()

def drop_database(dbname: str):
    """Bazanı sil (DROP)."""
    log.warning(f"⚠️  Köhnə baza silinir: {dbname}")
    conn = psycopg2.connect(dbname="postgres", host=DB_HOST, port=DB_PORT,
                             user=DB_USER, password=DB_PASSWORD)
    conn.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
    try:
        cur = conn.cursor()
        # Bütün bağlantıları kəs
        cur.execute("""
            SELECT pg_terminate_backend(pg_stat_activity.pid)
            FROM pg_stat_activity
            WHERE pg_stat_activity.datname = %s AND pid <> pg_backend_pid()
        """, (dbname,))
        cur.execute(f'DROP DATABASE IF EXISTS "{dbname}"')
        log.info(f"   ✅ {dbname} silindi")
    finally:
        conn.close()

def run_sql_file(sql_file: Path, target_db: str = None):
    """SQL faylını psql ilə icra et."""
    cmd = ["psql", "-h", DB_HOST, "-p", str(DB_PORT), "-U", DB_USER]
    if target_db:
        cmd += ["-d", target_db]
    else:
        cmd += ["-d", "postgres"]
    cmd += ["-v", "ON_ERROR_STOP=1", "-f", str(sql_file)]

    env = {"PGPASSWORD": DB_PASSWORD} if DB_PASSWORD else None
    result = subprocess.run(cmd, capture_output=True, text=True, env=env)

    if result.returncode != 0:
        log.error(f"   ❌ {sql_file.name} icrası xətalı:")
        log.error(result.stderr)
        raise RuntimeError(f"SQL xəta: {sql_file.name}")

    return result.stdout

def main():
    parser = argparse.ArgumentParser(description="Bazanı yarat və schema-nı qur")
    parser.add_argument("--drop", action="store_true",
                        help="Köhnə bazanı sil və yenidən yarat")
    parser.add_argument("--skip-if-exists", action="store_true",
                        help="Baza mövcuddursa, atla (incremental rejim)")
    args = parser.parse_args()

    log.info(f"🗄️  Verilənlər bazası: {DB_NAME}")

    exists = db_exists(DB_NAME)

    if exists and args.skip_if_exists:
        log.info(f"   ✓ Mövcuddur, atılır (skip-if-exists)")
        return

    if exists and args.drop:
        drop_database(DB_NAME)
        exists = False

    if not exists:
        log.info(f"📦 Yeni baza yaradılır...")
        # 01_database.sql `postgres` bazasından icra olunur
        first_file = SQL_DIR / SQL_FILES[0]
        log.info(f"   ▶ {SQL_FILES[0]}")
        run_sql_file(first_file)
        log.info(f"   ✅ {DB_NAME} yaradıldı")

    # Qalan SQL faylları məhz hədəf bazada icra olunur
    log.info(f"\n📋 Schema/cədvəl/indeks/trigger/view yaradılır...")
    for sql_name in SQL_FILES[1:]:
        sql_file = SQL_DIR / sql_name
        if not sql_file.exists():
            log.warning(f"   ⚠️  {sql_name} tapılmadı")
            continue
        log.info(f"   ▶ {sql_name}")
        run_sql_file(sql_file, target_db=DB_NAME)

    log.info(f"\n✅ Baza tam hazırdır: {DB_NAME}")

    # Yoxlama
    conn = psycopg2.connect(dbname=DB_NAME, host=DB_HOST, port=DB_PORT,
                             user=DB_USER, password=DB_PASSWORD)
    cur = conn.cursor()
    cur.execute("""
        SELECT table_schema, COUNT(*) FROM information_schema.tables
        WHERE table_schema NOT IN ('pg_catalog','information_schema')
        GROUP BY table_schema ORDER BY 1
    """)
    log.info("\n📊 Schema xülasəsi:")
    for schema, cnt in cur.fetchall():
        log.info(f"   • {schema:12} {cnt} cədvəl/view")
    conn.close()

if __name__ == "__main__":
    main()
