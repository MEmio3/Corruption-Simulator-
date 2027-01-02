# Backend & Raw MySQL 8 Database Layer (`backend/`)

> **CSE370 Rule:** Beginner-friendly Python **Flask** + **MySQL 8** (`mysql-connector-python` only — **NO ORM**, no CORS middleware, no `dotenv`, no JavaScript in Admin Panel).

## How to Run Locally
1. Start MySQL (XAMPP) and ensure the `corruption_simulator` database is created from `schema_setup.sql`.
2. Install the 2 required packages:
   ```bash
   pip install -r backend/requirements.txt
   ```
3. Run the Flask server:
   ```bash
   python backend/app.py
   ```
   - Game API runs on `http://127.0.0.1:5000/api/...`
   - Web Admin Panel runs on `http://127.0.0.1:5000/admin` (Default Super Admin: `admin` / `admin123`)

## File Map (Simple 1-Line Summary of Every File)
- `database_connection.py` — Connects Python to local XAMPP MySQL (`corruption_simulator`) with raw SQL cursors.
- `app.py` — Main Flask server that registers our 5 Blueprint route files and serves `/api/health`.
- `demo_showcase_routes.py` — Direct Sign-Up, Login (with live Ban check), and 1-Laptop 5-Player Demo Match APIs.
- `game_lobby_routes.py` — Create/Join/Leave 5-player rooms, join codes, team balancing, and room rosters.
- `match_gameplay_routes.py` — Start cycles, live match state, actions, snitches, arrests, stashes/vaults, transfers, and daily events.
- `village_match_sql.py` — Reads and writes live 3D village match state (`GAME_MATCH`, `ROUND`, `PLAYS`, `TEAM`, `ACTS`, `JOINS`).
- `village_match_rules.py` — Plain Python rules engine for the 12-minute village match (construction, grants, heat bounties, warrants, jail).
- `profile_and_leaderboard_routes.py` — Player Profile stats, Career Match History, display name edit, match participants, and leaderboard.
- `admin_console_routes.py` + `templates/admin/` + `static/admin/` — Dark-themed Flask Admin Panel with Dashboard Reports, Player Search/Ban/Delete, Full 5-Player Match Reports, Ban Log, and 3-Tier Staff Accounts (`Super Admin`, `Admin`, `Moderator`).
