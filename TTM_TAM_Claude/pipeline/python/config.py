"""
TTM_TAM_Claude — Konfiqurasiya və ortaq köməkçilər
═════════════════════════════════════════════════════════
"""
import os
from pathlib import Path
from dotenv import load_dotenv

# Layihə kökü
PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
load_dotenv(PROJECT_ROOT / ".env")

# ─── Verilənlər bazası ───
DB_NAME     = os.getenv("DB_NAME",     "TTM_TAM_Claude")
DB_HOST     = os.getenv("DB_HOST",     "localhost")
DB_PORT     = int(os.getenv("DB_PORT", "5432"))
DB_USER     = os.getenv("DB_USER",     "royatalibova")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

# ─── Yollar ───
DATA_INPUT   = PROJECT_ROOT / "data" / "input"
DATA_CLEAN   = PROJECT_ROOT / "data" / "clean"
DATA_ARCHIVE = PROJECT_ROOT / "data" / "archive"
DATA_EXPORTS = PROJECT_ROOT / "data" / "exports"
SQL_DIR      = PROJECT_ROOT / "sql"
LOG_DIR      = PROJECT_ROOT / "logs"

for d in (DATA_INPUT, DATA_CLEAN, DATA_ARCHIVE, DATA_EXPORTS, LOG_DIR):
    d.mkdir(parents=True, exist_ok=True)

# ─── Excel fayl tipləri (avtomatik tanınma üçün) ───
FILE_PATTERNS = {
    "reyestr": [
        "reyestr", "Reyestr", "REYESTR",
        "Cədvəl_1", "Cedvel_1", "Cədvəl 1",
    ],
    "tabel": [
        "tabel", "Tabel", "TABEL",
        "Cədvəl_2", "Cedvel_2", "Cədvəl 2",
    ],
    "emek_haqqi": [
        "Əmək haqqı", "emek_haqqi", "Emek_haqqi",
        "Cədvəl_3", "Cedvel_3", "Cədvəl 3",
        "əmək_haqqı", "Əmək_haqqı_hesablanması",
        "Əmək h", "əmək h", "Emek h",
        "ƏH", "EH", "hesablanması",
    ],
}

# ─── Bağlantı parametrləri ───
def get_db_params():
    """psycopg2 üçün dict"""
    return dict(
        dbname=DB_NAME,
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASSWORD,
    )

def get_db_url(database=None):
    """SQLAlchemy/psql üçün URL"""
    db = database or DB_NAME
    pw = f":{DB_PASSWORD}" if DB_PASSWORD else ""
    return f"postgresql://{DB_USER}{pw}@{DB_HOST}:{DB_PORT}/{db}"

# ─── Loglama ───
import logging
from rich.logging import RichHandler

def get_logger(name="ttm"):
    logger = logging.getLogger(name)
    if not logger.handlers:
        logger.setLevel(logging.INFO)
        handler = RichHandler(rich_tracebacks=True, show_time=True)
        handler.setFormatter(logging.Formatter("%(message)s"))
        logger.addHandler(handler)
        # Fayla da yaz
        fh = logging.FileHandler(LOG_DIR / "pipeline.log", encoding="utf-8")
        fh.setFormatter(logging.Formatter("%(asctime)s | %(levelname)s | %(message)s"))
        logger.addHandler(fh)
    return logger
