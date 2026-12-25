"""Start a private course database on this PC without installing a Windows service."""
import os
import secrets
import subprocess
import time
from pathlib import Path
import mysql.connector as mysql_connector

base = Path(__file__).resolve().parent.parent
folder = base / ".accounts"
folder.mkdir(exist_ok=True)
data = folder / "data"
password = folder / "password"
def find_mysql_home():
    if os.environ.get("MYSQL_HOME"):
        return Path(os.environ["MYSQL_HOME"])
    candidates = [
        Path("E:/mysql-8.4.4-winx64"),
        Path.home() / "AppData/Local/Temp/csc370-test/mysql-8.4.4-winx64",
    ]
    for path in candidates:
        if (path / "bin/mysqld.exe").exists():
            return path
    return candidates[0]

mysql = find_mysql_home()
server = mysql / "bin/mysqld.exe"
if not server.exists():
    raise SystemExit("Set MYSQL_HOME to the MySQL 8.4 folder containing bin/mysqld.exe.")
options = [str(server), "--no-defaults", "--basedir=" + str(mysql), "--datadir=" + str(data)]
if not data.exists():
    password.write_text(secrets.token_hex(32))
    subprocess.run(options + ["--initialize-insecure"], check=True)
key = password.read_text().strip()
player_key = (folder / "app_password")
if not player_key.exists():
    player_key.write_text(secrets.token_hex(32))
setup = folder / "first.sql"
first = not (folder / "ready").exists()
if first:
    setup.write_text("ALTER USER 'root'@'localhost' IDENTIFIED BY '" + key + "';\n"
                     "CREATE DATABASE IF NOT EXISTS corruption;\n"
                     "CREATE USER IF NOT EXISTS 'village'@'localhost' IDENTIFIED BY '" + player_key.read_text() + "';\n"
                     "GRANT SELECT, INSERT, UPDATE ON corruption.* TO 'village'@'localhost';\n")
    options.append("--init-file=" + str(setup))
process = subprocess.Popen(options + ["--port=33470", "--bind-address=127.0.0.1", "--mysqlx=OFF"])
try:
    for i in range(60):
        if process.poll() is not None:
            raise SystemExit("Could not start MySQL. Check .accounts/data for the log.")
        try:
            connection = mysql_connector.connect(user="root", password=key, host="127.0.0.1", port=33470, database="corruption")
            break
        except mysql_connector.Error:
            time.sleep(0.5)
    else:
        raise SystemExit("MySQL startup timed out.")
    cursor = connection.cursor()
    if first:
        for name in ["Accounts.sql"]:
            sql = (base / "Database" / name).read_text(encoding="utf8")
            for statement in sql.split(";"):
                if statement.strip():
                    cursor.execute(statement)
        connection.commit()
        setup.unlink()
        (folder / "ready").touch()
    # Non-destructive additive setup: ensure UPDATE privilege and 3NF gameplay tables exist
    cursor.execute("GRANT SELECT, INSERT, UPDATE ON corruption.* TO 'village'@'localhost'")
    game_sql_path = base / "Database" / "GameTables.sql"
    if game_sql_path.exists():
        sql_text = game_sql_path.read_text(encoding="utf8")
        for statement in sql_text.split(";"):
            clean = "\n".join(line for line in statement.splitlines() if not line.strip().startswith("--")).strip()
            if clean:
                cursor.execute(clean)
    connection.commit()
    connection.close()
    os.environ["GAME_DB_PASSWORD"] = player_key.read_text()
    from auth import app
    app.run(host="127.0.0.1", port=33700, threaded=False)
finally:
    if process.poll() is None:
        shutdown = mysql_connector.connect(user="root", password=key, host="127.0.0.1", port=33470)
        shutdown.cursor().execute("SHUTDOWN")
        process.wait(timeout=20)


