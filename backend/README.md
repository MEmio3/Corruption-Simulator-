# Backend & Raw MySQL 8 Database Layer (`backend/`)

> **CSE370 Rule:** Python `Flask` + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM)**. Maps 1-to-1 to the **13 updated CSE370 database features** in [`../docs/PROJECT_FEATURES.md`](../docs/PROJECT_FEATURES.md).

## Official 13-Feature File Ownership Split (`docs/TEAM_WORK_SPLIT.md`)
- **Shared Prerequisites (Setup — Not Counted as Features):**
  - `schema_setup.sql` (Maruf — frozen 14-table 3NF DDL)
  - `app.py`, `database_connection.py`, `.env.example`, `seed_demo_data.sql`, `test_api_endpoints.py` (Abrar)
- **Maruf (`MEmio3`) — Official Features `#4, #6, #7, #8, #9, #10, #11` (7 Core In-Game SQL Features):**
  - `game_lobby_routes.py` — **#4** Lobby & Match Management (`INNER JOIN` + `LEFT JOIN TEAM` + `COUNT`/`GROUP BY`)
  - `match_gameplay_routes.py` — **#6** 15-Min Round & State Tracking, **#7** Corruption Action Management, **#8** Heat/Raid/Arrest Tracking (`CASE WHEN`), **#9** Money Laundering & Stash/Vault Transfers (`SUM()`), **#10** Player Interaction & Backstabbing (self-referencing `LEFT JOIN`), **#11** Random Daily Events
- **Abrar — Official Features `#1, #2, #3, #5, #12, #13` (6 Account, Profile, Role, Scoring, Notification & Admin Features):**
  - `email_service.py` & `authentication_routes.py` — **#1** Login, Registration, 6-Digit Email OTP, Welcome Email, Forgot Password (`DELETE` session revocation + RBAC `LEFT JOIN` + active ban check)
  - `admin_console_routes.py` + `templates/` + `static/` — **#2** Admin Dashboard, All-Users `LEFT JOIN`/`GROUP BY` Directory, Transactional Warn/Ban/Unban, Role Win-Rate / Scam Economy / Raid Audit Multi-Table Analytics & Live Match Abort
  - `profile_and_leaderboard_routes.py` — **#3** Player Profile Management (**5-table `JOIN` + `LEFT JOIN TEAM`**) & **#12** Scoring & All-Time Leaderboard (`SUM`/`AVG`/`MAX`/`GROUP BY`)
  - `role_and_notification_routes.py` — **#5** Role Management (CRUD + secret match role assignment) & **#13** Notifications (`INSERT ... SELECT` batch dispatch + unread feed)
