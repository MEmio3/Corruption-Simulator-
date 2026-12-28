# Backend & Raw MySQL 8 Database Layer (`backend/`)

> **CSE370 Rule:** Python `Flask` + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM)**. Every feature is backed by clean, commented raw SQL queries, joins, aggregations, and atomic transactions.

## Database Feature Ownership Split (`docs/TEAM_WORK_SPLIT.md`)
- **Maruf (`MEmio3`) — Core Match, Economy & Scoring SQL (Features F1–F6):**
  - `schema_setup.sql` — Master 14-table 3NF DDL (`PK`, `FK`, `UNIQUE`, `CHECK`, `ROLE` seed)
  - `game_lobby_routes.py` — Lobby/Team `INNER JOIN` + `LEFT JOIN`, Player Career Profile & All-Time Leaderboard
  - `match_sync_routes.py` — 3-Day Lifecycle, `ACTS` Self-Referencing `LEFT JOIN` Ledger, Stash/Vault Transactions, Opening Day Ranking & Rollup
- **Abrar — Auth/OTP, Moderation, RBAC & Analytics SQL (Features A1–A6):**
  - `app.py`, `database_connection.py`, `.env.example`, `seed_demo_data.sql`, `test_api_endpoints.py`
  - `email_service.py` & `authentication_routes.py` — Atomic Email OTP Signup, Welcome Email, Forgot Password + Session Revocation, RBAC `LEFT JOIN` Login + Ban Check
  - `admin_console_routes.py` + `templates/` + `static/` — All-Users `LEFT JOIN` Directory, Transactional Warn/Ban/Unban + Notification, Role Win-Rate / Scam Economy / Raid Audit Multi-Table `JOIN` + `GROUP BY` Analytics, Live Match Abort & Role CRUD
