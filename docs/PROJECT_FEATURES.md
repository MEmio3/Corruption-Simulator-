# Corruption Simulator: Village Edition — Official CSE370 Project Features

> **Course:** CSE370 Database Systems (BRAC University)  
> **Project Title:** Corruption Simulator: Multiplayer Village Corruption, Economy & Audit Database System  
> **Database Stack:** **MySQL 8.x ONLY** (`mysql-connector-python`, **STRICTLY NO ORM**, raw parameterized SQL, 3NF normalized schema)  
> **Game Scope:** 5 Canonical Roles · `5-Player Solo` & `5v5 Cross-Village Team Mode` · `15:00` Match (`3 Days × 4:40 + 1:00 Opening Day Cargo Truck Bridge Finale`)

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
- **MySQL Tables:** `USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION`, `PLAYER_SESSION`, `PLAYER_MODERATION`
- **SQL & Database Heavy Lifting:**
  - Duplicate username/email check (`SELECT EXISTS(...)` on `USER`).
  - Timed OTP lifecycle (`INSERT` with `expires_at`, attempt counter guard `UPDATE attempts = attempts + 1`).
  - **4-Table Atomic Provisioning Transaction:** `UPDATE EMAIL_OTP_VERIFICATION SET is_used = TRUE` → `INSERT USER` → `INSERT PLAYER` → `INSERT PLAYER_SESSION` (`COMMIT` / `ROLLBACK`).
  - **Forgot Password Transaction:** Verifies reset OTP → `UPDATE USER SET password_hash = %s` → **`DELETE FROM PLAYER_SESSION WHERE user_id = %s`** (immediately revokes stale tokens).
  - **RBAC Login Query:** **3-table `LEFT JOIN`** (`USER` `LEFT JOIN` `ADMIN` `LEFT JOIN` `PLAYER`) + correlated subquery on `PLAYER_MODERATION` enforcing active unexpired bans (`action_type = 'BAN' AND (expires_at IS NULL OR expires_at > NOW())`).

---

### Feature 2 — Standalone Web Admin Dashboard, All-Users Directory, Moderation & Analytics Reports
- **Owner:** Abrar (`backend/admin_console_routes.py`, `backend/templates/`, `backend/static/`)
- **What It Does:** Separate browser staff portal (`http://127.0.0.1:5000/admin`) allowing Moderators and Admins to search every registered user, inspect player dossiers, issue Warns/Bans/Unbans, abort live matches, and view real-time balance & economy reports.
- **MySQL Tables:** `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `ROUND`, `JOINS`, `PLAYS`, `ACTS`, `ROLE`, `PLAYER_MODERATION`, `NOTIFICATION`
- **SQL & Database Heavy Lifting:**
  - **All-Users Directory:** **4-table `LEFT JOIN` + `GROUP BY user_id` + `COALESCE(COUNT(...), 0)`** (`USER` → `PLAYER` → `JOINS` → `PLAYER_MODERATION`) with `LIKE` search & status filter so brand-new 0-match accounts still appear cleanly.
  - **Transactional Moderation (Warn/Ban/Unban):** **4-step atomic transaction** (`INSERT PLAYER_MODERATION` → `UPDATE USER.account_status` → `INSERT NOTIFICATION` → `DELETE PLAYER_SESSION` on ban).
  - **Role Win-Rate Balance Report:** **4-table `LEFT JOIN`/`INNER JOIN`** (`ROLE` → `PLAYS` → `JOINS` → `GAME_MATCH`) + `GROUP BY role_name` + `COUNT(DISTINCT match_id)` + `SUM(CASE WHEN final_rank = 1 THEN 1 ELSE 0 END)` win percentage.
  - **Most-Used Scams & Economy Report:** **3-table `INNER JOIN`** (`ACTS` → `PLAYS` → `ROLE`) + `GROUP BY action_type` + `COUNT(*)`, `SUM(cash_delta)`, `AVG(heat_delta)`, `HAVING COUNT(*) >= 1`, `ORDER BY total_taka DESC`.
  - **Raids & Arrests Audit Trail:** **3-table `INNER JOIN` + self-referencing `LEFT JOIN`** (`ACTS` → `PLAYER` initiator → `PLAYER` target → `GAME_MATCH`).
  - **Live Match Monitor & Force-Abort:** **3-table `INNER JOIN` + `LEFT JOIN`** (`GAME_MATCH` → `ROUND` → `JOINS`) + `GROUP BY match_id` + `MAX(day_number)` + `COUNT(player_id)` + atomic `UPDATE GAME_MATCH SET status = 'ABORTED'`.

---

### Feature 3 — Player Profile Management & Career Match Dossier
- **Owner:** Abrar (`backend/profile_and_leaderboard_routes.py`)
- **What It Does:** Manages each player's profile, display name, career matches played, total wins, win percentage, favorite role, Judgment Day Titles earned, and detailed per-match history.
- **MySQL Tables:** `USER`, `PLAYER`, `JOINS`, `GAME_MATCH`, `PLAYS`, `ROLE`, `TEAM`
- **SQL & Database Heavy Lifting:**
  - Profile update (`UPDATE PLAYER SET display_name = %s WHERE player_id = %s`).
  - **Career Match History:** **5-table `INNER JOIN` + `LEFT JOIN TEAM`** (`PLAYER` → `JOINS` → `GAME_MATCH` → `PLAYS` → `ROLE` `LEFT JOIN` `TEAM`) ordered by newest match first.
  - **Most-Played Role Subquery/Aggregation:** `GROUP BY role_id` + `COUNT(*)` + `ORDER BY times_played DESC LIMIT 1`.

---

### Feature 4 — Multiplayer Match Lobby, 5P Solo / 5v5 Team Balancing & Join-Code Roster
- **Owner:** Maruf (`backend/game_lobby_routes.py`)
- **What It Does:** Creates `SOLO_5P` (5-player solo) or `TEAM_5V5` (5v5 Cross-Village "Away Reporter" team mode) lobbies with unique join codes, balances Village A / Village B seats, and prevents duplicate or over-capacity joins.
- **MySQL Tables:** `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER`
- **SQL & Database Heavy Lifting:**
  - Atomic lobby creation (`INSERT GAME_MATCH` + conditional 2× `INSERT TEAM` for `TEAM_5V5`).
  - Transactional lobby join enforcing `status = 'WAITING'`, duplicate guard (`NOT EXISTS` on `JOINS`), and live seat-limit check (`COUNT(*)` + `GROUP BY team_id`).
  - **Live Lobby Roster Query:** **4-table `INNER JOIN` + `LEFT JOIN TEAM`** (`GAME_MATCH` → `JOINS` → `PLAYER` → `USER` `LEFT JOIN` `TEAM`) so Solo (nullable `team_id`) and Team matches share one clean query.

---

### Feature 5 — Role Configuration CRUD & Unique Match Role Assignment
- **Owner:** Abrar (`backend/role_and_notification_routes.py`)
- **What It Does:** Maintains the **5 canonical Village Edition roles** (`Politician / Local Chairman`, `Construction Worker / Mistri`, `Wholesaler`, `Clinic Worker`, `News Reporter`) with their baseline starting budgets/parameters and assigns distinct secret roles per village when a match starts.
- **MySQL Tables:** `ROLE`, `PLAYS`, `ADMIN`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - RBAC-guarded (`GAME_ADMIN`/`SUPER_ADMIN`) full `INSERT`, `UPDATE`, `DELETE`, and `SELECT` CRUD on `ROLE` (verified via `INNER JOIN ADMIN` on session `user_id`).
  - Secret non-duplicate role assignment transaction querying active `ROLE` rows and binding 5 distinct `role_id`s per village inside `PLAYS`.

---

### Feature 6 — 15-Minute 3-Day Match Lifecycle, Dynamic Treasury Scaling & State Rollover
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Drives the **15:00 match clock (`3 Days × 4:40 + 1:00 Finale`)**, rolling each match's randomized hidden Treasury budget (`PROJECT`) and syncing every player's per-day Pocket Cash, Hidden Cash, Heat, and Exposé progress across Day 1, Day 2, and Day 3.
- **MySQL Tables:** `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE`
- **SQL & Database Heavy Lifting:**
  - Atomic Day-Start checkpoint (`0:00`, `4:40`, `9:20`) inserting `PROJECT`, `ROUND`, and 5× `PLAYS` rows inside one transaction.
  - **Previous-Day Carry-Over Query:** Uses a **subquery + `INNER JOIN`** on the prior `ROUND` (`day_number = current_day - 1`) and `PLAYS` to carry forward exact `pocket_cash`, `hidden_cash`, and `heat` into the new day.
  - **Active Round State Query:** **3-table `INNER JOIN`** (`GAME_MATCH` → `ROUND` → `PROJECT`).

---

### Feature 7 — Physical Corruption Action & Scam Ledger
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Logs every physical in-world scam (`GRANT_SKIM`, `BAZAAR_TAX_HIKE`, `BAMBOO_REBAR_SWAP`, `RIGGED_SCALE`, `SYRUP_DILUTION`, `EXPENSE_BOARD_INFLATE`, `GHOST_CHALLAN`, etc.) with its exact Taka delta and Heat delta into the match ledger.
- **MySQL Tables:** `ACTS`, `PLAYS`, `ROLE`, `PLAYER`, `ROUND`
- **SQL & Database Heavy Lifting:**
  - Atomic write transaction (`INSERT ACTS` + `UPDATE PLAYS SET pocket_cash = pocket_cash + %s, heat = LEAST(100, heat + %s)`).
  - **Per-Match Scam Breakdown:** **3-table `INNER JOIN`** (`ACTS` → `PLAYS` → `ROLE`) + `GROUP BY action_type` + `COUNT(*)`, `SUM(cash_delta)`, `AVG(heat_delta)`.

---

### Feature 8 — Heat Tiers, Unfair-Cut Police Raids, Reporter Busts & Arrest Tracking
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Tracks each player's `0–100` Heat level, triggers Police Raids (Unfair Cut / Unfair Tax snitches), Reporter `"BREAKING NEWS!"` photo busts, Wrong-Chip lockouts, and `85%+` arrest warrants, confiscating unhidden cash and recording penalties.
- **MySQL Tables:** `PLAYS`, `ACTS`, `PLAYER`, `GAME_MATCH`, `NOTIFICATION`
- **SQL & Database Heavy Lifting:**
  - **Transactional Bust/Raid Penalty:** Confiscates exposed `PLAYS.pocket_cash`, updates `PLAYS.heat`, classifies live Heat tier using **`CASE WHEN`** (`Safe` / `Suspicious` / `High Alert` / `Arrest Warrant`), logs the bust into `ACTS`, and inserts a raid alert into `NOTIFICATION`.
  - **Player Bust Summary:** **`INNER JOIN` + `COUNT()` + `SUM(cash_delta)`** filtered by raid/bust/arrest action types.

---

### Feature 9 — Three-Tier Cash Security, Hidden Stashes, VIP Fish Pond Laundering & 5v5 Team Vault
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Manages the three-tier cash model — transferring vulnerable **Pocket Cash** into raid-proof **Hidden Stashes (`S01–S05`)**, laundering cash at the **VIP Fish Pond (`10%` fee)**, or banking into the **5v5 Team Vault**.
- **MySQL Tables:** `PLAYS`, `TEAM`, `ACTS`, `ROUND`
- **SQL & Database Heavy Lifting:**
  - **Atomic Solvency & Transfer Transaction:** Checks `pocket_cash >= transfer_amount` (`SELECT ... FOR UPDATE`), deducts `pocket_cash`, credits `PLAYS.hidden_cash` or `TEAM.vault_cash` (net of `10%` fee), and inserts an immutable audit row in `ACTS`.
  - **Team Wealth Breakdown:** **`INNER JOIN` + `GROUP BY team_id` + `SUM(pocket_cash)`, `SUM(hidden_cash)`, `MAX(vault_cash)`** comparing exposed vs. secured team wealth.

---

### Feature 10 — Inter-Player Interactions, Bribes, Whistleblowing & Backstabbing
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Tracks all player-to-player schemes: cash bribe envelopes, side-job contracts, Unfair-Cut/Tax Police snitches, Burner SIM leaks, Scapegoat evidence planting, and Catch-and-Kill blackmail.
- **MySQL Tables:** `ACTS`, `PLAYS`, `PLAYER`, `ROLE`
- **SQL & Database Heavy Lifting:**
  - **Atomic Dual-Player Transaction:** Debits/credits both `initiator_id` and `target_id` in `PLAYS` and inserts a linked betrayal/bribe row into `ACTS`.
  - **Match Scandal Feed Query:** **`INNER JOIN` on `initiator_id` + self-referencing `LEFT JOIN` on nullable `target_id`** (joining `PLAYER` twice with aliases `initiator_player` and `target_player`) so both solo scams and player-vs-player backstabs render in one chronological feed.

---

### Feature 11 — Daily Bulletin Random Event Management
- **Owner:** Maruf (`backend/match_gameplay_routes.py`)
- **What It Does:** Announces one Daily Bulletin world event each morning (`Monsoon`, `Haat Day`, `Onion Crisis`, `Flu Surge`, `Surprise Audit`, `VIP Tour`, `Festival`) that alters village prices, traffic, and risk for that day without repeating an earlier day's event in the same match.
- **MySQL Tables:** `ROUND`, `GAME_MATCH`, `PROJECT`
- **SQL & Database Heavy Lifting:**
  - **Non-Repeating Event Check Subquery:** Queries prior events in the match via `WHERE daily_event NOT IN (SELECT daily_event FROM ROUND WHERE match_id = %s AND daily_event IS NOT NULL)` before persisting Day `N`'s event.
  - **Match Event Timeline:** **`INNER JOIN`** (`ROUND` → `GAME_MATCH` → `PROJECT`) returning each day's event and budget multiplier.

---

### Feature 12 — Opening Day Cargo Truck Bridge Evaluation, Final Scoring & All-Time Leaderboard
- **Owner:** Abrar (`backend/profile_and_leaderboard_routes.py`)
- **What It Does:** Evaluates the `14:00–14:30` Loaded Cargo Truck Bridge Test (`≥ 60%` structural integrity passes for bonus vs. `< 60%` collapses for massive fine), calculates final Corruption Scores & ranks, awards Judgment Day Titles, and serves the global All-Time Leaderboard.
- **MySQL Tables:** `ROUND`, `JOINS`, `PLAYS`, `PLAYER`, `TEAM`, `USER`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - **Atomic Match-Finish Transaction:** Stores `ROUND.outcome`, aggregates all 3 days of `PLAYS` via **`SUM()`** to write `JOINS.final_score` & `JOINS.final_rank`, marks `GAME_MATCH.status = 'FINISHED'`, and increments `PLAYER.matches_played` & `PLAYER.total_wins`.
  - **All-Time Leaderboard Query:** **3-table `INNER JOIN` + `LEFT JOIN`** (`USER` → `PLAYER` → `JOINS`) + **`GROUP BY player_id`** computing `AVG(final_score)`, `MAX(final_score)`, win-rate %, `ORDER BY total_wins DESC, average_score DESC`.

---

### Feature 13 — Event, Raid, Staff Moderation & Match Notifications
- **Owner:** Abrar (`backend/role_and_notification_routes.py`)
- **What It Does:** Persists and delivers targeted notifications for lobby invites, morning bulletin hints, Police raid alerts, Reporter busts, staff moderation warnings/bans, and match results/aborts.
- **MySQL Tables:** `NOTIFICATION`, `USER`, `JOINS`, `GAME_MATCH`
- **SQL & Database Heavy Lifting:**
  - **Unread Inbox Query:** `SELECT ... FROM NOTIFICATION WHERE user_id = %s AND is_read = FALSE ORDER BY created_at DESC`.
  - **Read-Receipt Update:** `UPDATE NOTIFICATION SET is_read = TRUE WHERE notification_id = %s AND user_id = %s`.
  - **Batch Match-Wide Dispatch:** Single-statement **`INSERT INTO NOTIFICATION (user_id, title, message, notification_type) SELECT player.user_id, %s, %s, %s FROM JOINS INNER JOIN PLAYER ON JOINS.player_id = PLAYER.player_id WHERE JOINS.match_id = %s`** alerting every participant atomically.
