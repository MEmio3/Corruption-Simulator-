# Backend, MySQL 8 Database & Web Admin Console (`backend/`)

> **Stack:** Python `Flask` + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM!)** + SMTP Email OTP + Standalone Web Admin Console (`/admin`)

## Ownership Split Inside `backend/` (Zero Merge Conflicts)
See [`../docs/TEAM_WORK_SPLIT.md`](../docs/TEAM_WORK_SPLIT.md) for the full guide:
- **Maruf (`MEmio3`) owns:** `schema_setup.sql` (Master 3NF DDL), `game_lobby_routes.py` (Lobby/Leaderboard/Profile SQL), and `match_sync_routes.py` (5-Checkpoint Match & Action SQL).
- **Abrar owns:** `app.py`, `database_connection.py`, `email_service.py` (6-digit OTP + Welcome Email + Forgot Password), `authentication_routes.py` (`/api/auth/*`), `admin_console_routes.py` + `templates/` + `static/` (7-module Standalone Web Admin Console at `/admin` + Moderation/Analytics SQL), `seed_demo_data.sql`, and `test_api_endpoints.py`.

## Reference Docs
- **Parts XV, XVI, and XVII** of [`../docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md`](../docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)
- [`../docs/coding_style_guide.md`](../docs/coding_style_guide.md) (strict raw MySQL, no ORM, full descriptive variable names, comments on everything, never commit `.env`)
