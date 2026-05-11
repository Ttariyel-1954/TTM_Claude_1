# ════════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Cross-Platform Helpers (R)
#  
#  Bu fayl Windows və Mac-də eyni davranış üçün istifadə olunur.
#  Launcher/app.R, Offline_Agent/app.R, Online_Agent/app.R
#  bunu source('cross_platform.R') ilə yükləyir.
# ════════════════════════════════════════════════════════════════

# ── Platforma aşkar ────────────────────────────────────────────────────
PLATFORM <- if (.Platform$OS.type == "windows") "windows" else "unix"

# ── Layihə qovluğu ─────────────────────────────────────────────────────
get_project_root <- function() {
  # Layihə qovluğu Desktop-dadır
  desktop <- if (PLATFORM == "windows") {
    file.path(Sys.getenv("USERPROFILE"), "Desktop")
  } else {
    file.path(Sys.getenv("HOME"), "Desktop")
  }
  file.path(desktop, "TTM_Claude_1")
}

# ── PostgreSQL yoxla ───────────────────────────────────────────────────
check_postgres <- function() {
  if (PLATFORM == "windows") {
    # Windows servisi yoxla
    res <- system2("powershell", 
                   args = c("-Command", "(Get-Service | Where-Object {$_.Name -like 'postgresql*'} | Select-Object -First 1).Status"),
                   stdout = TRUE, stderr = FALSE)
    return(any(grepl("Running", res)))
  } else {
    # Unix: pg_isready
    res <- suppressWarnings(system("pg_isready -q", ignore.stderr = TRUE))
    return(res == 0)
  }
}

start_postgres <- function() {
  if (PLATFORM == "windows") {
    system2("powershell", 
            args = c("-Command", "Start-Service -Name (Get-Service | Where-Object {$_.Name -like 'postgresql*'} | Select-Object -First 1).Name"),
            wait = TRUE)
  } else {
    system("brew services start postgresql@17", 
           ignore.stdout = TRUE, ignore.stderr = TRUE)
  }
  Sys.sleep(2)
  check_postgres()
}

stop_postgres <- function() {
  if (PLATFORM == "windows") {
    system2("powershell", 
            args = c("-Command", "Stop-Service -Name (Get-Service | Where-Object {$_.Name -like 'postgresql*'} | Select-Object -First 1).Name"),
            wait = TRUE)
  } else {
    system("brew services stop postgresql@17", 
           ignore.stdout = TRUE, ignore.stderr = TRUE)
  }
  Sys.sleep(1)
  !check_postgres()
}

# ── Database yoxla ─────────────────────────────────────────────────────
check_database <- function(db_name = "TTM_TAM_Claude", db_user = NULL) {
  if (!check_postgres()) return(FALSE)
  
  if (is.null(db_user)) {
    db_user <- if (PLATFORM == "windows") "postgres" else Sys.info()[["user"]]
  }
  
  if (PLATFORM == "windows") {
    Sys.setenv(PGPASSWORD = "postgres")
    cmd <- sprintf('psql -U %s -tAc "SELECT 1 FROM pg_database WHERE datname=\'%s\'"', 
                   db_user, db_name)
    res <- suppressWarnings(system(cmd, intern = TRUE, ignore.stderr = TRUE))
    return(length(res) > 0 && res[1] == "1")
  } else {
    cmd <- sprintf("psql -lqt -U %s 2>/dev/null | cut -d \\| -f 1 | grep -qw %s",
                   db_user, db_name)
    return(system(cmd, ignore.stdout = TRUE, ignore.stderr = TRUE) == 0)
  }
}

# ── Port yoxla ─────────────────────────────────────────────────────────
check_port <- function(port) {
  if (PLATFORM == "windows") {
    cmd <- sprintf('powershell -Command "(netstat -ano | Select-String \':%d \' | Measure-Object).Count"', port)
    res <- suppressWarnings(system(cmd, intern = TRUE, ignore.stderr = TRUE))
    return(length(res) > 0 && as.numeric(res[1]) > 0)
  } else {
    cmd <- sprintf("lsof -ti:%d 2>/dev/null | head -1", port)
    res <- suppressWarnings(system(cmd, intern = TRUE))
    return(length(res) > 0 && nzchar(res[1]))
  }
}

# ── Port boşalt (proses öldür) ─────────────────────────────────────────
stop_port <- function(port) {
  if (PLATFORM == "windows") {
    cmd <- sprintf('powershell -Command "Get-NetTCPConnection -LocalPort %d -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }"', port)
    system(cmd, ignore.stdout = TRUE, ignore.stderr = TRUE)
  } else {
    cmd <- sprintf("lsof -ti:%d | xargs kill -9 2>/dev/null", port)
    system(cmd, ignore.stdout = TRUE, ignore.stderr = TRUE)
  }
  Sys.sleep(1)
  !check_port(port)
}

# ── Tətbiq başlat ──────────────────────────────────────────────────────
start_app <- function(app_dir, port, log_name) {
  app_dir <- normalizePath(app_dir, mustWork = FALSE)
  
  if (PLATFORM == "windows") {
    # Windows: start_*.bat istifadə et
    bat_file <- switch(log_name,
                      "offline" = "start_offline.bat",
                      "online"  = "start_online.bat",
                      "launcher"= "start_launcher.bat",
                      NULL)
    
    if (is.null(bat_file)) {
      return(list(ok = FALSE, msg = sprintf("Tanınmayan: %s", log_name)))
    }
    
    bat_path <- file.path(get_project_root(), "start", bat_file)
    if (!file.exists(bat_path)) {
      return(list(ok = FALSE, msg = sprintf("BAT tapılmadı: %s", bat_path)))
    }
    
    # Yeni terminal pəncərəsində aç (Windows-də mümkün)
    cmd <- sprintf('start "" cmd /c "%s"', bat_path)
    shell(cmd, wait = FALSE)
    
  } else {
    # Mac/Linux: start.sh
    start_script <- file.path(app_dir, "start.sh")
    if (!file.exists(start_script)) {
      return(list(ok = FALSE, msg = sprintf("start.sh tapılmadı: %s", app_dir)))
    }
    log_path <- sprintf("/tmp/ttm_%s.log", log_name)
    cmd <- sprintf("nohup bash %s > %s 2>&1",
                   shQuote(start_script), log_path)
    system(cmd, wait = FALSE)
  }
  
  Sys.sleep(3)
  list(ok = TRUE)
}

# ── Brauzer aç ─────────────────────────────────────────────────────────
open_browser <- function(url) {
  if (PLATFORM == "windows") {
    shell(sprintf('start "" "%s"', url), wait = FALSE)
  } else {
    system(sprintf("open %s", shQuote(url)), wait = FALSE)
  }
}

# ── Finder/Explorer-də aç ──────────────────────────────────────────────
open_folder <- function(path) {
  path <- normalizePath(path, mustWork = FALSE)
  if (PLATFORM == "windows") {
    shell(sprintf('explorer "%s"', path), wait = FALSE)
  } else {
    system(sprintf("open %s", shQuote(path)), wait = FALSE)
  }
}

# ── Pipeline çağırışı (background) ─────────────────────────────────────
run_pipeline <- function(year, month, project_root = NULL) {
  if (is.null(project_root)) project_root <- get_project_root()
  
  dashboard_dir <- file.path(project_root, "TTM_TAM_Claude")
  log_file <- sprintf("ttm_import_%d_%02d.log", year, month)
  log_path <- if (PLATFORM == "windows") {
    file.path(Sys.getenv("TEMP"), log_file)
  } else {
    file.path("/tmp", log_file)
  }
  
  if (PLATFORM == "windows") {
    # Windows: yeni cmd pəncərəsi
    cmd <- sprintf(
      'start "TTM Import" cmd /c "cd /d "%s" && python pipeline\\python\\orchestrator.py --year %d --month %d > "%s" 2>&1"',
      dashboard_dir, year, month, log_path
    )
    shell(cmd, wait = FALSE)
  } else {
    # Mac: nohup background
    cmd <- sprintf(
      "cd %s && nohup python3 pipeline/python/orchestrator.py --year %d --month %d > %s 2>&1",
      shQuote(dashboard_dir), year, month, log_path
    )
    system(cmd, wait = FALSE)
  }
  
  list(ok = TRUE, log = log_path)
}

# ── PostgreSQL bin path ────────────────────────────────────────────────
get_psql_path <- function() {
  if (PLATFORM == "windows") {
    # Windows-də psql adətən PATH-da olur
    "psql"
  } else {
    "psql"
  }
}

# ── DB user ────────────────────────────────────────────────────────────
get_db_user <- function() {
  if (PLATFORM == "windows") "postgres" else Sys.info()[["user"]]
}

# ── Mesaj ──────────────────────────────────────────────────────────────
message(sprintf("✓ Cross-platform helpers yükləndi (platforma: %s)", PLATFORM))
