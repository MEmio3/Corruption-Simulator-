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
| **#4** | **Lobby & Match Management** | `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER` | Atomic create/join transaction enforcing single-village mode (`PRIVATE_ROOM` / `PUBLIC_RANDOM`, up to 5 seats), initializing `team_no=1` (`Corruption Syndicate`) & `team_no=2` (`Village Authorities`), seat cap (`COUNT(*)` + `GROUP BY team_no`), and duplicate guard (`NOT EXISTS`); loads live roster via **4-table `INNER JOIN` + `LEFT JOIN TEAM`** | `game_lobby_routes.py` |
| **#6** | **Quota Cycle & State Tracking (15-Min / 3 Cycles)** | `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE` | Atomic Cycle-Start rollover (`0:00`, `4:30`, `9:00` — Bridge → Road → Clinic) inserting `PROJECT`, `ROUND`, and 5× `PLAYS` rows; pulls prior cycle's carry-over cash, heat & evidence via **subquery / `INNER JOIN`** on previous `ROUND` + `PLAYS` joined with `ROLE` | `match_gameplay_routes.py` |
| **#7** | **Corruption Action Management** | `ACTS`, `PLAYS`, `ROLE`, `PLAYER` | Records every circular-economy action (bKash skims, Middleman Bamboo, Magnet scams, Shop Buyouts, `চাঁদা`, `ঘুষ`, Ferry tickets, Red-Outline photo busts) into `ACTS` while atomically updating `PLAYS`; aggregates per-match history via **`INNER JOIN` + `GROUP BY action_type`** | `match_gameplay_routes.py` |
| **#8** | **Heat, Police Arrests, 10 s Chase & Repeat Offenders** | `PLAYS`, `ACTS`, `PLAYER`, `GAME_MATCH` | Atomic arrest/bust transaction for `Heat ≥ 40` Thana Jail (`25/40/55 s`), `10 s` Pistol Chase takedowns, and Reporter Breaking News busts: runs **Repeat-Offender `SELECT COUNT(*)`** on `ACTS`, confiscates `45%/70%/100%` `pocket_cash`, computes Heat tiers via `CASE WHEN`, and summarizes busts via **`INNER JOIN` + `COUNT()` + `SUM(amount)`** | `match_gameplay_routes.py` |
| **#9** | **Syndicate Quota Vault & Hidden Stashes (`10%` Fee)** | `PLAYS`, `TEAM`, `ACTS`, `ROUND` | Atomic balance transfer moving `pocket_cash` → `hidden_cash` (stashes) or `TEAM.vault_cash` (`team_no=1` Syndicate Quota Vault, deducting `10%` laundering fee; no `B03` Pond mission!) with server-side `pocket_cash >= amount` check; compares Syndicate vs. Authorities wealth via **`INNER JOIN` + `GROUP BY team_no` + `SUM()`** | `match_gameplay_routes.py` |
| **#10** | **Player Interaction, Bribes & Leak Snaps** | `ACTS`, `PLAYS`, `PLAYER`, `ROLE` | Records opening `20 s` bKash skims, Contractor→Wholesaler Middleman Bamboo rotation, `B16` Bazaar Tax, Police `ঘুষ` bribes, and Wholesaler `[T]` Red-Outlined Leak Photos (`initiator_id` + `target_id`); queries chronological match scandal feed via **dual self-referencing `JOIN`** on `PLAYER` | `match_gameplay_routes.py` |
| **#11** | **Random Cycle Event Management** | `ROUND`, `GAME_MATCH` | Rolls one non-repeating Daily Bulletin event each cycle (`Calm Morning`, `Haat Monsoon`, `Onion Shortage`, `Surprise Audit`, `Ministerial Visit`, `Festival Day`), persists `ROUND.daily_event`, and queries active/historical event modifiers joined to `GAME_MATCH` | `match_gameplay_routes.py` |

*(Maruf also owns 100% of `godot_client/`, `assets/`, and `maps/`, triggering all gameplay endpoints via clean JSON `HTTPRequest` calls with strict DB abstraction.)*

---

### PART B — Abrar: **6 Account, Profile, Role, Scoring, Notification & Admin Features (`#1, #2, #3, #5, #12, #13`)** *(Zero Godot Needed)*

| Official # | Official Feature (`PROJECT_FEATURES.md`) | Tables Touched | Database Heavy Lifting (Joins, Aggregations & Transactions) | File |
| :-: | :--- | :--- | :--- | :--- |
| **#1** | **User Login, Registration, Email OTP, Welcome Email & Forgot Password** | `USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_MODERATION` | Duplicate check (`EXISTS`), timed 6-digit SMTP OTP + `attempt_count` guard; **3-table atomic signup transaction** (`is_used = TRUE` → `INSERT USER` → `INSERT PLAYER`) + Welcome Email; Forgot-Password reset (`purpose='PASSWORD_RESET'`); **3-table `LEFT JOIN` RBAC Login** checking latest `PLAYER_MODERATION.account_status != 'Banned'` | `email_service.py`, `authentication_routes.py` |
| **#2** | **Standalone Web Admin & Moderator Console (`http://127.0.0.1:5000/admin` — HTML/CSS/JS)** | `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `ROUND`, `JOINS`, `PLAYS`, `ACTS`, `ROLE`, `PLAYER_MODERATION`, `NOTIFICATION` | **Web-Only Staff Portal** (`403` for regular players; RBAC: `MODERATOR` / `GAME_ADMIN` / `SUPER_ADMIN`): (1) **Live Match Monitor + Force-Abort** (`PRIVATE_ROOM` vs `PUBLIC_RANDOM`, `MAX(round_no)`, `COUNT(user_id)`); (2) **All-Users Directory & Dossier** (`LEFT JOIN` + `GROUP BY user_id` + `COALESCE` so 0-match users appear); (3) **Atomic Warn/Ban/Unban** (`INSERT PLAYER_MODERATION` + `INSERT NOTIFICATION`); (4) **Leaderboard View**; (5) **Role Win-Rate Chart** (5 roles incl. `Police Officer (Thana OC)`); (6) **Most-Used Scams Report** (`SUM(amount)`, `AVG(heat_delta)`, `HAVING`); (7) **Raids/Arrests Audit Trail + Role/Event/Grant-Bound Settings** | `admin_console_routes.py`, `templates/admin_dashboard.html`, `static/` |
| **#3** | **Player Profile Management** | `USER`, `PLAYER`, `JOINS`, `GAME_MATCH`, `PLAYS`, `ROLE`, `TEAM` | Read/update `PLAYER.display_name` (`WHERE user_id = %s`) and load career match history, total wins & win % via a **5-table `INNER JOIN` + `LEFT JOIN TEAM`** (`PLAYER` → `JOINS` → `GAME_MATCH` → `PLAYS` → `ROLE` + `TEAM`) | `profile_and_leaderboard_routes.py` |
| **#5** | **Role Management** | `ROLE`, `PLAYS`, `ADMIN`, `GAME_MATCH` | RBAC-guarded `INSERT / UPDATE / DELETE / SELECT` CRUD on `ROLE` (`Politician`, `Construction Worker`, `Wholesaler`, **`Police Officer (Thana OC)`**, `News Reporter`) + secret non-duplicate role & `team_no` assignment transaction for a `match_id` | `role_and_notification_routes.py` |
| **#12** | **Scoring & Clean Leaderboard** | `ROUND`, `JOINS`, `PLAYS`, `PLAYER`, `TEAM`, `USER` | Atomic match-finish `COMMIT` storing `ROUND.outcome` (4-Stage Cargo Truck Bridge Test), aggregating 3-cycle `PLAYS` via `SUM()` into `JOINS.final_score` & `final_rank`, marking `GAME_MATCH.status='FINISHED'`; serves **Clean Scoreboard & All-Time Leaderboard** (`USER` `INNER JOIN` `PLAYER` `LEFT JOIN` `JOINS` + `GROUP BY PLAYER.user_id` + `COUNT()`, `SUM()`, `AVG()`, `MAX()`, `ORDER BY`) | `profile_and_leaderboard_routes.py` |
| **#13** | **Notifications** | `NOTIFICATION`, `USER`, `JOINS`, `GAME_MATCH` | Fetches unread alerts (`WHERE user_id = %s AND is_read = FALSE ORDER BY created_at DESC`), marks notifications read (`UPDATE`), and runs batch alerts via **`INSERT INTO NOTIFICATION (user_id, title_text, message_text) SELECT JOINS.user_id, %s, %s FROM JOINS WHERE JOINS.match_id = %s`** | `role_and_notification_routes.py` |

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
