# CSE370 Official 13-Feature Split & Team Workflow — Corruption Simulator

> **Course:** CSE370 Database Systems (BRAC University)  
> **Source of Truth:** Updated Official 13 CSE370 Project Features in [`docs/PROJECT_FEATURES.md`](PROJECT_FEATURES.md) (superseding the outdated prototype draft in `docs/source_pdfs/01_project_features.pdf`) and [`CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md`](CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)  
> **Repository:** `https://github.com/MEmio3/Corruption-Simulator-`  
> **Strict Stack:** **MySQL 8.x ONLY** via `mysql-connector-python` (**STRICTLY NO ORM**, raw parameterized SQL, 3NF normalized schema)  
> **Team:** **Maruf (`MEmio3`)** & **Abrar**

> **CSE370 Rule:** Creating tables (`CREATE TABLE` DDL), seeding static data, or designing UI buttons/screens are **setup prerequisites — NOT counted as features**. Every one of the **13 official features** below is evaluated by the real MySQL queries, joins (`INNER JOIN`, `LEFT JOIN`, self-joins), aggregations (`GROUP BY`, `HAVING`, `SUM`, `AVG`, `COUNT`, `CASE WHEN`), subqueries, and atomic transactions it executes.

---

## 1. Branch Map & Zero-Conflict File Split

| Branch | Purpose | Owner |
| :--- | :--- | :--- |
| **`main`** | Active clean rebuild branch (always runnable). | Merge via PR |
| **`legacy-main-v1`** | Archived snapshot of previous v1 `main` (do not delete). | Read-only archive |
| **`feature-abrar`** | Previous v1 branch (do not delete). | Preserved archive |
| **`feature-maruf-game`** | Maruf's active branch: 100% of 3D Game/Graphics + Official Features **#4, #6, #7, #8, #9, #10, #11**. | **Maruf (`MEmio3`)** |
| **`feature-abrar-db-backend`** | Abrar's fresh branch off new `main`: Official Features **#1, #2, #3, #5, #12, #13** + Flask setup. | **Abrar** |

### Strict File Ownership (Zero Merge Conflicts)
- **Maruf (`MEmio3`) owns:**
  - All 3D game & graphical folders: `godot_client/`, `assets/`, `maps/`
  - Prerequisite schema DDL: `backend/schema_setup.sql`
  - Core gameplay SQL routes (`#4, #6, #7, #8, #9, #10, #11`): `backend/game_lobby_routes.py`, `backend/match_gameplay_routes.py`
- **Abrar owns:**
  - Prerequisite Flask & MySQL bootstrap: `backend/app.py`, `backend/database_connection.py`, `backend/.env.example`, `backend/seed_demo_data.sql`, `backend/test_api_endpoints.py`
  - Auth/OTP SQL routes (`#1`): `backend/email_service.py`, `backend/authentication_routes.py`
  - Profile & Leaderboard SQL routes (`#3, #12`): `backend/profile_and_leaderboard_routes.py`
  - Role & Notification SQL routes (`#5, #13`): `backend/role_and_notification_routes.py`
  - Admin Dashboard & Analytics SQL routes (`#2`): `backend/admin_console_routes.py`, `backend/templates/`, `backend/static/`

```bash
# Commands for Abrar to start cleanly from the new main:
git fetch origin
git checkout -b feature-abrar-db-backend origin/main
```

---

## 2. Shared Prerequisites *(Foundation Setup — NOT Counted as Features)*
- **Maruf:** Writes and freezes `backend/schema_setup.sql` (the 14 normalized 3NF tables + `PK`/`FK`/`UNIQUE`/`CHECK` constraints from **Part XVI**).
- **Abrar:** Sets up `backend/app.py`, `backend/database_connection.py` (`mysql-connector-python`, `.env.example`), and `backend/seed_demo_data.sql` so all queries can be tested immediately against real MySQL rows.

---

## 3. Official 13 CSE370 Project Features — Split 7 (Maruf) / 6 (Abrar)

### PART A — Maruf (`MEmio3`): **7 Core In-Game SQL Features (`#4, #6, #7, #8, #9, #10, #11`)** *(+ 100% of 3D Game/Graphics)*

| Official # | Official Feature (`PROJECT_FEATURES.md`) | Tables Touched | Database Heavy Lifting (Joins, Aggregations & Transactions) | File |
| :-: | :--- | :--- | :--- | :--- |
| **#4** | **Lobby & Match Management** | `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER` | Atomic create/join transaction enforcing mode (`SOLO_5P` / `TEAM_5V5`), team seat cap (`COUNT(*)` + `GROUP BY team_id`), and duplicate guard (`NOT EXISTS`); loads live lobby roster via **4-table `INNER JOIN` + `LEFT JOIN TEAM`** | `game_lobby_routes.py` |
| **#6** | **Round & State Tracking (15-Min / 3 Days)** | `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE` | Atomic Day-Start rollover (`0:00`, `4:40`, `9:20`) inserting `PROJECT`, `ROUND`, and 5× `PLAYS` rows; pulls prior day's carry-over cash & heat via **subquery / `INNER JOIN`** on previous `ROUND` + `PLAYS` joined with `ROLE` | `match_gameplay_routes.py` |
| **#7** | **Corruption Action Management** | `ACTS`, `PLAYS`, `ROLE`, `PLAYER` | Records every scam (`cost`, `reward`, `heat_delta`) into `ACTS` while atomically updating `PLAYS`; aggregates per-match scam history via **`INNER JOIN` + `GROUP BY action_type`** | `match_gameplay_routes.py` |
| **#8** | **Heat, Raid & Arrest Tracking** | `PLAYS`, `ACTS`, `PLAYER`, `GAME_MATCH` | Atomic raid/bust transaction on Unfair-Cut Police Raids, Reporter Busts, or `85%+` arrest warrants: confiscates unhidden `pocket_cash`, computes Heat tiers via `CASE WHEN`, logs bust into `ACTS`, and summarizes player raids via **`INNER JOIN` + `COUNT()` + `SUM(cash_delta)`** | `match_gameplay_routes.py` |
| **#9** | **Money Laundering & Hidden Stashes / Assets** | `PLAYS`, `TEAM`, `ACTS`, `ROUND` | Atomic balance transfer moving `pocket_cash` → `hidden_cash` (stashes) or `TEAM.vault_cash` (deducting `10%` VIP Pond laundering fee) with server-side `pocket_cash >= amount` validation; totals secured vs. exposed wealth per team via **`INNER JOIN` + `GROUP BY team_id` + `SUM()`** | `match_gameplay_routes.py` |
| **#10** | **Player Interaction (Backstabbing)** | `ACTS`, `PLAYS`, `PLAYER`, `ROLE` | Records cash bribes, whistleblowing/Police snitches, Burner SIM leaks, Scapegoat framing, and betrayals with `initiator_id` + `target_id`; queries chronological match scandal feed via **`INNER JOIN` on `initiator_id` + self-referencing `LEFT JOIN` on nullable `target_id`** | `match_gameplay_routes.py` |
| **#11** | **Random Event Management** | `ROUND`, `GAME_MATCH` | Rolls one Daily Bulletin event each morning (Monsoon, Haat Day, Onion Crisis, Flu Surge, Surprise Audit, VIP Tour, Festival), persists `ROUND.daily_event`, and queries active/historical event modifiers joined to `GAME_MATCH` | `match_gameplay_routes.py` |

*(Maruf also owns 100% of `godot_client/`, `assets/`, and `maps/`, triggering all gameplay endpoints via clean JSON `HTTPRequest` calls with strict DB abstraction.)*

---

### PART B — Abrar: **6 Account, Profile, Role, Scoring, Notification & Admin Features (`#1, #2, #3, #5, #12, #13`)** *(Zero Godot Needed)*

| Official # | Official Feature (`PROJECT_FEATURES.md`) | Tables Touched | Database Heavy Lifting (Joins, Aggregations & Transactions) | File |
| :-: | :--- | :--- | :--- | :--- |
| **#1** | **User Login, Registration, Email OTP, Welcome Email & Forgot Password** | `USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION`, `PLAYER_MODERATION` | Duplicate check (`EXISTS`), timed 6-digit SMTP OTP + attempt counter; **4-table atomic signup transaction** (`is_used = TRUE` → `INSERT USER` → `INSERT PLAYER` → `INSERT PLAYER_SESSION`) + Welcome Email; Forgot-Password reset + **`DELETE FROM PLAYER_SESSION`** revocation; **3-table `LEFT JOIN` RBAC Login + correlated active-ban subquery** | `email_service.py`, `authentication_routes.py` |
| **#2** | **Admin Dashboard & Reports (Standalone Web Console)** | `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `ROUND`, `JOINS`, `PLAYS`, `ACTS`, `ROLE`, `PLAYER_MODERATION` | **All-Users Directory** (`LEFT JOIN` + `GROUP BY user_id` + `COALESCE` so 0-match users appear) + **4-step atomic Warn/Ban/Unban**; **Role Win-Rate Report** (**4-table `LEFT JOIN`/`INNER JOIN`** + `GROUP BY role_name` + `SUM(CASE WHEN final_rank = 1 ...)`), **Most-Used Scams Report** (`GROUP BY action_type` + `SUM`, `AVG`, `HAVING`), **Raids & Arrests Audit** (`INNER`+`LEFT JOIN`), and **Live Match Monitor + Force-Abort** | `admin_console_routes.py`, `templates/`, `static/` |
| **#3** | **Player Profile Management** | `USER`, `PLAYER`, `JOINS`, `GAME_MATCH`, `PLAYS`, `ROLE`, `TEAM` | Read/update player profile (`display_name`, titles) and load full career match history, total wins & win % via a **5-table `INNER JOIN` + `LEFT JOIN TEAM`** (`PLAYER` → `JOINS` → `GAME_MATCH` → `PLAYS` → `ROLE` + `TEAM`) | `profile_and_leaderboard_routes.py` |
| **#5** | **Role Management** | `ROLE`, `PLAYS`, `ADMIN`, `GAME_MATCH` | RBAC-guarded `INSERT / UPDATE / DELETE / SELECT` CRUD on `ROLE` + secret non-duplicate role assignment transaction assigning distinct active roles from `ROLE` to all participants of a `match_id` | `role_and_notification_routes.py` |
| **#12** | **Scoring & Leaderboard** | `ROUND`, `JOINS`, `PLAYS`, `PLAYER`, `TEAM`, `USER` | Atomic match-finish `COMMIT` storing `ROUND.outcome` (Opening Day Bridge Test), aggregating 3-day `PLAYS` via `SUM()` into `JOINS.final_score` & `final_rank`, updating `PLAYER.matches_played` & `total_wins`; serves **All-Time Leaderboard** (`USER` `INNER JOIN` `PLAYER` `LEFT JOIN` `JOINS` + `GROUP BY player_id` + `AVG()`, `MAX()`, `ORDER BY`) | `profile_and_leaderboard_routes.py` |
| **#13** | **Notifications** | `NOTIFICATION`, `USER`, `JOINS`, `GAME_MATCH` | Fetches unread alerts (`WHERE user_id = %s AND is_read = FALSE ORDER BY created_at DESC`), marks notifications read (`UPDATE`), and performs batch alerts for lobby invites, raids, staff warnings & match aborts via **`INSERT INTO NOTIFICATION (...) SELECT ... FROM JOINS WHERE match_id = %s`** | `role_and_notification_routes.py` |

---

## 4. Strict Coding & SQL Standards (Both Developers)
1. **Raw MySQL 8 ONLY (`mysql-connector-python`) — ZERO ORM.**
2. **Parameterized `%s` placeholders everywhere** (zero SQL injection).
3. **Full descriptive variable names + comments explaining every SQL query** (`docs/coding_style_guide.md`).
4. **Never commit `.env` secrets** — only commit `.env.example`.

## 5. Sync Checkpoints
1. **Sync 1 (Schema Freeze):** Maruf commits `backend/schema_setup.sql` to `main`.
2. **Sync 2 (Parallel Build):** Abrar implements Features **#1, #2, #3, #5, #12, #13** on `feature-abrar-db-backend` (testing with `seed_demo_data.sql` + `test_api_endpoints.py`) while Maruf builds Godot + Features **#4, #6, #7, #8, #9, #10, #11** on `feature-maruf-game`.
3. **Sync 3 (Final CSE370 Viva):** Merge both branches into `main` and demo all **13 official features** running end-to-end on live MySQL 8!
