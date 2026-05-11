"""
═══════════════════════════════════════════════════════════
orchestrator.py
Bütün pipeline addımlarını avtomatik icra edir:
1. Excel → CSV
2. Baza yarat (yoxdursa)
3. CSV → PostgreSQL
4. Statistika hesabatı
═══════════════════════════════════════════════════════════

İstifadə:
    python orchestrator.py --year 2026 --month 4
    python orchestrator.py --year 2026 --month 4 --reset-db
"""
import sys
import time
import json
import argparse
import subprocess
from pathlib import Path
from datetime import datetime
import psycopg2

from config import (DATA_INPUT, DATA_CLEAN, DB_NAME, DB_HOST, DB_PORT,
                    DB_USER, DB_PASSWORD, get_logger)

log = get_logger("orchestrator")
SCRIPT_DIR = Path(__file__).parent

class Pipeline:
    def __init__(self, year: int, month: int, reset_db: bool = False):
        self.year     = year
        self.month    = month
        self.reset_db = reset_db
        self.period   = f"{year}_{month:02d}"
        self.results  = []
        self.run_id   = None
        self.donem_id = None

    def step(self, name: str, fn):
        """Addımı icra et və nəticəni qeyd et."""
        log.info(f"\n{'─'*60}\n▶  ADDIM: {name}\n{'─'*60}")
        t0 = time.time()
        status, error = "ok", None
        try:
            fn()
        except Exception as e:
            status, error = "xeta", str(e)
            log.error(f"❌ {name}: {e}")
            raise
        finally:
            mud = round(time.time() - t0, 2)
            self.results.append({
                "ad": name, "status": status, "muddet": mud, "xeta": error
            })
            log.info(f"⏱  {name}: {mud}s ({status})")

    def run_python(self, script: str, *extra):
        """Python script-i sub-process kimi çağır."""
        cmd = [sys.executable, str(SCRIPT_DIR / script),
               "--year", str(self.year), "--month", str(self.month)] + list(extra)
        result = subprocess.run(cmd, check=True)
        return result.returncode

    def run_excel_to_csv(self):
        self.run_python("01_excel_to_csv.py")

    def run_create_db(self):
        flag = "--drop" if self.reset_db else "--skip-if-exists"
        result = subprocess.run(
            [sys.executable, str(SCRIPT_DIR / "02_create_database.py"), flag],
            check=True
        )

    def run_load_data(self):
        self.run_python("03_load_to_postgres.py")

    def report_pipeline_run(self):
        """api.pipeline_run cədvəlində qeyd et."""
        try:
            conn = psycopg2.connect(dbname=DB_NAME, host=DB_HOST, port=DB_PORT,
                                     user=DB_USER, password=DB_PASSWORD)
            with conn:
                with conn.cursor() as cur:
                    cur.execute("SELECT period.donem_yarat_ve_ya_tap(%s, %s)",
                                (self.year, self.month))
                    self.donem_id = cur.fetchone()[0]

                    cur.execute("""
                        INSERT INTO api.pipeline_run
                            (donem_id, status, baslama, bitme, merheleler, istifadeci)
                        VALUES (%s, 'uğurlu', %s, NOW(), %s::jsonb, current_user)
                        RETURNING id, run_id
                    """, (self.donem_id, self.t_start, json.dumps(self.results, default=str, ensure_ascii=False)))
                    row = cur.fetchone()
                    log.info(f"\n📋 api.pipeline_run id={row[0]}, run_id={row[1]}")
            conn.close()
        except Exception as e:
            log.warning(f"⚠️  Pipeline run logu yazılmadı: {e}")

    def run(self):
        self.t_start = datetime.now()
        log.info(f"\n{'═'*60}")
        log.info(f"🚀 TTM_TAM_Claude PIPELINE")
        log.info(f"   Dövr: {self.year}-{self.month:02d}")
        log.info(f"   Reset DB: {self.reset_db}")
        log.info(f"   Başlama: {self.t_start:%Y-%m-%d %H:%M:%S}")
        log.info(f"{'═'*60}")

        # Addım 1: Excel → CSV
        self.step("Excel → CSV", self.run_excel_to_csv)

        # Addım 2: Baza yarat
        self.step("Baza yaradılması (schema/cədvəl/index/view/trigger)",
                  self.run_create_db)

        # Addım 3: Məlumatları yüklə
        self.step("CSV → PostgreSQL (məlumatların yüklənməsi)", self.run_load_data)

        # Addım 4: Pipeline icrasını qeyd et
        self.report_pipeline_run()

        # Yekun
        toplam = sum(r["muddet"] for r in self.results)
        log.info(f"\n{'═'*60}")
        log.info(f"✅ PIPELINE TAMAMLANDI")
        log.info(f"   Toplam müddət: {toplam:.1f}s")
        log.info(f"   Mərhələlər:")
        for r in self.results:
            ikon = "✅" if r["status"] == "ok" else "❌"
            log.info(f"   {ikon} {r['ad']:50} {r['muddet']:>6.2f}s")
        log.info(f"{'═'*60}\n")

def main():
    parser = argparse.ArgumentParser(description="TTM_TAM_Claude Pipeline Orchestrator")
    parser.add_argument("--year",  type=int, required=True)
    parser.add_argument("--month", type=int, required=True)
    parser.add_argument("--reset-db", action="store_true",
                        help="Bazanı tam silib yenidən yarat")
    args = parser.parse_args()

    pipeline = Pipeline(args.year, args.month, args.reset_db)
    pipeline.run()

if __name__ == "__main__":
    main()
