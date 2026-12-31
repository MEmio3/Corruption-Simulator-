# Corruption Simulator: Village Edition — Official CSE370 Project Features

> **Course:** CSE370 Database Systems (BRAC University)  
> **Project Title:** Corruption Simulator: Multiplayer Village Corruption, Economy & Audit Database System  
> **Database Stack:** **MySQL 8.x ONLY** (`mysql-connector-python`, **STRICTLY NO ORM**, raw parameterized SQL, 3NF normalized schema)  
> **Game Scope:** 5 Canonical Roles (`Politician`, `Construction Worker`, `Wholesaler`, `Police Officer (Thana OC)`, `News Reporter`) · Single-Village 5-Player Match (`PRIVATE_ROOM` & `PUBLIC_RANDOM`, zero 5v5) · `15:00` Match (`3 Quota Cycles × 4:30 + 1:30` Opening Day Cargo Truck Bridge Test & Clean Scoreboard)

> **CSE370 Evaluation Rule:**
> Designing tables (`CREATE TABLE` DDL), seeding initial static rows, or adding UI buttons/screens are **prerequisites — NOT counted as database features**. Every one of the **13 features** below represents a live runtime action that reaches MySQL and executes meaningful relational work (`INNER JOIN`, `LEFT JOIN`, self-referencing joins, 3–5 table joins, `GROUP BY`, `HAVING`, `SUM`/`AVG`/`COUNT`/`CASE WHEN`/`COALESCE`, subqueries, `INSERT ... SELECT`, or multi-table atomic transactions).

*(This document replaces the early draft `docs/source_pdfs/01_project_features.pdf`, removing outdated prototype mechanics such as 12 roles, mid-game reshuffling, 6 rounds, and Action Points.)*

---

## Team Ownership Summary (Zero File Conflicts)
- **Maruf (`MEmio3`)** — 100% of Godot 4 3D Game/Graphics (`godot_client/`, `assets/`, `maps/`) + **7 Core In-Game SQL Features (`#4, #6, #7, #8, #9, #10, #11`)**
- **Abrar** — Flask Server Setup + **6 Account, Admin Analytics, Profile, Role, Scoring & Notification SQL Features (`#1, #2, #3, #5, #12, #13`)**

---

## All 13 Official Database Features

### Feature 1 — User Registration, 6-Digit SMTP Email OTP, Welcome Email, RBAC Login & Forgot Password
- **Owner:** Abrar (`backend/email_service.py`, `backend/authentication_routes.py`)
- **What It Does:** Verifies real user emails with a timed 6-digit OTP before account creation, emails a **"Thank You for Creating an Account"** welcome message on success, supports bottom-panel **Forgot Password** OTP reset, and authenticates both Players and Staff (`MODERATOR` / `GAME_ADMIN` / `SUPER_ADMIN`) while blocking banned or unverified accounts.
- **Exact MySQL Tables (Matches `schema_setup.sql` 100%):** `USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_MODERATION`
- **SQL & Database Heavy Lifting (Raw `mysql-connector-python`, ZERO ORM):**
  - Duplicate username/email check (`SELECT EXISTS(SELECT 1 FROM USER WHERE email = %s OR username = %s)`).
  - Timed OTP lifecycle (`INSERT INTO EMAIL_OTP_VERIFICATION` with `expires_at`, attempt counter guard `UPDATE EMAIL_OTP_VERIFICATION SET attempt_count = attempt_count + 1`).
  - **3-Table Atomic Provisioning Transaction:** `UPDATE EMAIL_OTP_VERIFICATION SET is_used = TRUE` → `INSERT INTO USER (email, username, password_hash, is_email_verified)` → `INSERT INTO PLAYER (user_id, display_name)` (`COMMIT` / `ROLLBACK`).
  - **Forgot Password Transaction:** Verifies reset OTP (`purpose = 'PASSWORD_RESET'`) → `UPDATE USER SET password_hash = %s WHERE email = %s` → clears active signed Flask session/tokens.
  - **RBAC Login Query:** **3-table `LEFT JOIN`** (`USER` `LEFT JOIN` `ADMIN` `LEFT JOIN` `PLAYER`) + latest moderation status subquery on `PLAYER_MODERATION` (`ORDER BY updated_at DESC LIMIT 1`) blocking `account_status = 'Banned'` accounts cleanly.

---

### Feature 2 — Standalone Web Admin & Moderator Console (`http://127.0.0.1:5000/admin`)
- **Owner:** Abrar (`backend/admin_console_routes.py`, `backend/templates/admin_dashboard.html`, `backend/static/`)
- **Strict Web-Format Separation Rule:** Built as a **standalone Flask-served Web Application** (HTML5 + CSS3 + Vanilla JS at `http://127.0.0.1:5000/admin`) — **NEVER** embedded inside Godot! Every `/api/admin/*` route checks `ADMIN.admin_level` (`MODERATOR`, `GAME_ADMIN`, `SUPER_ADMIN`) and returns HTTP `403 Forbidden` to regular player accounts.
- **All 7 Web Dashboard Modules Abrar Must Build:**
  1. **Overview & Live Match Monitor (`GET /api/admin/overview`):** Registered user count, email-verified %, active matches (`PRIVATE_ROOM` vs `PUBLIC_RANDOM`), live Cycle/Phase status, and one-click **Force-Abort Match** (`POST /api/admin/matches/<match_id>/abort` → `UPDATE GAME_MATCH SET status = 'ABORTED'`).
  2. **All-Users & Everyone Directory (`GET /api/admin/users` & `/users/<user_id>`):** Searchable table (`LIKE` search + status filter) listing **every registered user** (even 0-match newcomers via `LEFT JOIN` + `COALESCE`), latest moderation status (`Active` / `Warned` / `Banned`), matches played, total wins, and clickable **Player Dossier** modal.
  3. **Moderation Actions (`POST /api/admin/users/<user_id>/moderate`):** Instant **Warn / Ban / Unban** form for `MODERATOR`+ executing an atomic transaction (`INSERT INTO PLAYER_MODERATION (target_user_id, admin_user_id, account_status, action_reason)` + `INSERT INTO NOTIFICATION (user_id, title_text, message_text)`).
  4. **Top Players & All-Time Leaderboard View:** Live ranked table from `PLAYER` + `JOINS`.
  5. **Role Win-Rate Balance Analytics (`GET /api/admin/analytics/roles`):** Bar chart comparing all 5 roles (`Politician`, `Construction Worker`, `Wholesaler`, `Police Officer (Thana OC)`, `News Reporter`) via **4-table `LEFT JOIN`/`INNER JOIN`** (`ROLE` → `PLAYS` → `JOINS` → `GAME_MATCH`) + `GROUP BY role_name` + `COUNT(DISTINCT match_id)` + `SUM(CASE WHEN final_rank = 1 THEN 1 ELSE 0 END)`.
  6. **Most-Used Scams & Circular Economy Report (`GET /api/admin/analytics/scams`):** Ranked table of every `ACTS.action_type` (`CONTRACT_BKASH`, `BUY_BAMBOO_MIDDLEMAN`, `MAGNET_SCALE_SCAM`, `BUY_HAAT_STALL`, `POLICE_STALL_CHANDA`, `POLICE_GUSH_BRIBE`, `POLICE_SHOOT_ARREST`, `REPORTER_PHOTO_BUST`, `POLICE_LEAK_BUST`, etc.) via **3-table `INNER JOIN`** (`ACTS` → `PLAYS` → `ROLE`) + `GROUP BY action_type` + `COUNT(*)`, `SUM(amount)`, `AVG(heat_delta)`, `HAVING COUNT(*) >= 1`.
  7. **Raids, Arrests & Settings Console (`GET /api/admin/analytics/raids`, `POST /api/admin/roles` & `/settings`):** Filterable feed of Police Jail arrests, `10 s` pistol chase captures, `ঘুষ` double-busts & Repeat-Offender escalations (**self-referencing `JOIN` on `PLAYER`** for `initiator_id` & `target_id`), PLUS `GAME_ADMIN`/`SUPER_ADMIN` CRUD forms for `ROLE` rows, Daily Event toggles, and randomized Grant/Quota min-max bounds (affects newly started matches only — never crashes live matches!).
- **Exact MySQL Tables (Matches `schema_setup.sql` 100%):** `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `ROUND`, `JOINS`, `PLAYS`, `ACTS`, `ROLE`, `PLAYER_MODERATION`, `NOTIFICATION`

---

### Feature 3 — Player Profile Management & Career Match Dossier
- **Owner:** Abrar (`backend/profile_and_leaderboard_routes.py`)
- **What It Does:** Manages each player's profile, display name, career matches played, total wins, win percentage, favorite role, and detailed per-match history.
- **Exact MySQL Tables:** `USER`, `PLAYER`, `JOINS`, `GAME_MATCH`, `PLAYS`, `ROLE`, `TEAM`
- **SQL & Database Heavy Lifting:**
  - Profile update (`UPDATE PLAYER SET display_name = %s WHERE user_id = %s`).
  - **Career Match History:** **5-table `INNER JOIN` + `LEFT JOIN TEAM`** (`PLAYER` → `JOINS` → `GAME_MATCH` → `PLAYS` → `ROLE` `LEFT JOIN` `TEAM`) ordered by `GAME_MATCH.started_at DESC`.
  - **Most-Played Role Aggregation:** `SELECT role_id, COUNT(*) AS times_played FROM PLAYS WHERE user_id = %s GROUP BY role_id ORDER BY times_played DESC LIMIT 1`.

---

### Feature 4 — Multiplayer Match Lobby, Single-Village Private/Public Rooms & Join-Code Roster
- **Owner:** Maruf (`backend/game_lobby_routes.py`)
- **What It Does:** Creates `PRIVATE_ROOM` (play with friends via join code, plus auto-scaled 1–4P practice) or `PUBLIC_RANDOM` (matchmake online) single-village lobbies (up to 5 seats), initializes `team_no = 1` (`Corruption Syndicate` — 3 players) and `team_no = 2` (`Village Authorities` — Police Officer & Press Reporter), and prevents duplicate or over-capacity joins.
- **MySQL Tables:** `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER`
- **SQL & Database Heavy Lifting:**
  - Atomic lobby creation (`INSERT GAME_MATCH` + 2× `INSERT TEAM` rows for Syndicate & Village Authorities).
  - Transactional lobby join enforcing `status = 'LOBBY'`, duplicate guard (`NOT EXISTS` on `JOINS`), and live 5-seat capacity check (`COUNT(*)` + `GROUP BY team_no`).
  - **Live Lobby Roster Query:** **4-table `INNER JOIN` + `LEFT JOIN TEAM`** (`GAME_MATCH` → `JOINS` → `PLAYER` → `USER` `LEFT JOIN` `TEAM`).

---

### Feature 5 — Role Configuration CRUD & Unique Match Role Assignment
- **Owner:** Abrar (`backend/role_and_notification_routes.py`)
- **What It Does:** Maintains the **5 canonical Village Edition roles** (`Politician / Local Chairman`, `Construction Worker / Contractor`, `Wholesaler`, **`Police Officer (Thana OC)`**, `News Reporter`) with their baseline parameters and assigns 5 distinct roles + `JOINS.team_no` (`1` Syndicate vs `2` Village Authorities) when a match starts.
- **MySQL Tables:** `ROLE`, `PLAYS`, `ADMIN`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - RBAC-guarded (`GAME_ADMIN`/`SUPER_ADMIN`) full `INSERT`, `UPDATE`, `DELETE`, and `SELECT` CRUD on `ROLE` (verified via `INNER JOIN ADMIN` on session `user_id`).
  - Secret non-duplicate role assignment transaction querying active `ROLE` rows and binding 5 distinct `role_id`s inside `PLAYS`.

---

### Feature 6 — 15-Minute 3-Cycle Quota Lifecycle, Unpredictable Randomized Grants & State Rollover
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Drives the **15:00 match clock (`3 Quota Cycles × 4:30 + 1:30 Finale`)** across **Cycle 1 (`Bridge B05`) → Cycle 2 (`Arterial Road`) → Cycle 3 (`Health Clinic B18` Renovation)**, rolling a fresh unpredictable Ministry Grant (`36k–56k / 46k–68k / 58k–84k BDT`) and dynamic Syndicate Quota (`41k–61k / 50k–72k / 70k–96k BDT`) in `GAME_MATCH.treasury_total` & `PROJECT.budget` so no two matches are predictable, and syncing every player's Pocket Cash, Hidden Cash, Heat, and Evidence Points across Cycles 1, 2, and 3.
- **MySQL Tables:** `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE`
- **SQL & Database Heavy Lifting:**
  - Atomic Cycle-Start checkpoint (`0:00`, `4:30`, `9:00`) inserting `PROJECT`, `ROUND`, and 5× `PLAYS` rows inside one transaction.
  - **Previous-Cycle Carry-Over Query:** Uses a **subquery + `INNER JOIN`** on the prior `ROUND` (`round_no = current_cycle - 1`) and `PLAYS` to carry forward exact `pocket_cash`, `hidden_cash`, `heat`, and `expose_meter` into the new cycle.
  - **Active Cycle State Query:** **3-table `INNER JOIN`** (`GAME_MATCH` → `ROUND` → `PROJECT`).

---

### Feature 7 — Physical Corruption Action & Circular Economy Ledger
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Logs every physical in-world action (`CONTRACT_BKASH`, `BUY_BAMBOO_MIDDLEMAN`, `BUILD_BRIDGE_SECTION`, `BUILD_ROAD_SECTION`, `BUILD_CLINIC_SECTION`, `MAGNET_SCALE_SCAM`, `BUY_HAAT_STALL`, `BAZAAR_TAX_COLLECT`, `FAKE_RELIEF_VOUCHER`, `POLICE_STALL_CHANDA`, `POLICE_GUSH_BRIBE`, `FERRY_TICKET`, etc.) with its exact Taka amount and Heat delta into the match ledger.
- **MySQL Tables:** `ACTS`, `PLAYS`, `ROLE`, `PLAYER`, `ROUND`
- **SQL & Database Heavy Lifting:**
  - Atomic write transaction (`INSERT ACTS` + `UPDATE PLAYS SET pocket_cash = pocket_cash + %s, heat = LEAST(100, heat + %s)`).
  - **Per-Match Scam Breakdown:** **3-table `INNER JOIN`** (`ACTS` → `PLAYS` → `ROLE`) + `GROUP BY action_type` + `COUNT(*)`, `SUM(amount)`, `AVG(heat_delta)`.

---

### Feature 8 — Heat Tiers, Police Arrests, 10-Second Pistol Chase, Repeat-Offender Escalation & Photo Busts
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Tracks each player's `0–100` Heat level (`Heat ≥ 40` = legally arrestable by Police!), handles **Thana Jail (`হাজতখানা`, `25/40/55 s`)** surrenders, **`10.0 s` Service Pistol Chase** takedowns (`3 hits` = Downed → Jail), Reporter **Red-Outlined Photo** `"BREAKING NEWS!"` busts (plain JSON, zero image blobs), `2×` Double-Busts on corrupt Police, and **Repeat-Offender Escalation (`1st / 2nd / 3rd+` catch in same match)**.
- **MySQL Tables:** `PLAYS`, `ACTS`, `PLAYER`, `GAME_MATCH`, `NOTIFICATION`
- **SQL & Database Heavy Lifting:**
  - **Repeat-Offender SQL Query:** `SELECT COUNT(*) FROM ACTS WHERE target_id = %s AND match_id = %s AND action_type IN ('REPORTER_PHOTO_BUST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST') AND success = TRUE;`
  - **Transactional Bust/Arrest Penalty:** Confiscates `45% / 70% / 100%` `PLAYS.pocket_cash` (or slashes `-10k / -18k / -26k`), updates `PLAYS.heat`, classifies live Heat tier via **`CASE WHEN`** (`Clean` / `Watched` / `Arrestable 40+` / `Most Wanted 85+`), logs the bust in `ACTS`, and inserts a Breaking News / Raid alert in `NOTIFICATION`.
  - **Player Bust Summary:** **`INNER JOIN` + `COUNT()` + `SUM(amount)`** filtered by bust/arrest action types.

---

### Feature 9 — Three-Tier Cash Security, Hidden Stashes & Syndicate Quota Vault (`10%` Fee)
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Manages the three-tier cash model — transferring vulnerable **Pocket Cash** into raid-proof personal **Hidden Stashes (`S01–S05`)** or banking into the **Syndicate Quota Vault (`TEAM.vault_cash` for `team_no = 1`, deducting the `10%` off-book laundering fee)** to beat each cycle's dynamic Quota (`41k–61k / 50k–72k / 70k–96k BDT`), while `team_no = 2`'s `TEAM.vault_cash` tracks total Exposed/Seized Taka. *(VIP Fish Pond `B03` is visual scenery only.)*
- **MySQL Tables:** `PLAYS`, `TEAM`, `ACTS`, `ROUND`
- **SQL & Database Heavy Lifting:**
  - **Atomic Solvency & Transfer Transaction:** Checks `pocket_cash >= transfer_amount` (`SELECT ... FOR UPDATE`), deducts `pocket_cash`, credits `PLAYS.hidden_cash` or `TEAM.vault_cash` (net of `10%` fee), and inserts an immutable audit row in `ACTS`.
  - **Syndicate vs. Authorities Wealth Breakdown:** **`INNER JOIN` + `GROUP BY team_no` + `SUM(pocket_cash)`, `SUM(hidden_cash)`, `MAX(vault_cash)`** comparing Syndicate Vault vs. Authorities Exposed/Seized Taka.

---

### Feature 10 — Inter-Player Interactions, Middleman Rotation, Bribes & Leak Snaps
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Tracks all player-to-player economic & betrayal interactions: opening `20 s` Politician→Contractor **bKash transfers**, Contractor→Wholesaler **Middleman Boy Bamboo/Scrap rotation (`100%`)**, Wholesaler→Politician **`B16` Bazaar Tax**, Crook→Police **`ঘুষ` Bribes**, and Wholesaler's **`[T]` Red-Outlined Leak Photo** sent to Reporter against corrupt Police (`B23` publish)!
- **MySQL Tables:** `ACTS`, `PLAYS`, `PLAYER`, `ROLE`
- **SQL & Database Heavy Lifting:**
  - **Atomic Dual-Player Transaction:** Debits/credits both `initiator_id` and `target_id` in `PLAYS` and inserts a linked row into `ACTS`.
  - **Match Scandal Feed Query:** **`INNER JOIN` on `initiator_id` + self-referencing `JOIN` on `target_id`** (joining `PLAYER` twice with aliases `initiator_player` and `target_player`) so every transfer, bribe, and bust renders in one chronological feed.

---

### Feature 11 — Daily Bulletin Random Event Management
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Announces one non-repeating Daily Bulletin world event each cycle (`Calm Village Morning`, `Haat Day & Monsoon Rain`, `Onion & Rice Shortage`, `Surprise District Audit`, `Ministerial Visit`, `Festival Day`) that alters Haat demand, Heat gain, or Ferry fare for that cycle.
- **MySQL Tables:** `ROUND`, `GAME_MATCH`, `PROJECT`
- **SQL & Database Heavy Lifting:**
  - **Non-Repeating Event Check Subquery:** Queries prior events in the match via `WHERE daily_event NOT IN (SELECT daily_event FROM ROUND WHERE match_id = %s AND daily_event IS NOT NULL)` before persisting Cycle `N`'s event.
  - **Match Event Timeline:** **`INNER JOIN`** (`ROUND` → `GAME_MATCH` → `PROJECT`) returning each cycle's event and project quota.

---

### Feature 12 — Opening Day Cargo Truck Bridge Test, Final Scoring & Clean Leaderboard
- **Owner:** Abrar (`backend/profile_and_leaderboard_routes.py`)
- **What It Does:** Evaluates the `13:30–14:15` Loaded Cargo Truck Bridge Test across the 4 built sections (`≥ 60%` structural integrity passes for `+15%` Syndicate bonus vs. `< 60%` collapses into the river for `-25%` fine), calculates final scores & ranks for the Clean Scoreboard Finale (`14:15–15:00`), and serves the global All-Time Leaderboard.
- **MySQL Tables:** `ROUND`, `JOINS`, `PLAYS`, `PLAYER`, `TEAM`, `USER`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - **Atomic Match-Finish Transaction:** Stores `ROUND.outcome`, aggregates all 3 cycles of `PLAYS` via **`SUM()`** to write `JOINS.final_score` & `JOINS.final_rank`, and marks `GAME_MATCH.status = 'FINISHED'` (career matches played & total wins are derived cleanly from `JOINS` to keep 3NF!).
  - **All-Time Leaderboard Query:** **3-table `INNER JOIN` + `LEFT JOIN`** (`USER` → `PLAYER` → `JOINS`) + **`GROUP BY PLAYER.user_id`** computing `COUNT(match_id)`, `SUM(CASE WHEN final_rank = 1 THEN 1 ELSE 0 END)`, `AVG(final_score)`, `MAX(final_score)`, `ORDER BY total_wins DESC, average_score DESC`.

---

### Feature 13 — Event, Raid, Staff Moderation & Match Notifications
- **Owner:** Abrar (`backend/role_and_notification_routes.py`)
- **What It Does:** Persists and delivers targeted notifications for lobby invites, morning bulletin hints, Police raid/jail alerts, Reporter Breaking News busts, Wholesaler leak snaps, staff moderation warnings/bans, and match results/aborts.
- **Exact MySQL Tables:** `NOTIFICATION`, `USER`, `JOINS`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - **Unread Inbox Query:** `SELECT notification_id, title_text, message_text, created_at FROM NOTIFICATION WHERE user_id = %s AND is_read = FALSE ORDER BY created_at DESC`.
  - **Read-Receipt Update:** `UPDATE NOTIFICATION SET is_read = TRUE WHERE notification_id = %s AND user_id = %s`.
  - **Batch Match-Wide Dispatch:** Single-statement **`INSERT INTO NOTIFICATION (user_id, title_text, message_text) SELECT JOINS.user_id, %s, %s FROM JOINS WHERE JOINS.match_id = %s`** alerting every participant atomically.
