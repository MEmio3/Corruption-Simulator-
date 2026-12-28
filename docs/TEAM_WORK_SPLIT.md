# Team Work Split & Git Workflow Guide — Corruption Simulator (Village Edition)

> **Course:** CSE370 Database Systems  
> **Repository:** `https://github.com/MEmio3/Corruption-Simulator-`  
> **Team:** **Maruf (`MEmio3`)** — Game Client, 3D World & Core Game SQL Lead · **Abrar** — Auth/Email OTP, Web Admin Console & Analytics SQL Lead

This project is split cleanly by **module and file boundary** so both teammates can work at full speed in parallel with **zero Git merge conflicts**, while giving **both** teammates strong raw-MySQL ownership for the CSE370 viva.

---

## 1. Branch Map (Read First!)

| Branch Name | Status / Purpose | Who Pushes Here |
| :--- | :--- | :--- |
| **`main`** | **Active Rebuild Branch** (Nadia Union Village Edition — Godot 4.7 + Flask + Raw MySQL 8). Always stays runnable. | Merged via Pull Request from feature branches |
| **`legacy-main-v1`** | Archived snapshot of the previous `main` version before the rebuild (preserved safely for reference). | **Read-only archive (do not delete)** |
| **`feature-abrar`** | Previous branch from the old v1 version (preserved untouched for reference). | **Preserved archive (do not delete)** |
| **`feature-maruf-game`** | Maruf's active branch for Godot 4.7 3D world, buildings, characters, gameplay, and Core Game/Match SQL. | **Maruf (`MEmio3`)** |
| **`feature-abrar-web-auth`** | Abrar's active branch (branched fresh from the **new `main`**) for Auth/SMTP OTP, Forgot Password, Web Admin Dashboard, and Moderation/Analytics SQL. | **Abrar** |

### Quick Git Commands for Abrar (Starting Fresh From New `main`)

```bash
git fetch origin
git checkout -b feature-abrar-web-auth origin/main
```

Whenever ready to sync or push for a Pull Request:

```bash
git pull --rebase origin main
git push -u origin feature-abrar-web-auth
```

---

## 2. Strict File & Module Ownership (Zero Merge Conflicts)

| Area / Files | Owner | Responsibility |
| :--- | :--- | :--- |
| **`godot_client/`**, **`assets/`**, **`maps/`** | **Maruf (`MEmio3`)** | 100% of 3D world, buildings, characters, shaders, gameplay loop, ENet multiplayer, Login/Lobby/HUD UI, and Godot `HTTPRequest` calls |
| **`backend/schema_setup.sql`** *(Core Game DDL)*, **`backend/game_lobby_routes.py`**, **`backend/match_sync_routes.py`** | **Maruf (`MEmio3`)** | Core 3NF Game Schema (`ROLE`, `GAME_MATCH`, `TEAM`, `JOINS`, `PROJECT`, `ROUND`, `PLAYS`, `ACTS`) + Lobby & 5-Checkpoint Match/Scoring SQL |
| **`backend/app.py`**, **`backend/database_connection.py`**, **`backend/email_service.py`**, **`backend/authentication_routes.py`** | **Abrar** | Flask bootstrap, MySQL 8 connection helper, Auth/Session SQL (`USER`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION`), 6-digit SMTP OTP, Welcome Email, and Forgot Password |
| **`backend/admin_console_routes.py`**, **`backend/templates/`**, **`backend/static/`**, **`backend/test_api_endpoints.py`** | **Abrar** | Standalone Web Admin & Moderator Console (`http://127.0.0.1:5000/admin`), Moderation/Notification SQL (`ADMIN`, `PLAYER_MODERATION`, `NOTIFICATION`), Analytics Read Queries, and API Smoke Tests |
| **`docs/`** | **Shared** | Master Bible (`CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md`), `coding_style_guide.md`, EER/3NF diagrams, and this guide |

> **Golden Rule:** Never touch each other's files. Both modules talk cleanly through the shared MySQL 8 schema (**Part XVI**) and REST JSON endpoints (**Part XVII**).

---

## 3. Non-Negotiable CSE370 Rules (Both Developers)

Read [`docs/coding_style_guide.md`](coding_style_guide.md) before writing code:
1. **MySQL 8.x ONLY — STRICTLY NO ORM!** Use raw SQL via `mysql-connector-python` with parameterized `%s` placeholders (no SQLAlchemy, no SQLite).
2. **Simple, Beginner-Friendly Code:** Flat readable functions, clear comments on every function and SQL query, and **full descriptive variable names** (no cryptic short forms like `usr`, `pwd`, `cnt`, `btn`, `vel`, `pos`).
3. **Strict Database Abstraction:** Never show SQL queries, table names, or raw database terms inside Godot UI or player-facing screens.

---

## 4. Maruf (`MEmio3`) — Complete Feature Ownership

### Part A: 3D Graphics, Village World & Core Game (`godot_client/`, `assets/`, `maps/`)
- [x] Master Documentation Bible + GTA Vice City architectural blueprints & minimaps
- [x] `380m × 230m` Nadia Union 3D Map (`Village_Map_corruption.tscn`): POM roads/courtyards, River Ichamati + 5 ponds + shoreline reeds/boulders, 3-ring dense short grass, clean vine-free & fruit-free village forest, Dawson Oaks lighting & color grading
- [x] **Building #1 (`Village Homestead` — Hybrid `9,668 tris`)** built in Blender & placed across all **11 residential pads** (`B25A–B25E` South Bari, `B26A–B26F` East Bari) with per-house rust variation & walkable veranda collisions
- [ ] Remaining modular 3D buildings (`Village Tea Stall`, `Haat Canopies`, `Chairman's Office`, `Clinic`, `Police Checkpost`, `Reporter Tent`, `5-Section Village Bridge`, `Construction Base`)
- [ ] Roadside props & drivable Vespa Scooter + all 5 playable 3D character models/animations
- [ ] Godot Login / Sign Up / 6-Digit OTP / Forgot Password / Lobby / HUD UI wired to Abrar's Flask Auth endpoints
- [ ] Full 15-Minute Match Loop (`3 Days × 4:40 + 1:00 Finale`), ENet Multiplayer, 5 Role Kits, Button Phone, Witness Stealth, Stashes, Heat/Raids, and Opening Day Cargo Truck Bridge Test

### Part B: Core Game & Match SQL (`backend/schema_setup.sql`, `game_lobby_routes.py`, `match_sync_routes.py`)
*(Reference: Master Doc **Part XVI** & **Part XVII Section 17.4**)*
- [ ] Own the master **3NF MySQL 8 DDL** (`backend/schema_setup.sql`) for all 11 core tables + 3 auth/moderation tables (agreeing on the exact column names with Abrar on Day 1 so both sides plug right into the same DB!)
- [ ] Implement **`backend/game_lobby_routes.py`** (`POST /api/game/lobby/create`, `/join`, `GET /api/game/leaderboard`, `/profile`)
- [ ] Implement **`backend/match_sync_routes.py`** — the **5-Checkpoint RAM-to-SQL Sync** (`POST /api/game/match/day-start`, `/log-action`, `/day-end`, `/finish` updating `GAME_MATCH`, `TEAM`, `JOINS`, `PROJECT`, `ROUND`, `PLAYS`, `ACTS`, and `PLAYER` career stats)

---

## 5. Abrar — Complete Feature Ownership (Independent & Conflict-Free)

All exact specs, SQL tables, mailer examples, and routes are documented in **Parts XV, XVI, and XVII** of [`docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md`](CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md). Abrar does **NOT** need Godot installed to build and test 100% of his work!

### Milestone A1 — Flask Server Setup, MySQL Connector & Sample Seed Data
- [ ] Create `backend/app.py` (Flask app entry point on `http://127.0.0.1:5000`), `backend/database_connection.py` (`mysql-connector-python`, reads `.env`, zero ORM), `backend/.env.example`, `backend/requirements.txt`, and `backend/README_BACKEND_SETUP.md`.
- [ ] Create a sample test-data seed script (`backend/seed_demo_data.sql`) inserting dummy users, finished matches, rounds, and scam actions so the Web Admin Console & Analytics charts can be tested immediately before Godot matches are live!

### Milestone A2 — Complete Authentication, 6-Digit SMTP Email OTP, Welcome Email & Forgot Password
*(Reference: Master Doc **Part XV**, Sections 15.2 & 15.3 — SQL tables: `USER`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION`)*
- [ ] Create `backend/email_service.py` using Python `smtplib` (with clean console print fallback if `.env` SMTP is empty during offline local testing):
  - 6-digit **Sign-Up Verification OTP** email (10-minute expiry, max 5 attempts)
  - **"Thank You for Creating an Account"** Welcome Email sent automatically after OTP verification succeeds
  - 6-digit **Forgot Password Reset OTP** email + password-updated confirmation email
- [ ] Create `backend/authentication_routes.py`:
  - `POST /api/auth/register-request-otp`
  - `POST /api/auth/register-verify-otp` (inserts `USER` + `PLAYER`, sends Welcome Email, returns session token)
  - `POST /api/auth/login` (verifies password hash, `is_email_verified`, and ban status; returns token + `is_admin`)
  - `POST /api/auth/forgot-password-request` & `POST /api/auth/forgot-password-confirm`
  - `POST /api/auth/logout`

### Milestone A3 — Standalone Web Admin & Moderator Console (`http://127.0.0.1:5000/admin`)
*(Reference: Master Doc **Part XVII**, Sections 17.1 – 17.4 — SQL tables: `ADMIN`, `PLAYER_MODERATION`, `NOTIFICATION`, plus read-only analytics joins on `USER`, `PLAYER`, `GAME_MATCH`, `PLAYS`, `ACTS`, `ROLE`)*
- [ ] Create `backend/admin_console_routes.py` + clean web pages in `backend/templates/` and `backend/static/` implementing all **7 Admin Modules**:
  1. **Overview & Live Matches Dashboard** (`GET /api/admin/overview` + one-click `POST /api/admin/matches/<id>/abort`)
  2. **All-Users Directory (View Everyone)** (`GET /api/admin/users` & `/users/<id>` + **Warn / Ban / Unban / Staff Note** via `POST /api/admin/users/<id>/moderate` writing to `PLAYER_MODERATION` & `NOTIFICATION`)
  3. **Top Players & All-Time Leaderboard**
  4. **Role Win-Rate Balance Analytics** (`GET /api/admin/analytics/roles` — SQL `GROUP BY` win-rate chart across all 5 roles)
  5. **Most-Used Scams & Economy Report** (`GET /api/admin/analytics/scams` — ranked scam attempts, success rates, total Taka moved)
  6. **Police Raids, Reporter Busts & Heat Audit Trail** (`GET /api/admin/analytics/raids`)
  7. **Role & Match Settings CRUD** (`POST /api/admin/roles` & `/settings` — restricted to `GAME_ADMIN` / `SUPER_ADMIN`)

### Milestone A4 — Automated REST API Verification Script
- [ ] Create `backend/test_api_endpoints.py` testing every auth, OTP, forgot-password, moderation, and analytics endpoint end-to-end so Maruf can plug Godot straight into `http://127.0.0.1:5000` with zero guesswork.

---

## 6. Three Clean Sync Checkpoints

1. **Sync 1 (Schema Freeze):** Maruf commits `backend/schema_setup.sql` (exact DDL from Master Doc Part XVI) to `main` → Abrar pulls it and runs it on MySQL 8.
2. **Sync 2 (Auth & OTP Ready):** Abrar merges `feature-abrar-web-auth` (Auth + Email OTP + Forgot Password + Flask bootstrap) → Maruf plugs Godot's Login/Signup/OTP/Forgot Password screens straight into `http://127.0.0.1:5000/api/auth/*` and adds `game_lobby_routes.py` + `match_sync_routes.py`.
3. **Sync 3 (Full CSE370 Demo & Viva):** Play a live match in Godot while opening Abrar's Web Admin Console (`http://127.0.0.1:5000/admin`) side-by-side showing real-time MySQL users, scams, raids, moderation actions, and role win-rate analytics!
