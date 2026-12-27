# CORRUPTION SIMULATOR: VILLAGE EDITION
## Master Game Design, Architectural World, Asset Catalog, Database & Engineering Documentation

> **Canonical Edition:** Village Edition — *Nadia Union (River Ichamati Village)*
> **Course & Project:** CSE370 Database Systems Course Project — *Corruption Simulator: Multiplayer Game Management & Scoring System*
> **Match Duration:** **15 Minutes (900 Seconds)** — 3 Full Days (`4:40` per Day) + `1:00` Opening Day Bridge Test & Judgment Day Finale
> **Game Modes:** 5-Player Solo Mode (`SOLO_5P`: 4 Crooks vs. 1 Reporter) & 5v5 Cross-Village Team Mode (`TEAM_5V5`: Village A & Village B)
> **Technology Stack:** **Godot 4** (`GDScript`) · **Python 3 + Flask** (Simple Beginner Backend & Standalone Web Admin Console) · **MySQL 8.x ONLY via Raw SQL (`mysql-connector-python` — STRICTLY NO ORM!)** · **Python `smtplib`** (Email OTP & Password Reset) · **Blender 4.x** (3D Models)
> **Visual & Lighting Reference:** *Dawson Oaks Trailer Park* warm dusty-rose / peach-amber late-afternoon color grade, lifted plum-brown shadows, soft halation, and subtle 35mm film grain.
> **Document Version:** 3.0 — Complete Single-Source-of-Truth Rebuild Bible (Designed so any human developer or AI assistant can build the entire game, backend, database, and web admin console from top to bottom without missing a single detail.)

---

## Master Table of Contents

- [PART I — Executive Vision, Framework Stack & Reconciliation Audit](#part-i--executive-vision-framework-stack--reconciliation-audit)
- [PART II — Coding Style Constitution, Beginner Simplicity & Strict Database Abstraction](#part-ii--coding-style-constitution-beginner-simplicity--strict-database-abstraction)
- [PART III — Complete 15-Minute Match Structure, Dynamic Economy Scaling & Game Modes](#part-iii--complete-15-minute-match-structure-dynamic-economy-scaling--game-modes)
- [PART IV — Connected Village Economy & Inter-Role Financial Pipeline](#part-iv--connected-village-economy--inter-role-financial-pipeline)
- [PART V — Core Shared Gameplay Systems (Button Phone, Witness Stealth & Gossip, Heat/Raids, Stashes & Vespa Vehicles)](#part-v--core-shared-gameplay-systems-button-phone-witness-stealth--gossip-heatraids-stashes--vespa-vehicles)
- [PART VI — Role #1: Politician / Local Chairman (Union Parishad Chairman)](#part-vi--role-1-politician--local-chairman-union-parishad-chairman)
- [PART VII — Role #2: Construction Worker / Constructor (Nirman Shromik / Mistri)](#part-vii--role-2-construction-worker--constructor-nirman-shromik--mistri)
- [PART VIII — Role #3: Wholesaler (Paikar / Material Supplier & Village Haat Broker)](#part-viii--role-3-wholesaler-paikar--material-supplier--village-haat-broker)
- [PART IX — Role #4: Clinic Worker / Village Clinic Officer (Compounder / Medical Staff)](#part-ix--role-4-clinic-worker--village-clinic-officer-compounder--medical-staff)
- [PART X — Role #5: News Reporter (Sangbadik / Investigative Journalist & Anomaly Hunter)](#part-x--role-5-news-reporter-sangbadik--investigative-journalist--anomaly-hunter)
- [PART XI — Non-Player Characters (NPCs), AI Patrols & Opening Day Bridge Test Simulation](#part-xi--non-player-characters-npcs-ai-patrols--opening-day-bridge-test-simulation)
- [PART XII — Master Architectural Map (GTA Vice City Style), Dimensions, Fences, Vegetation & Props](#part-xii--master-architectural-map-gta-vice-city-style-dimensions-fences-vegetation--props)
- [PART XIII — Complete Visual Asset & 3D Model Catalog (Every File Indexed & Explained)](#part-xiii--complete-visual-asset--3d-model-catalog-every-file-indexed--explained)
- [PART XIV — Visual Direction, Lighting & Color Grading Guide (Dawson Oaks Reference)](#part-xiv--visual-direction-lighting--color-grading-guide-dawson-oaks-reference)
- [PART XV — Authentication, Login/Signup UI, Email OTP Verification, Welcome Email & Forgot Password](#part-xv--authentication-loginsignup-ui-email-otp-verification-welcome-email--forgot-password)
- [PART XVI — CSE370 Database Architecture, 3NF Relational Schema & Beginner-Friendly SQL Guide](#part-xvi--cse370-database-architecture-3nf-relational-schema--beginner-friendly-sql-guide)
- [PART XVII — Standalone Web-Based Admin & Moderator Console (Python Flask)](#part-xvii--standalone-web-based-admin--moderator-console-python-flask)
- [PART XVIII — Complete Feature Verification Matrix (All 13 CSE370 Features), Missing Asset Checklist & Build Roadmap](#part-xviii--complete-feature-verification-matrix-all-13-cse370-features-missing-asset-checklist--build-roadmap)

---

# PART I — Executive Vision, Framework Stack & Reconciliation Audit

## 1.1 High-Concept Pitch
**Corruption Simulator: Village Edition** is a **15-minute, 5-player (and 5v5 Team Mode) third-person slapstick cartoon stealth-and-social-satire party game** set inside a single lively rural Bangladeshi riverside union: **Nadia Union (River Ichamati Village)**.

Four players assume tightly interconnected civic and commercial village roles:
1. **Politician (Local Union Parishad Chairman / Neta / VIP)** — controls the hidden Union Treasury Ledger, Skim Slider, Bazaar Tax %, Daily Village Upgrades, and political patronage.
2. **Construction Worker (Constructor / Nirman Shromik / Mistri)** — builds the 5-section Village Bridge mega-project plus side jobs (VIP Clinic Ward, Wholesaler's Secret Backroom Shed, Chairman's Upgrade, Road Pothole Patches), deciding between honest structural steel or painted green bamboo, watered cement, and stolen rebar.
3. **Wholesaler (Paikar / Village Haat & Material Supplier)** — controls both the Village Haat marketplace (rice, onions, milk, oil, weighing scales, Secret Backroom Shed) and construction supply logistics (cement dilution with stone ash, magnet-rigged scales, rust-painted scrap rebar, ghost delivery challans, riverboat fencing).
4. **Clinic Worker (Village Clinic Officer / Compounder)** — runs the Union Health Clinic, Waiting Area, Water-Syrup & ORS Tent, and VIP Clinic Ward, balancing public Village Health against dyed sugar-water syrup dilution, expiry-date foil scraping, candy-pill swaps, fake patient queues, ghost-patient register padding, inflated Clinic Expense Boards, and fencing government medicine crates.

The fifth player is the **News Reporter (Sangbadik / Investigative Journalist & Anomaly Hunter)** — roaming Nadia Union with an analog button phone, 4-tool inspection kit (Camera, Tap Hammer, Pocket Scale & Thermometer, Price & Invoice Clipboard), press vest/civilian *gamcha* disguise, and broadsheet layout desk to catch scams red-handed, publish exposés at Notice Board Plaza, trigger Police/Audit busts — or turn rogue into a *Catch-and-Kill* blackmail extortionist.

Every scam happens **physically on the open 320m × 220m village map**. Crooks must conceal dirty actions from wandering NPC villagers' vision cones, balance greed against Heat and structural collapse, ride vintage teal Vespa scooters or push rattling wheelbarrows down stealth dirt backpaths, and bank bulging Pocket Cash inside Hidden Stashes before the sunset bell rings — while watching whether the Chairman is greedily starving them of grant money and whether the Reporter is hiding behind a bamboo clump with a telephoto lens.

---

## 1.2 Five Core Design Pillars

1. **Zero Magic Money:** Every single Bangladeshi Taka (`BDT` / `Tk`) flows through one closed, interconnected village economy connecting the Union Treasury, Material Supply Depot, Village Haat, Union Health Clinic, Scrap Dealer Jetty, and private Hidden Stashes.
2. **Hidden & Dynamic Budgets:** No match ever uses memorized constant totals. Every match rolls a randomized hidden Union Treasury Pool; only the Local Chairman reads the exact ledger figure while other players deduce greed from Morning Radio hints, dripping briefcases, and Notice Board invoices.
3. **Earned Stealth & Investigative Counterplay:** NPC villagers never spam random accusations. They only gossip if they directly witness a dirty action (inside a `100°` vision cone over a `1.5s` grace window) OR suffer a delayed bad experience (watery milk, 600g short-weighed rice, sugar-water syrup, wobbling bridge). Likewise, the Reporter suffers real penalties (`25s` Hammer Lockout and `-10%` Exposé Meter) for blindly chipping honest concrete, and workers pay a `15%` false-report fine if they falsely snitch on a fair Chairman.
4. **Lighthearted Slapstick Satire:** Pure playful comedy with chunky cartoon characters, wobbling bamboo-reinforced bridges, exploding plaster dust, fake patients caught eating *jhalmuri* behind the clinic's back, and chaotic Vespa getaways. Zero violence, zero gore, zero weapons, zero real-world political figures.
5. **Strict Database Abstraction & Beginner Engineering Craft:** Powered by a real CSE370 3NF MySQL relational database and decoupled Python Flask backend with a standalone browser-based Admin Console — yet **zero** SQL queries, table names, or technical course terminology ever leak into the Godot game UI.

---

## 1.3 Canonical Technology Stack

| Layer | Technology | Responsibility | Isolation Rule |
| :--- | :--- | :--- | :--- |
| **3D Game Client** | **Godot 4.x (`GDScript`)** | Renders 320m × 220m Nadia Union map, Dawson Oaks color grading, Login/OTP/Forgot-Password screens, Lobby, 5 playable roles, minigames, NPCs, Vespas, HUD, Vice City minimap. | Talks ONLY to Godot Multiplayer Host/Server (live gameplay) and Python Flask API (auth, OTP, lobby, checkpoints). Contains **ZERO** SQL credentials and **ZERO** Admin screens. |
| **Authoritative Match Simulation** | **Godot 4 Multiplayer Server / Host (`ENetMultiplayerPeer`)** | Runs the 15-minute match loop in RAM (`30–60 ticks/sec`): player movement, Vespa physics, NPC vision cones, gossip timers, bridge integrity, minigame outcomes, timers. | Syncs to Flask API ONLY at 5 clean event/day checkpoints — NEVER runs database queries inside `_physics_process()`. |
| **Backend REST API & Mailer** | **Python 3.12 + `Flask` + `mysql-connector-python` (Raw SQL, STRICT NO ORM!) + `smtplib`** | The **ONLY** component holding MySQL credentials. Handles Login, Sign Up + 6-Digit Email OTP, Welcome Email, Forgot Password OTP, Lobby codes, Match checkpoints, and Admin APIs. | Simple beginner-friendly Flask routes split cleanly across small files; **STRICTLY NO ORM** (no SQLAlchemy/Peewee/etc.) — all queries are simple raw parameterized MySQL SQL; enforces RBAC (`PLAYER` vs `ADMIN`). |
| **Relational Database** | **MySQL 8.x ONLY** (No SQLite / No PostgreSQL) | Stores the 11 core CSE370 3NF tables (`USER`, `ADMIN`, `PLAYER`, `ROLE`, `GAME_MATCH`, `TEAM`, `ROUND`, `PROJECT`, `JOINS`, `PLAYS`, `ACTS`) plus 3 auth/moderation support tables (`EMAIL_OTP_VERIFICATION`, `PLAYER_MODERATION`, `NOTIFICATION`). | Single source of truth for accounts, matches, roles, scam logs, leaderboards, and moderation history accessed strictly via raw `mysql-connector-python` cursors. |
| **Standalone Web Admin & Moderator Console** | **Flask-Served HTML5 / CSS3 / Vanilla JS (`http://127.0.0.1:5000/admin`)** | Separate browser portal for `MODERATOR`, `GAME_ADMIN`, and `SUPER_ADMIN` to monitor everyone, inspect match timelines & scam analytics, Warn/Ban/Unban players, abort stuck lobbies, and tune roles/events. | Completely outside Godot. Rejects regular Player tokens with HTTP `403 Forbidden`. |
| **3D Content Pipeline** | **Blender 4.x -> `.gltf` / `.glb`** | Rigged characters (`construction_worker_model.blend`, etc.), village buildings, copied vegetation (`Mango`, `Krishnachura`, `Coconut`, `Betel`, `Bamboo`), roadside props (`Rickshaw`, `TubeWell`, `Bicycle`, `NoticeFrame`), and `vespa_scooter.gltf`. | All `.gltf` exports must keep self-contained relative texture URIs (`textures/` or `Maps/`). |

---

## 1.4 Document Reconciliation & Gap-Fix Audit (Resolving Every Historical Inconsistency)

During the full audit of the 8 original source documents (`docs/source_pdfs/01–08`), 3 schema XML diagrams (`docs/schemas/`), 64 concept images, and previous project assets, **8 contradictions or missing items** were identified and permanently resolved in this Master Specification:

| # | Historical Issue Found Across Old Files | Canonical Resolution Adopted in This Rebuild |
| :--- | :--- | :--- |
| **1** | Old `System_Architecture_Documentation.docx` and role PDFs mentioned *Unreal Engine / C++ (`int32`, `TArray`, `FString`)*, *FastAPI/Node.js*, and *React/Next.js*. | Unified 100% onto **Godot 4 (`GDScript`) + Python `Flask` + `MySQL 8.x` (Raw `mysql-connector-python`, STRICTLY NO ORM!) + Vanilla HTML/CSS/JS Web Admin Console**. All state variables rewritten into clean full-word GDScript names. |
| **2** | Old GDD & Architecture set match length to `~11–12 minutes` (`3 Days × 3:30 + 0:30 finale`). | Extended to **EXACTLY 15:00 minutes (900 seconds)**: **3 Days × 4:40 (`280s` each) + 1:00 (`60s`) Opening Day Bridge Test & Judgment Day Finale**. |
| **3** | Old `Project Features.pdf` (early proposal) listed `12 roles`, `6 rounds`, `2–8 players`; Village Edition GDD, 5 Role PDFs, `mapAI.jpeg`, and 3NF schema specify `5 Village Roles`, `3 Days`, `5P Solo & 5v5 Team Mode`. | Canonical gameplay is **5 Village Roles** over **3 Days (15 min)** in `SOLO_5P` (with optional AI bots for 1–4 humans) and `TEAM_5V5`, while preserving **all 13 CSE370 Project Features** cleanly (`ROLE` table stays data-driven so Admin can add extra roles anytime). |
| **4** | Village GDD used `Tk 30–80 Lakh` randomized Treasury pools while individual Role PDFs used `500–15,000 BDT` task payouts and `100,000 BDT` grant tranches. | Unified with a single **Dynamic Treasury Pool (`300,000 – 800,000 BDT` base; `100,000 BDT` reference tranche)** scaled dynamically by `treasury_scale_multiplier` (`0.75×` to `2.00×`), keeping all role BDT tables 100% accurate and proportional! |
| **5** | GDD treated Reporter purely as a righteous Anomaly Hunter (100% Exposé win) while Reporter PDF added *Catch-and-Kill* extortion & Press Credibility. | Unified cleanly: in Solo Mode, Reporter has **Dual Win Paths** — (A) Immediate Truth Victory at `100% Exposé Meter` (5 busts across `≥ 3` crooks, Credibility `≥ 50%`), OR (B) Shadow Extortion Wealth Victory competing on total Hidden Cash at `15:00`! In `5v5`, Away Reporter focuses on Exposé Bounties. |
| **6** | Old Login page accepted any fake email string without verification and lacked a Forgot Password button. | Upgraded with **6-Digit Email OTP Sign-Up Verification**, automatic **"Thank You for Creating an Account"** Welcome Email, and a **"FORGOT PASSWORD?"** button at the bottom of the Login form with OTP reset flow. |
| **7** | Old project mixed town names (*Shalikhpur* vs. *Nadia Union* vs. *River Ichamati Village*). | Canonical name locked to **Nadia Union — River Ichamati Village**, matching 100% of Bengali signboards in the 64 concept art images and all 5 Role PDFs. |
| **8** | Missing standalone concept art for **Village Tea Stall**, **Medicine Storage Shed**, **Cement Mixers Yard**, and **Welcome Gate/Notice Plaza**, plus 3D `.blend` character rigs for 4 of the 5 playable roles (all 5 character 2D turnaround sets, including the Reporter, are now complete!). | Explicitly cataloged in **Part XIII (Section 13.5 Missing Asset Production Checklist)** with exact visual/metric specifications so 3D artists can model the remaining meshes seamlessly. |

---

# PART II — Coding Style Constitution, Beginner Simplicity & Strict Database Abstraction

> Full standalone reference saved at [coding_style_guide.md](coding_style_guide.md). Every AI assistant and developer must obey these exact rules before writing a single line of `.gd`, `.py`, `.sql`, or `.js`.

## 2.1 Non-Negotiable Rules Summary
1. **Beginner-Level Clarity Only:** Write flat, transparent, linear code. No lambdas, no ternary operators, no list comprehensions, no complex chained functional pipelines, no streams, no deeply nested SQL subqueries or window functions.
2. **Full Descriptive Variable Names Only:** Never abbreviate variable names (`btn`, `pos`, `vel`, `cnt`, `lbl`, `msg`, `usr`, `pwd`, `db`, `cur`, `tok`). Always spell out full descriptive names (`login_submit_button`, `player_world_position`, `bridge_section_integrity`, `database_connection`, `otp_verification_code`, `email_input_field`). Only loop indices `i`, `j`, `k` may be single letters.
3. **Comments Everywhere:** Every file header, every function, every logical step, and every SQL query must carry concise plain-English comments explaining what it does and why.
4. **Small Modular Functions:** Break logic into small single-purpose functions (e.g., `validate_signup_fields()`, `generate_six_digit_otp()`, `send_verification_email()`, `check_npc_vision_cone()`). Never cram hundreds of lines into one giant function.
5. **Simple Manual Sorting When Needed:** Prefer a readable manual bubble sort loop with a `temporary_item` swap variable over opaque `lambda` key expressions.
6. **STRICT NO-ORM & MYSQL-ONLY RULE (CSE370 Requirement — ZERO EXCEPTIONS):**
   - We MUST use **MySQL 8.x** connected directly with **`mysql-connector-python`**.
   - **STRICTLY NO ORM ALLOWED!** Do NOT install or use `SQLAlchemy`, `Flask-SQLAlchemy`, `Peewee`, `SQLModel`, `Tortoise ORM`, or any ORM wrapper. Every database read and write must be an explicit, simple, parameterized raw MySQL query (`database_cursor.execute("SELECT ... WHERE user_id = %s", (user_id,))`) so every single query is 100% visible, simple, and defendable in CSE370 viva!
7. **Strict Database Abstraction (ZERO Leaks in UI):**
   - No SQL syntax, no table names, no column names, no stack traces, and no "CSE370" labels may EVER be rendered on any Godot screen, HUD widget, button tooltip, or alert toast.
   - All error messages returned from Flask to Godot must be human-friendly game copy (e.g., *"That email is already linked to another villager account."* instead of *"MySQL IntegrityError 1062 Duplicate entry for key USER.email"*).

## 2.2 Clean Project Folder Convention (Future Code Roots)
When building the playable codebase inside `E:\0_correption_redo`, place code alongside our organized `docs/`, `maps/`, and `assets/` folders in two clean siblings:

```text
E:\0_correption_redo\
├── docs\              (Master Documentation, Coding Style Guide, 3NF Schemas, Source PDFs)
├── maps\              (Architectural PNG/SVG, HUD Minimap, Interactive HTML, JSON Blueprint, AI Concept)
├── assets\            (Characters, Building References, 3D Vegetation/Roadside/Vespa, Login UI Art, Color Grading)
├── backend\           (Python Flask Server — simple modular files)
│   ├── app.py                         (Main Flask entry point starting all routes on port 5000)
│   ├── database_connection.py         (Single helper returning MySQL connection)
│   ├── email_service.py               (SMTP OTP sender, Welcome email sender, Forgot Password OTP sender)
│   ├── authentication_routes.py       (/api/auth/register-request-otp, verify-otp, login, forgot-password, reset-password, logout)
│   ├── game_lobby_routes.py           (/api/game/lobby/*, /api/game/profile, /api/game/leaderboard)
│   ├── match_sync_routes.py           (/api/game/match/start, day-start, log-action, day-end, finish)
│   ├── admin_console_routes.py        (/admin HTML portal + /api/admin/* RBAC-protected routes)
│   ├── schema_setup.sql               (Clean MySQL 3NF DDL + 5 Village Roles seed script)
│   └── templates\admin_dashboard.html (Standalone Web Admin & Moderator Console)
└── godot_client\      (Godot 4 Project — zero SQL, zero Admin code)
    ├── project.godot                  (1440×810 canvas_items stretch, Autoloads: GameSession, NetworkManager)
    ├── scenes\
    │   ├── auth\login_screen.tscn     (Home, Login, Sign Up, OTP Verification, Forgot Password Reset)
    │   ├── lobby\match_lobby.tscn     (Solo 5P / Team 5v5 / Practice Room + Join Code + 5 Seat Roster)
    │   ├── world\nadia_union_world.tscn (320m×220m village built 1:1 from map_blueprint_coordinates.json)
    │   └── ui\gameplay_hud.tscn       (15:00 Timer, Vice City Minimap, Role Meters, Button Phone, Minigames)
    └── scripts\                       (Small modular beginner-commented GDScript controllers)
```

---

# PART III — Complete 15-Minute Match Structure, Dynamic Economy Scaling & Game Modes

## 3.1 The 15-Minute Match Loop (900 Seconds Total)
The match length is extended from the older 12-minute prototype to **exactly 15:00 minutes (900 seconds)** so all five players have generous breathing room to run multi-site schemes, ride Vespas across Nadia Union, set up stakeouts, execute phone stings, bluff at the Notice Board, and stage dramatic sunset cash dashes without feeling rushed.

```mermaid
flowchart LR
    D1["DAY 1 (0:00 - 4:40)<br/>Calm Village Morning<br/>30% Treasury | 1.0x Demand<br/>Bridge Stage 1 (Piers)"]
    --> D2["DAY 2 (4:40 - 9:20)<br/>Haat Day & Monsoon<br/>30% Treasury | 1.25x Demand<br/>Bridge Stage 2 (Span)"]
    --> D3["DAY 3 (9:20 - 14:00)<br/>Opening Eve Rush<br/>40% Treasury | 1.5x Scam Payouts<br/>Bridge Stage 3 (Finish & Plaster)"]
    --> FIN["FINALE (14:00 - 15:00)<br/>0:30 Loaded Cargo Truck Bridge Test<br/>0:30 Judgment Day Tally & Podium"]
```

### Exact Per-Day Breakdown (4 Minutes 40 Seconds = `280 Seconds` per Day)

| Sub-Phase | Clock Window Inside Day | Duration | Lighting & Atmosphere Shift | Gameplay Rules & Events |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 1: Morning Broadcast & Grant Release** | `0:00 – 0:30` | `30 sec` | Warm golden-peach morning haze (`Sun Elev 26°`) | Bazaar Management Office PA horn & village radio announce the **Treasury Tier Hint** and today's **Daily Bulletin Event**. The **Local Chairman** opens the Union Treasury Ledger, picks 1 of 3 **Daily Village Upgrades**, drags the **Skim Slider (`0–70%`)** for Bridge & Health Grants, and sets the **Bazaar Tax (`0–70%`)**. **Anti-Hoarding Rule:** If Chairman does not sign by `0:30`, the server auto-releases grants at a `50%` split so no worker is ever starved out! |
| **Phase 2: Main Village Action** | `0:30 – 4:00` | `210 sec` (`3m 30s`) | Sun-baked warm Dawson Oaks late-afternoon (`Sun Elev 22°`, dusty-rose haze) | Full open-map action across all 5 zones! Constructor hauls steel/bamboo/cement across 5 job sites; Wholesaler stocks Haat, cuts cement, rigs scales, hoards in Secret Backroom; Clinic Worker triages patients, dilutes syrup, scrapes foil, hires fake patients; Chairman sweeps campaign trails, alters Expense Board, launders cash at VIP Pond; Reporter hunts anomalies, uses 4-Tool Kit, prints exposés, or runs Catch-and-Kill stings. Workers may file **1 Unfair Cut / Tax Police Snitch per Day**. |
| **Phase 3: Sunset Banking Dash ("Last Bell")** | `4:00 – 4:40` | `40 sec` | Deep rose-pink & warm apricot sunset (`Sun Elev 12°`, stronger halation & shadow length) | Village dusk bell tolls! Warning banner flashes on HUD. All crooks carrying bulging **Pocket Cash** (which visibly drops Taka notes while sprinting!) must sprint or ride a Vespa to their **Hidden Stash** and hold `E` for `4.0 seconds` to bank cash safely before the Day locks at `4:40`. Unbanked Pocket Cash carries over into the next Day — staying vulnerable to Reporter busts and Police raids! |

### Full 15:00 Match Scaling Schedule

| Match Segment | Global Match Clock | Treasury Wave Released | Village Condition & Multipliers | Key Structural & Gameplay Milestones |
| :--- | :--- | :--- | :--- | :--- |
| **Day 1** | `0:00 – 4:40` | **30%** of Hidden Match Pool | **Calm Village Morning** (`1.0×` market & clinic demand) | Bridge Stage 1 (Foundations & South/North Piers `BR1–BR2`) opens. Clinic Main Building & Village Haat open at baseline rates. Wholesaler may hire Constructor to construct the **Secret Backroom Shed**. |
| **Day 2** | `4:40 – 9:20` | **30%** of Hidden Match Pool | **Haat Day & Monsoon Rain** (`1.25×` market & clinic patient flow; muddy dirt paths slow wheelbarrows & add Vespa drift) | Crowded Village Haat with +40% NPC villager foot traffic (higher witness risk + richer sales!). Bridge Stage 2 (Center Span & North Pier `BR3–BR4`) opens. Clinic Officer may hire Constructor to build the **VIP Clinic Ward**. Random Daily Event fires. |
| **Day 3** | `9:20 – 14:00` | **40%** of Hidden Match Pool | **Opening Day Eve Sprint** (`1.5×` scam payouts & urgent construction deadlines) | Bridge Stage 3 (Final Deck, Approaches & Mandatory Plaster Finish `BR5`) must be completed. Final Chairman Village Upgrade ribbon-cutting! High-stakes Reporter ambush window as crooks rush to launder/bank their largest hauls. |
| **Opening Day Bridge Test** | `14:00 – 14:30` | Finale Resolution | **Ceremonial Truck Crossing** (Cinematic multi-angle camera lock on `B05`) | At `14:00`, a heavily loaded yellow Bangladeshi cargo lorry drives onto the Village Bridge (`BR1 -> BR5`). **If Bridge Strength `≥ 60%`**: Bridge holds firm; villagers cheer; Constructor & Chairman earn a **+15% Reputation Bonus** into their Hidden Stash! **If Bridge Strength `< 60%`**: Bridge cracks, wobbles, and **collapses like a biscuit** into River Ichamati (slapstick splash + dust cloud); Constructor & Chairman suffer a **-25% Scandal Fine** from their Stash! (If `< 35%`, collapse begins catastrophically on Pier 2!). |
| **Judgment Day Tally & Podium** | `14:30 – 15:00` | Final Database Sync | **Scoreboard, Awards & Titles** | All Hidden Stashes unsealed; Exposé Meter & Credibility tallied; **Corruption Score** calculated; Judgment Day Titles awarded; Final SQL Checkpoint updates `MATCH`, `ROUND`, `JOINS`, and `PLAYER`. |

---

## 3.2 Dynamic Hidden Treasury, Skim Slider & Bazaar Tax System

### Randomized Match Pool & Unified Scaling Math
At `0:00` (match start), the authoritative match server rolls a secret randomized `treasury_total` inside the `MATCH` table:
- **Base Dynamic Range:** **`300,000 BDT` to `800,000 BDT`** (displayed optionally in traditional Bangladeshi Lakhs as `Tk 3.0 Lakh – Tk 8.0 Lakh`, or scaled `10×` in "Grand Budget Display Mode" as `Tk 30 Lakh – Tk 80 Lakh`).
- **Dynamic Scaling Multiplier (`treasury_scale_multiplier`):** Computed once at match start as `treasury_total / 500000.0` (yielding `0.60×` in a Tight Budget match up to `1.60×` in a Mega Development Package match).
- **What Scales Proportionally:** Daily grant tranches (`Day 1: 30%`, `Day 2: 30%`, `Day 3: 40%`), official material costs, market stall base profits, and project invoice baselines multiply by `treasury_scale_multiplier`, preventing players from ever memorizing static spreadsheets!
- **Secret Treasury Ledger Access:** **ONLY the Local Chairman** can inspect the exact `treasury_total` inside the Union Treasury Ledger (`B01` / `B02`). All other players hear only the Morning Radio tier announcement:
  - `300,000 – 449,999 BDT` -> *"Tight austerity season in Nadia Union — stretch every brick!"*
  - `450,000 – 649,999 BDT` -> *"Standard Union Development Tranche approved by Dhaka!"*
  - `650,000 – 800,000 BDT` -> *"MEGA DEVELOPMENT PACKAGE! Rivers of Taka flowing into Nadia Union!"*

### Chairman's Grant Skim Slider (`0% – 70%`) & Bazaar Tax Percentage (`0% – 70%`)
Before signing the daily **Bridge Grant** (to Constructor) and **Health Grant** (to Clinic Worker), and setting the **Bazaar Tax %** (auto-deducted from Wholesaler stall revenue), the Chairman slides their cut between `0%` and `70%`. A **Hard Floor of `30%`** ensures no worker is ever soft-locked with `0 BDT`.

| Chairman's Cut / Bazaar Tax % | Worker / Wholesaler Keeps | Risk Tier | Gameplay Effect, Tells & Domino Chain |
| :--- | :--- | :--- | :--- |
| **`0% – 49%`** | `51% – 100%` | **Safe Zone** | Enough capital to work honestly or skim lightly. **Chairman is 100% IMMUNE to an Unfair Cut / Unfair Tax Police Snitch.** |
| **`50% – 64%`** | `36% – 50%` | **Danger Zone** | Chairman Heat climbs noticeably (`+18` Heat). Worker/Wholesaler margins are squeezed hard — **Chairman is now VULNERABLE to a verified Police Snitch!** |
| **`65% – 70%` (Extortion Cap)** | `30% – 35%` (Hard Floor) | **Extreme Greed** | Massive immediate Chairman payout, severe Heat spike (`+35` Heat). **Physical Visual Tell:** Chairman's leather briefcase visibly bulges and drips Taka notes while sprinting! Forces workers into desperate bamboo/sugar-water scams AND grants them a huge compensation payout if they successfully snitch! |

### The "Unfair Cut / Unfair Tax" Police Snitch Mechanic
- **Frequency:** Once per Day (`Days 1, 2, 3`), the **Construction Worker**, **Clinic Worker**, or **Wholesaler** may run to the **Police Checkpost & Audit Booth (`B22`)** and interact with the Police Hotline (`E`) to file an **Unfair Cut / Unfair Tax Report** against the Chairman.
- **How Workers Deduce Greed (Zero Blind Guessing):** Combine (1) Morning Radio Treasury Tier Hint + (2) Size of grant envelope actually received + (3) Chairman ordering a "Large" Upgrade while delivering a tiny grant + (4) Visually spotting the Chairman's cash-dripping briefcase (`≥ 65%` skim).
- **Outcome A — Verified Bust (Chairman took `≥ 50%`):**
  1. An **Audit Squad** immediately hits the Chairman (live alert sent to all HUDs and the Reporter!).
  2. Chairman loses **100% of unbanked Pocket Cash** (plus a **10% Hidden Stash Fine** if skim was `65%–70%`).
  3. Chairman freezes in a **10-second slapstick Panic Excuse Animation** (`Anim_Panic_Excuse_Loop`).
  4. The snitching worker receives **25% of the skimmed money** directly as whistleblower compensation!
  5. Logged into SQL `ACTS` (`action_type = 'UNFAIR_CUT_SNITCH'`, `success = TRUE`).
- **Outcome B — False Accusation (Chairman took `< 50%`):**
  1. Audit clears the Chairman publicly over the village loudspeaker.
  2. The snitching worker immediately pays a **15% Cash Fine** and receives a loud flashing **"TROUBLEMAKER" beacon** above their head for **20 seconds**, drawing the News Reporter straight to their work zone!
  3. Logged into SQL `ACTS` (`action_type = 'UNFAIR_CUT_SNITCH'`, `success = FALSE`).

---

## 3.3 Daily Bulletin Random Events Pool (Logged in `ROUND.daily_event`)
One random event rolls at the start of each Day (enabled/disabled by `GAME_ADMIN` in the Web Admin Console for future matches):

1. **Calm Village Morning (Default Day 1):** Standard `1.0×` demand, clear golden-peach visibility, standard patrol speed.
2. **Haat Day & Monsoon Rain (Default Day 2):** `+40%` villagers pack the Village Haat; `+25%` market & clinic revenue; muddy dirt footpaths reduce wheelbarrow speed by `-15%` and add comedic Vespa skid physics; bridge wet-cement curing slows by `+2s`.
3. **Onion & Rice Crisis:** Official Haat market demand doubles (`2.0×`) for onions and rice — massive opportunity for Wholesaler's Secret Backroom *Hoard & Hike* scam, while Reporter gets double Exposé bonus on market price-gouging!
4. **Village Flu & Heatwave Surge:** Clinic waiting room fills with `+50%` real sick NPCs coughing and shivering (`102°F`), creating intense pressure on ORS/syrup supplies and easier camouflage for Clinic Worker scams.
5. **Surprise District Audit:** Police Checkpost inspections tighten (vision cone expands from `12m` to `16m`, mandatory wheelbarrow tarp checks at `B22`), raising bribe rates by `+25%` while slowing reckless smugglers.
6. **VIP Minister Ribbon Tour:** Chairman's Staged Ribbon-Cutting Public Approval bonuses increase by `+50%`, and villagers gather heavily around Notice Board Plaza (`B04`), leaving riverbank backpaths quieter!
7. **Festival & Exam Season:** Distracted villagers spend longer chatting at the Village Tea Stall (`B17`), amplifying gossip spread radius by `+30%` while lowering homestead eyewitness alerts.

---

## 3.4 Game Modes, Win Conditions & Scoring Formulas

### Mode A: 5-Player Solo Mode (`SOLO_5P`)
- **Cast:** 4 Crooks (**Politician/Chairman**, **Construction Worker**, **Wholesaler**, **Clinic Worker**) vs. 1 **News Reporter** in one instance of Nadia Union. (Supports `1–4` human players + AI bots in **Solo Practice / Custom Match** so the game is always playable and demo-ready for CSE370 viva!)
- **How Anyone Wins (Solo Mode):**
  1. **News Reporter — Immediate Truth Victory:** Wins *immediately* mid-match upon reaching **`100% Exposé Meter`** (requires **5 verified Breaking News busts** across **at least 3 different crooks**, with `Press Credibility ≥ 50%`) before `14:00`!
  2. **Crook Victory (or Shadow Extortion Reporter Victory):** If the Reporter does not hit `100%` Exposé before Opening Day resolves (`14:30`), every player's **Final Corruption Score** is calculated:
     - `final_score = hidden_stash_taka + laundered_wealth_taka + opening_day_bridge_bonus - opening_day_scandal_fine`
     - **Important:** Unbanked `pocket_cash_taka` still sitting in pockets at `14:00` does **NOT** count toward `final_score` (forcing intense Sunset Banking Dashes!).
     - **Reporter Shadow Extortion Path:** If the Reporter chose *Catch-and-Kill* hush money instead of publishing, their stashed/editorial cash competes directly in the `final_score` ranking!
     - **Highest `final_score` wins `final_rank = 1`!**
     - **Tie-Breaker:** (1) Fewest times busted by Reporter/Police -> (2) Lowest final `heat` -> (3) Earliest last stash timestamp.

### Mode B: 5v5 Cross-Village "Away Reporter" Team Mode (`TEAM_5V5`)
- **Simultaneous Dual-Village Architecture:** Two identical instances of Nadia Union run concurrently (`Village A` and `Village B`) on the same 15:00 clock:
  - **Village A:** Hosts **Team A's 4 Crooks** + **Team B's 1 Away Reporter**.
  - **Village B:** Hosts **Team B's 4 Crooks** + **Team A's 1 Away Reporter**.
  - Every single one of the 10 players stays 100% active at all times!
- **Shared Team Vault (`TEAM.vault_cash`):** All 4 Crooks on a team bank their Hidden Stashes into ONE shared Team Vault. Because they share wealth, the Chairman strategically funds teammates (often setting low Skim % to maximize team build speed & safety) while defending against the enemy Away Reporter!
- **Away Reporter Bounties:** Every verified Breaking News bust landed by an Away Reporter (1) wipes `100%` of the enemy crook's unbanked Pocket Cash, (2) deducts a **10% Scandal Fine** from the rival `TEAM.vault_cash`, and (3) wires a **Bounty Bonus (`15,000 BDT × scale`)** directly into their own team's `TEAM.vault_cash`!
- **Optional Daily Swap:** During the brief 5-second intermission between Days, squads may rotate which teammate deploys as the Away Reporter.
- **Team Win Condition:** After both bridges undergo the Opening Day Truck Test (`14:00–14:30`), the team with the highest `TEAM.vault_cash` wins!

### Judgment Day Titles (Awarded Automatically & Saved to Player Profile)
- **Mastermind of Nadia Union** — Overall Match Winner (`final_rank = 1`).
- **The Bamboo Architect** — Constructor who passed Opening Day (`≥ 60%`) while sneaking at least 1 bamboo section past the Reporter!
- **Biscuit Bridge Legend** — Constructor or Chairman whose bridge collapsed catastrophically (`< 35%`) during the Opening Day truck crossing.
- **Ghost Baron** — Crook who finished with `0` busts and `< 25%` final Heat.
- **Pulitzer of the Paddocks** — Reporter who achieved an Immediate Truth Victory (`100%` Exposé across `≥ 4` different crooks).
- **Catch-and-Kill Kingpin** — Reporter who burned `≥ 2` verified exposés for hush money.
- **Miracle Compounder** — Clinic Worker who banked `≥ 60,000 BDT` while keeping `Village Health ≥ 70%`.
- **Magnet Maestro** — Wholesaler who rigged scales `≥ 5` times without ever getting caught by the Pocket Scale.

---

# PART IV — Connected Village Economy & Inter-Role Financial Pipeline

## 4.1 The "Zero Magic Money" Circular Economy Flow

```mermaid
flowchart TD
    TREASURY["Union Government Treasury Vault (B02)<br/>Hidden Dynamic Pool: 300k - 800k BDT"]
    CHAIR["Politician / Chairman (B01, B03)<br/>Sets Skim Slider 0-70% & Bazaar Tax 0-70%"]
    CONST["Construction Worker (B05-B08, B10)<br/>Bridge, VIP Ward, Backroom Shed, Upgrades"]
    WHOLE["Wholesaler (B11-B16, B09)<br/>Village Haat Stalls & Supply Depot / Scrap Jetty"]
    CLINIC["Clinic Worker (B18-B21)<br/>Clinic Main, Water-Syrup Tent, VIP Ward"]
    REP["News Reporter (B23, B04)<br/>City Editor Bounties OR Catch-and-Kill Hush Money"]
    SCRAP["Scrap Dealer River Barge (B09)<br/>Off-Map Black Market Export & Fencing"]
    STASH["Hidden Stashes & VIP Pond Laundromat<br/>(Safe Banked Wealth = Win Score)"]

    TREASURY -->|"Daily Tranche (30% / 30% / 40%)"| CHAIR
    CHAIR -->|"Bridge Grant (minus Skim %)<br/>+ Daily Upgrade Order"| CONST
    CHAIR -->|"Health Grant (minus Skim %)<br/>+ Emergency Surge Grant"| CLINIC
    WHOLE -->|"Auto Daily Bazaar Tax %<br/>+ Ghost Challan Kickbacks"| CHAIR
    WHOLE <-->|"Pays to Build Backroom Shed<br/>Buys Stolen Steel / Sells Paint & Tools"| CONST
    CLINIC <-->|"Buys Cheap Pillows/Curtains<br/>Sells Stolen Govt Medicine Crates"| WHOLE
    CLINIC -->|"Hires to Build VIP Clinic Ward<br/>(Optional Tin-Shed Skim)"| CONST
    CONST -->|"Fences Stolen Steel/Cement"| SCRAP
    WHOLE -->|"Exports Double-Dip Rebar"| SCRAP
    CLINIC -->|"Fences Stolen Antibiotics"| SCRAP
    CHAIR & CONST & WHOLE & CLINIC -->|"4s Hold Banking /<br/>VIP Pond Laundering (-10%)"| STASH
    CHAIR & CONST & WHOLE & CLINIC -.->|"Hush Money / Retainers OR<br/>Bust Fines -> Editor Bounties"| REP
```

## 4.2 Every Inter-Role Economic Dependency (Exact Gameplay Hooks)

| Connection | Money & Favor Flow | Cooperative Profit | Betrayal / Sabotage Tension |
| :--- | :--- | :--- | :--- |
| **Chairman → Construction Worker** | Releases Daily Bridge Grant (minus `0–70%` Skim) & orders 1 funny Village Upgrade per Day (Golden Gate / VIP Fish Pond / Giant Statue). | Low skim (`20–35%`) lets Constructor build cleanly and earn both of them the Opening Day `+15%` Reputation Bonus. | Extreme skim (`≥ 50%`) lets Constructor file an Unfair Cut Police Snitch, or forces bamboo framing that risks collapsing the Chairman's bridge! |
| **Chairman → Clinic Worker** | Releases Daily Health Grant (minus `0–70%` Skim) & approves Emergency Surge Grants when `≥ 5` patients fill the waiting room; pays hush money for Clinic Expense Board sign-off. | Coordinated Expense Board inflation (`100×` pillow pricing) + Surge Grant scams enrich both roles fast. | Clinic Worker can photograph the real delivery slip next to the Chairman's chalked Expense Board and sell it to the Reporter to clear their own shelf shortages! |
| **Wholesaler → Chairman** | Pays daily Bazaar Tax % automatically from Village Haat stall sales; splits Ghost Challan profits on phantom cement deliveries. | Chairman protects Wholesaler's exclusive Depot Supply License and ignores inflated Haat prices. | Extortion Bazaar Tax (`≥ 50%`) lets Wholesaler trigger an Unfair Tax Audit Raid against the Chairman. |
| **Wholesaler ↔ Construction Worker** | Wholesaler pays Constructor (`3,000 BDT`) to construct the **Secret Backroom Shed (`B12`)** needed to hoard rice/onion sacks; Constructor buys grey paint, hacksaws, and rubber tires OR sells stolen rebar/cement at the Scrap Jetty (`B09`). | Infinite Double-Dip Rebar Loop: Constructor steals Depot steel -> sells to Wholesaler at jetty -> Wholesaler cleans serials & resells to Depot! | Wholesaler can rig the jetty scale (`-30%`) to short-change the Worker, or tip off Police via Burner SIM right after buying stolen rebar. |
| **Clinic Worker ↔ Wholesaler** | Clinic Worker buys cheap pillows/curtains (`200 BDT`) from Wholesaler to overbill as `20,000 BDT` on the Expense Board, and fences real "NOT FOR SALE" government medicine crates to Wholesaler for black-market resale. | Massive off-book cash liquidity for both without leaving digital Mobile Wallet traces. | Stamped government cartons found in Wholesaler's Backroom Shed implicate both if the Reporter peeks inside! |
| **Clinic Worker → Construction Worker** | Hires Constructor to build the **VIP Clinic Ward (`B20`)**; provides field bandaging (`+60` stamina) and forged 3-day Sick-Leave Certificates (`300–500 BDT`). | Both can skim the VIP Ward budget by erecting a cheap hollow-brick/tin shell and splitting the leftover grant! | If Clinic Worker serves dyed sugar-water syrup, Constructor gets only `+15` stamina and may collapse or snitch! |
| **All 4 Crooks ↔ News Reporter** | Crooks either dodge the Reporter, pay Catch-and-Kill retainers (`1,200–5,000 BDT`), or leak Burner SIM tips framing rival crooks! | Strategic leaks let one crook wipe out a rival's bulging Pocket Cash right before Sunset Banking Dash! | Reporter can pocket a tip, secretly photograph the snitch too, and bust BOTH crooks for `+40%` Exposé Meter! |

## 4.3 Three-Tier Money Security Model (Shared Across All 5 Roles)

1. **Tier 1 — Pocket / Dirty Physical Cash (`pocket_cash_taka`):**
   - All newly skimmed grants, illegal counter fees, cash envelopes, and scrap-jetty payouts enter Pocket Cash first.
   - **High Risk & Physical Visual Tell:** Once `pocket_cash_taka` exceeds `15,000 BDT` (scaled), the player's character model displays **bulging pockets / overflowing briefcase** and periodically flutters loose Taka bank notes onto the ground while sprinting!
   - **Confiscation:** `100%` wiped upon a verified Reporter Breaking News Bust, Police Unfair-Cut Audit Raid, or Checkpost arrest! Does **NOT** count toward end-of-match victory if unbanked at `14:00`.
2. **Tier 2 — Button Phone Mobile Wallet (`mobile_wallet_taka`):**
   - Receives official stipends, Union tender transfers, and City Editor editorial wires.
   - **Medium Risk:** Immune to roadside physical muggings or quick pat-downs, **but creates a permanent forensic ledger**. If Mobile Wallet income wildly exceeds official daily stipends during a High-Heat Audit (`> 60%`), Auditors freeze excess unexplained transfers!
3. **Tier 3 — Hidden Safe Stash / Laundered Wealth / Team Vault (`hidden_stash_taka`):**
   - Permanently secured wealth counting 100% toward the final Victory Score!
   - Requires physically traveling to your role's Hidden Stash (`S01–S05` on the map) and **holding `E` for `4.0 seconds`** (playing a distinct stashing animation & sound tell; vulnerable to ambush during the 4 seconds!).
   - For the **Politician**, banking dirty cash at the **VIP Fish Pond Laundromat (`S01`)** incurs a `10%` bookkeeping laundering fee in exchange for converting dirty cash into clean auditable Aquaculture Profit!

## 4.4 Role Wealth Parity Target (15-Minute Balance Guideline)
Every one of the four Crook roles is tuned so a skilled player executing honest work + smart mid-risk scams earns **`20% – 26%` of total village wealth** across the 15-minute match (`~90,000 – 160,000 BDT` banked on a standard `500,000 BDT` match pool), guaranteeing that **any role can win Solo Mode** through strategy rather than role luck.

---

# PART V — Core Shared Gameplay Systems (Button Phone, Witness Stealth & Gossip, Heat/Raids, Stashes & Vespa Vehicles)

## 5.1 The Analog Button Phone (Feature Phone) System
Every single one of the 5 playable roles in Nadia Union carries an indestructible physical-keypad feature phone (classic Nokia-style handset). It serves as the unified diegetic communication, economy, stealth-evidence, and whistleblowing hub.

### Universal Phone Capabilities
| Feature / App | Keybind | Gameplay Function | Evidence / Stealth Liability |
| :--- | :--- | :--- | :--- |
| **Equip / Put Away Handset** | `Tab` or `P` | Raises the physical handset into the character's hand (diegetic green/cyan backlit LCD overlay on bottom-right screen). | Emits a pale cyan light pool on the character's face at dusk/sunset (`4:00–4:40` each Day) and inside unlit sheds. |
| **Voice Calls & Quick-Pings** | `1–6` in Phone Menu | Direct voice or instant preset transactional quick-pings to other roles & NPCs (e.g., *"Auditor at checkpost!"*, *"Boat docking at jetty"*, *"Meet at VIP Pond"*). | Speaking loudly or pacing during calls can be overheard by a Reporter using Pocket Dictaphone (`5m`, or `10m` upgraded). |
| **SMS Inbox & Burner SIM** | Phone Menu | Receives official grant notices, Contractor job quotas, Scrap Dealer rates, informant tips, and blackmail demands. **Burner SIM (`600 BDT`)** sends anonymous leaks/stings with zero sender ID. | Unpurged shady SMS threads on primary SIM **immediately spike Heat / Scandal (`+25%`)** if Police frisk the player and audit their phone! Holding `Delete` for `1.5s` clears a thread. |
| **Mobile Wallet** | Phone Menu | Stores clean official wages, Union tenders, and editorial bounties. Safe from roadside muggings. | Creates a permanent auditable digital trail exposed during deep High-Heat audits (`> 60%`). |
| **0.3MP Pinhole Camera** | `RMB` / Camera App | Captures photographic evidence of crimes (bamboo rebar, Expense Board chalking, briefcase payoffs, scrap rebar loading). | **Default Hardware Tell:** Loud mechanical **SHUTTER CLICK** audible within `15m` + bright **1-frame white camera flash** that instantly alerts facing guards/players! (Reporter can buy *Silent-Shutter Mod* for `700 BDT`). |
| **Covert Voice Recorder** | `T` / Recorder App | Records nearby spoken bribes or illegal build directives (`6s` uninterrupted recording within `5m`). | Shows a subtle pulsing red dot on screen; usable as blackmail leverage or Reporter corroboration. |
| **Ringtone vs. Silent Mode** | `M` while Phone Open | **Ringtone ON:** Loud polyphonic chirp prevents missed alerts/boat dockings. **Silent Mode ON:** Complete stealth (zero keypad beeps or ringtones), but requires manually glancing at the screen. | Loud ringtone while hiding behind fences, bamboo groves, or cutting cement bags **instantly blows stealth cover within `15m`**! |
| **Battery & Charging** | Automatic Drain (`0–100%`) | Calls, camera flashes, optical zoom, and flashlight drain battery. At `0%`, phone shuts off until charged (`5s` hold at wall socket). | **Fixed Charging Outlets on Map:** VIP Fish Pond Pavilion (`B03`), Clinic Main Counter (`B18`), VIP Clinic Nurse Station (`B20`), Tool & Plastering Shed (`B08`), Material Supply Depot Desk (`B06`), Reporter Press Tent (`B23`), Waiting Area (`B21`), and all Village Homesteads (`B25A–C`, `B26A–D`). |

---

## 5.2 Witness Sight & Bad Experience Gossip System (Zero Random Chatter)

Villagers in Nadia Union **never** spam unprompted gossip. The village remains peaceful unless a crook slips up and activates one of **two strict deterministic triggers**:

### Trigger A — Direct Sight ("Caught in the Act")
Implemented in Godot via a lightweight, beginner-friendly 3-step check inside the NPC villager controller (`scripts/npc_villager_witness.gd`):
1. **Dirty Action Flag (`is_doing_dirty_action`):** Set to `true` **ONLY** while a crook is visibly carrying illicit/fake items (green bamboo, painted rods with wet drips, bulging cash briefcase `≥ 65%` skim, uncovered "NOT FOR SALE" medicine crate, stolen rebar) OR holding `E` on an active scam minigame. Honest actions NEVER trigger this flag.
2. **Distance + `100°` Vision Cone + Single Line-of-Sight Raycast:**
   - Check all awake NPC villagers within **`12.0m – 15.0m`** (`16.0m` during Surprise Audit event).
   - Compute angle between the villager's forward facing vector and direction to the crook. Must be within **`±50°` (`100°` total front vision cone)**.
   - Fire a single Godot `PhysicsRayQueryParameters3D` raycast from villager eyes (`Y + 1.55m`) to crook chest (`Y + 1.25m`). **Red-brick compound walls (`F01`), corrugated tin fences (`F02`), whitewashed clinic walls (`F05`), building meshes, and dense Mango/Bamboo trunks block line of sight!** (Low wooden rails & woven bamboo fences allow partial visibility!).
3. **`1.5-Second` Grace Window (`witness_timer_seconds`):**
   - While unbroken sight holds, `witness_timer_seconds` increments smoothly toward `1.5s`.
   - **Crook HUD Warning:** A subtle **blinking yellow Eye Icon** pops onto the crook's HUD the moment a villager starts filling the timer, giving the crook a fair `1.5s` window to cancel the action or duck behind a wall, tin fence, or tree!
   - If `witness_timer_seconds >= 1.5s`: The villager pops a cartoon **`?` -> `!`** overhead icon, gasps audibly, walks briskly toward the **Village Tea Stall (`B17`)**, another villager, or the **News Reporter**, and emits a gossip clue!

### Trigger B — Bad Experience (Delayed Post-Transaction Tell)
Even if a crook hid behind a wall with `100%` stealth, a villager who **consumes or interacts with a fraudulent product** discovers the scam `5–10 seconds` later and starts complaining publicly:

| Role | Direct Sight Gossip Triggers (Must Hide Behind Cover!) | Delayed Bad Experience Gossip Triggers |
| :--- | :--- | :--- |
| **Politician (Chairman)** | Seen accepting a fat kickback envelope, skimming the ribbon-cutting event box, wiping/writing on the Clinic Expense Board, or sprinting with a cash-dripping briefcase (`≥ 65%` skim). | Villagers compare a tiny waist-high Village Upgrade against a massive *"LARGE"* invoice on Notice Board Plaza (`B04`), or riot over missing clinic medicine caused by a starved budget. |
| **Construction Worker** | Seen carrying bright green bamboo toward concrete forms, painting bamboo rods grey (`15s` wet paint drip trail!), watering down cement (`10s` jelly wobble!), prying the Depot rear tin panel, or sneaking steel off-site. | Villager crosses a heavily compromised Village Bridge section (`2+` fake sections built!) and feels a specific pier dip/shake with a puff of cement dust! |
| **Wholesaler** | Seen snapping a Red Magnet under the scale pan, scooping white pebbles/sand into rice, cutting cement sacks with ash, pouring water into milk cans, scraping oil expiry stickers, rust-painting rebar, or hiding sacks in the Secret Backroom Shed (`B12`). | Customer walks away from the Haat complaining aloud: *"This milk is watery!"*, *"Pebbles in my rice!"*, *"Only 600 grams for a full kilo!"*, or *"Robbery prices on the board!"* |
| **Clinic Worker** | Seen decanting government syrup at the sink/tap, mixing crimson food dye into sugar-water, scraping expiry foil with a razor, swapping pills for candy, paying an idle NPC to fake-cough, editing the Expense Board, or smuggling medicine crates. | Sick patient tastes watery sugar-syrup or chalk candy pills (`+15` stamina cough emote!), villager gasps at a `Tk 20,000` pillow on the Expense Board, or a bored Fake Patient slips up munching *jhalmuri*! |

### Anti-Spam Gossip Cooldown Rule
- Each NPC villager gossips **ONCE** per witnessed or experienced incident (displaying a directional comic speech bubble for **`15 seconds`** near the Tea Stall `B17`, another villager, or the Reporter).
- Afterward, that villager enters a **`30–45 second` personal cooldown** so the map never floods with noisy text clutter.

---

## 5.3 Heat / Scandal Tiers, Reporter Busts & Anti-Camping Rules

Every Crook tracks a **`0.0 – 100.0` Heat / Scandal Meter** (synced to `PLAYS.heat` at Day End and logged on every `ACTS.heat_delta`):

| Heat / Scandal Range | Status Tier | World & NPC Consequences |
| :--- | :--- | :--- |
| **`0% – 25%`** | **Clean / Respected** | Police guards salute or wave you past the Checkpost (`B22`); Reporters only request routine quotes. |
| **`26% – 60%`** | **Watched / Rumors** | Checkpost guards perform spot inspections on wheelbarrows/handcarts/hampers; Auditors spot-check scales, syrup jugs, and chalk boards. |
| **`61% – 85%`** | **Suspect / Active Audit** | Mandatory Checkpost pat-downs & phone SIM 2 / SMS log audits; full physical stock counts; Public Approval / Village Health drains continuously; Contractor/Depot Clerk refuse cheap bribes. |
| **`86% – 100%`** | **Busted / Raid Warrant** | Active Police Audit pursuit; unbanked Pocket Cash & illicit inventory confiscated; `10-second` Panic/Detention lockout; assets at main workspace temporarily sealed. |

### Reporter "BREAKING NEWS!" Bust Mechanics & Anti-Camping Protection
- **Uploading Verified Proof:** After photographing an active crime or chipped fake structure (Validity `≥ 80%`), the Reporter holds `E` for `3.0 seconds` at the **Reporter Press Tent (`B23`)** or via mobile press wire to publish **"BREAKING NEWS!"**
- **Bust Effect on Target Crook:**
  1. Wipes **`100%` of the crook's unbanked Pocket Cash** immediately!
  2. Locks the crook in a **`10-second` slapstick Panic Excuse Animation** (`Anim_Panic_Excuse_Loop` — waving hands frantically yelling *"Fake news! Opposition conspiracy!"*).
  3. Adds **`+20%` to the Reporter's Exposé Meter** (and deducts `10%` from rival Team Vault + grants Bounty Bonus in `5v5` mode).
- **Anti-Camping Rule (Preventing Targeting One Player All Match):**
  - Busting the **exact same crook twice in a row** yields only **`+10%` Exposé Meter** instead of `+20%`.
  - To trigger an Immediate Truth Victory (`100%` Exposé Meter), the Reporter **MUST land verified busts across at least 3 different crooks**!

---

## 5.4 Vintage Teal Vespa Scooter Vehicle Mechanics (`vespa_scooter.gltf`)

Four drivable vintage teal **Vespa Scooters** (`assets/models_3d/vehicles/vespa_scooter/vespa_scooter.gltf`) are parked at strategic civic hubs on the 320m × 220m map (`V01` Union Parishad, `V02` Reporter Press Tent, `V03` Village Haat Bazaar Office, `V04` Clinic Main Driveway):

| Parameter | Value | Gameplay Behavior & Comic Polish |
| :--- | :--- | :--- |
| **Mount / Dismount** | Press `E` within `2.2m` | Smooth `0.6s` hop-on animation; player sits upright with hands gripping handlebars. Any player may borrow any unattended Vespa! |
| **Top Speed / Acceleration** | `13.5 m/s` on brick roads (`9.5 m/s` on dirt trails) | Doubles traversal speed (`3.5×` walk speed, `2.1×` sprint speed), letting the Reporter intercept across River Ichamati in `~12 seconds` or crooks race to Hidden Stashes during the 40s Sunset Dash! |
| **Carry Restriction** | Pockets & Small Props ONLY | Players **cannot** drive a Vespa while pushing a Wheelbarrow, Handcart, or carrying heavy shoulder loads (cement bag / rebar bundle / bamboo bundle / heavy laundry hamper) — keeps hauling high-tension! |
| **Audio & Visual Stealth Tell** | Classic 2-stroke *"putt-putt-BRAAAP!"* engine (`22m` hearing radius) + pale exhaust puff VFX | High visibility and loud engine sound immediately alert nearby players & Checkpost guards; horn (`H`) makes villagers jump aside comically! |
| **Monsoon Day 2 Physics** | `-20%` traction on wet dirt backpaths | Tight turns on muddy Day 2 trails trigger hilarious mild rear-wheel fishtail skids kicking up mud droplets! |
| **Dusk Headlight** | Auto-enables during Sunset Banking Dash (`4:00–4:40`) | Casts a warm amber `SpotLight3D` cone along the dark dusty-rose brick road. |

---

# PART VI — Role #1: Politician / Local Chairman (Union Parishad Chairman)

## 6.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Politician Front A-Pose](../assets/characters/politician_chairman/politician_front_apose.png) | ![Politician Body Turnaround](../assets/characters/politician_chairman/politician_body_turnaround.png) | ![Politician Head Turnaround](../assets/characters/politician_chairman/politician_head_turnaround.png) |

- **Asset Files:**
  - `assets/characters/politician_chairman/politician_front_apose.png` (`1728×2304` — front A-pose modeling & rigging reference)
  - `assets/characters/politician_chairman/politician_body_turnaround.png` (`2688×1512` — 6-view body orthographic sheet: Front, Left, Right, Back, Top, Bottom)
  - `assets/characters/politician_chairman/politician_head_turnaround.png` (`2688×1512` — 6-view head sculpt sheet derived from `base_head_turnaround.png`)
- **Visual Design & Silhouette:** Rotund, proud cartoon silhouette (`height ~1.76m`); wears an ironed off-white traditional Bangladeshi **Panjabi & pajama trousers**, a dark olive-green sleeveless **waistcoat (neta vest)**, brown leather dress sandals, gold analog wristwatch, slicked-back black hair, heavy expressive arched eyebrows, broad chubby jaw, and smug grin. Optional tinted sunglasses prop toggle during Ribbon-Cutting & Campaign Strides.

## 6.2 Role Overview, Core Fantasy & Tension
- **Role Name:** Politician (Local Union Parishad Chairman / Neta / VIP)
- **Primary Hubs:** Union Parishad Complex — Chairman's Office (`B01`), Govt Treasury Vault (`B02`), VIP Fish Pond (`B03`), Welcome Gate & Notice Board Plaza (`B04`).
- **Core Fantasy:** You are the undisputed political patron of Nadia Union. Every Taka of government development funding for the Village Bridge, VIP Clinic Ward, and Union Health Clinic flows through your official rubber stamp and signature. You never touch a trowel, carry bricks, or inhale cement dust. Instead, you secretly drag the Skim Slider on daily grants, squeeze Bazaar Tax from the Wholesaler, order oversized ceremonial Village Upgrades while secretly funding tiny waist-high versions, alter chalk numbers on the Clinic Expense Board, funnel physical dirty cash through your private **VIP Fish Pond Laundromat**, buy off Police Auditors and Reporters, and ruthlessly plant contraband to frame Construction Workers when scandals erupt!
- **Core Tension:** **Public Approval (`≥ 55%` Electoral Survival)** vs. **Personal Greed (Skimmed Taka & Laundered Wealth)** vs. **Scandal & Police Audit Exposure (`0–100%`)**. Starving sites degrades bridge strength and causes clinic riots; allocating `100%` honestly keeps approval high but leaves your vault empty!
- **Win / Progression Goals:** Amass top clean laundered Taka in the VIP Fish Pond safe (`S01`, base target `200,000 BDT × scale`), maintain Public Approval above `55%`, keep Scandal below `85%`, and survive Opening Day without bridge collapse penalties or Police Unfair-Cut busts.

## 6.3 Chairman's Dual-SIM Button Phone System
Kept in a worn leather belt holster or crisp Panjabi chest pocket:
- **SIM 1 (Official Union Line):** Receives ministerial grant notices, clinic supply petitions, and official Auditor schedules. Zero legal risk if inspected.
- **SIM 2 (Syndicate / Kickback Line):** Routes Contractor kickbacks, Scrap Dealer black-market steel dividends, and black-bag payoffs. **If seized or audited while active or unpurged, Scandal spikes `+25%` immediately!**
- **Burner SIM (Scapegoat Line):** Single-use consumable SIM (`600 BDT`) used to send anonymous tips to the Reporter framing Construction Workers or Wholesalers for material theft.
- **VIP Direct Dial & Priority Pings:** Non-negotiable pings to Contractor/Worker, Auditor, Depot Clerk, Scrap Dealer, Clinic Worker, and Reporter (*"Meet at VIP Fish Pond immediately"*, *"Inflate Clinic Expense Board"*, *"Delay inspection 10 minutes"*, *"Pave my private pond dock"*).
- **SMS Broadcast (Propaganda Blast):** Bulk village SMS (*"Free cold syrup courtesy of your Chairman!"*, *"Opposition bridge slander refuted!"*) granting temporary Public Approval surges.
- **Digital Wallet & Grant Allocation App:** Signs daily Bridge & Health grants via the `0–70%` Skim Slider and diverts ghost-worker wages.
- **0.3MP Camera & Voice Recorder:** Captures staged selfies with smiling clinic patients OR covertly records Police Officers/Contractors accepting bribes for blackmail leverage!
- **Tactical Audio/Battery:** Blaring brass VIP ringtone asserts status in plazas, but ringing on SIM 2 near the Press Tent (`B23`) or Police Checkpost (`B22`) reveals illicit caller IDs! Recharge at VIP Fish Pond Pavilion (`B03`), Clinic desk (`B18`), or Notice Board station (`B04`).

## 6.4 End-to-End Daily Workflow (7-Step Chairman Loop)
1. **Morning Grant Reception & Skim Allocation (`0:00–0:30`):** Read exact secret Treasury wave inside Chairman's Office (`B01`) / Govt Treasury Vault (`B02`); pick 1 of 3 Daily Village Upgrades (**Golden Welcome Gate**, **VIP Fish Pond Expansion**, or **Giant Chairman Statue** in Small/Medium/Large); drag **Skim Slider (`0–70%`)** on Bridge & Health grants and set **Bazaar Tax % (`0–70%`)** before the 30s auto-release!
2. **The Campaign Stride (Route A — High Visibility):** Stride solemnly past Welcome Gate (`B04`), Notice Board Plaza, Clinic Main (`B18`), and Waiting Area (`B21`), greeting villagers, distributing charity envelopes, and slapping full-color propaganda posters over critical press notices.
3. **Backroom Collusion & Kickback Extraction (Routes B & C):** Duck down secluded footpaths or ride Teal Vespa (`V01`) to collect cash kickback envelopes from the Construction Worker/Contractor at the Bridge (`B05`), Wholesaler at Depot (`B06`), or Scrap Dealer at the Riverside Jetty (`B09`).
4. **Ledger Cooking & Voucher Forgery:** Visit the **Clinic Expense Board (`B21`)** to wipe old chalk tallies and write inflated figures; stamp doctored carbon delivery vouchers at Material Supply Depot (`B06`) and insert **Ghost-Worker names** (`600 BDT/ghost/day`) onto public rosters.
5. **VIP Fish Pond Laundering (`B03` / `S01`):** Funnel dirty briefcase cash into the sub-floor iron vault under the VIP Fish Pond pavilion as *"Commercial Fingerling Sales"* (cleans cash at a `10%` bookkeeping fee over 1 shift cycle into audit-proof Laundered Wealth!), and toss fish feed pellets as innocent cover!
6. **Crisis Intervention & Scapegoating:** Intercept Auditors with reclassification bribes (`3,000–6,000 BDT`), buy Reporter advertising retainers (`2,500–5,000 BDT`), rip exposés off Notice Board Plaza, or plant marked Depot rebar inside a worker's wheelbarrow to frame them!
7. **Sunset Reconciliation (`4:00–4:40`):** Race back to VIP Fish Pond safe (`S01`) to bank bulging Pocket Cash, switch phone back to SIM 1, wipe SIM 2 call/SMS logs, and review Public Approval before the bell rings.

## 6.5 Chairman's 4 Map Navigation Routes
- **Route A — The Campaign Trail (Main Brick Road — High Visibility):** Welcome Gate (`B04`) -> Notice Board Plaza -> Clinic Main (`B18`) -> Waiting Area & Expense Board (`B21`) -> VIP Clinic Ward (`B20`) -> Village Bridge (`B05`). Generates passive Public Approval; crosses Reporter (`B23`) & Police Checkpost (`B22`) LOS — NEVER carry a dripping briefcase here!
- **Route B — The Kickback Loop (Work-Site Corridor — Medium Visibility):** Material Supply Depot (`B06`) -> Cement Mixers & Rebar Yard (`B07`) -> Tool & Plastering Shed (`B08`) -> Village Bridge (`B05`). Supervises builds and collects kickbacks; vulnerable to workers snapping covert phone photos!
- **Route C — The Dirty Money Riverbank (Stealth Backpath — Low Visibility):** VIP Fish Pond (`B03`) -> East Homesteads (`B26`) / Ferry (`B24`) -> Bamboo Harvest Grove (`B10`) -> Scrap Dealer Yard Jetty (`B09`). Concealed from Checkpost; high-value scandal photo if Reporter catches your crisp white Panjabi emerging from the Scrap Yard!
- **Route D — The Damage Control Triangle:** Notice Board Plaza (`B04`) <-> Police Checkpost (`B22`) <-> Reporter Press Tent (`B23`). Fast intercept loop for bribing Auditors or silencing breaking stories.

## 6.6 Complete Chairman Powers, Income Streams & Money Sinks

### Chairman Political Powers & Scams
1. **Skim Slider (`0–70%`) on Bridge & Health Grants** (see Section 3.2).
2. **Bazaar Tax Squeeze (`0–70%`) on Wholesaler Stall Sales** (auto-deducted each sale).
3. **Size-Swap Upgrade Overbilling:** Post a *"LARGE"* invoice (`Giant Chairman Statue` / `Golden Welcome Gate` / `VIP Pond Pavilion`) on Notice Board Plaza (`B04`) while funding only a *"SMALL"* waist-high build — pocketing the budget gap! (Reporter catches by comparing Clipboard against the tiny physical upgrade!)
4. **Ribbon-Cutting Ceremony Skim:** Stage premature inaugurations at Village Bridge (`B05`) or VIP Clinic Ward (`B20`) with the Reporter for `+15% to +25%` Public Approval + temporary *"Official PR Buff"* delaying critical press, while skimming the ceremonial event donation box!
5. **Clinic Expense Board Chalk Inflation:** Alter chalk tallies at `B21` (e.g., chalking `60` bags of cement when `20` arrived; `25,000 BDT` for `4,000 BDT` tents). Must sync forged Depot vouchers or leave chalk-dust evidence!
6. **Ghost-Worker Payroll Scam:** Add phantom laborer names to Depot (`B06`) & Notice Board (`B04`) rosters to pocket `600 BDT/ghost/day` — exposed if an Auditor runs a physical site headcount!
7. **VIP Fish Pond Estate Diversion:** Divert municipal bricks/labor to upgrade VIP Fish Pond (`Level 1 -> 3`), expanding shift laundering ceilings and installing an iron-latched concrete safe!

### Chairman Income Table (Base BDT × `treasury_scale_multiplier`)
| Income Source | Type | Payout Range (BDT) | Location / Trigger | Risk Level |
| :--- | :--- | :--- | :--- | :--- |
| Official Chairman Stipend | Legit | `1,200 / day` | Union Parishad Grant via Mobile Wallet | Zero Risk |
| Fish Pond Harvest Dividends | Clean / Laundered | `1,500 – 3,500 / cycle` | VIP Fish Pond (`B03`, scales with Levels 1–3) | Low (Auditable) |
| Direct Grant Skimming | Illicit | `5,000 – 15,000 / tranche` | Button Phone Grant App / Treasury Vault (`B02`) | Medium–High |
| Contractor / Worker Kickback | Illicit | `3,000 – 8,000 / phase` | VIP Pond (`B03`) or Bridge (`B05`) Handover | High |
| Ghost-Worker Payroll Skim | Illicit | `600 / ghost / day` | Notice Board Roster (`B04`) / Depot (`B06`) | Medium |
| Expense Board Line Padding | Illicit | `2,000 – 5,000 / cycle` | Clinic Expense Board (`B21`) | High |
| Bulk Scrap Diversion Royalty | Illicit | `2,500 – 6,000 / barge` | Scrap Dealer Yard Jetty (`B09`) | Very High |
| Commercial Permit / Bazaar Tax | Gray / Illicit | `800 – 2,000 / vendor` | Village Haat (`B16`) / Homesteads (`B25–26`) | Medium |

### Chairman Expenditures & Money Sinks
- **Populist Patronage & Vote Buying:** Waiting Area Syrup Drive (`1,500 BDT` -> `+12%` Approval); Homestead Charity Envelopes (`2,000 BDT` -> `+15%` Approval & suppresses villager tips); Propaganda Banners & Posters (`1,000 BDT` -> `+8%` Approval & covers active exposés).
- **Institutional Payoffs & Suppression:** Auditor Reclassification Payoff (`3,000–6,000 BDT` converts Structural Failure to clerical note); Reporter Retainer (`2,500–5,000 BDT` spikes story for 1 cycle); Depot Clerk Voucher Fee (`1,000 BDT`); Laborer Silence Payoff (`800–1,500 BDT`); Ministerial Auditor Reassignment (`8,000+ BDT` pauses field audits for 1 full Day!).
- **Security & Estate Upgrades:** VIP Attendant / Bodyguard Retainer (blocks casual Police frisks & slows Reporter camera lock); Encrypted Dual-SIM Terminal (`1,500 BDT` PIN-locks SIM 2); VIP Fish Pond Upgrades (`4,000–10,000 BDT` Levels 2 & 3).

## 6.7 Scapegoat Framing System, Concealment & Social Matrix
- **Physical Concealment:** Sub-Floor Safe (`B03`), hiding forged manifests inside Clinic Medical Filing System (`B18`), layering glossy posters over Notice Board exposés (`B04`), dual-entry pocket notebook vs. clean Depot ledger (`B06`), ordering mandatory rapid plaster coats over bamboo pillars, and locking phone to SIM 1 + deleting SIM 2 logs.
- **3-Phase Scapegoat Framing System:**
  1. *Fabricate / Compromise:* Crouch (`Hold E 2.0s`) to plant marked Depot rebar or forged slips inside a targeted worker's wheelbarrow (`Anim_Plant_Evidence_Crouch`), alter Depot sign-out ledger, or bank counter-blackmail recordings on SIM 1.
  2. *Execute Hit:* Call Police Checkpost (`B22`) on SIM 1 to direct an inspection straight to the planted wheelbarrow -> **drops Chairman Scandal `-35%` and raises Public Approval `+10%`**! Or leak anonymous Burner SIM smear to Press Tent (`B23`).
  3. *Backfire Risk:* Framing an operative who holds an audio recording of your kickback triggers a retaliatory front-page leak causing **double Scandal exposure** and crashing Public Approval!
- **Social Matrix:** Co-ops with Construction Worker (50/50 skim splits, off-book Pond paving), Wholesaler (Ghost Challans), Clinic Worker (Expense Board hush money), Police/Auditor (bribe envelopes), Reporter (puff pieces/retainers), and Scrap Dealer (untaxed barge cash) — while every single partner can betray him via phone recordings, Unfair-Cut snitches, or interrogation flips!

## 6.8 Chairman Controls, Minigames, State Variables & Animation Checklist

### Interactive Minigames & Visual Tells
- **Chalk Alteration Minigame (`B21` Expense Board):** Press `E` -> drag line-item inflation sliders without entering the red *Plausibility Hazard Zone* -> press `Space`. Emits chalk dust VFX & audible scratch SFX (`Anim_Wipe_Write_Chalkboard`).
- **Seal Alignment Minigame (`B06` Depot / `B04` Notice Board):** Align wooden Union Parishad seal over 3 duplicate vouchers and click `LMB` inside moving green zones (`Anim_Stamp_Official_Seal`, audible wooden `THUMP-CLACK!`).
- **Aquaculture Ledger Laundering (`B03` VIP Pond):** Hold `E` (`3.0s`) at sub-floor hatch -> stashes Taka bricks (`Anim_Open_Pond_Vault`, `Anim_Stash_Cash_Briefcase`) -> tosses fish pellets (`Anim_Toss_Fish_Feed`) as cover!
- **Populist Speech Cadence (`B04` / `B21`):** Press `[1]` Promise Infrastructure, `[2]` Denounce Opposition, `[3]` Announce Subsidies in rhythm with crowd cheer meters.
- **Ceremonial Ribbon-Cutting (`B05` / `B20`):** Hold `LMB` with golden shears (`Anim_Cut_Ribbon_Snip`, camera flash VFX & crowd applause even if bamboo pokes underneath!).
- **Payoff Calibration Minigame (`B22` / `B23`):** Slide bribe offer past target's hidden greed threshold; lowballing triggers instant refusal & `+15%` Scandal!
- **Overstuffed Briefcase Tell:** At `≥ 65%` skim or high Pocket Cash, Taka edges peek through the briefcase seam and flutter behind when sprinting!

### Godot 4 GDScript State Variables (Full Descriptive Style)
```gdscript
# Politician (Chairman) runtime state variables (kept in Match Server RAM; synced at checkpoints)
var public_approval_percent = 65.0          # Range 0.0 to 100.0 (Re-election survival >= 55.0)
var chairman_scandal_heat = 0.0             # Range 0.0 to 100.0 (Raid warrant at >= 85.0)
var official_union_budget_taka = 100000     # Current day's auditable grant pool
var dirty_pocket_cash_taka = 0              # Physical unbanked briefcase cash (seizable)
var laundered_pond_wealth_taka = 0          # Clean aquaculture wealth (counts toward win)
var active_sim_card_slot = 1                # 1 = Official SIM, 2 = Syndicate SIM, 3 = Burner SIM
var phone_battery_percent = 100.0           # Drains on calls/broadcasts; recharge at stations
var is_phone_silent_mode = false            # Mutes loud brass ringtone for stealth
var syndicate_sim_call_logs = []            # Incriminating SIM 2 log entries (must purge!)
var blackmail_leverage_records = []         # Recorded payoffs against Police/Workers/Wholesaler
var ghost_worker_payroll_count = 0          # Phantom workers generating 600 BDT/day each
var vip_pond_upgrade_level = 1              # Level 1 to 3 (raises daily laundering ceiling)
var current_bridge_skim_percent = 0         # 0 to 70% cut taken from Constructor grant
var current_clinic_skim_percent = 0         # 0 to 70% cut taken from Clinic grant
var current_bazaar_tax_percent = 10         # 0 to 70% automatic tax on Wholesaler sales
var active_pr_buff_timer_seconds = 0.0      # Delays critical media stories after ribbon-cutting
var active_audit_pause_timer_seconds = 0.0  # Freezes field audits after Ministerial Reassignment
var current_scapegoat_target_player_id = -1 # Targeted subordinate for planted contraband framing
```

### Complete Chairman Production Animation & Audio Checklist (20 Clips)
| # | Animation Clip Name | Action / Gameplay Task | Blend & Mode | Attached Prop(s) | Key Audio & Visual Tells |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `Anim_VIP_Walk_Dignified` | Authoritative stroll; hands behind spine | Full-Body · Loop | Gold Watch | Crisp leather sandal steps |
| 2 | `Anim_VIP_Idle_Fan_Newspaper` | Fanning face & adjusting sunglasses | Full-Body · Loop | Folded Gazette, Shades | Soft paper swoosh SFX |
| 3 | `Anim_Carry_Briefcase_Walk` | Walking carrying bulging cash briefcase | Upper-Body · Loop | Leather Briefcase | Leather creak; dripping Taka VFX at `≥65%` |
| 4 | `Anim_Wipe_Write_Chalkboard` | Doctoring Clinic Expense Board (`B21`) | Full-Body · Loop | Damp Rag, Chalk Stick | Chalk scratch SFX, white dust puff VFX |
| 5 | `Anim_Stamp_Official_Seal` | Stamping forged Depot delivery vouchers | Upper-Body · `1.2s` | Wooden Seal, Ink Pad | Solid wooden `THUMP-CLACK` SFX |
| 6 | `Anim_Sign_Ledger_VIP` | Signing doctored accounts & ghost rosters | Upper-Body · `1.5s` | Ink Pen, Paper Ledger | Sharp fountain pen scratch SFX |
| 7 | `Anim_Open_Pond_Vault` | Unlocking VIP Pond sub-floor safe (`B03`) | Full-Body Crouch · `2.0s` | Iron Hatch, Brass Key | Heavy iron latch `CLANK` SFX |
| 8 | `Anim_Stash_Cash_Briefcase` | Stacking bound Taka bricks into safe | Full-Body Crouch · `1.8s` | Bound Taka Bricks | Dense currency stack thud SFX |
| 9 | `Anim_Toss_Fish_Feed` | Scattering aquaculture pellets as cover | Upper-Body · Loop | Feed Scoop | Water splash SFX, feeding ripple VFX |
| 10 | `Anim_VIP_Wave_Crowd` | Waving to constituents along Route A | Upper-Body · `2.0s` | None | Distant crowd murmurs & cheers |
| 11 | `Anim_Speech_Point_Dramatic` | Delivering populist campaign speech | Full-Body · Loop | Handheld Mic | Resonant PA speech cadence audio |
| 12 | `Anim_Cut_Ribbon_Snip` | Slashing red inauguration ribbon | Full-Body · `2.2s` | Golden Shears, Ribbon | Metal `SNIP` SFX, camera flash VFX, applause |
| 13 | `Anim_Handout_Cash_Patronizing` | Paternal shoulder pat + voter cash slip | Upper-Body · `1.8s` | Folded Bank Notes | Quiet paper slide SFX, voter thanks |
| 14 | `Anim_Rip_Slap_Poster` | Tearing press exposé & pasting flyer (`B04`) | Full-Body · `2.5s` | Color Poster, Brush | Paper tear SFX + wet paste slap SFX |
| 15 | `Anim_Bribe_Envelope_VIP` | Passing sealed cash envelope to official | Upper-Body · `1.8s` | Brown Envelope | Paper rustle + smug shoulder pat |
| 16 | `Anim_Plant_Evidence_Crouch` | Planting marked rebar/slip in wheelbarrow | Full-Body Crouch · `2.0s` | Marked Rebar / Slip | Furtive rustle, nervous head scan |
| 17 | `Anim_Phone_VIP_Pace_Call` | Pacing & gesturing on VIP phone call | Full-Body · Loop | Button Phone | Authoritative voice lines |
| 18 | `Anim_Phone_Shielded_Type` | Shielding keypad to delete SIM 2 logs | Upper-Body · Loop | Button Phone | Keypad click SFX, cyan screen glow |
| 19 | `Anim_Phone_VIP_Selfie` | Staged propaganda selfie with patients | Upper-Body · `1.5s` | Button Phone | Shutter click SFX, white flash VFX |
| 20 | `Anim_Phone_Table_Record` | Placing phone face-up to covertly tape deal | Upper-Body · `1.2s` | Button Phone | Light plastic tap on wooden desk |

---

# PART VII — Role #2: Construction Worker / Constructor (Nirman Shromik / Mistri)

## 7.1 Character Visual Reference & 3D Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Construction Worker Front A-Pose](../assets/characters/construction_worker/construction_worker_front_apose.jpeg) | ![Construction Worker Body Turnaround](../assets/characters/construction_worker/construction_worker_body_turnaround.jpeg) | ![Construction Worker Head Turnaround](../assets/characters/construction_worker/construction_worker_head_turnaround.png) |

- **Asset Files:**
  - `assets/characters/construction_worker/construction_worker_model.blend` (`12.1 MB` — **EXISTING 3D BLENDER MASTER MODEL!** Use this exact mesh/scale as the baseline proportion reference for rigging all other 4 characters!)
  - `assets/characters/construction_worker/construction_worker_front_apose.jpeg` (`1728×2304`)
  - `assets/characters/construction_worker/construction_worker_body_turnaround.jpeg` (`2688×1512`)
  - `assets/characters/construction_worker/construction_worker_head_turnaround.png` (`2688×1512`)
- **Visual Design & Silhouette:** Sturdy, burly cartoon builder (`height ~1.74m`) wearing a bright **yellow hard hat**, **orange-and-silver reflective hi-vis safety vest** over a rolled-sleeve beige work shirt, dark charcoal work trousers, dusty boots, thick bushy dark mustache, expressive wide cartoon eyes, and a cotton *gamcha* towel draped over the shoulder during wipe-sweat idles.

## 7.2 Role Overview, Core Fantasy & Multi-Site Architecture
- **Role Name:** Construction Worker / Constructor (*Nirman Shromik / Mistri*)
- **Primary Hubs:** Village Bridge (`B05`), Material Supply Depot (`B06`), Cement Mixers & Rebar Yard (`B07`), Tool & Plastering Shed (`B08`), Scrap Dealer Yard (`B09`), Bamboo Harvest Grove (`B10`), plus side sites: VIP Clinic Ward (`B20`), Secret Backroom Shed (`B12`), Chairman's Daily Upgrade (`B04`/`B03`), and Village Road Pothole Patches!
- **Why 5 Active Job Sites Matter:** Working across 5 distinct build sites guarantees the News Reporter can never win cheaply by camping solely at the Village Bridge!
- **Core Fantasy:** You are the hands on the ground building Nadia Union's marquee infrastructure. Underpaid on paper and squeezed by the Chairman's Skim Slider, you are surrounded by high-value steel rebar, Portland cement, and tools. Choose your strategy every Day: honest master craftsman, stealth steel thief (*Ghost Supply*), paid saboteur substituting grey-painted green bamboo inside bridge piers, or a ruthless double-agent snitching on your own conspirators!
- **Core Tension:** **Time & Grant Budget** vs. **Bridge Structural Integrity (`≥ 60%` for Opening Day Bonus; `< 35%` catastrophic collapse!)** vs. **Personal Taka Greed** vs. **Reporter Tap Hammer & Police Checkpost Suspicion**.

## 7.3 Material Carrying, Inventory Rules & 4 Resource Nodes

### Carrying Capacity Rules
- **Personal Pockets:** Folded Taka notes, button phone, burner SIMs, finishing trowel, wire pliers, brass fittings, forged delivery slips.
- **Hands / Shoulder Carry (`1` Heavy Item):** `1` 50kg cement bag, `1` steel rebar bundle, `1` split-bamboo bundle, OR `1` red clay brick stack. Drops walk speed by `-35%`, disables sprinting, and blocks Vespa riding.
- **Wheelbarrow (`4 – 6` Heavy Items):** Two-handed steering with cargo weight inertia; factory metal wheel emits loud metallic squeak audible up to **`18 meters`**! Upgrading to **Pneumatic Rubber Tires (`800 BDT`)** slashes noise radius to **`4 meters`**! Draping a **Blue Tarpaulin (`E`, `1.8s`)** conceals illicit bamboo/rebar from glance checks, forcing Police to manually lift the tarp!

### 4 Material Resource Nodes
| Location | Materials Collected | Legit vs. Illicit | Risk & Friction |
| :--- | :--- | :--- | :--- |
| **Material Supply Depot (`B06`)** | 50kg Cement bags, Steel Rebar rods, Red Bricks, Binding Wire | Legit (ledger sign-out) OR Illicit break-in via rear pryable tin fence (`F03`) | Over-drawing leaves a paper trail unless you bribe Depot Clerk (`400 BDT`) or sneak through the rear loose tin gap! |
| **Cement Mixers & Rebar Yard (`B07`)** | Mixed 1:2:4 Concrete, Sand, Brick Chips (*khoa*), Bent Rebar Cages | Legit OR Watered/Sand-heavy dilution | Watering `1` cement bag into `3` batches frees `2` intact cement bags for theft — leaves wet pale-grey streaks & `10s` jelly wobble tell! |
| **Bamboo Harvest Grove (`B10`)** | Fresh green bamboo culms, split structural bamboo poles | Illicit rebar substitute OR Legit exterior scaffolding | Cutting bamboo looks normal until hauled into concrete framing forms or dipped in grey paint at Tool Shed (`B08`)! |
| **Tool & Plastering Shed (`B08`)** | Trowels, mallets, plumb bobs, plaster mix, grey paint buckets, tarps | Legit tools & finishing supplies | Fencing high-grade tools at Scrap Yard triggers a missing-tool alert on Notice Board Plaza (`B04`). |

## 7.4 Modular Bridge Architecture, Mandatory 4-Stage Building & 3 Stealth Profit Paths

### Modular 5-Section Village Bridge (`B05`)
The `36m × 9m` Village Bridge is constructed from **5 discrete, independently tracked sections** (`BR1` South Approach Ramp, `BR2` South Pier, `BR3` Center Span Deck, `BR4` North Pier, `BR5` North Approach & Railings), each with **1 Tap Hammer Inspection Node**:
- Only sections built with fake materials flag as compromised!
- **Stealth Threshold Rule (Critical Game Balance!):**
  - **0 Fake Sections (`100%` Integrity):** Rings solid steel; zero cracks; Opening Day truck crosses cleanly for **+15% Reputation Bonus**.
  - **1 Fake Section (`80%` Integrity):** Shows **ZERO visual cracks, dips, or dust**! Completely invisible to the naked eye unless directly witnessed or risked with the Reporter's Tap Hammer! Still passes Opening Day (`≥ 60%`)!
  - **2 Fake Sections (`60%` Integrity):** Borderline pass (`60%`), BUT heavy footsteps/traffic cause **subtle bridge dips, occasional cement dust puffs, and faint hairline cracks visible within `4 meters`**!
  - **3+ Fake Sections (`≤ 40%` Integrity):** Severe wobble, audible creaks, visible cracks (`< 60%` = **biscuit collapse on Opening Day**; `< 35%` = risk of mid-match Monsoon Day 2 partial fracture!).

### Mandatory 4-Stage Build Sequence (Every Build — Honest OR Fake!)
Because **Stage 4 (Plastering)** is mandatory even for 100% honest construction, carrying a plaster bucket NEVER automatically incriminates the Constructor! Once plastered, a section locks permanently (no re-patching cracks).
1. **Stage 1 — Framing (Rebar vs. Bamboo Placement):** Approach empty wooden formwork (`E`) -> `4` vertical reinforcement slots appear (`[1] Steel Rebar`, `[2] Split Bamboo`) -> finish with **Wire-Tying Micro-QTE** (rotate mouse clockwise or tap `E` 4×).
   - *Honest (`4` Steel):* `100%` Integrity, sharp metallic clink.
   - *Corrupt ("The Bamboo Trick"):* Place `1` real Steel Rod in the outer facing slot + `3` **Grey-Painted Split Bamboo Poles** inside (`30%` Integrity; dipping green bamboo in Grey Paint Bucket at `B08` takes `3s` and leaves **wet grey paint drips on the ground for `15 seconds`**!). Saves `3` steel rods to fence!
2. **Stage 2 — Concrete Mixing & Pouring (`B07` -> Site):** Load diesel drum mixer (`Anim_Rip_Pour_CementBag` -> `Anim_Shovel_Scoop_Toss` -> `Anim_Pour_Bucket`), crank diesel motor (`Anim_Crank_Diesel_Engine`, oily black exhaust puff!), mix `6s`, dump into wheelbarrow, wheel to site, tip (`Anim_Wheelbarrow_Dump`), and tamp (`Anim_Tamp_Concrete_Loop`).
   - *Honest (`1:2:4` ratio, `2` cement bags):* Dense charcoal-grey slurry, solid wet thud.
   - *Corrupt ("Watered-Down / Sand-Heavy Mix"):* `1` cement bag + excess sand/canal water -> pale brown watery splash, leaks pale runoff through form seams, and **wobbles like jelly for `10 seconds`**! Pockets `1` full cement bag!
3. **Stage 3 — Bricklaying (Walls & Parapets):** Scoop mortar (`LMB`), set red clay bricks (`E`), tap level (`LMB`).
   - *Corrupt Shortcut (`R` — Rubble Cavity Fill):* Dump broken brickbats (*khoa*) and dirt clods inside double-wythe cavities (`Anim_Dump_Rubble_Cavity`) -> halves brick cost & doubles build speed (`+100%`), slashing shear strength!
4. **Stage 4 — Mandatory Plastering & Cover-Up:** Approach rough masonry (`E`) -> **Surface Smoothing Minigame** (sweep mouse in figure-8 arcs over crosshair grid until `100%` covered). Real-time shader blends smooth grey cement over bamboo/cracks -> raises `Visual Quality` to `95%+`! (**Fast-Set Plaster Mix `450 BDT`** doubles sweep speed!). Exposed ONLY by the Reporter's **Tap Hammer (`Hold E 2s`)** chipping outer plaster to reveal bright green bamboo for `15s`!

### Three Smart Ways to Make Money & Bluff the Reporter
1. **Mix Real & Fake Bridge Sections:** Sneak just `1` bamboo section (zero visual tells!) while building `4` rock-solid steel sections so the Reporter risks triggering the `25s` Wrong-Chip Penalty!
2. **Surplus Material Theft ("Ghost Supply"):** Build the Bridge `100%` honestly so every Tap Hammer check fails — and steal `1–2` surplus real steel bundles / unopened cement bags out the Depot rear gap (`F03`) to fence at the Scrap Dealer Jetty (`B09`)!
3. **Spread Scams Across Side Jobs:** Keep the high-visibility Village Bridge spotless while using hollow bricks and cheap tin on the **VIP Clinic Ward (`B20`)**, **Wholesaler's Backroom Shed (`B12`)**, or **Chairman's Daily Upgrade (`B04`)**!

## 7.5 Constructor Income, Money Sinks, Stealth Stashes & Double-Agent Snitching

### Income Table (Base BDT × `treasury_scale_multiplier`)
| Income Source | Type | Payout Range (BDT) | Location / Trigger | Risk Level |
| :--- | :--- | :--- | :--- | :--- |
| Daily Shift Wage & Bridge Grant | Legit | `500 – 800` + Grant Share | Chairman / Contractor payout | Zero |
| Piece-Rate Build Bonus | Legit | `200 – 400 / section` | Village Bridge (`B05`), VIP Ward (`B20`), Road Patches | Zero (clawed back on failed audit) |
| Side-Job Contracts (Backroom / Ward / Pond) | Legit / Gray | `300 – 3,000 / build` | Haat Backroom (`B12`), VIP Pond (`B03`), Homesteads | Low–Medium |
| Chairman / Contractor Kickback | Illicit | `600 – 1,500 / node` | Per sabotaged node via SMS agreement | Medium (digital trace) |
| Fencing Stolen Materials | Illicit | `450` (Cement) / `1,200` (Rebar) / `700` (Tools) | Scrap Dealer Yard Jetty (`B09`) | High (physical transport) |
| Whistleblower / Unfair-Cut Compensation | Gray | `1,000 – 2,500` or `25%` Chairman skim | Reporter Press Tent (`B23`) or Audit Booth (`B22`) | Very High |
| Extortion / Blackmail | Illicit | `1,000 – 3,000` | Direct via Phone using recorded sabotage orders | High (retaliatory framing) |

### Spending Categories (Money Sinks)
- **Work & Stealth Upgrades:** **Fast-Set Plaster Mix** (`450 BDT`, `2×` cover-up speed); **Pneumatic Rubber Wheelbarrow Tires** (`800 BDT`, cuts wheel squeak `18m -> 4m`); **Hardened Steel Hacksaw & Crowbar** (`650 BDT`, speeds bamboo cutting & Depot rear tin break-in); **Hi-Vis Safety Vest & Clipboard** (`500 BDT`, lowers Checkpost suspicion threshold `-30%`).
- **Stamina & Sustenance:** Oral saline / Water-Syrup & Tea at Clinic Waiting Area (`B21`) or Tea Stall (`B17`) (`50–150 BDT`, restores `+60` stamina if pure, or only `+15` if Clinic Worker diluted it!).
- **Bribes & Anonymity:** Checkpost Guard bypass (`500–1,000 BDT`); Depot Clerk ledger fix (`400 BDT`); Scrap Dealer priority boat load (`300 BDT`); **Burner SIM** (`600 BDT`).

### Hiding Contraband, Stashes & Double-Agent Play
- **Temporary Dead-Drops:** Bury rebar/tools inside **Aggregate & Sand Mounds (`B07`)** (`Hold E 3s`, `Anim_Shovel_Bury_Loop`), tuck steel inside stacked **Bamboo Grove (`B10`)** poles, or throw **Blue Tarps** over loaded wheelbarrows (`1.8s`).
- **Permanent Safe Stash (`S02`):** Crouch over loose floorboard inside **South Village Homestead House 1 (`B25A`)** and hold `E` (`4.0s`) to hide physical Taka (`Anim_Pry_Floorboard_Stash`).
- **Distracting an Inspector (`E`):** Engage approaching Auditor/Reporter in friendly tea small-talk (`6–8s` gaze lock) while an ally wheels contraband past!
- **Double-Agent Whistleblowing:** Collect `0.3MP` photo of bamboo in formwork or recorded kickback SMS -> deliver directly at Press Tent (`B23`, `1,500–2,500 BDT`) or Audit Booth (`B22`, `1,000–2,000 BDT` + temporary Heat immunity), transmit via Burner SIM (safe, lower payout), or leave a physical **Dead-Drop Cache** behind Waiting Area Tent (`B21`) or loose bricks at Notice Board Plaza (`B04`)!

## 7.6 Constructor Minigames, State Variables & Animation Checklist

### Special Theft & Harvest Minigames
- **Depot Rear Tin Fence Break-In (`F03`, Crowbar equipped, `Hold E`):** **Rhythmic Tension-Bar Minigame** — release `E` inside the narrow green bar `3` consecutive times (`Anim_Pry_Tin_Loop`). Success = quiet dull groan; Fail = violent metallic **`CLANG!`** heard within `25m` leaving a visibly warped tin panel!
- **Bamboo Harvesting (`B10`, Machete/Saw equipped):** **3-Hit Rhythm Chop Minigame** (`Anim_Chop_Bamboo_Swing`, cellulose chip VFX) -> `2.5s` kneel to bind jute-rope shoulder bundle (`Anim_Kneel_Tie_Bundle`).

### Godot 4 GDScript State Variables (Full Descriptive Style)
```gdscript
# Construction Worker runtime state variables
var worker_stamina_percent = 100.0            # Range 0.0 to 100.0 (refilled at Clinic/Tea Stall)
var shoulder_carried_item_name = ""           # Empty or 1 heavy item (cement_bag / rebar / bamboo / bricks)
var wheelbarrow_cargo_items = []              # Max 6 heavy items; visible unless tarp-covered
var is_wheelbarrow_tarp_covered = false       # Hides illicit cargo from glance checks
var has_pneumatic_rubber_tires = false        # Cuts wheelbarrow squeak radius 18m -> 4m
var has_crowbar_and_hacksaw = false           # Unlocks Depot rear tin break-in & fast bamboo chop
var pocket_cash_taka = 0                      # Unbanked physical cash (vulnerable to busts)
var mobile_wallet_taka = 0                    # Official wages (traceable in deep audit)
var homestead_floorboard_stash_taka = 0       # Safe banked cash at South Homestead S02
var worker_heat_level = 0.0                   # Range 0.0 to 100.0
var phone_battery_percent = 100.0
var is_phone_silent_mode = false
var has_burner_sim_card = false
var saved_evidence_items = []                 # Captured photos, recordings, forged slips

# Per-Section Modular Build Node State (5 Bridge Sections + Side Jobs)
var build_stage_index = 0                     # 0=Unbuilt, 1=Framed, 2=Poured, 3=Brickwork, 4=Plastered(Locked)
var installed_steel_rebar_count = 0           # Honest requires 4
var installed_bamboo_pole_count = 0           # Any > 0 flags section as FAKE to Tap Hammer!
var concrete_cement_ratio = 1.0               # 1.0 = Honest 1:2:4; 0.35 = Watered/Sand-Heavy
var section_structural_integrity = 100.0      # Range 0.0 to 100.0
var section_visual_quality = 0.0              # Hits 95%+ after mandatory Plastering Stage 4
var is_plaster_chipped_exposed = false        # True for 15s when Reporter Tap Hammer hits a fake!
```

### Complete Construction Worker Production Animation & Audio Checklist (25 Clips)
| # | Animation Clip Name | Action / Gameplay Task | Blend & Mode | Attached Prop(s) | Key Audio & Visual Tells |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `Anim_Pickup_Heavy_Shoulder` | Lift cement/rebar/bamboo to shoulder | Full-Body · `1.2s` | Cement / Rebar / Bamboo | Cloth rustle, heavy grunt, dust puff VFX |
| 2 | `Anim_Carry_Heavy_Walk` | Weighted walk carrying heavy load | Upper-Body · Loop | Cement / Rebar / Bamboo | Heavy boots, steel clink, leaking grey cement dust |
| 3 | `Anim_Wheelbarrow_Grab` | Grip dual wheelbarrow handles | Full-Body · `0.8s` | Wheelbarrow | Handle grip clunk |
| 4 | `Anim_Wheelbarrow_Push` | Push & steer loaded 6-slot barrow | Full-Body · Loop | Wheelbarrow + Cargo | Loud `18m` squeak (or quiet `4m` rubber roll) |
| 5 | `Anim_Wheelbarrow_Dump` | Tip wheelbarrow into formwork/scale | Full-Body · `1.5s` | Wheelbarrow | Heavy wet splash / brick clatter SFX |
| 6 | `Anim_Pry_Tin_Loop` | Break into Depot rear loose tin (`F03`) | Full-Body Crouch · Loop | Crowbar | Creaking tin; loud `25m` `CLANG` on fail |
| 7 | `Anim_Chop_Bamboo_Swing` | Cut bamboo culms at Grove (`B10`) | Full-Body · `0.9s` | Machete / Saw | Hollow `THWACK`, splinter chip VFX |
| 8 | `Anim_Kneel_Tie_Bundle` | Bind 3 cut culms into bundle | Full-Body Kneel · `2.5s` | Jute Rope + Bamboo | Rope tension friction sound |
| 9 | `Anim_Slot_Rebar_Vertical` | Slide steel rod or bamboo into form | Upper-Body · `1.0s` | Rebar / Bamboo Pole | Sharp steel ring vs. hollow wood clack |
| 10 | `Anim_Twist_Wire_Pliers` | Tie formwork intersections with wire | Upper-Body · Loop | Pliers + Wire | Crisp metallic twist clicks |
| 11 | `Anim_Rip_Pour_CementBag` | Tear & pour 50kg cement bag into mixer | Full-Body · `2.0s` | Cement Bag | Heavy paper rip, thick grey dust cloud VFX |
| 12 | `Anim_Shovel_Scoop_Toss` | Shovel sand/khoa or bury contraband | Full-Body · Loop | Shovel | Gritty scrape, sand particle arc VFX |
| 13 | `Anim_Crank_Diesel_Engine` | Hand-crank diesel concrete mixer (`B07`) | Full-Body · `1.8s` | Engine Crank | Diesel cough/sputter, black exhaust puff VFX |
| 14 | `Anim_Turn_Mixer_Wheel` | Tilt rotating mixer drum to discharge | Full-Body · `1.4s` | Mixer Wheel | Geared iron clank, slurry pour SFX |
| 15 | `Anim_Tamp_Concrete_Loop` | Pack poured concrete in formwork | Full-Body · Loop | Steel Tamping Rod | Wet squelch / rhythmic compaction thump |
| 16 | `Anim_Bricklay_Loop` | Scoop mortar, spread bed, stack bricks | Upper-Body · Loop | Trowel + Red Brick | Wet mortar splat, dry brick tap clack |
| 17 | `Anim_Dump_Rubble_Cavity` | Corrupt shortcut: dump brickbats in wall | Full-Body · `1.5s` | Rubble Basket | Rubble rattle SFX, dust puff |
| 18 | `Anim_Plaster_Sweep_Loop` | Mandatory smooth wet plaster cover-up | Upper-Body · Loop | Wooden Float / Screed | Soft scraping hiss, real-time wet shader blend |
| 19 | `Anim_Drape_Tarp` | Cover wheelbarrow/stash with blue tarp | Full-Body · `1.8s` | Blue Canvas Tarp | Heavy polyethylene canvas snap/rustle |
| 20 | `Anim_Phone_Hold_Idle` | Inspect keypad button phone screen | Upper-Body · Loop | Button Phone | Pale cyan face glow light at dusk |
| 21 | `Anim_Phone_Thumb_Type` | Send SMS / Wallet / Purge logs | Upper-Body · Loop | Button Phone | Plastic keypad chirps (unless Silent) |
| 22 | `Anim_Phone_Call_Ear` | Voice call or secret call recording | Upper-Body · Loop | Button Phone | Muffled speaker voice / ringtone |
| 23 | `Anim_Phone_Camera_Aim` | Snap 0.3MP evidence photo | Upper-Body · `1.2s` | Button Phone | Loud `15m` shutter click + white flash VFX |
| 24 | `Anim_Bribe_Slip_Discreet` | Low waist-level Taka payoff to guard/clerk | Upper-Body · `1.5s` | Folded Taka | Soft paper rustle, glancing head turn |
| 25 | `Anim_Pry_Floorboard_Stash` | Hide cash under Homestead floor (`S02`) | Full-Body Crouch · `2.5s` | Taka Bundle | Creaking timber plank, hollow stash thud |

---

# PART VIII — Role #3: Wholesaler (Paikar / Material Supplier & Village Haat Broker)

## 8.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Wholesaler Front A-Pose](../assets/characters/wholesaler/wholesaler_front_apose.png) | ![Wholesaler Body Turnaround](../assets/characters/wholesaler/wholesaler_body_turnaround.png) | ![Wholesaler Head Turnaround](../assets/characters/wholesaler/wholesaler_head_turnaround.png) |

- **Asset Files:**
  - `assets/characters/wholesaler/wholesaler_front_apose.png` (`1728×2304`)
  - `assets/characters/wholesaler/wholesaler_body_turnaround.png` (`2688×1512`)
  - `assets/characters/wholesaler/wholesaler_head_turnaround.png` (`2688×1512`)
- **Visual Design & Silhouette:** Stout, bearded rural Bengali merchant (`height ~1.73m`) wearing a crisp white embroidered **prayer cap (*tupi*)**, cream short-sleeved collared shirt, iconic **blue-and-green checkered traditional *lungi***, dark rubber sandals, hip-mounted leather cash pouch, wooden carbon-challan clipboard tucked under the left arm, and ballpoint pen tucked behind the right ear!

## 8.2 Role Overview, Core Fantasy & Dual Market+Supply Domain
- **Role Name:** Wholesaler (*Paikari Byabshayi* / Material Supplier & Syndicate Broker)
- **Primary Hubs:** Village Haat & Marketplace — Wholesaler's Main Stall (`B11`), Secret Backroom Shed (`B12`), Rice & Onion Warehouse (`B13`), Wholesaler's Station & Weighing Station (`B14`), Fish & Vegetable Stalls (`B15`), Bazaar Management Office (`B16`), Village Tea Stall (`B17`), PLUS Material Supply Depot (`B06`) & Scrap Dealer Yard Jetty (`B09`) across River Ichamati!
- **Core Fantasy:** You are both the **Village Haat Marketplace Boss** AND the **Construction Material Supply-Chain Kingpin** of Nadia Union. Every sack of rice, onion, milk can, cooking oil bottle, 50kg bag of Portland cement, and bundle of steel rebar passes through your scales, chalk price boards, and carbon delivery *challans*. Decide between honest wholesale trading OR running an audacious multi-layered supply racket: hiring the Constructor to erect a **Secret Backroom Shed (`B12`)** to hoard sacks and triple Haat prices, mixing white pebbles/sand into rice, diluting milk cans with drum water, snapping a hidden **Red Magnet** under platform scales (`1 kg -> 600g`), slicing 50kg cement bags to blend in stone ash and resealing them with a curved needle, wire-brushing & grey-painting rusty scrap iron rods with fake `GRADE-60` stencils, billing phantom *Ghost Challan* deliveries, reselling stolen Clinic medicine crates, and running the **Infinite Double-Dip Rebar Loop**!
- **Core Tension:** **Massive Profit Margin** vs. **Bazaar Tax Squeeze (from Chairman)** vs. **Reporter Pocket Scale / Stock Audit Exposure**.

## 8.3 Wholesaler's Button Phone & Diegetic Calculator
Carried in a worn belt holster or ash-dusted shirt pocket:
- **Live Rate & Order Hotline (Voice + Quick-Pings):** Pings Chairman, Constructor, Scrap Boatman, Depot Clerk, Clinic Worker, Police, and Reporter (*"Fresh barge docking at Jetty in 2 mins"*, *"Rebar price dropped — bring scrap now"*, *"Delivering 20 bags — sign the 40-bag challan"*, *"Auditor checking scales — kick the magnet!"*).
- **Diegetic Green LCD Calculator Utility:** Pops up during weigh-ins and haggling to manipulate scrap payouts and inflated challan subtotals.
- **Dual-Ledger SMS & Coded Dialect Communications:** Uses village code words (*"30 sacks of white flour"* = ash-diluted cement; *"old fish iron"* = stolen rebar) — must purge logs daily!
- **Mobile Wallet vs. Physical Cash Rolls:** Official Union tender payouts arrive digitally (monitored); jetty scrap buybacks and clinic medicine fencing use untraceable physical cash.
- **0.3MP Camera & Voice Recorder:** Documents the Chairman rubber-stamping Ghost Challans, workers unloading stolen site rebar at the jetty, or the Clinic Officer handing off "NOT FOR SALE" medicine boxes!
- **Burner SIM (`600 BDT`):** Tips off Police about a worker's theft *immediately after* buying their stolen steel (`-30%` Audit Suspicion!).

## 8.4 End-to-End Daily Workflow (7-Step Wholesaler Loop) & 4 Map Routes
1. **Morning Order, Bazaar Tax & Market Rate Check (`0:00–0:30`):** Listen to Bazaar Office (`B16`) PA horn for today's Chairman **Bazaar Tax %** (`≥ 50%` = Unfair Tax Police Snitch eligible!) and official daily rice/onion/milk prices; check SMS procurement manifests.
2. **Stock Prep & Adulteration (Depot Backroom `B06` / Warehouse `B13` / Main Stall `B11`):** Stock front stalls honestly OR hide behind corrugated panels to mix white sand into rice, pour water into milk, stick fake expiry labels onto old oil bottles, or slice 3 genuine cement bags into 4 ash-diluted bags!
3. **Scale Rigging & Hoard-and-Hike Setup (`B14` / `B12`):** Snap the hidden **Red Magnet** beneath the weighing platform pan; hire Constructor (`3,000 BDT`) on Day 1 to finish the **Secret Backroom Shed (`B12`)**, stack rice/onion sacks inside out of sight, and flip the Haat Price Board to **`3× – 4×`** official rate!
4. **Legitimate Dispatch & Phantom *Ghost Challan* Billing:** Push the heavy 10-slot **Handcart (*Thela-Gari*)** across the Bridge (`B05`) or Ferry (`B24`) to deliver supplies, attempting *Air-Truck Billing* (parking an under-filled cart while forging a 40-bag 3-copy carbon *challan* with a `500 BDT` clipboard bribe!).
5. **The Double-Dip Fencing Loop & Black-Market Clinic Medicine (`B09` Jetty & `B12` Backroom):** Buy stolen Depot rebar (`1,000 BDT/bundle`) and "NOT FOR SALE" government medicine boxes from the Construction Worker & Clinic Worker -> weigh scrap on your rigged scale (`-30%` short-weight!) -> scrub red Depot serial marks with kerosene -> wire-brush/paint/stencil rusty scrap as `G-60` rebar -> export via motorized riverboat OR resell back to the Depot the next morning!
6. **Checkpost Bribery & Inspection Survival:** Stack unaltered factory bags on the **top row** (*"Top-Bag Shield"*) hiding cut bags below; flick the scale magnet into dirt (`Press X`, `0.5s` with Quick-Release Magnet) whenever an Auditor or Reporter approaches within `15m`; slip `600–1,200 BDT` transit passes at Police Checkpost (`B22`).
7. **Sunset Banking & Log Purge (`4:00–4:40`):** Race physical cash to your **Hidden Stash (`S03` behind Village Tea Stall / South Homestead `B25B` grain silo)** or convert liquidity into off-map riverboat trade credit, and purge incriminating SMS logs!

### Wholesaler's 4 Map Routes
- **Route A — The Supply Trunk (Main Brick Road — High Visibility):** Village Haat (`B11–B16`) -> Police Checkpost (`B22`) -> Village Bridge (`B05`) -> Material Supply Depot (`B06`) -> Mixer Yard (`B07`). Needs endorsed challan & Top-Bag Shield!
- **Route B — The Double-Dip Smuggler Loop (North Bank — Low Visibility):** Depot Rear Loose Tin (`F03`) -> Bamboo Harvest Grove (`B10`) -> Scrap Dealer Yard Jetty (`B09`). Bypasses Checkpost completely; watch for Reporter stakeouts in the bamboo!
- **Route C — The Kickback & Billing Circuit (Medium Visibility):** Village Haat -> Clinic Waiting Area & Expense Board (`B21`) -> Clinic Main (`B18`) -> VIP Fish Pond (`B03`) -> Notice Board Plaza (`B04`). Used for selling cheap pillows/curtains to Clinic, collecting medicine crates, and splitting Ghost Challans with Chairman.
- **Route D — Emergency Stash & Backlane Escape:** Scrap Yard (`B09`) / Haat Backroom (`B12`) -> Ferry Ghat (`B24`) -> South Homesteads (`B25B`) & East Homesteads (`B26`).

## 8.5 Complete Wholesaler Scams, Minigames, Visual Tells & Counterplay

| # | Scam / Manipulation | Physical Execution & Minigame | Economic Output | Visual / Audio Tell & Reporter Counterplay |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Hoard & Hike (`B12` + `B11`)** | Hire Constructor to build **Secret Backroom Shed (`B12`)** -> hide rice/onion sacks inside -> flip public Haat Price Board to `3×–4×` official rate! | Massive `+200%–300%` Haat margin (especially on *Onion Crisis* Day!) | Reporter compares **Price Clipboard `[4]`** vs. inflated Price Board OR peeks into `B12` to photograph hidden sacks! |
| **2** | **Sand / Pebbles in Rice (`B11`/`B13`)** | Scoop white gravel behind stall and mix into burlap rice sacks. | `+40%` sellable weight from same stock | Dusty pale puff & grey speckles in rice; exiting NPC customers yell *"Pebbles in my rice!"* & fail Reporter **Pocket Scale `[3]`**! |
| **3** | **Water in Milk (`B11`)** | Pour water from blue roadside drum into stainless milk can. | Doubles servings (`2×` milk revenue) | Thin **bluish-white foam** tell; customers complain *"Watery milk!"* |
| **4** | **Rigged Red Magnet Scale (`B14`/`B09`)** | Crouch (`C`), `Hold E 1.5s` (`0.5s` upgraded) to snap Red Magnet under scale pan. `Press X` to foot-kick into dirt! | Selling: `70kg -> 100kg` (`600g` sold as `1kg`). Buying scrap: `50kg -> 35kg` (`-30%` cost)! | Metallic click tell; Reporter weighs exiting NPC bags with **Pocket Scale `[3]`** (`600g` bust!) or Auditor checks undercarriage! |
| **5** | **Fake Oil Expiry Stickers (`B11`)** | Peel faded labels off rancid oil bottles and stick fresh bright expiry stickers. | Sells expired stock at full price | Direct sight gossip if witnessed behind counter. |
| **6** | **Black-Market Medicine Resale (`B12`)** | Buy stolen "NOT FOR SALE" clinic antibiotics from Clinic Worker and sell to shady NPCs / river barge. | `1,200 – 2,500 BDT` per crate | Stamped government cartons spotted inside `B12` yield instant double-bust photo! |
| **7** | **Cement Bag Cutting ("Ash Dilution") (`B06`/`B13`)** | **3-Phase Minigame:** (1) Slit top seam (`Hold LMB` track) & scoop `12–15kg` virgin cement (`3× LMB`); (2) Shovel grey stone dust/fly-ash (`R` + `3× LMB`) until `50.0 kg`; (3) **Sewing Rhythm Bar** (`5× Space` timing with curved needle + twine)! | Turns `3` genuine 50kg bags into `4` bags (`+33%` yield; `+450 BDT` net; drops `cement_purity` to `65%`) | Irregular top stitching & pale ash powder puff when torn at mixer! Fails Auditor sieve check! |
| **8** | **Scrap Rebar Rust-Painting & `G-60` Stenciling (`B09`/`B08`)** | Scrub rust with wire brush (mouse scrub -> orange oxide cloud) -> wipe dark gunmetal oil-primer rag (`Hold LMB`) -> tap `Space` to stamp `G-60` stencil! Scrub municipal red serials with kerosene (`Hold E 2s`). | `+250%` markup (`1,500–3,500 BDT/bundle`); lowers steel tensile strength to `40%`! | Fresh petroleum smell & orange rust specks in ribs under close inspection! |
| **9** | **Phantom *Ghost Challan* ("Air-Truck Billing") (`B06`)** | Park under-filled cart outside -> **3-Copy Carbon Challan Minigame** (enter inflated qty, place carbon sheet, sign `LMB`, slip `500 BDT` bribe into clipboard base, tear pink copy). | `4,000 – 10,000 BDT` split with corrupt officials | Stock count vs. challan mismatch freezes Depot during full Audit! |
| **10** | **Infinite Double-Dip Rebar Loop (`B06 <-> B09`)** | Deliver `10` steel bundles to Depot -> text workers buyback (`1,000 BDT`) -> buy back `4` stolen bundles at Jetty -> scrub serials with kerosene -> re-deliver & bill Union again next Day! | `2,000 – 6,000 BDT` per cycle | High Route B surveillance risk; Boatman flees if Police sirens approach! |

## 8.6 Wholesaler Income, Money Sinks, State Variables & Animation Checklist

### Income & Upgrades Summary
- **Income (Base BDT × scale):** Legit Wholesale & Haat Sales (`1,500–3,000 / delivery`); Cement Ash Dilution (`+450 / 3 bags`); Rigged Scale (`600–1,800 / weigh-in`); Refurbished Scrap Rebar (`1,500–3,500 / bundle`); Ghost Challans (`4,000–10,000 / invoice`); Double-Dip River Export (`2,000–6,000 / boat`); Selling Black-Market Tools (`450–800 / item`); Informant/Blackmail Dossiers (`1,000–3,000`).
- **Upgrades & Sinks:** **Curved Stitching Needle & Jute Twine Kit** (`400 BDT`, `+50%` reseal speed & cleaner seam); **Quick-Release Neodymium Scale Magnet** (`900 BDT`, `0.5s` foot-kick detach); **Steel-Grey Primer & Stencil Kit** (`700 BDT`); **Heavy-Duty Silent Handcart (10 Slots + Pneumatic Tires)** (`1,200 BDT`, cuts wheel clatter `20m -> 5m`); Checkpost Transit Bribe (`600–1,200 BDT`); Depot Clerk Endorsement (`500 BDT`); Emergency Boat Departure (`400 BDT`); Political Syndicate Cut (`20–30%`).

### Godot 4 GDScript State Variables (Full Descriptive Style)
```gdscript
# Wholesaler runtime state variables
var working_capital_pocket_cash_taka = 0       # Physical pouch cash (confiscated on raid/bust)
var wholesale_mobile_wallet_taka = 0           # Official Union tender payouts (traceable)
var off_map_barge_trade_credit_taka = 0        # Safe off-map credit with boatman
var hidden_stash_grain_silo_taka = 0           # Safe banked cash at S03 / B25B
var wholesaler_audit_suspicion_heat = 0.0      # Range 0.0 to 100.0
var is_supply_license_active = true
var has_quick_release_scale_magnet = false
var has_curved_stitching_needle_kit = false
var has_primer_and_stencil_kit = false
var has_silent_pneumatic_handcart = false
var handcart_cargo_items = []                  # Max 10 heavy slots (Top-Bag Shield ordering!)
var is_depot_scale_magnet_attached = false
var is_haat_scale_magnet_attached = false
var is_secret_backroom_shed_built = false      # Constructed by Construction Worker at B12
var current_haat_price_multiplier = 1.0        # 1.0 = Official; up to 4.0 = Inflated Hoard & Hike
var hoarded_rice_and_onion_sacks_count = 0
var riverboat_arrival_countdown_seconds = 90.0
var saved_carbon_copy_leverage_items = []
```

### Complete Wholesaler Production Animation & Audio Checklist (22 Clips)
`Anim_Wholesaler_Walk_Brisk`, `Anim_Idle_Flip_Clipboard`, `Anim_Idle_Count_Cash`, `Anim_Handcart_Grab`, `Anim_Handcart_Push_Heavy`, `Anim_Handcart_Park`, `Anim_Handcart_Unload_Bag`, `Anim_Knife_Slit_Sack`, `Anim_Scoop_Cement_Ash`, `Anim_Stitch_Sack_Loop`, `Anim_Attach_Scale_Magnet`, `Anim_Kick_Magnet_Hide`, `Anim_Slide_Scale_Weight`, `Anim_Tap_Scale_Pan`, `Anim_Scrub_WireBrush_Loop`, `Anim_Wipe_Primer_Rebar`, `Anim_Stamp_Steel_Stencil`, `Anim_Scrub_Mark_Rag`, `Anim_Clipboard_Write_Challan`, `Anim_Stamp_Tear_Challan`, `Anim_Slide_Clipboard_Bribe`, `Anim_Heave_Cargo_Boat` (+ `Anim_Pull_Boat_Tarp`, `Anim_Wave_Boat_Depart`, `Anim_Phone_Calc_Show`, `Anim_Phone_Whisper_Call`). Every clip matches exact prop attachments and sound/VFX tells documented in `docs/source_pdfs/06_role_wholesaler.pdf`.

---

# PART IX — Role #4: Clinic Worker / Village Clinic Officer (Compounder / Medical Staff)

## 9.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Clinic Worker Front A-Pose](../assets/characters/clinic_worker/clinic_worker_front_apose.png) | ![Clinic Worker Body Turnaround](../assets/characters/clinic_worker/clinic_worker_body_turnaround.png) | ![Clinic Worker Head Turnaround](../assets/characters/clinic_worker/clinic_worker_head_turnaround.png) |

- **Asset Files:**
  - `assets/characters/clinic_worker/clinic_worker_front_apose.png` (`1728×2304`)
  - `assets/characters/clinic_worker/clinic_worker_body_turnaround.png` (`2688×1512`)
  - `assets/characters/clinic_worker/clinic_worker_head_turnaround.png` (`2688×1512`)
- **Visual Design & Silhouette:** Friendly-yet-shifty chubby cartoon medic (`height ~1.72m`) wearing an unbuttoned short-sleeved **white medical lab coat / apron** over **teal clinical scrubs**, dark slate trousers, dark shoes, ballpoint pens clipped in the left breast pocket, stethoscope prop around the neck (toggled during field calls), neat dark swept hair, expressive big eyes, and cheerful grin!

## 9.2 Role Overview, Core Fantasy & Medical Tension
- **Role Name:** Clinic Worker / Village Clinic Officer (*Compounder* / Community Health Assistant)
- **Primary Hubs:** Union Health Clinic Complex — Clinic Main Building (`B18`), Medicine Storage Shed (`B19`), VIP Clinic Ward (`B20`), Waiting Area, Ticket Counter, Water-Syrup Tent & Clinic Expense Board (`B21`), plus Tube Well (`P_TW2`) and East Village Homesteads (`B26A` Stash `S04`).
- **Core Fantasy:** You hold the keys to Nadia Union's health, worker stamina, and free government medicine supply. Construction Workers rely on your ORS saline and emergency bandaging; villagers queue for fever syrup; the Chairman needs your signature on the inflated Clinic Expense Board. Decide whether to be a beloved rural healer OR a slick medical hustler: siphoning pure government syrup to sell at the jetty while refilling the public cooler with red-dyed sugar-water, scraping expiry dates off blister foil with a razor blade, swapping real antibiotics for white chalk/candy pills, hiring 3 healthy villagers to fake-cough in the waiting room to trigger an **Emergency Surge Grant**, padding the Patient Intake Register with Ghost Patients using alternating blue/black pens, charging illegal `50–150 BDT` fees for free government care, overbilling `200 BDT` pillows as `20,000 BDT` on the Expense Board, renting unfinished VIP Clinic Ward beds as hideouts for wanted workers, and smuggling "NOT FOR SALE" medicine crates beneath dirty bedsheets in a laundry hamper!
- **Core Tension:** **Village Health Rating (`≥ 50%` Outbreak/Protest Survival)** vs. **Black-Market Medical Profit** vs. **Reporter Thermometer / Medical Audit Exposure**.

## 9.3 Clinic Worker's Button Phone, Daily Loop & 4 Map Routes
- **Apron-Pocket Button Phone:** Triage & Supply Hotline (*"Fresh medicine crate arrived"*, *"Worker injured at Bridge — need bandages!"*, *"Auditor checking shelves — hide the diluted jugs!"*, *"Sick certificate ready"*). Holds phone between **ear and shoulder (`Anim_Phone_Shoulder_Hold`)** so BOTH hands keep pouring syrup or writing ghost patients! Can snap `0.3MP` proof of the Chairman's inflated Expense Board or bamboo beams inside the VIP Clinic Ward (`B20`)!
- **7-Step Daily Workflow:** (1) Morning Stock Intake & Expense Board check (`B18`/`B19`); (2) Back Storeroom Syrup Dilution & Foil Scraping (`B18`); (3) Waiting Area Triage, Illegal Ticket Fees & Fake Patient Queue (`B21`); (4) Field Triage Bandaging at Bridge (`B05`) via Clinic Vespa (`V04`) & VIP House Calls (`B03`/`B26`); (5) Smuggling "NOT FOR SALE" medicine boxes in Covered Laundry Hamper down Route C to Scrap Jetty (`B09`); (6) Inspection Survival (swapping hidden Clean Backup Pitcher for Auditor taste-tests!); (7) Evening Ghost-Patient Register Balancing & Cash Stashing at East Homestead Tin Trunk (`S04`).
- **4 Map Routes:**
  - **Route A (Clinic Service Circuit — High Vis):** `B18 <-> B21 <-> B20 <-> B04` (keep contraband inside covered tray/hamper!).
  - **Route B (Emergency Triage Run — Med Vis):** `B18 -> B08 -> B07 -> B05`. Wearing lab coat + Red-Cross Med Kit gives a natural **`-40%` Checkpost Suspicion Medical Pass**!
  - **Route C (Medicine Smuggler Backpath — Low Vis):** Clinic Rear Door (`B18`) -> East Homesteads (`B26`) -> Bamboo Grove (`B10`) -> Scrap Jetty (`B09`). Watch homestead verandas!
  - **Route D (VIP House-Call & Leverage Triangle):** `B18 -> B03 (VIP Pond) -> B23 (Press Tent) -> B22 (Checkpost)`.

## 9.4 Complete Clinic Scams, Legit Craft, Minigames & Clear Reporter Counterplay

| # | Medical Task / Scam | Step-by-Step Minigame & Execution | Payout / Effect | Visual Tells & Reporter Counterplay |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Water-Syrup & Saline Dilution (`B18`/`B21`)** | **3-Step Sequence:** (1) `Hold LMB` to siphon `75%` pure amber government syrup into resale flasks without spilling; (2) **Color & Sweetness Match UI** at big steel jug: `Hold 1` well water (`P_TW2`) + `Tap 2` crimson food dye drops + `Tap 3` sugar stir ladle until matching genuine syrup color; (3) **Audit Counterplay:** `Tap R` to pour Auditor's sample cup from the **hidden clean backup glass pitcher** under the table! | Saves `3` pure bottles (`+600–900 BDT` resale); fake syrup restores only `+15` Stamina (vs. `+60` genuine!) | Over-dying turns syrup neon red & stains apron cuffs! Sick workers grimace/cough; Auditor taste-test or Reporter bottle-shake exposes thin watery foam! |
| **2** | **Expiry-Date Scraping & Candy/Chalk Pill Swap (`B18`)** | **2-Phase Precision Minigame:** (1) Smoothly drag mouse left-right with steel razor & alcohol swab inside green pressure bar (too hard tears foil!); (2) `Tap Space` to roll fake future date stamp, OR `4× LMB` to pop real antibiotics out and press white chalk/candy tablets in, then `Hold E` to reseal foil with a heated metal spoon! | Sells real antibiotics for `1,200–2,500 BDT/crate` while shelves look `100%` stocked! | Botched scrapes leave silver scratch marks caught under Auditor magnifying glass; patients complain medicine tastes like sweet candy! |
| **3** | **Fake Patient Queue & Emergency Surge Grant (`B21`)** | Pay `3` idle healthy villagers (`150 BDT` each) to sit in Waiting Area pretending to cough -> pushes queue to `5+` "patients" -> unlocks Chairman's **Emergency Surge Grant**! | Huge extra Health Grant injection from Chairman! | **3 Clear Reporter Tells:** (1) Real sick NPCs stay hunched, pale-green & shivering; Fake Patients ONLY cough when Clinic Officer is `< 5m` away — when Officer walks off, they **check their phones, stretch, or munch *jhalmuri***! (2) **Thermometer `[3]`** reads **`98.6°F` (Healthy)** vs. **`102°F` (Fever)**! (3) Interviewing them makes them panic & confess! |
| **4** | **Crazy Invoice Expense Board (`B21`)** | Buy cheap pillows/curtains (`200 BDT`) from Wholesaler (`B11`) -> edit public Clinic Expense Board (`B21`) to **`20,000 BDT` (`100×` price)** -> pocket grant surplus or collect Chairman hush money (`1,000–2,500 BDT`)! | Massive instant grant margin | Reporter matches **Price Clipboard `[4]`** vs. Expense Board photo = Instant Verified Bust! |
| **5** | **Ghost-Patient Register Padding & Illegal Ticket Fees (`B21`/`B18`)** | At Counter: `[1] Free Govt Ticket` (honest) OR `[2] Demand 50–150 BDT "Service Fee"` (`Anim_Gesture_Fee_Subtle`). When empty, write `1–5` Ghost Patients in ledger using **Pen-Swap Rhythm Check (`Tap Q` alternating blue & black ballpoint pens)**! | Explains missing fenced medicine boxes + steady pocket cash | Identical rushed pen ink fails Auditor ledger audit! |
| **6** | **Forged Sick-Leave Certificates & VIP Ward Sanctuary (`B18`/`B20`)** | Stamp fake *"3 Days Paid Rest"* slips (`300–500 BDT`) with Doctor's rubber stamp (`Anim_Stamp_Med_Certificate`). Rent quiet curtained beds inside **VIP Clinic Ward (`B20`)** to wanted workers (`400–800 BDT/shift`) OR skim VIP Ward build with Constructor! | High cross-role income | Police pulling back blue privacy curtains and finding a healthy wanted worker busts BOTH! |
| **7** | **Genuine 3-Step Field Triage (`B05`/`B07`/`B26`)** | Sprint/Vespa to injured worker -> `E` -> (1) `Hold LMB` dab brown iodine; (2) Rotate mouse clockwise `3×` to wrap white gauze mesh onto limb; (3) `Space` ORS cup or vitamin syringe! | `200–400 BDT` legit hazard pay + `+10%` Village Health + loyal worker allies! | Zero risk; builds strong goodwill shield! |

## 9.5 Clinic Worker Upgrades, Hiding Tricks, Insider Snitching & State Variables
- **Upgrades & Sinks:** **Mini Date-Stamp Ink Roller & Razor Kit** (`450 BDT`, `+50%` speed & `-50%` scratch visibility); **Food-Grade Syrup Dye & Flavor Drops** (`300 BDT`, `-40%` Auditor taste detection); **Covered Steel Laundry/Medical Hamper** (`600 BDT`, carries `4` stolen crates disguised as linens — cardboard corners only visible within `1.5m`!); **Duplicate Clinic Doctor Seal** (`800 BDT`); Emergency Real ORS Restock (`200–400 BDT`); Auditor *"Tea & Sweets"* Envelope (`1,200–2,500 BDT`); Villager Apology Refund (`200 BDT`).
- **Concealment:** **"Clean Front-Row" Shelf Trick** (real sealed boxes in front, empty/scraped behind), **Dual Syrup Jugs** (hidden clean glass pitcher under table), **False-Bottom Laundry Hamper**, and **VIP Ward Bed Curtains (`B20`)**.
- **Insider Whistleblowing:** Photograph real delivery manifest next to Chairman's chalked Expense Board (clears your own shortages by blaming Chairman for never delivering stock!), snap VIP Ward bamboo beams, blackmail workers who bought fake sick notes, or blame the Scrap Dealer for a "window break-in" (`-30%` Medical Scandal!).

### Godot 4 GDScript State Variables & Animation Checklist (22 Clips)
```gdscript
# Clinic Worker runtime state variables
var apron_pocket_cash_taka = 0                 # Physical fees & jetty fencing cash (seizable)
var clinic_salary_wallet_taka = 0              # Official stipend + digital hush money (traceable)
var homestead_tin_trunk_stash_taka = 0         # Safe banked cash at East Homestead S04
var off_map_pharmacy_credit_taka = 0           # Safe credit via riverboat broker
var village_health_rating_percent = 80.0       # Range 0.0 to 100.0 (Outbreak/Protest if < 50.0)
var medical_scandal_heat = 0.0                 # Range 0.0 to 100.0 (Raid & arrest at >= 85.0)
var is_clinic_license_active = true
var water_syrup_jug_purity_percent = 100.0     # Drops when diluted with dyed sugar-water
var is_clean_backup_pitcher_ready = true       # Allows R-key Auditor taste-test swap!
var genuine_medicine_crate_count = 10
var tampered_expired_blister_count = 0
var ghost_patient_register_count = 0
var active_fake_patients_hired_count = 0       # 3 fakes + 2 real = triggers Emergency Surge Grant!
var has_date_stamp_razor_kit = false
var has_syrup_dye_flavor_kit = false
var has_covered_laundry_hamper = false
var has_duplicate_doctor_seal = false
```
- **22 Production Animation Clips:** `Anim_Clinic_Walk_Attentive`, `Anim_Idle_Adjust_Stethoscope`, `Anim_Idle_Shake_Thermometer`, `Anim_Carry_MedKit_Walk`, `Anim_Carry_Hamper_Heavy`, `Anim_Pour_Syrup_Flask`, `Anim_Pour_Water_Dye_Jug`, `Anim_Stir_Syrup_Ladle`, `Anim_Dispense_Cup_Spigot`, `Anim_Pour_Hidden_Pitcher`, `Anim_Scrape_Foil_Razor`, `Anim_Roll_Date_Stamp`, `Anim_Reseal_Blister_Spoon`, `Anim_Tear_Handover_Ticket`, `Anim_Gesture_Fee_Subtle`, `Anim_Scribble_Ghost_Register`, `Anim_Swap_Pen_Pocket`, `Anim_Stamp_Med_Certificate`, `Anim_Dab_Iodine_Wound`, `Anim_Wrap_Bandage_Loop`, `Anim_Administer_Syringe`, `Anim_Pack_Hamper_Stealth` (+ `Anim_Phone_Shoulder_Hold`, `Anim_Phone_Clipboard_Shield`).

---

# PART X — Role #5: News Reporter (Sangbadik / Investigative Journalist & Anomaly Hunter)

## 10.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Reporter Front A-Pose](../assets/characters/reporter/reporter_front_apose.png) | ![Reporter Body Turnaround](../assets/characters/reporter/reporter_body_turnaround.png) | ![Reporter Head Turnaround](../assets/characters/reporter/reporter_head_turnaround.png) |

- **Asset Files:**
  - `assets/characters/reporter/reporter_front_apose.png` (`1728×2304`) — Full-body front A-pose reference.
  - `assets/characters/reporter/reporter_body_turnaround.png` (`2688×1512`) — 6-view full-body orthographic turnaround (`Left Profile`, `Right Profile`, `Front`, `3/4 View`, `Top-Down`, `Top-Front High Angle`).
  - `assets/characters/reporter/reporter_head_turnaround.png` (`2688×1512`) — 6-view head sculpt turnaround (`Top`, `Left Profile`, `Right Profile`, `Bottom`, `Front`, `3/4 View`).
  - `assets/buildings_reference/village_landmarks/reporter_press_booth_isolated.png` & `reporter_press_booth_turnaround.png` (`2688×1512`) — Reporter Press Tent (`B23`) base model sheets.
- **Visual Design & Silhouette (Base Civilian Mesh):** Leaner, sharper, alert silhouette (`height ~1.72m`) matching the exact chunky stylized caricature proportions of the other 4 roles — featuring wide expressive brown eyes, raised inquisitive eyebrows, thin pencil mustache, tousled dark-brown wavy hair, tucked-in **dusty-blue short-sleeve collared button-up shirt** with left chest pocket, **brown leather belt with silver buckle**, **charcoal-black tailored formal trousers**, **brown leather lace-up Oxford shoes**, and a **silver-bezel analog wristwatch** on the left wrist.
- **Toggleable Press Gear (`is_wearing_press_vest = true`) vs. Undercover Disguise (`Hold V 2.0s` -> `false`):**
  - **Press Mode (`is_wearing_press_vest = true`):** Layers a sleeveless khaki/navy **PRESS** utility vest, laminated Press ID lanyard, crossbody canvas messenger bag, scuffed Nokia keypad phone on an elastic neck cord, spiral notepad + ballpoint pen in the chest pocket, and foam-capped handheld microphone directly onto the base dusty-blue shirt mesh. **Visibility Radius = `30m`** (grants official event access but alerts crooks to hide!).
  - **Undercover Civilian Disguise (`is_wearing_press_vest = false`):** Strips off the PRESS vest & lanyard back to the clean dusty-blue shirt base mesh and drapes a faded checkered cotton *gamcha* over the shoulder (`Anim_Swap_Vest_Disguise`). **Drops NPC/Crook identification radius from `30m` down to `6m`** (but trespassing inside Depot/Pond without press ID risks Police complaints!).

## 10.2 Role Overview, Dual Win Paths & Core Tension
- **Role Name:** News Reporter (*Sangbadik* / District Correspondent & Anomaly Hunter)
- **Primary Hub:** Reporter Press Tent (`B23`), Notice Board Plaza (`B04`), Village Tea Stall Gossip Hub (`B17`), and roaming all 5 village zones (with Press Vespa `V02` parked right outside `B23`!).
- **Core Fantasy:** Armed with a 4-Tool Inspection Kit, keypad button phone, disguise toggle, and manual broadsheet printing desk, you wield Nadia Union's deadliest weapon: **Public Exposure**. Follow villager Tea Stall gossip, inspect suspicious bridges with your Tap Hammer, weigh Haat bags with your Pocket Scale, take clinic patients' temperatures with your Thermometer, cross-check inflated Notice Boards, ambush suspects with a live microphone — and at your Press Tent Layout Desk choose your moral destiny:
  - **Path 1 — Fearless Truth-Seeker (Immediate Solo Victory):** Publish verified broadsheets (`Validity ≥ 80%`) -> pin on Notice Board Plaza (`B04`) / upload Breaking News -> hit **`100% Exposé Meter`** (5 verified busts across `≥ 3` different crooks, maintaining `Press Credibility ≥ 50%`) to **WIN IMMEDIATELY** before `14:00`!
  - **Path 2 — "Catch-and-Kill" Shadow Extortionist:** Summon the caught crook to a secluded spot, present the verified proof sheet on the **Extortion Leverage Slider (`1,500–5,000 BDT`)**, collect physical hush money, and burn the negatives in a tin ashtray (`Anim_Burn_Proof_Lighter`)! Compete directly on Hidden Stash Wealth at `15:00`!
  - **Path 3 — Quiet Audit Handover:** Deliver evidence dossiers silently to an honest Auditor at Checkpost (`B22`) for a moderate clean bounty with zero public Retaliation Heat!
- **Core Tension:** **Press Credibility (`0–100%`, drops below `30%` = stipend revoked & informants go silent!)** vs. **Retaliation Heat (`0–100%`, hits `85%+` = Press Tent raided & handset wiped!)** vs. **Wrong-Chip Penalties (`25s` Hammer Lockout & `-10%` Exposé)**.

## 10.3 The 4-Tool Inspection Kit & Clean-Shot Minigames

| Hotkey | Tool | Mechanics, Rules & Penalties |
| :--- | :--- | :--- |
| **`[1]`** | **Investigative Phone Camera** (`5s` cooldown; unlimited shots) | Crouch (`C`) + `RMB` -> enters retro `320×240` green-cast viewfinder with **Dual Bounding Boxes: `[SUBJECT FACE]` + `[CRIME PROP]`** + Scroll Wheel manual focus calibration! Both boxes lock solid green = **`80–100%` Air-Tight Validity** (`50–79%` = Yellow Tabloid only; `< 50%` = Unusable). Stock handset emits `15m` shutter click + white flash; **4× Telephoto Lens (`900 BDT`)** extends range `10m -> 25m`; **Silent-Shutter Mod (`700 BDT`)** mutes click & flash! |
| **`[2]`** | **Structural Tap Hammer** ("Chip & Expose") | Approach any plastered section on Village Bridge (`BR1–BR5`), VIP Ward (`B20`), or Chairman Upgrade (`B04`) and **`Hold E` for `2.0 seconds`**:<br>• **IF FAKE:** Outer plaster chips off loudly, exposing bright green bamboo or crumbling sand for **`15 seconds`**! Photographing it = **Instant Verified Bust!**<br>• **IF REAL (Wrong-Chip Penalty!):** Dents perfectly honest public concrete! Nearby villagers shout angrily; Reporter suffers a **`25-second` Hammer Lockout** and loses **`-10%` Exposé Meter**! Prevents blind hammer-spamming! |
| **`[3]`** | **Pocket Scale & Clinical Thermometer** | • **At Village Haat:** Use on NPC customers walking away from Wholesaler's stalls -> instantly exposes `600g` rigged-scale bags, pebbles in rice, or watered milk!<br>• **At Union Health Clinic:** Check seated waiting-room patients -> **`102°F` (Real Fever)** vs. **`98.6°F` (Paid Fake Patient!)**; shake medicine bottles to expose sugar-water syrup! |
| **`[4]`** | **Price & Invoice Clipboard** | Cross-checks the official daily Union price/grant ledger directly against: (1) Wholesaler's inflated Haat Price Board (`B11`), (2) Clinic's `100×` inflated Expense Board (`B21`), and (3) Chairman's Notice Board *"LARGE"* Upgrade Invoice (`B04`) vs. the actual tiny waist-high statue/gate! |

### Additional Investigative Mechanics
- **Pocket Wiretapping (`Press T` within `5m`, or `10m` with `800 BDT` Hidden Pocket Dictaphone):** Keep VU audio needle inside the green sweet spot for **`6 unbroken seconds`** outside target's vision cone to record a clean audio confession!
- **Ambush Microphone Interview (`Key 2` Mic + `E` within `2m`):** Launches 3-option Pressure Dialogue QTE (`[1] Safe Inquiry`, `[2] Procedural Contradiction`, `[3] Flash Captured Photo in Face` -> `+30%` story validity confession!).
- **Burner SIM Undercover Sting (`Shift + P` behind cover):** Send a spoofed buyer/seller SMS offering to buy stolen rebar or clinic crates to lure crooks right into your pre-positioned telephoto camera ambush!
- **Press Tent Layout & Manual Printing (`B23`):** Drag `1` Clean Photo (`80%+`) + `1` Corroborating Audio/Challan -> choose **Verified Exposé** (`+15%` Credibility, triggers Audit Raid), **Sensational Tabloid** (`50%+`, `-10%` Credibility), or **Paid Propaganda Puff Piece** (`-15%` Credibility if asset fails) -> **`Hold Space` + `2` downward Mouse Drags** to roll wet ink across broadsheets (`Anim_Press_Roll_Print`) -> carry to **Notice Board Plaza (`B04`)** and **`Hold LMB 2.0s`** to slap wheat-paste & hammer 4 brass tacks (`Anim_Pin_Expose_Board`)!
- **Evidence Backup Caching:** Evidence stored ONLY in phone memory is **wiped if raided/detained (`Heat ≥ 85%`)**! Pop out **Backup Micro-SD Cards (`350 BDT`)** at Press Tent (`B23`) and stash them under the **Press Tent loose floor plank (`S05`)**, inside a wax-sealed hollow culm in **Bamboo Grove (`B10`)**, or behind loose bricks at **Notice Board Plaza (`B04`)**!

## 10.4 Reporter Income, Upgrades, State Variables & Animation Checklist
- **Income (Base BDT × scale):** Official District Correspondent Stipend (`500–700 / day`, revoked if Credibility `< 30%`); Verified Exposé City Editor Bounty (`1,500–3,500 / story`); Public Ribbon-Cutting Coverage (`400–800`); Politician Catch-and-Kill Retainer (`2,500–5,000`); Wholesaler/Clinic Hush Payment (`1,200–3,000`); Paid Propaganda Puff Piece (`1,000–2,000`); Quiet Auditor Brokerage (`1,000–2,000`); Scapegoat Smear Contract (`1,500–2,500`).
- **Spending & Upgrades:** Informant Tips (Worker `1,000–2,500`, Clinic `1,500–2,500`, Villager `200–500`); **4× Telephoto Lens (`900 BDT`)**; **Silent-Shutter Firmware (`700 BDT`)**; **Hidden Pocket Dictaphone (`800 BDT`)**; **Civilian Disguise Set (`400 BDT`)**; **Micro-SD Multi-Pack (`350 BDT`)**; Broadsheet Ink & Paper (`250 BDT / run`); Checkpost Courtesy Bribe (`600–1,200 BDT`); Tea & Snacks (`50–150 BDT`).

### Godot 4 GDScript State Variables & Animation Checklist (21 Clips)
```gdscript
# News Reporter runtime state variables
var expose_meter_percent = 0.0                # 100.0% across >= 3 unique crooks = Instant Solo Win!
var unique_crooks_busted_user_ids = []        # Tracks distinct crooks busted (anti-camping rule)
var last_busted_crook_user_id = -1            # Repeat bust gives +10% instead of +20%
var tap_hammer_lockout_seconds = 0.0          # 25.0s penalty lockout after Wrong-Chip on honest build
var camera_shot_cooldown_seconds = 0.0        # 5.0s cooldown between shots
var press_credibility_percent = 70.0          # Range 0.0 to 100.0 (Stipend lost if < 30.0)
var syndicate_retaliation_heat = 0.0          # Range 0.0 to 100.0 (Tent raid & phone wipe at >= 85.0)
var press_bag_pocket_cash_taka = 0            # Physical extortion/informant cash (seizable)
var editorial_mobile_wallet_taka = 0          # Clean City Editor wire payouts
var press_tent_floorboard_stash_taka = 0      # Safe banked cash & SD cards at S05
var is_wearing_press_vest = true              # True = 30m vis + event pass; False = 6m stealth
var has_telephoto_zoom_lens = false           # Extends Clean Shot range 10m -> 25m
var has_silent_shutter_firmware = false       # Removes shutter audio & white flash tell
var has_hidden_pocket_dictaphone = false      # Extends wiretap range 5m -> 10m
var backup_micro_sd_card_count = 1
var raw_evidence_gallery = []                 # Volatile phone evidence (wiped if raided!)
var printed_broadsheet_stories = []           # Ready to pin at Notice Board Plaza B04
```
- **21 Production Animation Clips:** `Anim_Reporter_Walk_Alert`, `Anim_Idle_Tap_Pen_Notebook`, `Anim_Idle_Scan_Horizon`, `Anim_Swap_Vest_Disguise`, `Anim_Camera_Aim_Crouch`, `Anim_Camera_Zoom_Attach`, `Anim_Camera_Snap_Shot`, `Anim_Tap_Hammer_Chip`, `Anim_Pocket_Record_Stealth`, `Anim_Mic_Interview_Thrust`, `Anim_Flash_Evidence_Confront`, `Anim_Press_Roll_Print`, `Anim_Carry_Newspaper_Roll`, `Anim_Pin_Expose_Board`, `Anim_Show_Blackmail_Proof`, `Anim_Burn_Proof_Lighter`, `Anim_Cash_Handshake`, `Anim_Swap_SD_Card`, `Anim_Pry_Tent_Floorboard`, `Anim_Hide_SD_Envelope`, `Anim_Pickup_DeadDrop_Crouch` (+ `Anim_Phone_Lanyard_Check`, `Anim_Phone_Notebook_Shield`, `Anim_Phone_Call_Scribble`).

---

# PART XI — Non-Player Characters (NPCs), AI Patrols & Opening Day Bridge Test Simulation

To make Nadia Union feel alive while remaining beginner-simple to program in Godot 4 (`NavigationAgent3D` + simple `if / elif` state machine), every NPC runs inside authoritative Server RAM with clean deterministic states:

## 11.1 Complete NPC Cast & State Machines

| NPC Archetype | Count on Map | Primary Home & Patrol Loop | States & Gameplay Interactions |
| :--- | :--- | :--- | :--- |
| **Wandering Village Citizens** | `14` (`18` on Day 2 Haat!) | South Homesteads (`B25`) -> Village Haat (`B15`/`B11`) -> Village Tea Stall (`B17`) -> Village Bridge (`B05`) -> Clinic Waiting Area (`B21`) -> East Homesteads (`B26`) -> Notice Board Plaza (`B04`). | `WANDER` -> `SHOP_AT_HAAT` (checks bought milk/rice/weight for Bad Experience!) -> `CROSS_BRIDGE` (triggers dust/dip gossip if `2+` bridge sections are fake!) -> `WITNESS_SPOT` (`1.5s` grace timer inside `100°` cone) -> `GOSSIP_AT_TEA_STALL` (`15s` speech bubble + `30–45s` cooldown). |
| **Real Sick Patients** | `3–5` (`+50%` on Flu Event) | Spawn at Homesteads -> walk hunched & shivering to Clinic Waiting Area (`B21`). | Pale-green face tint, continuous shivering & coughing, `body_temperature_fahrenheit = 102.0`. After drinking syrup/taking pills, checks `water_syrup_jug_purity_percent` — if diluted, coughs grimacing & gossips! |
| **Paid Fake Patients** | Up to `3` (hired by Clinic Worker) | Idle villagers near Waiting Area (`B21`). | `body_temperature_fahrenheit = 98.6`. **Hilarious AI Tell:** Coughs loudly ONLY while Clinic Worker is `< 5.0m` away; the moment Clinic Worker walks away, pulls out phone, stretches lazily, or munches *jhalmuri*! Panics and confesses if interviewed by Reporter! |
| **Police Officer / District Auditor** | `2` (1 Checkpost Guard at `B22`, 1 Roaming Auditor) | Guard anchors **Police Checkpost (`B22`)** boom barrier across Main Brick Road; Roaming Auditor patrols `B22 -> B05 (Bridge) -> B06 (Depot) -> B14 (Haat Scale) -> B21 (Clinic Tent) -> B04 (Plaza)`. | Performs wheelbarrow/handcart/hamper inspections if target `heat > 25%` or on Surprise Audit Day; taste-tests Clinic syrup; weighs Depot/Haat scales; executes `10s` Audit Raid freezes when a worker files a verified **Unfair Cut / Tax Snitch** or Reporter pins an `80%+` Exposé; accepts calibrated bribes unless principled! |
| **Depot Inventory Clerk** | `1` | Stationary behind Material Supply Depot counter (`B06`). | Unlocks legit steel/cement/brick pallets on sign-out (`E`); accepts `400–1,000 BDT` bribes to co-sign Ghost Challans and cover missing stock — refuses if `heat > 70%`! |
| **Scrap Dealer & Riverboat Boatman** | `2` (`1` Yard Scale Boss + `1` Boat Captain) | Stationary at **Scrap Dealer Yard (`B09`)** & motorized wooden cargo barge docking every `90 seconds` on River Ichamati (`X=+82, Z=-34`). | Buys stolen steel (`1,200 BDT`), cement (`450 BDT`), tools (`700 BDT`), and stolen government antibiotics (`1,200–2,500 BDT`) for untraceable cash; sells black-market upgrades (Pneumatic Tires, Burner SIMs, Magnets, Telephoto Lens, Dye/Stamp Kits). Boatman flees downstream if Police sirens approach within `25m`! |
| **Tea Stall Vendor & Ferry Boatman** | `2` | Village Tea Stall (`B17`) & Nadia Ferry Ghat (`B24`). | Tea Vendor sells `50–150 BDT` stamina tea/snacks & acts as Gossip Hub anchor. Ferry Boatman ferries any player (even with a wheelbarrow!) across River Ichamati between `(-56, -22)` and `(-52, -40)` in `6.0 seconds` for `50 BDT`, bypassing the Police Checkpost! |

## 11.2 Opening Day Loaded Cargo Truck Bridge Test (`14:00 – 14:30`)
At exactly `14:00` (`840.0 seconds`), the village siren sounds, all players are smoothly transitioned to spectator cameras overlooking **Village Bridge (`B05`)**, and an overloaded bright-yellow Bangladeshi cargo truck spawns on the South Approach (`X=-4, Z=+4`) driving North across sections `BR1 -> BR2 -> BR3 -> BR4 -> BR5`:
- Compute `average_bridge_strength = (integrity_BR1 + integrity_BR2 + integrity_BR3 + integrity_BR4 + integrity_BR5) / 5.0`.
- **Outcome 1 — Bridge Survives (`average_bridge_strength >= 60.0`):** Truck rumbles heroically across with minor comic suspension bounce; villagers wave Bangladesh flags and erupt in cheers! Both **Construction Worker** and **Politician (Chairman)** earn **`+15%` Reputation Bonus** added straight to their Hidden Stash!
- **Outcome 2 — Biscuit Collapse (`average_bridge_strength < 60.0`):** As the truck reaches the first compromised bamboo/watered section (`BR2` or `BR3`), the plaster bursts into a huge comic grey dust cloud, bright green bamboo poles snap visibly outward like toothpicks, the concrete slab cracks in half, and the truck splashes harmlessly into River Ichamati with giant rubber ducks & floating melons! Both **Construction Worker** and **Chairman** suffer a **`-25%` Scandal Fine** deducted from their Hidden Stash!

---

# PART XII — Master Architectural Map (GTA Vice City Style), Dimensions, Fences, Vegetation & Props

## 12.1 Side-by-Side Cartographic Reference Suite (`maps/`)

Every coordinate in Godot 4 (`1 unit = 1.0 meter`, `Y-up`, `-Z = North`, `+X = East`) maps 1:1 to our programmatic architectural blueprint — eliminating all spatial guesswork from the original AI concept map!

### Master Architectural Top-Down Blueprint (GTA Vice City Cartographic Style — True 90° Oriented Masterplan)
![Master Architectural Top-Down Map](../maps/river_ichamati_master_architectural_map.png)

### Original AI Concept Map, OpenCV 1:1 Trace Verification Overlay & GTA Vice City HUD Radar
| Original Visual Concept Reference (`maps/river_ichamati_ai_concept_map.jpeg`) | OpenCV 1:1 Pixel-Traced Verification Overlay (`maps/river_ichamati_trace_overlay.png`) | Clean In-Game GTA Vice City Radar (`maps/river_ichamati_minimap_vice_city.png`) |
| :---: | :---: | :---: |
| ![AI Concept Map](../maps/river_ichamati_ai_concept_map.jpeg) | ![OpenCV Trace Overlay](../maps/river_ichamati_trace_overlay.png) | ![Vice City Minimap](../maps/river_ichamati_minimap_vice_city.png) |

### Interactive & Machine-Readable Map Deliverables
- **Interactive Offline Browser Map Viewer (with Live AI Map Opacity Slider!):** [`maps/river_ichamati_interactive_map.html`](../maps/river_ichamati_interactive_map.html) — Open in any browser to toggle Terrain/Forests/Water, Roads & Open Courtyard Plazas, Fences/Walls, Hero Trees, Oriented Buildings (`1–28` with front-facing arrows), Vespas/Props/Stashes, Metric Grid, and click any pin for exact Godot `(X, Z)` coordinates and facing compass direction!
- **OpenCV 1:1 Verification Overlay:** [`maps/river_ichamati_trace_overlay.png`](../maps/river_ichamati_trace_overlay.png)
- **Scalable Vector Blueprint:** [`maps/river_ichamati_master_architectural_map.svg`](../maps/river_ichamati_master_architectural_map.svg)
- **Exact Godot JSON Coordinate Loader:** [`maps/map_blueprint_coordinates.json`](../maps/map_blueprint_coordinates.json) — Godot world generator scripts parse this JSON directly to spawn every shoreline, road spline, courtyard plaza, fence collider, oriented building (with `rot` & `facing_direction`), tree, Vespa, Tube Well, and stash at exact 1:1 coordinates!

---

## 12.2 World Metric Specifications, Exact 90° Compound Orientations, All 6 Water Bodies & 16-Road Network

- **Total Playable Village Area (True 90° Orthographic Site Plan — Both North & South Banks of River Ichamati):** **`380m (East–West: X = -190m to +190m)` × `230m (North–South: Z = -115m to +115m)`** (`8.74 hectares`).
- **Mathematical Zero-Collision Guarantee (SAT Verified):**
  - **42 total oriented structures** (Pins `1–28`, including `5` individual central Haat canopies `B15T1–T5`, `5` South Homesteads `B25A–E`, `6` East Homesteads `B26A–F`, and the North Bank Boatman's Hut `B27`).
  - Minimum Building-to-Building clearance = **`≥ 3.5m`** for solid buildings (`3.48m` between central market tent aisles) — **`0` overlaps!**
  - Building-to-Road & Building-to-Water setbacks verified via Separating Axis Theorem (SAT) — **`0` road/water collisions** (`Bridge B05`, `Ferry Docks B24`, `Twin Scrap Jetties B09`, and `Welcome Gate Arch B04` intentionally span/dock cleanly).
  - Curated Landscape Trees = **`0` trees inside buildings, roads, or water**!
- **Exact 90° Compound Architecture & Marked Front Facades (Yellow Porch Bar + Pink Directional Arrow):**
  - **Village Haat (`-28°` local compound frame):** Crisp 4-sided courtyard where the entrance road (`R05`) & ferry road (`R06`) flare seamlessly into the central market square (`PL_HAAT`). `Secret Backroom Shed (B12)` & `Wholesaler's Main Stall (B11)` sit side-by-side with a gap along the NW edge (**Face SE**); `90°` perpendicular on the SW edge sit `Rice & Onion Warehouse (B13)` & `Fish & Vegetable Shop (B15B)` with a gap (**Face NE**); `90°` perpendicular across the plaza on the NE edge sit `Wholesaler's Station (B14A)` & `Weighing Station (B14B)` (**Face SW**); `90°` perpendicular on the SE edge sit `Bazaar Management Office (B16)` & `Village Tea Stall (B17)` straddling the gateway (**Face NW toward the market courtyard & River Ichamati**). Centered inside the plaza are **EXACTLY `3` tents (SW row: cyan, yellow, red) + `2` tents (NE row: blue, green) = `5` colorful canopies**.
  - **Construction Base (North Bank, `-24°` local frame):** Access road (`R02`) flares seamlessly into the open central work yard (`PL_CONST`). `Material Supply Depot (B06)` along the NW tin fence (**Faces SE**) sits `90°` perpendicular to `Tool & Plastering Shed (B08)` along the NE fence (**Faces SW**) and `Scrap Dealer Yard (B09)` in the SE corner (**Faces SW** into the yard, with **Twin Timber Jetties** extending south through a real dock gate into River Ichamati). `Cement Mixers & Rebar Yard (B07)` anchors center-SW; `Bamboo Harvest Grove & Shed (B10)` sits outside the East tin fence (**Faces W**).
  - **Union Parishad Complex (South-Central, `-26°` local frame):** Enclosed by a red-brick wall (`F01A/B`) cleanly south-west of Main Brick Highway `R01`. Welcome Gate (`B04`) opens seamlessly into the flagpole plaza (`PL_UNION`). `Chairman's Office (B01)` along the NW wall (**Faces SE**) is `90°` perpendicular to `Govt Treasury Vault (B02)` along the NE wall (**Faces SW**) and the brick-walled `VIP Fish Pond (W05)` + `Pavilion (B03)` (**Faces NE**) along the SW wall.
  - **Union Health Clinic (East Bank, `-26°` local frame):** Whitewashed wall (`F04A/B`) cleanly south of River Ichamati and north of `R10`. West Gate (`R11`) flares seamlessly into the Clinic open forecourt (`PL_CLINIC`). A true `90°` **L-Shaped `Clinic Main Building (B18)`** anchors the North corner (**Faces SE & SW**), `VIP Clinic Ward (B20)` sits along the East wing (**Faces SW**), `Medicine Storage Tent (B19)` sits along the West wall (**Faces NE**), and `Waiting Area, Syrup & Expense Board (B21)` sits along the SE wall (**Faces NW** toward Clinic Main).
  - **South & East Village Homesteads (`B25A–E`, `B26A–F`) & North Bank (`B27`):** Authentic Bangladeshi *bari* clusters oriented at `90°` facing inward around shared central yards (`PL_SHOME`, `PL_EHOME`), plus `North Bank Boatman's Hut (B27)` (**Faces S** toward the North Ferry Dock & River Ichamati) alongside 3 NW terraced paddy fields (`P01`, `P02`, `P09`).
- **Seamless Road-to-Courtyard Plaza Flares:** Collector roads and all 6 courtyard plazas (`PL_HAAT`, `PL_CONST`, `PL_UNION`, `PL_CLINIC`, `PL_SHOME`, `PL_EHOME`) share unified dark road casings and identical surface fills so every road flares smoothly into its compound yard without squarish road end-caps or stray interior border lines.
- **Tactical Reference Grid:** Columns **`A–H`** (`47.5m` per column) × Rows **`1–8`** (`28.75m` per row).
- **GTA Vice City Cartographic Styling:** Inspired by Rockstar's official printed *Vice City Sights* poster map (retro pastel district parcels, luminous cerulean coastal water with pale yellow-sand beaches `#E8DFAC`, crisp pure-white black-outlined road network with seamlessly merged junctions & courtyard plazas, bold italic district banners) and official flat 2D Vice City in-game radar (neutral concrete-grey terrain, green woodland parks, white streets & yards, dark-slate architectural footprints, neon-pink radar border).
- **Traversal Timing Verification:** Walk `3.8 m/s`, Sprint `6.5 m/s`, Loaded Wheelbarrow `3.2 m/s`, Vintage Vespa Scooter `13.5 m/s`.

### All 6 OpenCV-Traced Water Bodies (`W01 – W06`) & 9 Agricultural Paddy Fields (`P01 – P09`)
| ID | Name | Type & Elevation | Exact Map Location (Grid & Godot `X, Z`) | Architectural Bank & Shoreline Treatment |
| :--- | :--- | :--- | :--- | :--- |
| **`W01`** | **River Ichamati** | Navigable River (`Y = -2.2m`) | Enters West edge `(-160, -49..-32)` -> flows under angled Village Bridge `(-8, -21)` -> exits East edge `(+160, -33..-12)` | OpenCV-traced continuous curved shoreline with sandy mud banks, triple Vice City bathymetry depth contours, wooden jetties at Ferry Ghat (`B24`) & Scrap Yard (`B09`). |
| **`W02`** | **NW Agricultural Pond** | Natural Oval Pond (`Y = -1.4m`) | Grid `C2/D2` · Center `(-38, -57)` | Earthen grass bank surrounded by paddies, Coconut palms & Bamboo clump, looped by NW Pond Road (`R03`). |
| **`W03`** | **West Creek Pool** | Natural Creek Pond (`Y = -1.4m`) | Grid `A4/A5` · Center `(-151, -7)` | Far-west riverbank creek pool north of Secret Backroom Shed (`B12`) & West Haat Paddy (`P06`). |
| **`W04`** | **SW Market Pond** | Natural Oval Pond (`Y = -1.4m`) | Grid `A6/A7` · Center `(-140, +45)` | Large village pond south-west of Rice & Onion Warehouse (`B13`), flanked by Route C stealth alley (`R15`). |
| **`W05`** | **VIP Fish Pond** | Rectangular Brick Pond (`Y = -1.2m`) | Grid `D8/E8` · Center `(+9, +76)`, angled `+28°` | **Red-brick concrete retaining wall** inside Union Parishad compound, lakeside pavilion (`B03`), sub-floor cash safe (`S01`). |
| **`W06`** | **SE Homestead Pond** | Natural Oval Pond (`Y = -1.4m`) | Grid `H6/H7` · Center `(+148, +53)` | Earthen pond east of the 6 East Village Homesteads (`B26A–F`), ringed by Coconut palms. |
| **`P01–P09`** | **9 Rice Paddy Terraces** | Terraced Fields (`Y = -0.15m`) | 3 NW terraces (`P01–03`), 2 North-Central (`P04–05`), West Haat (`P06`), SW Market (`P07`), 2 East Clinic (`P08–09`) | Crisp angled crop terraces with raised mud *ail* bund borders. |

### Complete 16-Road Network: Every Entry, Exit, Fork, Loop & Stealth Path (`R01 – R16`)
| ID | Road / Trail Name | Width | Type | Exact Entry -> Path -> Exit Topology |
| :--- | :--- | :--- | :--- | :--- |
| **`R01`** | **Main Brick Arterial Road** | `7.5m` | Main Brick | **Enters NORTH border (`D1/E1`)** -> S-curves SE past Construction Spur -> crosses angled **Village Bridge (`B05`)** SW -> curves SE below Reporter Tent (`B23`) & Police Checkpost (`B22`) -> sweeps around East side of Union Parishad -> **Exits SOUTH border (`F8/G8`)**! |
| **`R02`** | **Construction Base Access Spur** | `5.0m` | Dirt/Gravel | Forks **EAST** off Main Brick Road (`E2`) straight into the Construction Base courtyard linking Depot, Mixers, Tool Shed & Scrap Yard. |
| **`R03`** | **NW Pond & North Ferry Road** | `4.0m` | Dirt/Sand | Forks **WEST** off North Main Road (`D2`) -> loops north of NW Pond (`W02`) -> turns SW straight to **North Wooden Ferry Dock**. |
| **`R04`** | **NW Paddy Trail** | `2.5m` | Stealth Path | Branches **WEST** from `R03` -> skirts paddies & North Riverbank -> **Exits WEST edge (`A2`)**. |
| **`R05`** | **Village Haat Main Road & Aisle** | `5.0m` | Dirt/Sand | Forks **WEST** off South Bridge Approach (`D4/D5`) -> sweeps south of Tea Stall (`B17`) & Bazaar Office (`B16`) -> enters Haat central market aisle between canopies (`B15`) & Main Stall (`B11`). |
| **`R06`** | **Haat North Ferry Connector** | `3.8m` | Dirt/Sand | Leaves Haat central aisle cleanly between `B11` & `B14A` -> leads NE straight to **South Ferry Ghat (`B24`)**. |
| **`R07`** | **South Homesteads & VIP Pond Ring** | `4.5m` | Dirt/Sand | Forks **SOUTH** from Haat Entrance (`C6`) -> passes South Homesteads -> wraps around the southern perimeter of VIP Fish Pond (`W05`) -> loops cleanly up into **Union Parishad Welcome Gate (`B04`)**! |
| **`R08`** | **SW Homesteads Exit Lane** | `3.8m` | Dirt/Sand | Forks **SW** from `R07` between the 5 South Homesteads -> **Exits SOUTH border (`C8`)**. |
| **`R09`** | **Union Parishad Welcome Gate Drive** | `4.5m` | Dirt/Sand | Leaves Main Brick Road (`F7`) SW through Welcome Gate arch (`B04`) directly into Chairman's Office courtyard (`B01`/`B02`). |
| **`R10`** | **Union Health Clinic East Road** | `5.0m` | Dirt/Sand | Forks **EAST** off Main Brick Road (`F6`) -> curves south of Clinic Waiting Area & Expense Board (`B21`) -> runs ENE past East Paddies -> **Exits EAST border (`H6`)**! |
| **`R11`** | **Checkpost to Clinic West Link** | `3.5m` | Dirt/Sand | Leaves Main Brick Road near Police Checkpost (`E5`) -> connects directly into Clinic West Gate (`B18`/`B19`). |
| **`R12`** | **East Homesteads Loop & SE Exit** | `4.0m` | Dirt/Sand | Branches **SE** off Clinic Road (`G6`) -> winds cleanly between all 6 East Homesteads (`B26A–F`) -> **Exits SOUTH-EAST border (`G8`)**. |
| **`R13`** | **East Homesteads Main Road Link** | `3.6m` | Dirt/Sand | Connects Main Brick Road (`F8`) eastward across the center of East Homesteads toward SE Pond (`W06`). |
| **`R14`** | **Route B — Bamboo Smuggler Trail** | `2.4m` | Stealth Path | Hidden trail from Depot **Pry Gap (`F03`)** behind Tool Shed (`B08`) -> through Bamboo Grove (`B10`) -> straight to Scrap Dealer Jetties (`B09`). |
| **`R15`** | **Route C — Haat Backroom Alley** | `2.4m` | Stealth Path | Hidden trail from behind `B11` -> past Secret Backroom (`B12`) -> west of Rice Warehouse (`B13`) -> skirts SW Market Pond (`W04`) -> South Homesteads (`B25`). |
| **`R16`** | **Route D — Clinic Rear Trail** | `2.4m` | Stealth Path | Hidden trail behind Clinic Main (`B18`) & VIP Ward (`B20`) -> down to SE Homestead Pond (`W06`) & East Homesteads (`B26`). |

---

## 12.3 Complete Fence, Compound Wall & Line-of-Sight Specification (`F01 – F11`)

Every single enclosure across Nadia Union is specified by exact **material, height, gameplay collision, and NPC Line-of-Sight (LOS) occlusion**:

| ID | Enclosure Name | Material & Visual Spec | Height | Blocks NPC LOS? | Gameplay & Stealth Function |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`F01`** | **Union Parishad Compound Wall** | Weathered **Red-Brick Masonry Wall** with cream concrete pillar caps & brick coping | `1.8m` | **YES (Full Cover)** | Surrounds Chairman's Office, Treasury Vault & VIP Fish Pond; main entry via Welcome Gate (`B04`), plus low rear drainage gap for sneaky Reporter infiltration! |
| **`F02`** | **Construction Depot Perimeter Fence** | Oxidized rusty **Corrugated Tin Sheets** bolted to timber posts | `2.0m` | **YES (Full Cover)** | Screens Material Supply Depot (`B06`) & Mixer Yard (`B07`) from road sightlines so workers & Wholesaler can dilute cement inside. |
| **`F03`** | **Pryable Loose Tin Fence Panel** | Loose rusted tin sheet with protruding iron nails at `(X=+60..+67, Z=-88)` | `2.0m` | **YES (Until Pried)** | **Interactive Break-In Point!** Constructor/Wholesaler equips Crowbar (`Hold E`, 3-zone Tension QTE) to pry open silent stealth tunnel straight to Bamboo Grove (`B10`)! |
| **`F04`** | **Scrap Dealer Yard Riverbank Fence** | **Timber Post & Split-Bamboo Rail Fence** | `1.3m` | Partial (Crouch hides) | Frames Scrap Dealer Yard (`B09`) facing River Ichamati while leaving wooden barge jetties open. |
| **`F05`** | **Union Health Clinic Boundary Wall** | **Whitewashed Brick & Pillar Wall** (matching Clinic Main facade) | `1.5m` | **YES (Full Cover)** | Lines North & East clinic boundary along river & paddy fields; shields Clinic Worker's rear smuggler exit! |
| **`F06`** | **Clinic South/West Wooden Picket Fence** | **Wooden Stake & Bamboo Picket Fence** | `1.2m` | No (Open view) | Defines Clinic Waiting Area forecourt while letting passersby see the Expense Board & Water-Syrup Tent (`B21`). |
| **`F07`** | **Village Haat North Bamboo Fence** | **Woven Split-Bamboo Lattice Fence (*Bera*)** | `1.2m` | Partial (Crouch hides) | Borders back of Wholesaler's stalls & Secret Backroom Shed (`B12`) separating market from riverbank. |
| **`F08`** | **Market Pond Boundary Fence** | **Woven Bamboo Fence (*Bera*)** | `1.2m` | Partial | Prevents villagers from wandering into SW Market Pond (`W03`) behind Fish & Vegetable Stalls. |
| **`F09`** | **South Village Homesteads Yard Fences** | **Split-Bamboo & Patchwork Tin Yard Fences** | `1.2m` | Partial (Crouch hides) | Encloses `B25A–C` family courtyards; offers crouch concealment during sunset cash runs! |
| **`F10`** | **East Village Homesteads Courtyard Fences** | **Woven Bamboo & Low Mud Wall Fences** | `1.2m` | Partial (Crouch hides) | Encloses `B26A–D` residential yards along Route D clinic smuggler path. |
| **`F11`** | **Bridge Approach Guardrail** | **Wooden Timber Posts & Low Brick Curb** | `1.0m` | No | Guides traffic onto South Approach of Village Bridge (`B05`). |

---

## 12.4 Complete Building Footprint, Facing Direction & Coordinate Schedule (`B01 – B27` · Pins `1–28`)

*(Convention: Local `+Z` is the Front Door / Open Shopfront facade, marked on the masterplan by a bright yellow threshold bar and pink directional arrow!)*

| ID | Pin | Building Name | Bengali Signboard Text | Godot `(X, Z)` | Footprint `W × D × H` | Rot & Front Facing | Primary Role(s) |
| :--- | :---: | :--- | :--- | :---: | :---: | :---: | :--- |
| `B01` | `1` | Chairman's Office | ইউনিয়ন পরিষদ কার্যালয় | `(-7.3, +59.9)` | `20.0 × 10.0 × 8.2m` | `-26°` (**Faces SE**) | Politician |
| `B02` | `2` | Govt Treasury Vault | সরকারী কোষাগার | `(+20.0, +56.6)` | `15.0 × 8.5 × 4.6m` | `+64°` (**Faces SW**) | Politician |
| `B03` | `3` | VIP Fish Pond Pavilion | ভিআইপি মাছের পুকুর | `(-8.1, +88.1)` | `7.0 × 5.0 × 3.8m` | `-116°` (**Faces NE**) | Politician (`S01`) |
| `B04` | `4` | Welcome Gate Arch & Plaza | স্বাগতম তোরণ ও নোটিশ বোর্ড | `(+21.5, +87.0)` | `9.5 × 4.0 × 5.2m` | `-26°` (**Faces SE**) | Shared Civic / Reporter |
| `B05` | `5` | Village Bridge (5 Sections `BR1–BR5`) | নির্মাণাধীন নদীয়া কেন্দ্রীয় সেতু | `(-5.0, -26.0)` | `39.0 × 11.0 × 6.5m` | `-52°` (**Spans N–S**) | Constructor / All |
| `B06` | `6` | Material Supply Depot | উপাদান সরবরাহ ডিপো | `(+71.5, -83.7)` | `20.0 × 9.5 × 4.8m` | `-24°` (**Faces SE**) | Constructor / Wholesaler |
| `B07` | `7` | Cement Mixers & Rebar Yard | সিমেন্ট মিক্সার ও রড ইয়ার্ড | `(+85.9, -56.2)` | `18.0 × 11.0 × 2.8m` | `-24°` (**Open Yard**) | Constructor |
| `B08` | `8` | Tool & Plastering Shed | সরঞ্জাম ও প্লাস্টারিং শেড | `(+109.0, -92.7)` | `15.0 × 8.5 × 4.0m` | `+66°` (**Faces SW**) | Constructor / Wholesaler |
| `B09` | `9` | Scrap Dealer Yard & Twin Jetties | নদীয়া ভাঙারি ইয়ার্ড | `(+118.6, -66.3)` | `13.0 × 8.5 × 4.2m` | `+66°` (**Faces SW**) | Wholesaler / Black Market |
| `B10` | `10` | Bamboo Harvest Grove & Shed | বাঁশ সংগ্রহ ও কাটিং শেড | `(+150.0, -74.0)` | `11.0 × 7.5 × 3.8m` | `+90°` (**Faces W**) | Constructor |
| `B11` | `11` | Wholesaler's Main Stall | মেসার্স ভাই ভাই আড়ত | `(-110.2, +9.3)` | `22.0 × 9.0 × 4.5m` | `-28°` (**Faces SE**) | Wholesaler |
| `B12` | `12` | Secret Backroom Shed | প্রবেশ নিষেধ | `(-131.3, +20.5)` | `11.0 × 7.5 × 3.8m` | `-28°` (**Faces SE**) | Wholesaler / Constructor |
| `B13` | `13` | Rice & Onion Warehouse | মেসার্স সততা চাল ও পেঁয়াজ ভাণ্ডার | `(-128.1, +41.5)` | `16.0 × 9.0 × 4.8m` | `-118°` (**Faces NE**) | Wholesaler |
| `B14A` | `14` | Wholesaler's Station | পাইকারি হিসাব ও আড়ত ঘর | `(-75.3, +8.9)` | `18.0 × 8.5 × 4.2m` | `+62°` (**Faces SW**) | Wholesaler |
| `B14B` | `15` | Weighing Station (Magnet Scale) | ওজন ও পরিমাপ কেন্দ্র | `(-66.3, +25.6)` | `10.0 × 7.5 × 3.8m` | `+62°` (**Faces SW**) | Wholesaler |
| `B15B` | `16` | Fish & Vegetable Shop | তাজা মাছ ও সবজি বাজার | `(-118.7, +59.2)` | `14.0 × 8.5 × 3.6m` | `-118°` (**Faces NE**) | Haat / Villagers |
| `B15T1–T5` | `16` | Haat Central Canopies (`3+2` Tents) | হাট বাজার তাঁবু (`৩+২`) | `(-110.6,+27.6)` to `(-89.4,+33.4)` | `6.5 × 5.5 × 3.0m` ea | `-118° / +62°` (**Aisle**) | Haat / Villagers |
| `B16` | `17` | Bazaar Management Office | হাট-বাজার পরিচালনা কমিটি | `(-97.7, +60.4)` | `12.0 × 7.5 × 4.0m` | `+152°` (**Faces NW**) | Chairman / Wholesaler |
| `B17` | `18` | Village Tea Stall (Gossip Hub) | নদীয়া চা-স্টল | `(-68.5, +44.9)` | `11.0 × 7.5 × 3.5m` | `+152°` (**Faces NW**) | Shared Gossip (`S03`) |
| `B18` | `19` | Clinic Main Building (L-Shaped) | নদীয়া ইউনিয়ন স্বাস্থ্য কেন্দ্র | `(+100.0, +11.8)` | `22.0 × 17.0 × 5.2m` | `-26°` (**Faces SE+SW**) | Clinic Worker |
| `B19` | `20` | Medicine Storage Tent / Shed | ঔষধ সংরক্ষণ শেড | `(+86.5, +25.0)` | `10.0 × 7.0 × 3.8m` | `-116°` (**Faces NE**) | Clinic Worker |
| `B20` | `21` | VIP Clinic Ward (Under Construction) | ভিআইপি ক্লিনিক ওয়ার্ড | `(+126.4, +11.1)` | `13.0 × 8.5 × 6.8m` | `+64°` (**Faces SW**) | Clinic Worker / Constructor |
| `B21` | `22` | Waiting Area, Syrup & Expense Board | রোগী অপেক্ষা ও খরচের বোর্ড | `(+115.5, +32.0)` | `16.0 × 7.5 × 3.6m` | `+154°` (**Faces NW**) | Clinic Worker / Chairman |
| `B22` | `23` | Police Checkpost & Audit Booth | পুলিশ চেকপোস্ট ও অডিট বুথ | `(+22.0, +12.0)` | `8.5 × 6.0 × 3.6m` | `+12°` (**Faces S**) | NPC Police / Snitch Booth |
| `B23` | `24` | Reporter Press Tent | প্রেস ও গণমাধ্যম বুথ | `(+2.0, +10.0)` | `9.0 × 6.5 × 3.5m` | `0°` (**Faces S**) | News Reporter (`S05`) |
| `B24` | `25` | Nadia Ferry Ghat (South & North Docks) | নদীয়া খেয়া ঘাট | `(-62.0, -23.0)` & `(-80.0, -52.0)` | `11.5 × 6.0 × 3.5m` | `+166°` (**Faces N**) | Shared River Transit |
| `B25A–E` | `26` | South Village Homesteads (`×5` Bari Lots) | দক্ষিণ পাড়া বাড়ি `১–৫` | `(-106,+80)` to `(-64,+106)` | `10.0 × 6.5 × 3.8m` ea | `90°` (**Inward Yard**) | Villagers / Worker `S02` |
| `B26A–F` | `27` | East Village Homesteads (`×6` Bari Lots) | পূর্ব পাড়া বাড়ি `১–৬` | `(+105,+67)` to `(+138,+109)` | `10.0 × 6.5 × 3.8m` ea | `90°` (**Inward Yard**) | Villagers / Clinic `S04` |
| `B27` | `28` | North Bank Boatman's Hut | উত্তর পাড় মাঝির ঘর | `(-104.0, -70.0)` | `8.5 × 6.0 × 3.6m` | `+10°` (**Faces S**) | Villagers / North Bank |

---

## 12.5 Vegetation, Roadside Props & Vespa Placement Schedule (Mapped 1:1 to Copied 3D Assets!)

### Botanical Placement Matrix (`assets/models_3d/vegetation/`)
| Vegetation Species | Exact Copied 3D Model Path | Count | Placement Zones on Map | Gameplay & Visual Role |
| :--- | :--- | :--- | :--- | :--- |
| **Mango Trees** | `assets/models_3d/vegetation/godot_ready/Mango_A.gltf` & `Mango_B.gltf` | `24` hero trees | Union Parishad courtyard, Village Tea Stall, Clinic lawn, Homestead yards, perimeter forests | Broad shady village canopies; trunks break NPC raycast LOS; dappled late-afternoon shadows. |
| **Krishnachura (Flame Trees)** | `assets/models_3d/vegetation/godot_ready/Krishnachura_A/B/C.gltf` | `14` avenue trees | Flanking Main Brick Road (`R01`), Welcome Gate (`B04`), Checkpost verge, Bridge ramps, Haat road | Iconic vivid burnt-orange/crimson blossoms acting as navigation landmarks against the warm peach-rose sky! |
| **Coconut Palms** | `assets/models_3d/vegetation/godot_ready/Coconut.gltf` | `33` palms | Strictly along dry North & South banks of River Ichamati (`W01`), Ferry Ghat (`B24`), VIP Pond (`W04`), Market Pond (`W03`), NW/SE Ponds (`W02`,`W05`) | Defines authentic Bengal riverine silhouette on the horizon! |
| **Betel Nut (*Supari*) Palms** | `assets/models_3d/vegetation/godot_ready/Betel.gltf` | `24` slim palms | Clustered in tight groves around South & East Homesteads (`B25–B26`), Secret Backroom alley (`B12`), Clinic east wall | Vertical slender trunks framing village backlanes & homestead yards. |
| **Bamboo Harvest Groves** | `assets/models_3d/vegetation/source_packs/bamboo_pack_1`, `bamboo_pack_2_fbx`, `bamboo_pack_3_blend` | `15` dense NE clumps + `7` West/NW clumps | **Primary:** NE Bamboo Harvest Grove (`B10`, `X=+98..+142, Z=-86..-48`). **Secondary:** NW Pond bank & West Riverbank behind Haat | Harvestable illicit bridge rebar source (`B10`) + dense stealth cover for Reporter Route B stakeouts! |
| **Roadside Grass Verges, Reeds, Ivy & Wildflowers** | `godot_ready/Verge1-3.gltf`, `source_packs/grass_pack_1`, `grass_pack_2_reeds`, `grass_patches_fbx`, `lowpoly_grass_glb`, `climbing_ivy_pack`, `wildflower_daisy_pack` | `MultiMeshInstance3D` scatter | Road shoulders (`R01–R04`), river/pond shoreline reeds (`W01–W05`), climbing ivy on old brick walls (`F01`, `F05`, `B05`), wildflower tufts near homesteads | Grounds buildings seamlessly into terrain; renders cleanly at `60 FPS` via Godot `MultiMeshInstance3D`! |

### Roadside Props & Drivable Vespa Scooter Placements (`assets/models_3d/roadside_props/` & `vehicles/`)
| Asset | Exact Copied 3D Model Path | Exact Map Coordinates `(X, Z)` & IDs | Gameplay Function |
| :--- | :--- | :--- | :--- |
| **Vintage Teal Vespa Scooter (`×4`)** | `assets/models_3d/vehicles/vespa_scooter/vespa_scooter.gltf` *(self-contained textures!)* | `V01 (+26, +66)` Chairman HQ · `V02 (-12, +16)` Press Tent · `V03 (-66, +34)` Bazaar Office · `V04 (+62, +20)` Clinic Gate | Drivable `13.5 m/s` rapid village transit; comedic exhaust & horn; sunset dash lifelines! |
| **Bangladeshi Cycle Rickshaw (`×4`)** | `assets/models_3d/roadside_props/godot_ready/CycleRickshaw.gltf` | `P_RK1 (-68, +28)` Haat · `P_RK2 (-46, -10)` Ferry Ghat · `P_RK3 (+64, +28)` Clinic · `P_RK4 (+46, +58)` Union Plaza | Iconic roadside cover, village authenticity, optional ambient NPC traffic prop. |
| **Village Hand-Pump Tube Well (`×4`)** | `assets/models_3d/roadside_props/godot_ready/TubeWell.gltf` + `PumpPlatform.gltf` | `P_TW1 (-56, +24)` Tea Stall · `P_TW2 (+86, +24)` Clinic Waiting Area · `P_TW3 (-64, +80)` South Homesteads · `P_TW4 (+112, +74)` East Homesteads | Interactive water source (`P_TW2` supplies plain water for Clinic Worker's sugar-water syrup dilution!). |
| **Black Utility Bicycle & Stand (`×3`)** | `assets/models_3d/roadside_props/godot_ready/BlackBicycle.gltf` + `BicycleStand.gltf` | `P_BK1 (-12, +66)` Chairman Office · `P_BK2 (+68, +8)` Clinic Lawn · `P_BK3 (-74, +36)` Bazaar Office | Environmental storytelling & courtyard props matching building concept renders. |
| **Public Notice Frame & Posters (`×3`)** | `assets/models_3d/roadside_props/godot_ready/NoticeFrame.gltf`, `NoticeLeg.gltf`, `Poster_Bridge/Chai/Cup/Regatta.gltf` | `P_NB1 (+36, +62)` Union Notice Board Plaza · `P_NB2 (-10, 0)` Bridge Project Board · `P_NB3 (-84, +26)` Haat Official Price Board | Interactive world-state boards displaying Chairman upgrades, Reporter broadsheet exposés, and daily market prices! |

---

# PART XIII — Complete Visual Asset & 3D Model Catalog (Every File Indexed & Explained)

Every single one of the **64 original concept/turnaround images**, **1 Blender character file**, **380+ copied 3D vegetation/roadside/Vespa/UI files**, and **color grading assets** is cleanly organized and mapped below so any 3D artist or AI knows **exactly what each file depicts and how to use it**.

### Image View Naming Convention (Consistent Across Every Building Folder)
- `*_concept.jpeg` — Full atmospheric village environment concept art (shows surrounding props, lighting, ground dressing, signage, and live usage context).
- `*_isolated.png` — Clean studio-grey isolated 3D-modeling beauty render (zero clutter, exact silhouette, roof slope, plinth height, and material weathering for Blender modeling).
- `*_turnaround.png` — 6-view orthographic turnaround sheet (`Front`, `3/4 Front-Left`, `Top`, `Left Side`, `Right Side`, `Rear`) for exact Blender image-plane modeling!

---

## 13.1 Zone 1 — Union Parishad Complex (`assets/buildings_reference/union_parishad_complex/`)

| Chairman's Office (`B01` Concept) | Chairman's Office (`B01` Turnaround) | Govt Treasury Vault (`B02` Concept) | VIP Fish Pond (`B03` / `W04` Concept) |
| :---: | :---: | :---: | :---: |
| ![Chairman Office](../assets/buildings_reference/union_parishad_complex/chairmans_office_concept.jpeg) | ![Chairman Office Turnaround](../assets/buildings_reference/union_parishad_complex/chairmans_office_turnaround.png) | ![Treasury Vault](../assets/buildings_reference/union_parishad_complex/govt_treasury_vault_concept.jpeg) | ![VIP Fish Pond](../assets/buildings_reference/union_parishad_complex/vip_fish_pond_concept.jpeg) |

1. `chairmans_office_concept.jpeg` (`2688×1512`) — Full environment view of 2-story red-brick & cream-plaster Union Parishad HQ with arched colonnade veranda, balcony, Bangladesh flagpole, bicycles, sign `"ইউনিয়ন পরিষদ কার্যালয় — চেয়ারম্যান কার্যালয়, নদীয়া ইউনিয়ন"`.
2. `chairmans_office_isolated.png` (`2688×1512`) — Clean studio-isolated model view of `B01` for exact Blender base geometry.
3. `chairmans_office_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B01`.
4. `govt_treasury_vault_concept.jpeg` (`2688×1512`) — Full environment view of single-story fortified red-brick Treasury Vault with green corrugated roof, heavy iron-barred vault door & guard stool, sign `"সরকারী কোষাগার — ট্রেজারি ভল্ট, নদীয়া ইউনিয়ন পরিষদ"`.
5. `govt_treasury_vault_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B02`.
6. `govt_treasury_vault_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B02`.
7. `vip_fish_pond_concept.jpeg` (`2688×1512`) — Environment view of Chairman's red-brick bordered ornamental pond (`W04`) + covered timber/tin lakeside pavilion (`B03`) with sign `"ভিআইপি মাছের পুকুর — চেয়ারম্যান সাহেবের প্রাইভেট পুকুর"`, steps, rowboat, and sub-floor laundering vault location. *(Note: isolated & turnaround views pending — see Section 13.5!)*

---

## 13.2 Zone 2 — Construction Base & Village Bridge (`assets/buildings_reference/construction_zone/`)

| Village Bridge (`B05` Isolated) | Material Supply Depot (`B06` Concept) | Tool & Plastering Shed (`B08` Concept) | Scrap Dealer Yard (`B09` Concept) | Bamboo Cutting Shed (`B10` Isolated) |
| :---: | :---: | :---: | :---: | :---: |
| ![Village Bridge](../assets/buildings_reference/construction_zone/village_bridge_isolated.png) | ![Material Depot](../assets/buildings_reference/construction_zone/material_supply_depot_concept.jpeg) | ![Tool Shed](../assets/buildings_reference/construction_zone/tool_and_plastering_shed_concept.jpeg) | ![Scrap Yard](../assets/buildings_reference/construction_zone/scrap_dealer_yard_concept.jpeg) | ![Bamboo Shed](../assets/buildings_reference/construction_zone/bamboo_harvest_shed_isolated.png) |

1. `village_bridge_isolated.png` (`2688×1512`) — Clean 3D model render of under-construction RCC bridge piers, protruding steel rebar rods, bamboo scaffolding, sign `"নির্মাণাধীন নদীয়া কেন্দ্রীয় সেতু — সেতু প্রকল্প, নদীয়া ইউনিয়ন"`.
2. `village_bridge_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B05` (split into 5 modular Godot sections `BR1–BR5`!).
3. `material_supply_depot_concept.jpeg` (`2688×1512`) — Environment concept of large corrugated tin warehouse on brick plinth with front steps, cement sacks, sign `"উপাদান সরবরাহ ডিপো"`.
4. `material_supply_depot_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B06` *(formerly misnamed `Construction\emptyVersion.png`)*.
5. `tool_and_plastering_shed_concept.jpeg` (`2688×1512`) — Environment view of open-front tin & brick shed with sign `"সরঞ্জাম ও প্লাস্টারিং শেড"`, tool shelves, grey paint buckets, workbench, wheelbarrow.
6. `tool_and_plastering_shed_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B08`.
7. `scrap_dealer_yard_concept.jpeg` (`2688×1512`) — Environment view of riverside open rusted-tin shed with sign `"নদীয়া ভাঙারি ইয়ার্ড — পুরাতন লোহা, রড ও ভাঙ্গারি ক্রয়-বিক্রয়"`, oil drums, scrap iron, workbench, docked riverboat.
8. `scrap_dealer_yard_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B09`.
9. `bamboo_harvest_shed_isolated.png` (`2688×1512`) — Clean studio-isolated render of open timber/tin rack shed `"বাঁশ সংগ্রহ ও কাটিং শেড — নদীয়া ইউনিয়ন"` with stacked green bamboo poles & sawhorse.
10. `bamboo_harvest_shed_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B10`.

---

## 13.3 Zone 3 — Village Haat & Marketplace (`assets/buildings_reference/village_haat_market/`)

| Wholesaler Main Stall (`B11` Populated) | Secret Backroom (`B12` Concept) | Rice & Onion Warehouse (`B13` Concept) | Weighing Station (`B14` Concept) | Fish & Veg Stalls (`B15` Concept) | Bazaar Office (`B16` Concept) |
| :---: | :---: | :---: | :---: | :---: | :---: |
| ![Main Stall](../assets/buildings_reference/village_haat_market/wholesaler_main_stall_turnaround_populated.jpeg) | ![Backroom](../assets/buildings_reference/village_haat_market/secret_backroom_shed_concept.jpeg) | ![Warehouse](../assets/buildings_reference/village_haat_market/rice_and_onion_warehouse_concept.jpeg) | ![Weighing Station](../assets/buildings_reference/village_haat_market/wholesaler_station_and_weighing_concept.jpeg) | ![Fish Veg Stalls](../assets/buildings_reference/village_haat_market/fish_and_vegetable_stalls_concept.jpeg) | ![Bazaar Office](../assets/buildings_reference/village_haat_market/bazaar_management_office_concept.jpeg) |

1. `wholesaler_main_stall_turnaround_populated.jpeg` (`2688×1512`) — Populated 6-view turnaround of `"মেসার্স ভাই ভাই আড়ত"` (`B11`, stocked with rice/onion sacks, crates, scales; *formerly `Gemini_Generated_Image_b7ddd89b35a35ba9.jpeg`*).
2. `wholesaler_main_stall_turnaround_empty.webp` (`1344×756`) — Empty structural 6-view turnaround of `B11` for clean Blender mesh modeling.
3. `secret_backroom_shed_concept.jpeg`, `secret_backroom_shed_isolated.png`, `secret_backroom_shed_turnaround.png` (all `2688×1512`) — Complete concept + isolated + 6-view turnaround of Secret Backroom Shed (`B12`, corrugated tin, blue side tarp, sign `"প্রবেশ নিষেধ"`, interior hoarded burlap sacks).
4. `rice_and_onion_warehouse_concept.jpeg`, `rice_and_onion_warehouse_isolated.png`, `rice_and_onion_warehouse_turnaround.png` (all `2688×1512`) — Complete concept + isolated + 6-view turnaround of `"মেসার্স সততা চাল ও পেঁয়াজ ভাণ্ডার"` (`B13`, long tin storage warehouse with pushcarts).
5. `wholesaler_station_and_weighing_concept.jpeg`, `wholesaler_station_and_weighing_isolated.png`, `wholesaler_station_and_weighing_turnaround.png` (all `2688×1512`) — Complete trio for twin open tin stalls (`B14`: `"মেসার্স পাইকারি হিসাব ও আড়ত ঘর"` + `"ওজন ও পরিমাপ কেন্দ্র"` with hanging beam balance scale for Red Magnet rigging!).
6. `fish_and_vegetable_stalls_concept.jpeg`, `fish_and_vegetable_stalls_isolated.png`, `fish_and_vegetable_stalls_turnaround.png` (all `2688×1512`) — Complete trio for 3 connected bamboo-and-tin market stalls (`B15`: `"তাজা মাছ"` / `"তাজা সবজি"`).
7. `bazaar_management_office_concept.jpeg`, `bazaar_management_office_isolated.png`, `bazaar_management_office_turnaround.png` (all `2688×1512`) — Complete trio for small brick-and-tin office (`B16`: `"হাট-বাজার পরিচালনা কমিটি কার্যালয়"`, flag, loudspeaker horn).

---

## 13.4 Zone 4 & Zone 5 — Union Health Clinic & Village Landmarks

| Clinic Main (`B18` Concept) | VIP Clinic Ward (`B20` Concept) | Waiting Area & Expense Board (`B21` Concept) | Police Checkpost (`B22` Isolated) | Ferry Ghat (`B24` Concept) | Village Homestead (`B25–26` Isolated) |
| :---: | :---: | :---: | :---: | :---: | :---: |
| ![Clinic Main](../assets/buildings_reference/union_health_clinic/clinic_main_building_concept.jpeg) | ![VIP Ward](../assets/buildings_reference/union_health_clinic/vip_clinic_ward_concept.jpeg) | ![Waiting Area](../assets/buildings_reference/union_health_clinic/waiting_area_and_syrup_tent_concept.jpeg) | ![Police Checkpost](../assets/buildings_reference/village_landmarks/police_checkpost_isolated.png) | ![Ferry Ghat](../assets/buildings_reference/village_landmarks/ferry_ghat_concept.jpeg) | ![Homestead](../assets/buildings_reference/village_landmarks/village_homestead_isolated.png) |

- **Union Health Clinic (`assets/buildings_reference/union_health_clinic/`):**
  1. `clinic_main_building_concept.jpeg`, `clinic_main_building_isolated.png`, `clinic_main_building_turnaround.png` (`2688×1512`) — Complete trio for `"নদীয়া ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র"` (`B18`).
  2. `vip_clinic_ward_concept.jpeg`, `vip_clinic_ward_isolated.png`, `vip_clinic_ward_turnaround.png` (`2688×1512`) — Complete trio for under-construction 2-story brick & bamboo-scaffolded VIP Clinic Ward (`B20`).
  3. `waiting_area_and_syrup_tent_concept.jpeg`, `waiting_area_and_syrup_tent_isolated.png` (`2688×1512`) — Concept + isolated render of twin white tents (`B21`: `"রোগী অপেক্ষা এলাকা"`, `"নিবন্ধন ও টিকিট কাউন্টার"`, `"খাবার স্যালাইন ও সিরাপ পয়েন্ট"`, red syrup cooler jugs, and freestanding black **Clinic Expense Board**).
- **Village Landmarks (`assets/buildings_reference/village_landmarks/`):**
  1. `police_checkpost_isolated.png`, `police_checkpost_turnaround.png` (`2688×1512`) — Clean model + 6-view turnaround of blue-and-white striped `"পুলিশ চেকপোস্ট ও অডিট বুথ"` (`B22`) with boom barrier & STOP sign.
  2. `reporter_press_booth_isolated.png`, `reporter_press_booth_turnaround.png` (`2688×1512`) — Clean model + 6-view turnaround of bamboo-pole canvas `"প্রেস ও গণমাধ্যম বুথ"` (`B23`) with desk, chairs, mics, tripod.
  3. `ferry_ghat_concept.jpeg`, `ferry_ghat_isolated.png`, `ferry_ghat_turnaround.png` (`2688×1512`) — Complete trio for `"নদীয়া খেয়া ঘাট"` (`B24`) timber jetty, ticket booth, and traditional *nouka* ferry boat.
  4. `village_homestead_isolated.png`, `village_homestead_turnaround.png` (`2688×1512`) — Clean model + 6-view turnaround of standard rural corrugated-tin village house (`B25A–C`, `B26A–D`).
- **Copied 3D Models & Login UI Art (`assets/models_3d/` & `assets/ui_login_reference/`):**
  - `assets/models_3d/vegetation/godot_ready/` (`46` files — Betel, Coconut, Krishnachura A/B/C, Mango A/B, Verge 1/2/3 + PBR `Maps/`)
  - `assets/models_3d/vegetation/source_packs/` (`248` files — 16 cleanly renamed raw bamboo, grass, reed, daisy, ivy, trunk, and tree packs)
  - `assets/models_3d/roadside_props/godot_ready/` (`40` files — CycleRickshaw, BlackBicycle, BicycleStand, TubeWell, PumpPlatform, RainCap, NoticeFrame, NoticeLeg, Posters + PBR `Maps/`)
  - `assets/models_3d/roadside_props/source_packs/` (`28` files — raw rickshaw, tubewell PBR, and transport packs)
  - `assets/models_3d/vehicles/vespa_scooter/` (`vespa_scooter.gltf` + `vespa_scooter.bin` + self-contained `textures/` + `raw_obj/` + `source_archive/Vespa.7z`)
  - `assets/ui_login_reference/` (`art/river.png`, `worker*.png`, `inspector*.png`, `contractor*.png`, `taka200.png`, `taka1000.png`, `fonts/LilitaOne.ttf`, `shaders/glint.gdshader`, `shaders/shine.gdshader`)

---

## 13.5 Missing / Pending Assets Production Checklist (Caught During Audit)

| Priority | Missing Asset | What Exists Right Now | Exact Action Required |
| :--- | :--- | :--- | :--- |
| **P0 (Critical)** | **4 Rigged Character `.blend`/`.glb` Meshes** | All 5 character 2D turnaround sets (`politician_chairman`, `construction_worker`, `wholesaler`, `clinic_worker`, `reporter`) are complete! Only `construction_worker_model.blend` exists as a 3D mesh so far. | Model & rig `politician_chairman`, `wholesaler`, `clinic_worker`, and `reporter` (with toggleable PRESS vest & *gamcha* attachments, plus `2–3` modular NPC villager/police meshes) matching `construction_worker_model.blend` skeleton & height scale. |
| **P1 (High)** | **Village Tea Stall (`B17`) Concept & 3D Model** | Placed on `mapAI.jpeg` & Architectural Map (`7.5×5×3.5m`) | Model open thatched/tin Bangladeshi *cha-er dokan* with benches, clay stove, radio, and hanging tea kettles. |
| **P1 (High)** | **Medicine Storage Shed (`B19`) & Cement Mixers Yard (`B07`) Props** | Placed on Architectural Map | Model auxiliary white/tin clinic storage shed (`8.5×5.5m`) and diesel drum concrete mixer + sand/khoa aggregate mounds. |
| **P1 (High)** | **Welcome Gate Arch (`B04`) & 3 Daily Chairman Upgrades** | NoticeFrame glTF exists; arch & upgrades pending | Model brick Welcome Arch + Small/Medium/Large variants of **Golden Welcome Gate**, **VIP Pond Expansion**, and **Giant Chairman Statue**! |
| **P2 (Polish)** | **Missing 6-View Turnarounds for 5 Buildings** | Concept + Isolated exist for `B06`, `B08`, `B09`, `B21`; Concept only for `B03` VIP Pond | Generate/model orthographic references if needed (existing isolated beauty renders + architectural dimensions already provide full build clarity!). |

---

# PART XIV — Visual Direction, Lighting & Color Grading Guide (Dawson Oaks Reference)

## 14.1 Forensic Visual Analysis of the 3 Reference YouTube Videos

All three reference videos provided by the project creator (`Nkzi6iVNlY8`, `YruLC6mBRGA`, and `gQ9qz7y76W8`) showcase the stylized slapstick indie game ***Dawson Oaks Trailer Park*** (*Striped Panda Studios*). Direct frame capture and pixel-luminance histogram analysis across all three verified videos revealed the exact mathematical formula behind its hilarious, warm, slightly pinkish-peach vintage afternoon look:

![Dawson Oaks Color Grading Palette Card](../assets/color_grading_reference/dawson_oaks_color_grading_palette_card.png)

### Key Photometric Findings (Directly Sampled From Verified Frames)
1. **Why It Feels Warm & Slightly Pinkish-Peach (Not Harsh Neon Pink!):**
   - Notice in the measured pixel data: across Shadows (`rgb(49, 30, 29)` / `#311E1D`), Midtones (`rgb(133, 102, 90)` / `#85655A`), and Highlights (`rgb(246, 207, 155)` / `#F6CE9B`), the **Red channel consistently leads Green by `+20 to +38` and Blue by `+35 to +85`**!
   - **Lifted Dusty-Rose / Plum-Brown Shadow Floor:** Pure digital black (`#000000`) NEVER appears in the 3D world! Deepest shadows sit lifted at warm plum-charcoal (`#311E1D` to `#382823`), creating that dreamy, nostalgic, slightly rosy-magenta vintage-35mm indie comedy mood.
   - **Sunlit Creamy-Apricot Highlights & Peach Sky Haze:** Instead of sterile blue sky (`#44AAFF`), the sky and clouds grade through warm **peach-cream (`#EABC95`)** at cloud tops down to **dusty rose-taupe (`#C49F87` -> `#9B7C6C`)** near the horizon!
   - **Desaturated Olive-Earth Environment vs. Popping Comic Characters:** Grass, mango leaves, and weathered tin lean muted olive/ochre (`#5E6239`, `#85655A`) so chunky cartoon characters wearing bold outfits (Chairman's crisp white Panjabi, Constructor's yellow hard hat & orange vest, Police royal-blue uniform, Reporter's crimson/magenta press badges) **POP hilariously right off the screen**!
2. **Lighting & Shading Geometry:**
   - **Low-Angle Late-Afternoon Directional Sun** (`22°–26°` elevation) casting long, soft-edged diagonal shadows across brick roads and veranda porches.
   - **Soft Stylized PBR (NO Heavy Anime Cel-Outlines):** Chunky low-to-mid-poly characters and weathered rural tin/brick materials use smooth matte-to-satin roughness (`0.65–0.85`, reserving crisp specular highlights only for sunglasses, wet river water, steel rebar, and Vespa chrome!).
   - **Atmospheric Haze, Soft Halation Bloom & Subtle 35mm Film Grain:** Gentle warm distance fog blends far palm silhouettes into dusty peach-rose mist; subtle bloom softens sunlit roofs and white shirts; a delicate animated 35mm grain overlay (`0.025–0.035` intensity) + soft corner vignette (`0.20`) gives every comedic chase a mockumentary / vintage cinema punch!

---

## 14.2 Exact Godot 4 Lighting & `WorldEnvironment` Recipe (Copy-Paste Ready)

### 1. `DirectionalLight3D` (Sun Rig — Dynamic Over Each 4:40 Day)
| Parameter | Phase 1: Morning (`0:00–0:30`) | Phase 2: Main Action (`0:30–4:00`) — *Core Dawson Oaks Look* | Phase 3: Sunset Dash (`4:00–4:40`) |
| :--- | :--- | :--- | :--- |
| **Sun Pitch (`rotation_degrees.x`)** | `-28.0°` | **`-22.0°`** (long diagonal shadows!) | `-11.5°` (dramatic dusk shadows) |
| **Sun Yaw (`rotation_degrees.y`)** | `-35.0°` | **`-52.0°`** (upper-left warm raking light) | `-68.0°` |
| **Light Color** | `#FFE8C8` | **`#F6CE9B`** (warm sunlit apricot-peach) | `#FF9E7A` (deep rose-coral sunset) |
| **Light Energy** | `1.35` | **`1.45`** | `1.15` |
| **Shadow Blur / Softness** | `1.8` | **`2.2`** (soft indie-film shadow edges) | `2.6` |
| **Shadow Opacity** | `0.78` | **`0.72`** (prevents crushed pure-black shadows!) | `0.82` |

### 2. `WorldEnvironment` (`Environment` + `ProceduralSkyMaterial`)
- **`ProceduralSkyMaterial`:**
  - `sky_top_color = Color("#9B7C6C")` (warm dusty mauve-taupe upper sky)
  - `sky_horizon_color = Color("#EABC95")` (warm creamy peach-apricot horizon!)
  - `sky_curve = 0.22`
  - `ground_bottom_color = Color("#382823")` (lifted warm plum-brown bounce!)
  - `ground_horizon_color = Color("#C49F87")` (dusty rose ground mist)
  - `sun_angle_max = 28.0`, `sun_curve = 0.14`
- **Ambient Light:** `ambient_light_source = SKY`, `ambient_light_color = Color("#C49F87")`, `ambient_light_energy = 0.65`, `ambient_light_sky_contribution = 0.72` (keeps shaded porches and faces warm and legible!).
- **Tonemapper:** `tonemap_mode = ACES` (`tonemap_exposure = 1.05`, `tonemap_white = 6.0` for creamy highlight roll-off).
- **SSAO (Soft Grounding):** `ssao_enabled = true`, `ssao_radius = 1.4`, `ssao_intensity = 1.1` (grounds characters & wheelbarrows softly without dark black grime).
- **Soft Halation Glow / Bloom:** `glow_enabled = true`, `glow_intensity = 0.42`, `glow_strength = 0.85`, `glow_bloom = 0.14`, `glow_hdr_threshold = 0.92`, `glow_blend_mode = SOFTLIGHT`.
- **Dusty-Rose Distance Fog:** `fog_enabled = true`, `fog_mode = DEPTH`, `fog_light_color = Color("#D4A694")`, `fog_sun_scatter = 0.35`, `fog_depth_begin = 38.0`, `fog_depth_end = 195.0`, `fog_density = 0.0085`.
- **Built-In Color Adjustments:** `adjustment_enabled = true`, `adjustment_brightness = 1.02`, `adjustment_contrast = 0.96` (soft cinematic contrast), `adjustment_saturation = 0.88` (gently muted sun-baked earthiness!).

### 3. Full-Screen Post-Processing Shader (`godot_client/shaders/dawson_oaks_grade.gdshader`)
Attach this lightweight shader to a full-screen `ColorRect` inside a top-level `CanvasLayer` (`layer = 1`, BELOW the crisp HUD on `layer = 10` so UI text stays razor-sharp!):

```glsl
// File: godot_client/shaders/dawson_oaks_grade.gdshader
// Purpose: Applies warm dusty-rose/peach color grading, lifted plum shadows,
//          subtle animated 35mm film grain, and a soft corner vignette.

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Warm rose-peach shadow, midtone, and highlight tint controls
uniform vec3 shadow_lift_color = vec3(0.055, 0.028, 0.038);     // Warm dusty plum-rose shadow lift
uniform vec3 midtone_rose_tint = vec3(1.04, 0.96, 0.93);        // Gentle pinkish-peach warmth
uniform vec3 highlight_peach_tint = vec3(1.05, 0.98, 0.90);     // Creamy golden-peach highlights
uniform float film_grain_strength : hint_range(0.0, 0.08) = 0.028;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.20;

// Simple hash function to generate organic 35mm grain without heavy math
float calculate_random_grain(vec2 pixel_uv, float current_time)
{
	float seed_value = dot(pixel_uv + fract(current_time * 0.37), vec2(12.9898, 78.233));
	return fract(sin(seed_value) * 43758.5453) - 0.5;
}

void fragment()
{
	// Read the rendered 3D village pixel color
	vec3 original_color = texture(screen_texture, SCREEN_UV).rgb;

	// Measure brightness so we can tint shadows, midtones, and highlights separately
	float pixel_luminance = dot(original_color, vec3(0.2126, 0.7152, 0.0722));

	// Lift pure black shadows gently into warm dusty rose-plum (no crushed black!)
	float shadow_weight = 1.0 - smoothstep(0.0, 0.45, pixel_luminance);
	vec3 graded_color = original_color + (shadow_lift_color * shadow_weight);

	// Blend midtone rose warmth and highlight peach glow
	float highlight_weight = smoothstep(0.45, 0.95, pixel_luminance);
	vec3 combined_tint = mix(midtone_rose_tint, highlight_peach_tint, highlight_weight);
	graded_color = graded_color * combined_tint;

	// Add subtle animated 35mm film grain for nostalgic indie comedy texture
	float grain_offset = calculate_random_grain(SCREEN_UV * 1000.0, TIME) * film_grain_strength;
	graded_color = graded_color + vec3(grain_offset);

	// Apply gentle soft vignette around screen edges
	vec2 centered_uv = SCREEN_UV - vec2(0.5, 0.5);
	float distance_from_center = length(centered_uv);
	float vignette_mask = 1.0 - smoothstep(0.42, 0.85, distance_from_center) * vignette_strength;
	graded_color = graded_color * vignette_mask;

	COLOR = vec4(clamp(graded_color, 0.0, 1.0), 1.0);
}
```

---

# PART XV — Authentication, Login/Signup UI, Email OTP Verification, Welcome Email & Forgot Password

## 15.1 Preserving the Original Tactile Login / Sign-Up Aesthetic
The user loved the playful cartoon look and feel of the original Godot Login / Start screen. Every visual asset from that screen has been cleanly preserved in `assets/ui_login_reference/` so the rebuild keeps the exact same charm while upgrading the authentication security and UX:

![Original Login Screen Background Art](../assets/ui_login_reference/art/river.png)

- **Visual Theme Tokens (Exact Original Palette):**
  - Display Font: `assets/ui_login_reference/fonts/LilitaOne.ttf`
  - Viewport: `1440 × 810` (`canvas_items` stretch)
  - Primary Action Pink: `#FF2474` (`LOG IN`, `VERIFY & CREATE ACCOUNT`, `RESET PASSWORD`)
  - Secondary Action Cyan: `#00B7D5` (`CREATE ACCOUNT`, `RESEND OTP`)
  - Utility Violet: `#6644C6` (`BACK`, `EXIT`)
  - Accent Gold / Cream Enamel: `#FF9E0C` / `#FFBF37` / `#FFF4D6` borders & headers
  - Deep Plum Outline / Ink: `#28163C` (`outline_size = 6–7`, soft drop shadow)
  - Dark Input Panel Fill: `#231837F5` (`corner_radius = 16`, `#FFF2C9` border)
  - **Animated Background Cast:** Full-bleed `river.png` with collapsing bridge cartoon art, shimmering animated **CORRUPTION SIMULATOR** logo polygon (`glint.gdshader` sweep + twinkling 4-point stars), 3 reacting cartoon characters (`worker`, `inspector`, `contractor` swapping to cash/caught poses with pointer parallax!), 13 fluttering `taka1000.png` & `taka200.png` bank notes, and glossy skewed elastic buttons (`shine.gdshader` sweep + hover bounce!).

---

## 15.2 Complete New Authentication & Email OTP Flows (Fixing All Old Issues)

Unlike the old prototype (which accepted unverified fake emails and lacked password recovery), the rebuild enforces **real email ownership via 6-digit Email OTP**, sends a **Thank You Welcome Email** upon account creation, and adds a dedicated **"FORGOT PASSWORD?"** button right at the bottom of the Login form!

```mermaid
flowchart TD
    HOME["HOME SCREEN<br/>[ LOG IN ]  |  [ CREATE ACCOUNT ]  |  [ EXIT ]"]

    HOME --> LOGIN["LOGIN SCREEN<br/>• Username or Email<br/>• Password<br/>• [ LOG IN ]  [ BACK ]<br/>• Bottom Button: [ FORGOT PASSWORD? ]"]
    HOME --> SIGNUP["SIGN UP SCREEN<br/>• Username (3-16 letters/numbers)<br/>• Real Email Address<br/>• Password (10+ characters)<br/>• Confirm Password<br/>• [ SEND OTP CODE ]  [ BACK ]"]

    SIGNUP -->|"POST /api/auth/register-request-otp<br/>Flask validates + emails 6-digit OTP"| OTP_SIGNUP["VERIFY EMAIL OTP SCREEN<br/>• 'We emailed a 6-digit code to user@mail.com'<br/>• 6-Digit OTP Input Box<br/>• [ VERIFY & CREATE ACCOUNT ]<br/>• [ RESEND CODE (60s) ]  [ BACK ]"]
    OTP_SIGNUP -->|"POST /api/auth/register-verify-otp<br/>OTP valid -> Creates USER + PLAYER<br/>Emails 'Thank You for Creating an Account!'"| LOBBY["MATCH LOBBY SCREEN<br/>(Signed In Player)"]

    LOGIN -->|"POST /api/auth/login<br/>Verified Player & Not Banned"| LOBBY
    LOGIN -->|"If Admin Account"| ADMIN_BLOCK["Friendly Notice:<br/>'Staff accounts sign in at the<br/>Web Admin Console.'"]
    LOGIN -->|"Click bottom button"| FORGOT["FORGOT PASSWORD SCREEN<br/>• Enter Registered Email<br/>• [ SEND RESET CODE ]  [ BACK ]"]
    FORGOT -->|"POST /api/auth/forgot-password-request<br/>Flask emails 6-digit Reset OTP"| RESET["RESET PASSWORD SCREEN<br/>• 6-Digit Reset OTP Input<br/>• New Password (10+ characters)<br/>• Confirm New Password<br/>• [ SAVE NEW PASSWORD ]  [ BACK ]"]
    RESET -->|"POST /api/auth/forgot-password-confirm<br/>Updates password hash + emails confirmation"| LOGIN
```

### Exact Screen-by-Screen UI Layout Specifications (`1440 × 810` Left Column Panel)
1. **Home Screen:**
   - `LOG IN` (Large Pink button, `y=468`, width `421`, height `93`)
   - `CREATE ACCOUNT` (Cyan button, `y=589`, width `421`, height `76`)
   - `EXIT` (Violet button, bottom-left `y=736`)
2. **Login Screen:**
   - `Username or Email` input field (`y=340`)
   - `Password` secret input field (`y=416`)
   - `LOG IN` (Pink button, `y=498`) + `BACK` (Violet button, `y=498`)
   - **`FORGOT PASSWORD?` Button (Clearly Placed at the Bottom of Login Form, `y=582`, width `445`, height `48`, subtle gold-outlined translucent pill button — directly fulfills user requirement!)**
   - Status Message Label (`y=660`, plain friendly text only — ZERO SQL or technical jargon!)
3. **Sign Up Screen:**
   - `Username` (`3–16` alphanumeric characters, `y=290`)
   - `Email Address` (validated format + domain, `y=360`)
   - `Password` (`10+` characters, `y=430`)
   - `Confirm Password` (must match, `y=500`)
   - `SEND VERIFICATION CODE` (Cyan button, `y=582`) + `BACK` (Violet button, `y=582`)
4. **Sign Up OTP Verification Screen:**
   - Friendly helper banner: *"Enter the 6-digit code sent to `player@example.com`"* (`y=320`)
   - `6-Digit OTP Code` centered large-font input (`max_length = 6`, `y=390`)
   - `VERIFY & CREATE ACCOUNT` (Pink button, `y=476`)
   - `RESEND CODE` (Cyan button with 60-second countdown timer, `y=558`) + `BACK` (Violet button, `y=558`)
   - On success: Shows celebratory toast *"Welcome to Nadia Union! Check your email for your welcome message."* and transitions cleanly to **Match Lobby**!
5. **Forgot Password & Reset Screens:**
   - Step 1: Enter `Registered Email Address` -> click `SEND RESET CODE` (`POST /api/auth/forgot-password-request`). Always responds neutrally (*"If that email is registered, a 6-digit reset code has been sent."*) so strangers cannot probe email lists.
   - Step 2: Enter `6-Digit Reset Code`, `New Password (10+ characters)`, `Confirm New Password` -> click `RESET PASSWORD` (`POST /api/auth/forgot-password-confirm`) -> invalidates old sessions, sends password-changed confirmation email, returns smoothly to Login screen!

---

## 15.3 Email OTP, Welcome Email & SMTP Service Rules (`backend/email_service.py`)

### Security & Anti-Abuse Rules (Simple & Rock-Solid)
- **OTP Generation:** Cryptographically secure 6-digit numeric string using Python `secrets.randbelow(900000) + 100000` (always `100000` to `999999`).
- **Expiration Window:** Every OTP expires after **`10 minutes` (`600 seconds`)**.
- **Attempt Limit:** Maximum **`5` wrong OTP attempts** per code before the OTP is invalidated and the user must request a fresh code.
- **Resend Cooldown:** Minimum **`60 seconds`** between OTP emails to the same address.
- **Email Validation Rules:** Must match clean email pattern (`local@domain.tld`, no spaces, max `150` chars, valid domain format with a dot after `@`).
- **Three Automated Email Templates Sent Automatically by Flask:**
  1. **Sign-Up OTP Email** — Subject: `Corruption Simulator — Your Verification Code (123456)` — Body displays the 6-digit code clearly and states it expires in 10 minutes.
  2. **Welcome / Thank You Email (Sent Immediately After Account Creation!)** — Subject: `Welcome to Corruption Simulator — Thank You for Creating Your Account!` — Body explicitly thanks the user: *"Hello [Username], thank you for creating your Corruption Simulator account with this email ([user_email_address])! Your account is verified and ready to enter Nadia Union."*
  3. **Password Reset OTP Email** — Subject: `Corruption Simulator — Password Reset Code` — Body displays the 6-digit reset code, 10-minute expiry notice, and warning to ignore if not requested.
- **SMTP Configuration (Environment Variables — NEVER Hardcode Passwords in Git!):**
  - `SMTP_HOST` (e.g., `smtp.gmail.com`), `SMTP_PORT` (`587`), `SMTP_USERNAME` (sender Gmail / Mailtrap address), `SMTP_APP_PASSWORD` (Google App Password or Mailtrap password), `EMAIL_DEV_PRINT_FALLBACK` (`true` for offline classroom demos when campus Wi-Fi blocks port 587 — prints the full formatted email + OTP cleanly to the Flask terminal while still sending real SMTP whenever credentials are configured!).

### Beginner-Friendly Commented Python Flask Mailer Reference (`backend/email_service.py`)
```python
# File: backend/email_service.py
# Purpose: Sends 6-digit OTP verification emails, Welcome Thank-You emails,
#          and Forgot Password reset emails using simple Python smtplib.

import os
import secrets
import smtplib
from email.message import EmailMessage


# Generate a random 6-digit verification number between 100000 and 999999
def generate_six_digit_otp_code():
    random_number = secrets.randbelow(900000) + 100000
    return str(random_number)


# Core helper that sends one plain email via SMTP (or logs cleanly in offline dev mode)
def send_email_message(recipient_email_address, email_subject_line, email_body_text):
    smtp_host_name = os.environ.get("SMTP_HOST", "smtp.gmail.com")
    smtp_port_number = int(os.environ.get("SMTP_PORT", "587"))
    sender_email_address = os.environ.get("SMTP_USERNAME", "")
    sender_app_password = os.environ.get("SMTP_APP_PASSWORD", "")

    # If SMTP credentials are not set during local testing, print the email in server console
    if sender_email_address == "" or sender_app_password == "":
        print("=== LOCAL DEV EMAIL PREVIEW ===")
        print("To:", recipient_email_address)
        print("Subject:", email_subject_line)
        print(email_body_text)
        print("===============================")
        return True

    # Build the email object cleanly
    outgoing_email = EmailMessage()
    outgoing_email["From"] = sender_email_address
    outgoing_email["To"] = recipient_email_address
    outgoing_email["Subject"] = email_subject_line
    outgoing_email.set_content(email_body_text)

    # Connect to the mail server securely with TLS and send the email
    mail_server = smtplib.SMTP(smtp_host_name, smtp_port_number, timeout=10)
    mail_server.starttls()
    mail_server.login(sender_email_address, sender_app_password)
    mail_server.send_message(outgoing_email)
    mail_server.quit()
    return True


# Send the 6-digit Sign-Up verification OTP email
def send_signup_otp_email(recipient_email_address, chosen_username, otp_code_text):
    subject_line = "Corruption Simulator - Verify Your Email Code: " + otp_code_text
    body_text = (
        "Hello " + chosen_username + ",\n\n"
        "Your verification code for Corruption Simulator is: " + otp_code_text + "\n\n"
        "Please enter this 6-digit code inside the game to finish creating your account.\n"
        "This code will expire in 10 minutes.\n\n"
        "- Nadia Union Support Team"
    )
    return send_email_message(recipient_email_address, subject_line, body_text)


# Send the Thank You Welcome Email immediately after OTP verification succeeds
def send_account_created_welcome_email(recipient_email_address, chosen_username):
    subject_line = "Welcome to Corruption Simulator - Account Created!"
    body_text = (
        "Hello " + chosen_username + ",\n\n"
        "Thank you for creating a Corruption Simulator account with this email ("
        + recipient_email_address + ")!\n\n"
        "Your account is now verified and active. Sign in anytime to join Nadia Union.\n\n"
        "- Nadia Union Support Team"
    )
    return send_email_message(recipient_email_address, subject_line, body_text)


# Send the 6-digit Forgot Password reset OTP email
def send_password_reset_otp_email(recipient_email_address, chosen_username, otp_code_text):
    subject_line = "Corruption Simulator - Password Reset Code"
    body_text = (
        "Hello " + chosen_username + ",\n\n"
        "We received a request to reset your Corruption Simulator password.\n"
        "Your 6-digit password reset code is: " + otp_code_text + "\n\n"
        "This code expires in 10 minutes. If you did not request this, simply ignore this mail.\n\n"
        "- Nadia Union Support Team"
    )
    return send_email_message(recipient_email_address, subject_line, body_text)
```

---

# PART XVI — CSE370 Database Architecture, 3NF Relational Schema & Beginner-Friendly SQL Guide

## 16.1 Visual EER & Normalized 3NF Relational Diagrams (`docs/schemas/`)

| Finalized EER Diagram (`docs/schemas/eer_diagram_final.png`) | Finalized 3NF Normalized Relational Schema (`docs/schemas/relational_schema_3nf.png`) |
| :---: | :---: |
| ![EER Diagram](../docs/schemas/eer_diagram_final.png) | ![3NF Schema](../docs/schemas/relational_schema_3nf.png) |

*(Initial pre-3NF reference also archived at [`docs/schemas/relational_schema_initial.png`](../docs/schemas/relational_schema_initial.png) alongside editable `.drawio.xml` files in `docs/schemas/`.)*

---

## 16.2 Complete 11-Table Core 3NF Schema + 3 Auth/Moderation Support Tables (**MySQL 8.x Only · Strictly NO ORM**)

> **Mandatory CSE370 Database Rule:** This project uses **MySQL 8.x** directly through **`mysql-connector-python`** with **raw parameterized SQL queries (`%s` placeholders)**. **ORMs (SQLAlchemy, Flask-SQLAlchemy, Peewee, etc.) are STRICTLY PROHIBITED.** Every database connection is created cleanly via `backend/database_connection.py` using `mysql.connector.connect(...)`, and every query is simple, flat, commented SQL!

### Why the 3NF Normalization (`relational_schema_3nf.png`) Is Superior
1. **Surrogate Single-Column PK on `USER(user_id)`** with `email UNIQUE` — eliminates repeating `email` across every gameplay foreign key (`ADMIN`, `PLAYER`, `JOINS`, `PLAYS`, `ACTS`).
2. **`PROJECT(project_id, project_type, map_name, budget)` Extracted from `ROUND` (True 3NF!)** — eliminates transitive dependency `project_type -> map_name, budget` inside `ROUND`.
3. **Surrogate PK `act_id` on `ACTS`** — allows the same initiator to perform multiple scams or busts against the same target during the same Day without primary key collisions!
4. **Derived Attributes Removed from `PLAYER`** — `matches_played` and `total_wins` are computed cleanly via simple `COUNT` / `SUM` queries on `JOINS` so lifetime stats can never fall out of sync!
5. **Minimal Production Auth & Moderation Extensions:** Adds `password_hash` + `is_email_verified` on `USER` plus 3 lean tables (`EMAIL_OTP_VERIFICATION`, `PLAYER_MODERATION`, `NOTIFICATION`) to power real Email OTP sign-up, Forgot Password resets, Admin Warn/Ban, and Match Notifications!

### Complete Ready-to-Run MySQL 8 DDL (`backend/schema_setup.sql`)
```sql
-- File: backend/schema_setup.sql
-- Purpose: Creates the 11 core CSE370 3NF tables plus 3 email-OTP & moderation tables.
-- Note: Simple, beginner-friendly SQL. NEVER displayed inside the Godot game client.

CREATE DATABASE IF NOT EXISTS corruption_simulator;
USE corruption_simulator;

-- 1. Master User Table (Disjoint Superclass for ADMIN and PLAYER)
CREATE TABLE USER (
    user_id           INT AUTO_INCREMENT PRIMARY KEY,
    email             VARCHAR(150) NOT NULL UNIQUE,
    username          VARCHAR(60)  NOT NULL UNIQUE,
    password_hash     VARCHAR(255) NOT NULL,
    is_email_verified BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Admin Subclass (Staff accounts for Standalone Web Admin Console ONLY)
CREATE TABLE ADMIN (
    user_id     INT         PRIMARY KEY,
    admin_level VARCHAR(20) NOT NULL CHECK (admin_level IN ('MODERATOR', 'GAME_ADMIN', 'SUPER_ADMIN')),
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
);

-- 3. Player Subclass (Game players joining lobbies & matches)
CREATE TABLE PLAYER (
    user_id      INT         PRIMARY KEY,
    display_name VARCHAR(60) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
);

-- 4. Village Roles Catalog (5 Core Village Edition Roles; Admin-extensible)
CREATE TABLE ROLE (
    role_id       INT AUTO_INCREMENT PRIMARY KEY,
    role_name     VARCHAR(50)  NOT NULL UNIQUE,
    type          VARCHAR(30)  NOT NULL,
    special_power VARCHAR(150) NOT NULL
);

-- 5. Match Master Record (15-Minute Matches: SOLO_5P or TEAM_5V5)
CREATE TABLE GAME_MATCH (
    match_id       INT AUTO_INCREMENT PRIMARY KEY,
    join_code      VARCHAR(10) NOT NULL UNIQUE,
    mode           VARCHAR(20) NOT NULL CHECK (mode IN ('SOLO_5P', 'TEAM_5V5')),
    status         VARCHAR(20) NOT NULL CHECK (status IN ('LOBBY', 'IN_PROGRESS', 'FINISHED', 'ABORTED')),
    treasury_total BIGINT      NOT NULL DEFAULT 500000,
    started_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 6. Team Weak Entity (Shared Vault Cash in 5v5, or 1-player team in Solo)
CREATE TABLE TEAM (
    match_id   INT         NOT NULL,
    team_no    INT         NOT NULL,
    team_name  VARCHAR(60) NOT NULL,
    vault_cash BIGINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (match_id, team_no),
    FOREIGN KEY (match_id) REFERENCES GAME_MATCH(match_id) ON DELETE CASCADE
);

-- 7. Project Table (Extracted from ROUND for 3NF Compliance)
CREATE TABLE PROJECT (
    project_id   INT AUTO_INCREMENT PRIMARY KEY,
    project_type VARCHAR(60) NOT NULL,
    map_name     VARCHAR(60) NOT NULL DEFAULT 'Nadia Union - River Ichamati',
    budget       BIGINT      NOT NULL
);

-- 8. Round / Day Weak Entity (Days 1, 2, 3 of the 15-Minute Match)
CREATE TABLE ROUND (
    match_id    INT         NOT NULL,
    round_no    INT         NOT NULL CHECK (round_no BETWEEN 1 AND 3),
    project_id  INT         NOT NULL,
    phase       VARCHAR(25) NOT NULL,
    daily_event VARCHAR(60),
    outcome     VARCHAR(80),
    PRIMARY KEY (match_id, round_no),
    FOREIGN KEY (match_id)   REFERENCES GAME_MATCH(match_id) ON DELETE CASCADE,
    FOREIGN KEY (project_id) REFERENCES PROJECT(project_id)
);

-- 9. Match Membership & Final Judgment Day Results
CREATE TABLE JOINS (
    user_id     INT       NOT NULL,
    match_id    INT       NOT NULL,
    team_no     INT       NOT NULL,
    final_score BIGINT    NOT NULL DEFAULT 0,
    final_rank  INT       NOT NULL DEFAULT 0,
    joined_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, match_id),
    FOREIGN KEY (user_id)            REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (match_id, team_no)  REFERENCES TEAM(match_id, team_no) ON DELETE CASCADE
);

-- 10. Per-Day Player State Snapshot (Pocket Cash, Hidden Stash, Heat, Expose Meter)
CREATE TABLE PLAYS (
    user_id      INT           NOT NULL,
    match_id     INT           NOT NULL,
    round_no     INT           NOT NULL,
    role_id      INT           NOT NULL,
    pocket_cash  BIGINT        NOT NULL DEFAULT 0,
    hidden_cash  BIGINT        NOT NULL DEFAULT 0,
    heat         DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
    expose_meter DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
    PRIMARY KEY (user_id, match_id, round_no),
    FOREIGN KEY (user_id)            REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (match_id, round_no) REFERENCES ROUND(match_id, round_no) ON DELETE CASCADE,
    FOREIGN KEY (role_id)            REFERENCES ROLE(role_id)
);

-- 11. Action Audit Log (Every Skim, Scam, Snitch, Bust, Bribe & Wrong-Chip Penalty)
CREATE TABLE ACTS (
    act_id       INT AUTO_INCREMENT PRIMARY KEY,
    initiator_id INT          NOT NULL,
    target_id    INT          NOT NULL,
    match_id     INT          NOT NULL,
    round_no     INT          NOT NULL,
    action_type  VARCHAR(60)  NOT NULL,
    amount       BIGINT       NOT NULL DEFAULT 0,
    success      BOOLEAN      NOT NULL DEFAULT TRUE,
    heat_delta   DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (initiator_id)       REFERENCES PLAYER(user_id),
    FOREIGN KEY (target_id)          REFERENCES PLAYER(user_id),
    FOREIGN KEY (match_id, round_no) REFERENCES ROUND(match_id, round_no) ON DELETE CASCADE
);

-- 12. Support Table: Email OTP Codes (Sign-Up Verification & Forgot Password Reset)
CREATE TABLE EMAIL_OTP_VERIFICATION (
    otp_id            INT AUTO_INCREMENT PRIMARY KEY,
    email             VARCHAR(150) NOT NULL,
    purpose           VARCHAR(30)  NOT NULL CHECK (purpose IN ('SIGNUP_VERIFY', 'PASSWORD_RESET')),
    pending_username  VARCHAR(60),
    pending_pass_hash VARCHAR(255),
    otp_code          VARCHAR(6)   NOT NULL,
    attempt_count     INT          NOT NULL DEFAULT 0,
    expires_at        TIMESTAMP    NOT NULL,
    is_used           BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 13. Support Table: Admin & Moderator Player Moderation History
CREATE TABLE PLAYER_MODERATION (
    moderation_id  INT AUTO_INCREMENT PRIMARY KEY,
    target_user_id INT          NOT NULL,
    admin_user_id  INT          NOT NULL,
    account_status VARCHAR(20)  NOT NULL CHECK (account_status IN ('Active', 'Warned', 'Banned')),
    action_reason  VARCHAR(220) NOT NULL DEFAULT '',
    updated_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (target_user_id) REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (admin_user_id)  REFERENCES ADMIN(user_id)
);

-- 14. Support Table: Player Notifications (Lobby Invites, Raid Warnings, Staff Warnings)
CREATE TABLE NOTIFICATION (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT          NOT NULL,
    title_text      VARCHAR(80)  NOT NULL,
    message_text    VARCHAR(240) NOT NULL,
    is_read         BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
);

-- Seed the 5 Canonical Village Edition Roles
INSERT INTO ROLE (role_name, type, special_power) VALUES
('Politician (Chairman)', 'Crook',        'Hidden Treasury Ledger, 0-70% Skim Slider, Bazaar Tax & VIP Pond Laundromat'),
('Construction Worker',   'Crook',        '5-Section Modular Bridge, Bamboo-for-Steel Swap, Ghost Supply & Side Jobs'),
('Wholesaler',            'Crook',        'Secret Backroom Hoard & Hike, Magnet Rigged Scale, Ash Cement & Double-Dip Rebar'),
('Clinic Worker',         'Crook',        'Dyed Sugar-Water Syrup, Expiry Foil Scraping, Fake Patient Queue & Field Triage'),
('News Reporter',         'Investigator', '4-Tool Kit (Camera, Tap Hammer, Scale/Thermometer, Clipboard), Press Disguise & Expose');
```

---

## 16.3 Five-Checkpoint RAM-to-SQL Synchronization Strategy
**Golden Performance Rule:** NEVER call MySQL inside Godot's `60 FPS` `_process()` or `_physics_process()`. Keep physics, movement, Vespa position, vision cones, gossip timers, and bridge hitboxes strictly in **Godot Server RAM**, and POST asynchronously to Python Flask ONLY at these **5 checkpoints**:

| Checkpoint | Trigger Timing | Simple SQL Operation Inside Python Flask |
| :--- | :--- | :--- |
| **1. Auth & Lobby** | Player signs up / logs in / creates or joins lobby | `SELECT` on `USER`/`PLAYER`/`PLAYER_MODERATION`; `INSERT` into `GAME_MATCH`, `TEAM`, `JOINS`. |
| **2. Day Start** | `0:00`, `4:40`, `9:20` (Days 1, 2, 3 begin) | `INSERT` into `PROJECT` & `ROUND` (`daily_event`); `INSERT` `5` (or `10`) initial rows into `PLAYS`. |
| **3. Major Action (Async)** | Skim signed, Scam completed, Unfair-Cut Snitch, Reporter Bust, Wrong-Chip | Async non-blocking HTTP POST -> `INSERT` 1 row into `ACTS`. |
| **4. Day End** | `4:40`, `9:20`, `14:00` (Sunset bell locks Day) | `UPDATE` `PLAYS` (`pocket_cash`, `hidden_cash`, `heat`, `expose_meter`) & `TEAM.vault_cash`. |
| **5. Match Finale** | `14:30–15:00` (After Opening Day Bridge Test) | `UPDATE` `ROUND.outcome`, `JOINS` (`final_score`, `final_rank`), and `GAME_MATCH.status = 'FINISHED'`. |

---

## 16.4 Beginner-Friendly Simple SQL Query Catalog (CSE370 Viva Ready)
Every query below is intentionally flat, crystal clear, and uses ONLY basic `SELECT`, simple 1-level `JOIN`, `WHERE`, `GROUP BY`, and `ORDER BY` (zero CTEs, zero window functions, zero nested subqueries!):

```sql
-- Query 1: Fetch all players with email verification status (Admin "View Everyone" directory)
SELECT
    user_account.user_id,
    user_account.username,
    user_account.email,
    user_account.is_email_verified,
    user_account.created_at,
    player_profile.display_name
FROM USER AS user_account
JOIN PLAYER AS player_profile
    ON user_account.user_id = player_profile.user_id
ORDER BY user_account.user_id ASC;

-- Query 2: All-Time Top Players Leaderboard
SELECT
    player_profile.display_name,
    COUNT(match_entry.match_id) AS matches_played,
    SUM(CASE WHEN match_entry.final_rank = 1 THEN 1 ELSE 0 END) AS total_wins,
    SUM(match_entry.final_score) AS lifetime_score
FROM PLAYER AS player_profile
JOIN JOINS AS match_entry
    ON player_profile.user_id = match_entry.user_id
GROUP BY player_profile.user_id, player_profile.display_name
ORDER BY total_wins DESC, lifetime_score DESC
LIMIT 20;

-- Query 3: Role Win-Rate Analytics (Using Day 3 final PLAYS snapshot)
SELECT
    village_role.role_name,
    COUNT(player_day.match_id) AS total_matches_in_role,
    SUM(CASE WHEN match_entry.final_rank = 1 THEN 1 ELSE 0 END) AS role_wins
FROM PLAYS AS player_day
JOIN ROLE AS village_role
    ON player_day.role_id = village_role.role_id
JOIN JOINS AS match_entry
    ON player_day.user_id = match_entry.user_id
   AND player_day.match_id = match_entry.match_id
WHERE player_day.round_no = 3
GROUP BY village_role.role_name
ORDER BY role_wins DESC;

-- Query 4: Most-Used Scams & Total Stolen Taka Report
SELECT
    action_log.action_type,
    COUNT(action_log.act_id) AS times_attempted,
    SUM(CASE WHEN action_log.success = TRUE THEN 1 ELSE 0 END) AS successful_count,
    SUM(action_log.amount) AS total_taka_moved
FROM ACTS AS action_log
GROUP BY action_log.action_type
ORDER BY times_attempted DESC;

-- Query 5: Live Active Matches Monitor (Admin Overview)
SELECT
    match_row.match_id,
    match_row.join_code,
    match_row.mode,
    match_row.status,
    match_row.treasury_total,
    match_row.started_at
FROM GAME_MATCH AS match_row
WHERE match_row.status IN ('LOBBY', 'IN_PROGRESS')
ORDER BY match_row.started_at DESC;
```

---

# PART XVII — Standalone Web-Based Admin & Moderator Console (Python Flask)

## 17.1 Strict Separation Architecture
The **Admin & Moderator Console** is a **standalone web application** served by Python Flask at **`http://127.0.0.1:5000/admin`** (`backend/templates/admin_dashboard.html` + `backend/admin_console_routes.py`). It is **NEVER** embedded inside the Godot 3D game client:
- **Security:** Player builds carry zero database credentials and zero admin screens; every `/api/admin/*` route checks the `ADMIN` table and returns HTTP `403 Forbidden` to regular player accounts.
- **Zero Mid-Match Crashes (Golden Live-Ops Rule):** Editing `ROLE` descriptions, Treasury min/max roll limits, or Daily Event toggles in the Web Console saves to MySQL and affects ONLY **newly started matches** — never mutating an active match mid-round!
- **Simultaneous Live Enforcement:** Clicking **Abort Match** or **Kick / Ban Player** in the browser updates MySQL (`GAME_MATCH.status = 'ABORTED'` or `PLAYER_MODERATION.account_status = 'Banned'`), revokes the player's session token immediately, and sends a clean control event to the Godot Match Host so players return smoothly to the main menu with a polite banner!

## 17.2 Role-Based Access Control (RBAC) Matrix

| Admin / Moderator Capability | `MODERATOR` | `GAME_ADMIN` | `SUPER_ADMIN` |
| :--- | :---: | :---: | :---: |
| **View Everyone** (Complete User, Email Verification & Player Directory) | Yes | Yes | Yes |
| View Live Matches, Active Days & Current Standings | Yes | Yes | Yes |
| Inspect Full Chronological Match `ACTS` Audit Logs (Scams, Skims, Snitches, Busts) | Yes | Yes | Yes |
| Warn, Ban, Unban Players & Add Moderation Notes | Yes | Yes | Yes |
| Force-Abort Stuck Lobbies or Active Matches | Yes | Yes | Yes |
| View Role Win-Rate Analytics & Most-Used Scams Reports | Read-Only | Full + CSV Export | Full + CSV Export |
| Add/Edit `ROLE` Entries & Enable/Disable Daily Events | No | Yes | Yes |
| Adjust Dynamic Treasury Min/Max Bounds (`300k–800k BDT`) | No | Yes | Yes |
| Promote / Demote Staff Accounts (`ADMIN` Table) & Reset Seasonal Leaderboards | No | No | Yes |

## 17.3 The 7 Web Admin Console Modules (`http://127.0.0.1:5000/admin`)
1. **Overview & Live Matches Panel:** Total registered users, email-verified percentage, active matches count, Solo vs. 5v5 split, current Day/Phase clock (`0:00–15:00`), and one-click **Abort Match** button.
2. **All-Users & Everyone Directory (Staff Visibility Hub):** Searchable table showing **EVERY registered user** (`user_id`, `username`, `display_name`, `email`, `Verified ✓/✗`, `Account Status: Active/Warned/Banned`, `Matches Played`, `Total Wins`, `Last Role`, `Current Heat`). Clicking any player opens their **Full Player Dossier** (match history, per-day cash/heat progression, recent scam actions, moderation log, and instant **Warn / Ban / Unban / Note** form!).
3. **Top Players & All-Time Leaderboard:** Ranked career table by `total_wins`, `matches_played`, win percentage, and total `final_score`.
4. **Role Win-Rate Balance Analytics:** Visual bar chart comparing win percentages across all 5 roles (`Politician`, `Construction Worker`, `Wholesaler`, `Clinic Worker`, `News Reporter`) to spot imbalance quickly.
5. **Most-Used Scams & Economy Report:** Ranked breakdown of every scam (`BAMBOO_REBAR_SWAP`, `RIGGED_SCALE`, `SYRUP_DILUTION`, `EXPENSE_BOARD_INFLATE`, `GRANT_SKIM`, `GHOST_CHALLAN`, etc.) showing attempts, success count, total Taka moved, and average Heat change.
6. **Raids, Busts & Heat Audit Trail:** Filterable real-time feed of all Unfair-Cut Police Raids, False Accusation fines, Reporter Breaking News busts, Wrong-Chip lockouts, and `85%+` arrest warrants.
7. **Role, Event & Staff Settings (`GAME_ADMIN` / `SUPER_ADMIN`):** Clean CRUD forms for `ROLE` rows, toggling Daily Events, adjusting Treasury min/max roll bounds, and managing `ADMIN` tiers.

## 17.4 Complete Python Flask REST API Endpoint Map

| Group | Method & Route | Caller | Purpose |
| :--- | :--- | :--- | :--- |
| **Auth** | `POST /api/auth/register-request-otp` | Godot Login UI | Validates username/email/password, creates 6-digit OTP, emails OTP via SMTP. |
| **Auth** | `POST /api/auth/register-verify-otp` | Godot OTP UI | Verifies 6-digit OTP -> creates `USER` + `PLAYER` -> emails **Thank You Welcome Email** -> returns session token. |
| **Auth** | `POST /api/auth/login` | Godot / Admin Web | Verifies credentials, `is_email_verified`, and ban status -> returns token & `is_admin` flag. |
| **Auth** | `POST /api/auth/forgot-password-request` | Godot Forgot UI | Generates & emails 6-digit Password Reset OTP. |
| **Auth** | `POST /api/auth/forgot-password-confirm` | Godot Reset UI | Verifies Reset OTP -> updates password hash -> clears old sessions -> sends confirmation email. |
| **Auth** | `POST /api/auth/logout` | Godot / Admin Web | Deletes active session token. |
| **Game** | `POST /api/game/lobby/create` & `/join` | Godot Lobby UI | Creates/joins `SOLO_5P` or `TEAM_5V5` room with unique `join_code` (e.g., `ND4821`). |
| **Game** | `POST /api/game/match/day-start` | Godot Match Host | Inserts `PROJECT`, `ROUND`, and initial `PLAYS` rows at `0:00`, `4:40`, `9:20`. |
| **Game** | `POST /api/game/match/log-action` | Godot Match Host | Asynchronously logs a major skim, scam, snitch, or bust into `ACTS`. |
| **Game** | `POST /api/game/match/day-end` | Godot Match Host | Updates `PLAYS` & `TEAM.vault_cash` at each sunset bell. |
| **Game** | `POST /api/game/match/finish` | Godot Match Host | Saves Opening Day outcome, final `JOINS` scores/ranks, and marks `MATCH.status = 'FINISHED'`. |
| **Game** | `GET /api/game/leaderboard` & `/profile` | Godot Lobby UI | Returns clean player stats, titles, notifications & rankings (strictly abstracted JSON!). |
| **Admin** | `GET /admin` | Staff Browser | Serves standalone HTML/CSS/JS Admin & Moderator Console. |
| **Admin** | `GET /api/admin/overview` | Staff Browser | Live matches, KPIs, Solo vs 5v5 stats. |
| **Admin** | `GET /api/admin/users` & `/users/<id>` | Staff Browser | View everyone + detailed player dossier & moderation history. |
| **Admin** | `POST /api/admin/users/<id>/moderate` | Staff Browser | Warn, Ban, Unban, or add Staff Note (`PLAYER_MODERATION` + `NOTIFICATION`). |
| **Admin** | `POST /api/admin/matches/<id>/abort` | Staff Browser | Force-abort a live or stuck match cleanly. |
| **Admin** | `GET /api/admin/analytics/roles` & `/scams` & `/raids` | Staff Browser | Role win-rate report, most-used scams report, raids/busts trail. |
| **Admin** | `POST /api/admin/roles` & `/settings` | Staff Browser | `GAME_ADMIN`/`SUPER_ADMIN` CRUD for roles, daily events & Treasury roll bounds. |

---

# PART XVIII — Complete Feature Verification Matrix, Missing Asset Checklist & Build Roadmap

## 18.1 All 13 CSE370 Features + Every Rebuild Requirement Verified 100%

| # | Project Feature / Rebuild Requirement | Exact Implementation in Rebuild | Backing SQL Tables / Files |
| :--- | :--- | :--- | :--- |
| **1** | **User Login, Sign Up, Email OTP, Welcome Email & Forgot Password** | Godot Login/Signup UI (`assets/ui_login_reference/`) + 6-digit SMTP OTP + "Thank You for Creating an Account" Welcome Email + bottom **"FORGOT PASSWORD?"** button & OTP reset. | `USER`, `ADMIN`, `PLAYER`, `EMAIL_OTP_VERIFICATION` |
| **2** | **Standalone Web Admin & Moderator Dashboard** | Separate browser portal (`http://127.0.0.1:5000/admin`) where Admins/Moderators view everyone, live matches, role win rates, scams, raids, and Warn/Ban/Abort. | `USER`, `ADMIN`, `PLAYER`, `GAME_MATCH`, `PLAYS`, `ACTS`, `PLAYER_MODERATION` |
| **3** | **Player Profile Management** | Player dashboard showing display name, matches played, total wins, match history, and Judgment Day Titles. | `PLAYER`, `JOINS`, `PLAYS` |
| **4** | **Lobby & Match Management** | Join-code multiplayer rooms supporting `5P Solo`, `5v5 Cross-Village Team Mode`, and `Solo Practice` with bots. | `GAME_MATCH`, `TEAM`, `JOINS` |
| **5** | **Role Management** | 5 canonical Village Edition roles seeded cleanly + Admin CRUD extensibility. | `ROLE`, `PLAYS` |
| **6** | **15-Minute Round & State Tracking** | **3 Days × 4:40 + 1:00 Finale = EXACTLY 15:00 min** tracking Pocket Cash, Hidden Cash, Heat, and Exposé Meter per Day. | `ROUND`, `PROJECT`, `PLAYS` |
| **7** | **Corruption Action Management** | All physical scams across Politician, Constructor, Wholesaler, Clinic Worker, and Reporter logged cleanly. | `ACTS` |
| **8** | **Heat, Raid & Arrest Tracking** | `0–100` Heat tiers, Police Unfair-Cut/Tax raids, Reporter Breaking News busts, `10s` panic lockouts, `25s` Wrong-Chip penalties. | `PLAYS.heat`, `ACTS` |
| **9** | **Money Laundering & Hidden Stashes** | Physical Pocket Cash -> `4.0s` Hidden Stash banking (`S01–S05`), VIP Fish Pond Laundromat (`-10%` fee), or `5v5` Team Vault. | `PLAYS.hidden_cash`, `TEAM.vault_cash` |
| **10** | **Player Interaction & Backstabbing** | Cash envelopes, side-job contracts, Unfair-Cut/Tax Police Snitches, Burner SIM leaks, Scapegoat evidence planting, Catch-and-Kill blackmail. | `ACTS (initiator_id, target_id)` |
| **11** | **Random Daily Events** | 7 Daily Bulletin events rolled each morning (Monsoon, Haat Day, Onion Crisis, Flu Surge, Surprise Audit, VIP Tour, Festival). | `ROUND.daily_event` |
| **12** | **Scoring, Opening Day & Leaderboard** | Loaded Cargo Truck Bridge Test (`≥ 60%` pass bonus vs `< 60%` biscuit collapse fine) + `final_score` / `final_rank` + All-Time Leaderboard. | `JOINS`, `PLAYER`, `TEAM`, `ROUND.outcome` |
| **13** | **Notifications** | In-game HUD toast banners & database alerts for lobby invites, morning radio hints, raids, busts, and staff warnings. | `NOTIFICATION` + Godot RPC |
| **14** | **GTA Vice City Architectural Map + Copied 3D Assets** | `320m×220m` PNG/SVG/HTML/JSON architectural map + Vice City HUD minimap + copied Vegetation, Roadside Props & self-contained Vespa glTF! | `maps/*`, `assets/models_3d/*` |
| **15** | **Dawson Oaks Lighting & Color Grading** | Verified 3-video photometric palette + exact Godot 4 `WorldEnvironment`, sun curves, and 35mm grain/rose-grade post-process shader. | `assets/color_grading_reference/*` |
| **16** | **Beginner Coding Style, MySQL-Only (No ORM) & Strict Abstraction** | Full descriptive variable names, comments on everything, simple Flask + Godot + **raw MySQL via `mysql-connector-python` (STRICTLY NO ORM!)**, flat simple SQL, ZERO SQL/schema exposed in UI! | `docs/coding_style_guide.md` |

---

## 18.2 Recommended 6-Phase Build Roadmap (For Developers or Next AI Assistant)

1. **Phase 1 — Database & Simple Python Flask Backend (`backend/`):**
   - Run `backend/schema_setup.sql` on MySQL 8.
   - Implement `database_connection.py`, `email_service.py` (SMTP OTP + Welcome + Forgot Password), `authentication_routes.py`, `game_lobby_routes.py`, `match_sync_routes.py`, and `admin_console_routes.py` + `templates/admin_dashboard.html`.
   - Verify end-to-end OTP email flow, Welcome Email, Forgot Password reset, and Admin Web Console (`http://127.0.0.1:5000/admin`) before touching 3D gameplay!
2. **Phase 2 — Godot 4 Login, OTP, Forgot Password & Lobby Scenes (`godot_client/`):**
   - Recreate the beloved tactile `Start` screen using `assets/ui_login_reference/` (`river.png`, animated cast, `LilitaOne.ttf`, `glint.gdshader`, `shine.gdshader`), wired cleanly to the new Flask OTP + Forgot Password endpoints.
   - Build the Match Lobby (`SOLO_5P`, `TEAM_5V5`, `Solo Practice`) with room codes and 5-seat roster.
3. **Phase 3 — Nadia Union 320m×220m World Assembly & Dawson Oaks Look-Dev:**
   - Parse `maps/map_blueprint_coordinates.json` to block out terrain, River Ichamati (`W01`), 4 Ponds (`W02–W05`), 7 Paddies, Roads (`R01–R09`), Fences/Walls (`F01–F11`), and all 26 building footprints (`B01–B26`).
   - Scatter copied 3D Vegetation (`Mango`, `Krishnachura`, `Coconut`, `Betel`, `Bamboo`, `Verge`), Roadside Props (`CycleRickshaw`, `TubeWell`, `BlackBicycle`, `NoticeFrame`), and 4 drivable `vespa_scooter.gltf` vehicles.
   - Apply the exact **Dawson Oaks `WorldEnvironment` + `DirectionalLight3D` + `dawson_oaks_grade.gdshader`** from Part XIV and drop `maps/river_ichamati_minimap_vice_city.png` into the HUD Minimap!
4. **Phase 4 — Character Models, Shared Systems & 5 Role Kits:**
   - Model/export the remaining 4 rigged 3D character `.glb` meshes (`politician_chairman`, `wholesaler`, `clinic_worker`, `reporter` — all 5 character 2D turnaround reference sets are now complete in `assets/characters/`!) and building `.glb` meshes from the 64 organized reference sheets in `assets/buildings_reference/`.
   - Implement Shared Systems: Button Phone UI, Witness `100°` Vision Cone + `1.5s` Grace Timer + Tea Stall Gossip, Heat Tiers, `4s` Hidden Stash Banking, and Vespa Driving.
   - Implement each role's signature minigames (Parts VI–X).
5. **Phase 5 — 15:00 Match Loop, Opening Day Bridge Test & 5-Checkpoint SQL Sync:**
   - Wire the `15:00` master clock (`3 Days × 4:40` + `1:00` Finale), dynamic time-of-day sun curve, Loaded Cargo Truck Bridge Test (`≥ 60%` vs `< 60%`), and 5 async Flask DB checkpoints.
6. **Phase 6 — End-to-End QA & CSE370 Viva Readiness:**
   - Confirm ZERO database/SQL text appears anywhere in Godot UI (strict abstraction check).
   - Confirm all variable names follow full descriptive naming & every script is commented cleanly per `docs/coding_style_guide.md`.
   - Run a complete 15-minute playtest alongside the live Web Admin Console (`http://127.0.0.1:5000/admin`) proving simultaneous game + database + admin moderation synchronization!
