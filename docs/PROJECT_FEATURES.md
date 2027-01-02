# Corruption Simulator: Village Edition — Project Features & Architecture (`demo-showcase`)

> **Course:** CSE370 Database Systems (BRAC University)
> **Tech Stack:** **Godot 4** (3D Village Game Client) + **Python Flask** (Beginner-Friendly Web & API Server) + **MySQL 8** (`mysql-connector-python`, **Raw SQL only — NO ORM**)
> **External Python Libraries Used (Only 2):** `Flask` and `mysql-connector-python` (No CORS middleware, no `dotenv`, no JavaScript in Admin Panel, no `async`/`await`, no ORM)

---

## How We Built It (System Theme & Flow)

1. **MySQL 8 Database (`backend/schema_setup.sql`):**
   - Stores all game and moderation data in normalized 3NF tables: `USER`, `PLAYER`, `ADMIN`, `ROLE`, `GAME_MATCH`, `TEAM`, `PROJECT`, `ROUND`, `JOINS`, `PLAYS`, `ACTS`, `PLAYER_MODERATION`, and `NOTIFICATION`.
   - Every operation runs plain, parameterized SQL (`%s`) through `backend/database_connection.py` with `commit()` and `rollback()`.

2. **Simple Flask Backend (`backend/app.py`):**
   - Plain `app = Flask(__name__)` running on `http://127.0.0.1:5000`.
   - Registers 5 small, easy-to-read Blueprint files directly:
     - `demo_showcase_routes.py` — Direct Sign-Up, Login (with live Ban check), and 1-Laptop Demo Showcase Match
     - `game_lobby_routes.py` — Create/Join/Leave 5-player rooms and fetch room rosters
     - `match_gameplay_routes.py` + `village_match_sql.py` + `village_match_rules.py` — Live 12-minute village match rules, actions, heat/bounties, arrests, cash stashes, and final scoring
     - `profile_and_leaderboard_routes.py` — Personal Player Profile, Career Stats, Display Name edit, and Match History
     - `admin_console_routes.py` — Sleek Dark Web Admin Panel & SQL Reports (`http://127.0.0.1:5000/admin`)

3. **Godot 4 3D Village Game Client (`godot_client/`):**
   - Handcrafted Bangladeshi village with 5 canonical roles (**Politician / Chairman**, **Construction Worker / Builder**, **Wholesaler**, **Police Officer**, **News Reporter**), 3-preset pre-baked static sun shadows (`Morning / Afternoon / Sunset`), fast chunked village loading, and live FPS HUD.
   - Sends clean HTTP JSON requests to Flask (`backend_api_client.gd`) so every signup, match, action, snitch, arrest, and profile update is persisted in MySQL live.

---

## Project Features (Exact Match With Current Codebase)

### Feature 1 — Player Registration, Login & Live Ban Enforcement
- **File:** `backend/demo_showcase_routes.py` (`/api/auth/register/direct`, `/api/auth/login`, `/api/auth/logout`)
- **Tables:** `USER`, `PLAYER`, `PLAYER_MODERATION`
- **What It Does:**
  - Registers new players directly into `USER` (with SHA-256 hashed password) and `PLAYER` in one transaction, checking for duplicate email/username first.
  - On login, joins `USER` and `PLAYER` to verify credentials, then queries the latest row in `PLAYER_MODERATION` (`ORDER BY moderation_id DESC LIMIT 1`). If the latest status is `Banned`, login is blocked with HTTP `403` and the ban reason is shown in Godot.

---

### Feature 2 — Single-Village Lobby, Join Codes & 5-Seat Team Balancing
- **File:** `backend/game_lobby_routes.py` (`/api/matches/create`, `/api/matches/join`, `/api/matches/open`, `/api/matches/<id>/roster`, `/api/matches/<id>/leave`)
- **Tables:** `GAME_MATCH`, `TEAM`, `JOINS`, `PLAYER`, `USER`
- **What It Does:**
  - Creates a `PRIVATE_ROOM` (with a unique 6-character join code) or `PUBLIC_RANDOM` room, initializes `TEAM` 1 (`Corruption Syndicate`, max 3) and `TEAM` 2 (`Village Authorities`, max 2), and seats the host in `JOINS`.
  - Uses `COUNT(*)` + `GROUP BY team_no` to enforce the 5-player cap and balance seats, prevents duplicate joins, lists open rooms using `LEFT JOIN` + `HAVING COUNT(...) < 5`, and aborts a room if the last player leaves.

---

### Feature 3 — 1-Laptop Demo Showcase Match (Real 5-Player MySQL Simulation)
- **File:** `backend/demo_showcase_routes.py` (`/api/demo/prepare`, `/api/demo/<id>/join_bot`, `/api/demo/<id>/start`, `/api/demo/<id>/script_step`, `/api/demo/<id>/finish`)
- **Tables:** `USER`, `PLAYER`, `GAME_MATCH`, `TEAM`, `JOINS`, `ROLE`, `PROJECT`, `ROUND`, `PLAYS`, `ACTS`
- **What It Does:**
  - Provisions 4 real seeded demo opponents (`demo_chairman`, `demo_wholesaler`, `demo_police`, `demo_reporter`) in `USER` + `PLAYER` so every demo match writes 100% real 5-player rows into MySQL.
  - Runs the 10-second waiting-circle lobby join sequence, always assigns the logged-in user as **Construction Worker**, runs live NPC corruption loops (Chairman Grant Skim, Police Stall Chanda, Chairman Relief Voucher scam) for snitching demonstrations, and commits real `FINISHED` ranks (`#1`–`#5`) to `JOINS`.

---

### Feature 4 — 12-Minute Village Match Lifecycle, Randomized Grants & Daily Events
- **Files:** `backend/match_gameplay_routes.py`, `backend/village_match_sql.py`, `backend/village_match_rules.py`
- **Tables:** `GAME_MATCH`, `PROJECT`, `ROUND`, `PLAYS`, `ROLE`
- **What It Does:**
  - Starts matches with randomized government project budgets (`PROJECT.budget`) and targets (`GAME_MATCH.treasury_total`), assigns all 5 unique roles in `PLAYS`, and rolls a non-repeating `daily_event` in `ROUND`.
  - Tracks two full construction stages inside the 12-minute village match: **Stage 1: Bridge Construction (5 segments)** followed by **Stage 2: Paved Road Repair (6 segments)**, each preceded by the Chairman's secret grant split (`0%–55%` skim) and Builder's audit window.

---

### Feature 5 — Gameplay & Corruption Action Ledger
- **Files:** `backend/match_gameplay_routes.py`, `backend/village_match_sql.py`, `backend/village_match_rules.py`
- **Tables:** `ACTS`, `PLAYS`, `ROLE`, `PLAYER`, `TEAM`
- **What It Does:**
  - Records every physical village action into `ACTS` and updates `PLAYS` balances and Heat in one transaction:
    - **Construction Worker:** Collect nearby Steel rods (legit) or farther-away Bamboo (cheap contraband), submit at the glowing hammer site to build Bridge & Road segments.
    - **Chairman:** Skim Bridge/Road grants, stamp & cash fake relief vouchers at B02 Vault (4.0s hold), collect 10% Village Tax.
    - **Wholesaler:** Honest weighing or Magnet Scale scams during customer windows.
    - **Police Officer:** Collect stall Chanda (3.5s hold, paused during active calls), Tase & arrest suspects, manage jail bribes & 5-second escape shootouts.
    - **News Reporter & Phone Snitch (`[T]`):** Snap red-outlined photo proof of anyone holding contraband.
  - Exposes `/api/matches/<id>/actions/summary` (`INNER JOIN` + `GROUP BY action_type` with `COUNT`, `SUM`, and `AVG`).

---

### Feature 6 — Heat System, 100-Heat Auto Bounty, Snitch Warrants, Jail & Bribe Escape
- **Files:** `backend/match_gameplay_routes.py`, `backend/village_match_rules.py`
- **Tables:** `PLAYS`, `ACTS`, `PLAYER`, `TEAM`, `NOTIFICATION`
- **What It Does:**
  - Tracks `0–100` Heat per player. Reaching **100 Heat** automatically puts a Most Wanted Police Bounty on non-Police players (or triggers an instant ACC jail raid on a corrupt Police Officer).
  - Phone Snitch (`[T]`) or Reporter Camera catches corrupt acts red-handed: catching a corrupt Police Officer taking Chanda sends them directly to jail (while queuing active warrants until they exit), and catching any other role issues a timed Police Capture Warrant (`45s`, or `55s` for Chairman).
  - Supports Police Taser arrests with repeat-offender jail escalation (`25s / 40s / 55s`), `ghush` (jail bribe) release + `5s` pistol escape shootout, and a scandal feed via dual self-referencing `JOIN` on `PLAYER` (`actor` and `target`).

---

### Feature 7 — Cash Security (Pocket Cash, Safe Stash & Vault Deposits)
- **Files:** `backend/match_gameplay_routes.py`, `backend/village_match_rules.py`
- **Tables:** `PLAYS`, `TEAM`, `ACTS`
- **What It Does:**
  - Lets players move vulnerable `pocket_cash` into police-proof `hidden_cash` (Safe Stash) or `TEAM.vault_cash` (with a 10% laundering fee), logging every transfer in `ACTS` and comparing team wealth via `GROUP BY team_no` + `SUM()`.

---

### Feature 8 — Personal Player Profile & Career Match History (In-Game Godot UI)
- **File:** `backend/profile_and_leaderboard_routes.py` (`/api/players/<id>/profile`, `/api/matches/<id>/participants`, `/api/leaderboard`)
- **Tables:** `USER`, `PLAYER`, `JOINS`, `GAME_MATCH`, `PLAYS`, `ROLE`, `TEAM`
- **What It Does:**
  - Computes a player's **Matches Played**, **Win Rate**, **Best Position**, **Best Score**, **Favorite Role**, and personal match history directly from MySQL.
  - Supports live display name editing (`UPDATE PLAYER SET display_name = %s WHERE user_id = %s`).
  - In-game profile keeps other players' match earnings private (personal results only), while full 5-player scoreboards are audited inside the Admin Panel.

---

### Feature 9 — Sleek Dark Flask Admin Panel, SQL Reports & 3-Tier Staff Authority
- **Files:** `backend/admin_console_routes.py`, `backend/templates/admin/*.html`, `backend/static/admin/admin.css`
- **URL:** `http://127.0.0.1:5000/admin` (100% server-rendered HTML/CSS — **zero JavaScript**)
- **Tables:** `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `ROUND`, `PROJECT`, `JOINS`, `PLAYS`, `ROLE`, `ACTS`, `PLAYER_MODERATION`, `NOTIFICATION`
- **What It Does:**
  - **Dashboard Reports:** Total players, matches, logged actions, Taka moved, banned players, Top Players Leaderboard, Top Actions (`GROUP BY action_type`), and recent matches.
  - **Player Search & Management:** Search by name/username/email, filter by `Active` / `Banned`, inspect full player career dossier, edit display name/email, Ban/Unban (instantly blocks/unblocks Godot login), and delete player records.
  - **Full 5-Player Match Reports:** Filter matches by room code/status, inspect all 5 players' roles/cash/heat/ranks/scores, public works rounds, and gameplay action history, or delete matches.
  - **Ban Log:** Chronological audit trail of every ban and unban with one-click Unban.
  - **3-Tier Staff Authority (`ADMIN.admin_level`):**
    1. **Super Admin (`SUPER_ADMIN`):** Single owner account (`admin` / `admin123`). Can add/remove **Admin** and **Moderator** staff, Ban/Unban, and Edit/Delete players & matches. Creating a second Super Admin is blocked.
    2. **Admin (`GAME_ADMIN`):** Can Ban/Unban players AND Edit/Delete player data & matches. Cannot manage staff.
    3. **Moderator (`MODERATOR`):** Can ONLY Ban/Unban players and view reports. Cannot edit/delete players, delete matches, or manage staff.
