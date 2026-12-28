# CSE370 Database Feature Split & Team Workflow — Corruption Simulator

> **Course:** CSE370 Database Systems (BRAC University)  
> **Repository:** `https://github.com/MEmio3/Corruption-Simulator-`  
> **Strict DB Stack:** **MySQL 8.x ONLY** via `mysql-connector-python` (**STRICTLY NO ORM**, raw parameterized SQL, 3NF normalized schema)  
> **Team:** **Maruf (`MEmio3`)** & **Abrar**

> **CSE370 Course Reminder:** In CSE370, **UI screens are NOT database features**. A feature is defined strictly by **how an action hits MySQL** — which tables are read/written, what `PK`/`FK`/`UNIQUE`/`CHECK` constraints and transactions are enforced, and what `INNER JOIN`, `LEFT JOIN`, multi-table `JOIN`, `GROUP BY`, `HAVING`, aggregate (`SUM`/`COUNT`/`AVG`), or subquery logic executes.

---

## 1. Branch Map & Zero-Conflict File Split

| Branch | Purpose | Owner |
| :--- | :--- | :--- |
| **`main`** | Active clean rebuild branch (always runnable). | Merge via PR |
| **`legacy-main-v1`** | Archived snapshot of previous v1 `main` (do not delete). | Read-only archive |
| **`feature-abrar`** | Previous v1 branch (do not delete). | Preserved archive |
| **`feature-maruf-game`** | Maruf's active branch (Godot 3D Game + Core Match/Economy SQL). | **Maruf (`MEmio3`)** |
| **`feature-abrar-db-backend`** | Abrar's fresh branch off new `main` (Auth/OTP SQL + Moderation/Analytics SQL + Flask Server). | **Abrar** |

### Strict File Ownership (Zero Merge Conflicts)
- **Maruf (`MEmio3`) owns:**
  - All 3D game & graphical folders: `godot_client/`, `assets/`, `maps/`
  - Core Game & Match SQL files: `backend/schema_setup.sql`, `backend/game_lobby_routes.py`, `backend/match_sync_routes.py`
- **Abrar owns:**
  - Server & Auth/OTP SQL files: `backend/app.py`, `backend/database_connection.py`, `backend/email_service.py`, `backend/authentication_routes.py`
  - Moderation, Admin & Analytics SQL files: `backend/admin_console_routes.py`, `backend/templates/`, `backend/static/`, `backend/seed_demo_data.sql`, `backend/test_api_endpoints.py`

```bash
# Commands for Abrar to start cleanly from the new main:
git fetch origin
git checkout -b feature-abrar-db-backend origin/main
```

---

## 2. Complete 12-Feature CSE370 Database Split (6 Core DB Features Each)

Every feature below maps directly to real MySQL 8 tables, relational joins, aggregations, and transactions (referenced in **Parts XV, XVI, and XVII** of [`CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md`](CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)).

### PART A — Maruf (`MEmio3`): 6 Core Match, Economy & Scoring DB Features (+ 100% of 3D Game)

| # | CSE370 Database Feature | Tables Touched | SQL Operations, Joins & Integrity Rules | File(s) |
| :-: | :--- | :--- | :--- | :--- |
| **F1** | **Master 3NF Schema, Constraints & Seeding** | All 14 normalized tables (`USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION`, `PLAYER_MODERATION`, `ROLE`, `GAME_MATCH`, `TEAM`, `JOINS`, `PROJECT`, `ROUND`, `PLAYS`, `ACTS`, `NOTIFICATION`) | `CREATE TABLE`, composite & surrogate `PRIMARY KEY`s, `FOREIGN KEY`s (`ON DELETE CASCADE / RESTRICT`), `UNIQUE` constraints, `ENUM` & `CHECK` bounds, initial `ROLE` seed `INSERT`s | `backend/schema_setup.sql` |
| **F2** | **Match Lobby Creation, Team Assignment & Join Code Lookup** | `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER` | Multi-table **`INNER JOIN`** (`GAME_MATCH` → `TEAM` → `JOINS` → `PLAYER`) + **`LEFT JOIN`** for Solo mode (nullable `team_id`), duplicate-join check (`EXISTS` / `UNIQUE(match_id, player_id)`), seat-limit count (`COUNT(*)`) inside a transaction | `backend/game_lobby_routes.py` |
| **F3** | **3-Day Match Lifecycle, Project Budget Scaling & Daily Event Roll** | `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE` | Atomic Day-Start transaction inserting `PROJECT`, `ROUND`, and all 5 `PLAYS` rows (`0:00`, `4:40`, `9:20`); reads current round state via **3-table `INNER JOIN`** (`GAME_MATCH` → `ROUND` → `PROJECT`) | `backend/match_sync_routes.py` |
| **F4** | **Corruption Action Ledger & Inter-Player Backstabbing** | `ACTS`, `PLAYS`, `PLAYER`, `ROLE` | `INSERT` into `ACTS` for scams, bribes, snitches, framing & busts; queries full match event feed via **`INNER JOIN`** on `initiator_id` + **self-referencing `LEFT JOIN`** on nullable `target_id` (so both solo scams and player-vs-player backstabs resolve cleanly!) | `backend/match_sync_routes.py` |
| **F5** | **Three-Tier Money Security, Stash Banking & Heat Sync** | `PLAYS`, `TEAM`, `ROUND` | Atomic sunset checkpoint transaction updating `pocket_cash`, `hidden_cash`, `heat`, and `TEAM.vault_cash` with balance conservation checks (`UPDATE` + `SUM()` / `CASE WHEN` heat-tier computation) | `backend/match_sync_routes.py` |
| **F6** | **Opening Day Bridge Evaluation, Ranking, Career Rollup & Player Profile** | `ROUND`, `JOINS`, `PLAYS`, `PLAYER`, `TEAM`, `ROLE`, `GAME_MATCH` | Atomic match-finish `COMMIT` saving `ROUND.outcome`, `JOINS.final_score` & `final_rank`, incrementing `PLAYER.matches_played` / `total_wins`; Player Career History & All-Time Leaderboard via **5-table `INNER JOIN` + `LEFT JOIN TEAM`** + `ORDER BY total_wins DESC, final_score DESC` | `backend/match_sync_routes.py`, `backend/game_lobby_routes.py` |

*(Maruf also handles 100% of `godot_client/`, `assets/`, and `maps/`, triggering Features F2–F6 and A1–A2 via clean JSON `HTTPRequest` calls with strict DB abstraction.)*

---

### PART B — Abrar: 6 Auth, Moderation, RBAC & Analytics DB Features (+ Flask/SMTP/Web Portal)

| # | CSE370 Database Feature | Tables Touched | SQL Operations, Joins & Integrity Rules | File(s) |
| :-: | :--- | :--- | :--- | :--- |
| **A1** | **Two-Step Email OTP Registration & Atomic User Provisioning** | `EMAIL_OTP_VERIFICATION`, `USER`, `PLAYER`, `PLAYER_SESSION` | `INSERT` 6-digit OTP with `expires_at` + attempt counter (`UPDATE attempts = attempts + 1`); on verification, atomic transaction (`is_used = TRUE` → `INSERT USER` → `INSERT PLAYER` → `INSERT PLAYER_SESSION`) + triggers SMTP OTP & Welcome Email | `backend/email_service.py`, `backend/authentication_routes.py` |
| **A2** | **Forgot Password OTP Reset & Session Revocation** | `USER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION` | Validates email existence, inserts reset OTP, verifies code & expiry, atomically executes `UPDATE USER SET password_hash = %s` + **`DELETE FROM PLAYER_SESSION WHERE user_id = %s`** to kick stale tokens | `backend/email_service.py`, `backend/authentication_routes.py` |
| **A3** | **RBAC Authentication Gate & Active Ban Enforcement** | `USER`, `ADMIN`, `PLAYER`, `PLAYER_SESSION`, `PLAYER_MODERATION` | Single **3-table `LEFT JOIN`** (`USER` `LEFT JOIN` `ADMIN` `LEFT JOIN` `PLAYER`) + subquery / `LEFT JOIN` checking active ban status in `PLAYER_MODERATION` before issuing session token and staff privilege level (`MODERATOR` / `GAME_ADMIN` / `SUPER_ADMIN`) | `backend/authentication_routes.py` |
| **A4** | **All-Users Directory, Full Player Dossier & Transactional Moderation** | `USER`, `PLAYER`, `JOINS`, `PLAYER_MODERATION`, `NOTIFICATION`, `ADMIN` | Directory query using **`LEFT JOIN` + `GROUP BY user_id` + `COALESCE(COUNT(...), 0)`** (so brand-new users with 0 matches still appear!); Warn/Ban/Unban transaction executing `INSERT PLAYER_MODERATION` + `UPDATE USER.account_status` + `INSERT NOTIFICATION` + `DELETE PLAYER_SESSION` (on ban) | `backend/admin_console_routes.py` |
| **A5** | **Multi-Table Role Balance, Scam Economy & Raid Audit Analytics** | `ROLE`, `PLAYS`, `JOINS`, `ACTS`, `GAME_MATCH`, `PLAYER` | Three heavy CSE370 analytical queries: **(1)** Role Win-Rate (**4-table `LEFT JOIN`/`INNER JOIN`** + `GROUP BY role_name` + `SUM(CASE WHEN final_rank = 1 THEN 1 ELSE 0 END) / COUNT(*)`), **(2)** Most-Used Scams Economy (`ACTS` `INNER JOIN` `PLAYS` `INNER JOIN` `ROLE` + `GROUP BY action_type` + `COUNT`, `SUM(cash_delta)`, `AVG(heat_delta)`, `HAVING COUNT(*) >= 1`), **(3)** Raids & Busts Audit (**`INNER JOIN` initiator + `LEFT JOIN` target** `PLAYER` + `GAME_MATCH`) | `backend/admin_console_routes.py` |
| **A6** | **Live Match Monitoring, Force-Abort Transaction & Role/Settings CRUD** | `GAME_MATCH`, `ROUND`, `JOINS`, `ROLE`, `ADMIN` | Active matches query (`GAME_MATCH` `INNER JOIN` `ROUND` `LEFT JOIN` `JOINS` + `GROUP BY match_id` + `MAX(day_number)` + `COUNT(player_id)`), atomic `UPDATE GAME_MATCH SET status = 'ABORTED'`, and full `INSERT / UPDATE / DELETE` CRUD on `ROLE` (guarded by `GAME_ADMIN`/`SUPER_ADMIN` RBAC check) | `backend/admin_console_routes.py`, `backend/app.py`, `backend/database_connection.py` |

*(Abrar also sets up `backend/seed_demo_data.sql`, `backend/test_api_endpoints.py`, and the lightweight HTML/JS pages in `backend/templates/` purely as a clean web interface to trigger and display Features A3–A6 during the CSE370 demo & viva.)*

---

## 3. Coding & SQL Rules (Both Developers)
1. **Raw MySQL 8 ONLY (`mysql-connector-python`) — ZERO ORM.**
2. **Every SQL query must use parameterized `%s` placeholders** (prevent SQL injection).
3. **Full descriptive variable names + comments explaining every query** (`docs/coding_style_guide.md`).
4. **Never commit `.env` secrets** — only commit `.env.example`.

## 4. Sync Order
1. **Sync 1 (Schema Freeze):** Maruf pushes `backend/schema_setup.sql` (Feature **F1**) to `main`.
2. **Sync 2 (Parallel Build):** Abrar builds **A1–A6** on `feature-abrar-db-backend` using `seed_demo_data.sql` while Maruf builds Godot + **F2–F6** on `feature-maruf-game`.
3. **Sync 3 (Viva Integration):** Merge both branches into `main` and demo live Godot gameplay triggering **F2–F6 + A1–A2** alongside the live SQL analytics & moderation console (**A3–A6**).
