# CORRUPTION SIMULATOR: VILLAGE EDITION
## Master Game Design, Architectural World, Asset Catalog, Database & Engineering Documentation

> **Canonical Edition:** Village Edition — *Village_Map_corruption*
> **Course & Project:** CSE370 Database Systems Course Project — *Corruption Simulator: Multiplayer Game Management & Scoring System*
> **Match Duration:** **15 Minutes (900 Seconds)** — 3 Escalating Quota Cycles (`4:30` = `270s` per Cycle) + `1:30` Opening Day Cargo Truck Bridge Test & Scoreboard Finale
> **Game Modes:** **Single-Village 5-Player Match** (`PRIVATE_ROOM`: Play with friends via join code & `PUBLIC_RANDOM`: Quick-match online with random players; 1–4P auto-scaled practice supported — **no 5v5**)
> **Technology Stack:** **Godot 4** (`GDScript`) · **Python 3 + Flask** (Simple Beginner Backend & Standalone Web Admin Console) · **MySQL 8.x ONLY via Raw SQL (`mysql-connector-python` — STRICTLY NO ORM!)** · **Python `smtplib`** (Email OTP & Password Reset) · **Blender 5.x** (3D Models)
> **Visual & Lighting Reference:** *Dawson Oaks Trailer Park* warm dusty-rose / peach-amber late-afternoon color grade, lifted plum-brown shadows, soft halation, and subtle 35mm film grain.
> **Document Version:** 4.0 — Quota-Driven Circular Economy, Police Officer & 9-Judge Audited Edition (Zero changes to the 11 core CSE370 3NF tables, ER diagram, or 13 official SQL features.)

---

## Master Table of Contents

- [PART I — Executive Vision, Framework Stack & Reconciliation Audit](#part-i--executive-vision-framework-stack--reconciliation-audit)
- [PART II — Coding Style Constitution, Beginner Simplicity & Strict Database Abstraction](#part-ii--coding-style-constitution-beginner-simplicity--strict-database-abstraction)
- [PART III — Complete 15-Minute Quota Match Structure, Circular Economy Math & Game Modes](#part-iii--complete-15-minute-quota-match-structure-circular-economy-math--game-modes)
- [PART IV — Interlocked Circular Village Economy & Zero-Contradiction Incentives](#part-iv--interlocked-circular-village-economy--zero-contradiction-incentives)
- [PART V — Core Shared Gameplay Systems (Smartphone Opening, Red-Outlined Photo Evidence, Repeat-Offender Heat, Stashes & Paid Ferry)](#part-v--core-shared-gameplay-systems-smartphone-opening-red-outlined-photo-evidence-repeat-offender-heat-stashes--paid-ferry)
- [PART VI — Role #1: Politician / Local Chairman (Union Parishad Boss)](#part-vi--role-1-politician--local-chairman-union-parishad-boss)
- [PART VII — Role #2: Construction Worker / Contractor (Nirman Shromik / Mistri)](#part-vii--role-2-construction-worker--contractor-nirman-shromik--mistri)
- [PART VIII — Role #3: Wholesaler (Paikar / Village Haat & Black-Market Supplier)](#part-viii--role-3-wholesaler-paikar--village-haat--black-market-supplier)
- [PART IX — Role #4: Police Officer (Thana OC — Jail, 10s Pistol Chase, Chanda & Gush)](#part-ix--role-4-police-officer-thana-oc--jail-10s-pistol-chase-chanda--gush)
- [PART X — Role #5: Press Reporter (Sangbadik / Red-Outlined Photo Investigator)](#part-x--role-5-press-reporter-sangbadik--red-outlined-photo-investigator)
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
**Corruption Simulator: Village Edition** is a **15-minute, 5-player single-village Lethal Company-style Quota Corruption party game** set inside a lively rural Bangladeshi riverside union: **Village_Map_corruption** (`380 m × 230 m`).

Inside every match, `TEAM` divides the 5 players into two opposing sides (preserving the exact 3NF schema with zero 5v5 confusion):
- **`team_no = 1` — Corruption Syndicate (3 Players):**
  1. **Politician / Chairman (`চেয়ারম্যান` — `B01` Union Parishad)** — receives a **wide randomized Government Ministry Grant** on his smartphone each cycle (`36k–56k` C1, `46k–68k` C2, `58k–84k` C3; only Chairman sees the exact number!), wires bKash work funds to the Contractor (`45%` hard floor), runs physical Fake Relief Vouchers at `B02` Treasury Vault, collects Bazaar Tax at `B16`, cools Syndicate Heat with rallies at `B04`, buys Dalal spy pings, and bails jailed teammates out of `B22`.
  2. **Construction Worker / Contractor (`ঠিকাদার` — `B06` Supply Depot, North Bank)** — spawns across the river with `B05` Bridge **UNBUILT**. Spends his Work Fund on expensive clean materials (`B07`/`B08`) OR cheap corrupt Bamboo/Scrap bought via the **Middleman Boy (`দালাল ছেলে`)** at `B09`/`B10` (rotating money straight into the Wholesaler's pocket!). Pockets unspent Work Fund as personal profit while assembling **4 modular animated pieces** each cycle (**Bridge `B05` → Arterial Road → Health Clinic `B18` Renovation**).
  3. **Wholesaler (`আড়তদার` — Village Haat Market)** — spawns outside in the Haat plaza guided to `B14B` Weighing Station. Sells to visiting NPC shoppers and snaps a hidden red horseshoe magnet under the scale during their `2.2–3.5 s` look-away window, earns market rotation cash from Contractor's Bamboo/Scrap purchases, buys out independent Haat shops (`B11`, `B13`, `B15B`) to starve the Police Officer's `চাঁদা` turf, and can snap a quick red-outlined phone leak photo if he catches Police taking `চাঁদা`!
- **`team_no = 2` — Village Authorities (2 Independent Rivals):**
  4. **Police Officer (`পুলিশ অফিসার / Thana OC` — `B22` Police Checkpost + Thana Lockup Jail `হাজতখানা`)** *(replaces legacy Clinic Worker; `B18` Clinic stays as visual showpiece & Cycle 3 renovation site)* — chases his own **Dynamic Personal Quota (`18k–24k → 22k–28k → 26k–34k BDT`)**. Farms `চাঁদা` (`2,200 BDT`) from unowned NPC Haat shops, legally confronts suspects at `Heat ≥ 40` (or caught red-handed) for surrender/jail, accepts **`ঘুষ`** bribes (`+22 Heat`), or unlocks his **Service Revolver for `10.0 s`** (`6` rounds, `3 hits` = Downed → Jail!) if a suspect chooses to **FLEE!**
  5. **Press Reporter (`সাংবাদিক` — `B23` Press Tent)** — roams the village independently (paying **`500 BDT` South→North Ferry fare** at `B24`; return trip free) with a DSLR camera that highlights active illegal objects/acts in a **red outline**. Publishes public **Breaking News** (plain JSON, zero image uploads) slashing target cash with **Repeat-Offender escalation (`1st / 2nd / 3rd+`)** and spiking Heat into Police warrant range — and lands **`2×` Double-Busts** on corrupt Police!

Every action happens physically in 1st-person 3D across the `380 m × 230 m` village. The 3 Syndicate crooks must fill `TEAM.vault_cash` past **unpredictable randomized Cycle Quotas (`41k–61k → 50k–72k → 70k–96k BDT`, tied to the rolled Ministry Grant!)** — honest play (`~32k–38k`) always fails, mathematically forcing corruption, paranoia, betrayals, and hilarious 10-second pistol chases!

---

## 1.2 Five Core Design Pillars

1. **Interlocked Circular Economy (Zero Isolated Players):** Ministry Treasury → Politician bKash → Contractor Supply Spend → Wholesaler Middleman Rotation → Wholesaler Shop Buyouts (starving Police `চাঁদা`) & Bazaar Tax (flowing back to Politician) → Syndicate Quota Vault & `ঘুষ` Bribes!
2. **Quota Pressure Forces Corruption:** Honest work across the 3 Syndicate roles (`32.5k / 35.4k / 38.5k`) ALWAYS fails the Cycle Quotas (`45k / 52k / 75k`), and Police NPC `চাঁদা` alone (`19.4k / 16.3k / 10.2k`) ALWAYS fails Police's Personal Quota (`20k / 24k / 28k`) — guaranteeing constant visible crime and chases!
3. **Zero Incentive Contradictions (9-Judge Audited):** Splitting `team_no = 1` (3 Syndicate crooks sharing Quota) vs. `team_no = 2` (Police & Reporter as independent rivals) ensures Police genuinely wants to arrest/shoot crooks, Wholesaler genuinely wants to starve & snitch on corrupt Police, and Reporter eagerly busts ALL FOUR!
4. **Simple, Readable 3D Visuals & Animations:** Modular `Tween` build animations (`B05` Bridge starts unbuilt → 4 pieces), visible corrupt cart color & `6 s` tarp, physical magnet snap (`weigh_scale_magnet.glb`), red-outlined camera target glow (plain JSON, no image transfers), iron-barred Thana Jail, and 10 s pistol chase.
5. **Strict CSE370 Database Discipline:** Zero changes to the 11 core 3NF tables, 3 support tables, ER diagram, or 13 official SQL features. **MySQL 8.x ONLY via raw `mysql-connector-python` (STRICTLY NO ORM)** — zero SQL/schema text ever exposed in Godot UI.

---

## 1.3 Canonical Technology Stack

| Layer | Technology | Responsibility | Isolation Rule |
| :--- | :--- | :--- | :--- |
| **3D Game Client** | **Godot 4.x (`GDScript`)** | Renders 320m × 220m Village_Map_corruption map, Dawson Oaks color grading, Login/OTP/Forgot-Password screens, Lobby, 5 playable roles, minigames, NPCs, Vespas, HUD, Vice City minimap. | Talks ONLY to Godot Multiplayer Host/Server (live gameplay) and Python Flask API (auth, OTP, lobby, checkpoints). Contains **ZERO** SQL credentials and **ZERO** Admin screens. |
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
| **2** | Old GDD set match length to `~11–12 min` and v3.0 used `3 × 4:40` Days with 5-section Bridge & 5v5 Team Mode. | Refined to **EXACTLY 15:00 minutes (900 seconds)**: **3 Escalating Quota Cycles × `4:30` (`270s` each) + `1:30` (`90s`) Opening Day Cargo Truck Bridge Test & Clean Scoreboard Finale**. 5v5 two-team PvP is **canceled**; replaced by **Single-Village 5-Player Match** (`PRIVATE_ROOM` / `PUBLIC_RANDOM`) with `B05` Bridge split into **4 modular animated sections**. |
| **3** | Old prototype listed `12 roles` / `Clinic Worker` + `B03` VIP Pond Laundromat mission. | **Clinic Worker role replaced by Role #4: Police Officer (`Thana OC`)** with Thana Lockup Jail (`হাজতখানা`), `10 s` Service Pistol Chase, `ঘুষ` bribes & Haat `চাঁদা` extortion. `B18` Health Clinic remains on map as a visual showpiece & Cycle 3 Contractor renovation project; **`B03` VIP Fish Pond is visual scenery only (no mission)**. Zero changes to the 11 core 3NF tables or ER diagram! |
| **4** | Old docs mixed `Tk 30–80 Lakh` totals with `500–15,000 BDT` payouts and left Wholesaler/Contractor isolated. | Unified onto a **Python-verified Circular Economy with Unpredictable Random Rolls (`random.randint()`)**: Ministry Grant rolls widely each cycle (`36k–56k` C1, `46k–68k` C2, `58k–84k` C3 — only Chairman sees the exact grant!), Syndicate Quota scales dynamically (`rolled_grant + 5k / +4k / +12k` → `41k–61k / 50k–72k / 70k–96k`), Police Quota scales dynamically (`18k–24k / 22k–28k / 26k–34k`), Contractor pockets unspent Work Fund by buying Bamboo/Scrap via Wholesaler's Middleman Boy (`100%` rotates to Wholesaler!), and Wholesaler buys Haat shops (`14k/22k/30k`) starving Police `চাঁদা`! |
| **5** | Old Reporter workflow risked over-complex 4-tool minigames, newspaper printing, and forced Reporter-to-Police reporting. | Streamlined into **Red-Outlined Snapshot Photo** (pure visual glow + plain JSON event, zero image transfers/printing!) + **Public Breaking News** (District Name + Repeat-Offender escalation `1st/2nd/3rd+` via SQL `COUNT(*)` on `ACTS`) so Police hunts independently and Reporter busts all 4 roles including `2×` Double-Busts on corrupt Police! |
| **6** | Old Login page accepted any fake email string without verification and lacked a Forgot Password button. | Upgraded with **6-Digit Email OTP Sign-Up Verification**, automatic **"Thank You for Creating an Account"** Welcome Email, and a **"FORGOT PASSWORD?"** button at the bottom of the Login form with OTP reset flow. |
| **7** | Old project mixed town names (*Shalikhpur* vs. *Village_Map_corruption* vs. *Village River Village*). | Canonical name locked to **Village_Map_corruption**, matching 100% of Bengali signboards in the 64 concept art images and all 5 Role PDFs. |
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
    │   ├── lobby\match_lobby.tscn     (Private Room / Public Random / Practice Room + Join Code + 5 Seat Roster)
    │   ├── world\village_union_world.tscn (320m×220m village built 1:1 from map_blueprint_coordinates.json)
    │   └── ui\gameplay_hud.tscn       (15:00 Timer, Vice City Minimap, Role Meters, Button Phone, Minigames)
    └── scripts\                       (Small modular beginner-commented GDScript controllers)
```

---

# PART III — Complete 15-Minute Quota Match Structure, Circular Economy Math & Game Modes

## 3.1 The 15-Minute Quota Match Loop (900 Seconds Total)
Inspired by *Lethal Company*'s quota pressure, every match runs **15:00 minutes (900 seconds)** across **3 Escalating Quota Cycles (`4:30 = 270 s` each)** plus a **`1:30 (90 s)` Opening Day Cargo Truck Bridge Test & Clean Scoreboard Finale**.

```mermaid
flowchart LR
    C1["CYCLE 1 (0:00 - 4:30)<br/>Project: Village Bridge B05 (4 Stages)<br/>Random Grant: 36k-56k | Quota: 41k-61k<br/>Police Quota: 18k-24k"]
    --> C2["CYCLE 2 (4:30 - 9:00)<br/>Project: Village Arterial Road (4 Zones)<br/>Random Grant: 46k-68k | Quota: 50k-72k<br/>Police Quota: 22k-28k"]
    --> C3["CYCLE 3 (9:00 - 13:30)<br/>Project: Health Clinic B18 (4 Wings)<br/>Random Grant: 58k-84k | Quota: 70k-96k<br/>Police Quota: 26k-34k"]
    --> FIN["FINALE (13:30 - 15:00)<br/>0:45 Loaded Cargo Truck Bridge Test<br/>0:45 Clean Scoreboard & Leaderboard"]
```

### Exact Per-Cycle Breakdown (`4:30 = 270 Seconds` per Cycle)

| Sub-Phase | Clock Window | Duration | What Happens on Screen |
| :--- | :---: | :---: | :--- |
| **Phase 1: Synchronized Phone Opening** | `0:00 – 0:20` | `20 sec` | **Everyone starts on their Smartphone!** Politician (`B01`) reads the randomized Ministry Grant SMS and has **20.0 s** to type/slide the bKash Work Fund to Contractor (**`45%` hard floor**; auto-sends **`60%` to Contractor / `40%` kept** at `0 s` if AFK). Contractor (`B06` North Bank) reads baked-in Chairman chat while scouting depot prices (`B07`/`B09`/`B10`). Wholesaler spawns **outside in Haat Plaza (`PL_HAAT`)** with golden floor arrows to `B14B` and pulsing `"ভাড়া হবে"` shop tags. Police (`B22`) gets Thana HQ dispatch; Reporter (`B23`) receives `500 BDT` Ferry cash & leads. |
| **Phase 2: Active Village Schemes & Chases** | `0:20 – 3:50` | `210 sec` | Full 1st-person 3D play across `380 m × 230 m`: Contractor hauls 4 modular pieces (Bridge → Road → Clinic) buying Clean materials (`B07`) or Corrupt Bamboo/Scrap via the **Middleman Boy (`দালাল ছেলে`)** (`B09`/`B10`); Wholesaler runs NPC look-away magnet scams (`B14B`), buys Haat shops (`B11`/`B13`/`B15B`), and films corrupt Police (`[T]`); Politician runs `B02` vouchers, `B16` Bazaar tax, `B04` Heat-wipe rallies, `B22` Jail bailouts & Dalal pings; Police farms unowned NPC `চাঁদা`, arrests `Heat ≥ 40` crooks, accepts `ঘুষ`, or launches **`10.0 s` Pistol Chases**; Reporter hunts ALL 4 with Red-Outlined camera snaps & paid `B24` Ferry raids! |
| **Phase 3: Sunset Vault Banking Dash** | `3:50 – 4:30` | `40 sec` | Dusk bell rings! Syndicate crooks sprint to Hidden Stashes (`S01–S05`) or Vault (`B02`/`B16`) to bank Pocket Cash (`10%` laundering fee) into **`TEAM.vault_cash`** (`team_no = 1`) before `4:30`. If Syndicate misses Quota → **Reporter wins immediately!** If `< 4` project pieces built → Emergency Crew auto-patches overnight with flimsy bamboo (`+5%` integrity) at **`-8,000 BDT` Late Penalty** per missing piece so Cycle 2 never softlocks. |

### Full 3-Cycle Unpredictable Random Economy & Balance Table (`random.randint()` — Never Predictable!)
At the start of every match and cycle, Flask rolls a fresh random **Ministry Grant** (saved in `GAME_MATCH.treasury_total` & `PROJECT.budget`) so **no two matches ever share the same budget or quota!** **Only the Politician sees the exact grant figure on his phone**; everyone else hears only a vague Morning Radio tier hint (*"Tight Austerity Season!" / "Standard Development Fund!" / "Mega Dhaka Package!"*), keeping Contractor guessing how hard Chairman skimmed him!

| Cycle (`ROUND`) | Public Works Project (`PROJECT`) | Random Ministry Grant *(Only Chairman Sees Exact!)* | 4× Clean vs. 4× Corrupt Cost | Honest Ceiling | **Dynamic Syndicate Quota (`team_no=1`)** | Police `চাঁদা` Only *(Unowned Shops)* | **Dynamic Police Quota** |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Cycle 1 (`0:00–4:30`)** | **Village Bridge (`B05`)** *(starts UNBUILT → 4 stages)* | **`36,000 – 56,000 BDT`** | `34k` vs `8k` | `~32.5k` *(FAIL)* | **`rolled_grant + 5,000`** (`41k – 61k`) | `19.4k` *(5 shops)* | **`18,000 – 24,000 BDT`** |
| **Cycle 2 (`4:30–9:00`)** | **Village Arterial Road** *(4 pothole zones)* | **`46,000 – 68,000 BDT`** | `42k` vs `10k` | `~35.4k` *(FAIL)* | **`rolled_grant + 4,000`** (`50k – 72k`) | `16.3k` *(4 shops)* | **`22,000 – 28,000 BDT`** |
| **Cycle 3 (`9:00–13:30`)** | **Health Clinic (`B18`)** *(showpiece; 4 wings)* | **`58,000 – 84,000 BDT`** | `52k` vs `12k` | `~38.5k` *(FAIL)* | **`rolled_grant + 12,000`** (`70k – 96k`) | `10.2k` *(2 shops)* | **`26,000 – 34,000 BDT`** |
| **Finale (`13:30–15:00`)** | **Cargo Truck Bridge Test & Clean Scoreboard** | — | — | — | `≥ 60%` Bridge = `+15%`; `< 60%` = `-25%` | — | Ranked via `JOINS.final_score` |

- **Zero Softlock Across Entire Random Range:** Even at the absolute lowest Tight Austerity roll (`36,000 BDT` × `45%` floor = `16,200 BDT` to Contractor), Contractor still easily affords `1 Clean + 3 Corrupt` (`14.5k`) or `4 Corrupt` (`8k`)!
- **1–4 Player Practice / CSE370 Viva Demo Auto-Scale:** Quotas automatically multiply by `human_syndicate_count / 3` so the full loop is effortlessly playable on 1–2 laptops!

---

## 3.2 Game Modes, `TEAM` Mapping & Zero-Contradiction Win Conditions

Two-team `5v5` PvP is **permanently canceled**. Every match takes place inside **one single village (up to 5 players)** while preserving 100% of the 3NF `GAME_MATCH`, `TEAM`, and `JOINS` schema:

### `GAME_MATCH.mode` Values (Room Entry Type Only)
- **`'PRIVATE_ROOM'`:** Play together with friends in **one room** via unique `join_code` (or 1–4P practice).
- **`'PUBLIC_RANDOM'`:** Matchmake online with random players into **one village** (up to 5 players).

### How `TEAM` Works Inside Every 5-Player Match (`0` Schema Changes!)
All 5 players sit in the same room during `'LOBBY'`; when the match starts, the server deals the 5 distinct `ROLE` rows and assigns each player's `JOINS.team_no` atomically:

| `team_no` | `team_name` | Roles Assigned | What `TEAM.vault_cash` Stores | Win Condition |
| :---: | :--- | :--- | :--- | :--- |
| **`1`** | **`Corruption Syndicate`** | **Politician**, **Contractor**, **Wholesaler** *(3 players)* | **Shared Syndicate Quota Vault** (banked dirty Taka after `10%` laundering fee) | Must beat all 3 Cycle Quotas (`45k → 52k → 75k`). Missing ANY Quota = **instant Syndicate loss!** If all 3 pass, ranked `#1–#3` by personal wealth (`JOINS.final_score`). |
| **`2`** | **`Village Authorities`** | **Police Officer**, **Press Reporter** *(2 independent rivals)* | **Total Exposed / Seized Taka** (slashed by Reporter busts + Police seizures) | **Independent Victory:** Neither loses when Syndicate misses Quota! **Police** wins by beating his **Personal Quota (`20k → 24k → 28k`)** via seizures/`ঘুষ`/`চাঁদা` without getting busted. **Reporter** wins immediately on ANY Syndicate Quota failure, OR at `15:00` by hitting **`150+` Evidence Points** (`PLAYS.expose_meter`) / top Exposed Taka! |

---

## 3.3 Daily Bulletin Random Events Pool (Logged in `ROUND.daily_event` — Feature #11)
One non-repeating event rolls at the start of each Cycle (`WHERE daily_event NOT IN (SELECT daily_event FROM ROUND WHERE match_id = %s ...)`):
1. **Calm Village Morning (Default Cycle 1):** Baseline `1.0×` payouts & clear visibility.
2. **Haat Day & Monsoon Rain:** `+30%` Haat NPC shopper frequency; slick muddy roads (`-10%` loaded cart speed).
3. **Onion & Rice Shortage:** Wholesaler NPC magnet payouts `+25%`; Reporter Haat bust bonus `+25%`.
4. **Surprise District Audit:** All illegal actions generate `+20%` Heat; Police arrest threshold drops to `Heat ≥ 35`.
5. **Ministerial Visit:** Politician's `B04` Rally cools `-30` Heat (up from `-20`) and `B02` fake vouchers pay `+25%`.
6. **Festival Day:** Village Tea Stall & Haat plazas bustle; Ferry crossing (`B24`) runs at half price (`250 BDT`).

---

# PART IV — Interlocked Circular Village Economy & Zero-Contradiction Incentives

## 4.1 Closed-Loop Circular Taka Pipeline (Every Role Connected!)

```mermaid
flowchart TD
    GOV["Govt Ministry Treasury<br/>Randomized Grant: 38k-68k"]
    POL["1. Politician (B01)<br/>20s bKash Skim (45% Floor)<br/>B02 Vouchers | B16 Tax | B04 Rally"]
    CON["2. Contractor (B06 North Bank)<br/>Spends Work Fund on 4 Pieces<br/>Keeps Unspent Fund as Profit!"]
    WHO["3. Wholesaler (Haat Market)<br/>NPC Magnet Scam | Buys Out Shops<br/>Snaps Police Chanda Leaks [T]"]
    POLICE["4. Police OC (B22 + Jail)<br/>Unowned NPC Chanda | Heat>=40 Arrests<br/>Gush Bribes | 10s Pistol Chase"]
    REP["5. Press Reporter (B23)<br/>Red-Outlined Photo | Paid Ferry (500)<br/>Public Breaking News | 2x Police Bust"]
    VAULT["Syndicate Quota Vault (TEAM.vault_cash)<br/>10% Laundering Fee | 45k / 52k / 75k"]

    GOV -->|"Cycle Grant"| POL
    POL -->|"bKash Work Fund (45-100%)"| CON
    CON -->|"Middleman Boy: 100% Bamboo/Scrap<br/>+ 15% Clean Wholesale Cut"| WHO
    WHO -->|"Auto Bazaar Tax (10-35%)"| POL
    WHO -->|"Buys Haat Shops (14k/22k/30k)<br/>SHRINKS Police NPC Chanda!"| POLICE
    POL & CON & WHO -->|"Bank Cash (-10% Fee)"| VAULT
    POL & CON & WHO -.->|"Gush Bribes / Seizures"| POLICE
    WHO -.->|"[T] Red-Outline Leak Photo -> B23"| REP
    REP -.->|"Breaking News (+Heat -> 40+)<br/>& 2x Double-Bust on Police!"| POLICE
```

## 4.2 Complete Inter-Role Dependency Matrix

| Link | Exact Mechanism | Why Both Players Care |
| :--- | :--- | :--- |
| **Politician → Contractor** | `20 s` smartphone bKash transfer (`45%` floor, `60%/40%` auto-send). | If Chairman sends bare `45%` (`~18k`), Contractor **cannot afford 4 Clean pieces (`34k`)** — mathematically forcing corrupt Bamboo/Scrap! |
| **Contractor → Wholesaler** | Contractor CANNOT buy Bamboo/Scrap alone — pays the **Middleman Boy (`দালাল ছেলে`)** at `B09`/`B10` (`3.0 s` handover). **`100%` of Bamboo/Scrap (`2k–3k`) + `15%` of Clean Rod** rotates straight into Wholesaler's `pocket_cash`! | Eliminates isolated players; Wholesaler can even toggle a markup price (`2k → 3.5k`), risking Contractor resentment! |
| **Wholesaler → Politician** | Politician's Bazaar Tax (`10%–35%`) flows automatically into **`B16` Bazaar Management Office Safe** (Politician walks to `B16` to collect). | Gives Politician real street presence and gives Wholesaler a sink. |
| **Wholesaler → Police** | Haat starts with **5 independent NPC shops** paying Police `2,200 BDT` `চাঁদা` each. Every shop Wholesaler buys (`14k / 22k / 30k`) flips to **Wholesaler-Owned** — **permanently cutting off Police's NPC `চাঁদা` there!** | Starves Police from `19.4k` down to `10.2k` by Cycle 3, forcing Police into high-stakes arrests & `10 s` pistol chases! |
| **Wholesaler → Reporter → Police** | If Wholesaler sees Police taking `চাঁদা` within `15 m`, Wholesaler takes a `0.5 s` **Red-Outlined Phone Snap (`[T]`)** (`1×` / cycle) → lands in Reporter's Phone Drafts wherever Reporter is → Reporter freely chooses when to publish at `B23` (`-10k` fine + `15 s` Police Badge Suspended!). | Zero "NPC Reporter teleport" plot hole; Police gets a `"Someone filmed you!"` warning; Wholesaler protects his Syndicate with zero quota harm! |
| **Reporter ↔ Police (Independent)** | **No "Report to Police" button.** Reporter publishes **Breaking News** (District Name + `+30/+40/+50 Heat`), pushing crooks past `Heat ≥ 40` so Police independently hunts them for seizures/`ঘুষ` — while Reporter still hunts Police for **`2×` Double-Busts**! | Zero forced teaming, 100% organic cat-and-mouse chaos! |

## 4.3 Three-Tier Cash Security Model (Unchanged SQL Columns!)
1. **Pocket Cash (`PLAYS.pocket_cash`):** Dirty unbanked cash — seizable on Police arrest (`45% / 70% / 100%`), dropped on pistol hits (`10% / 15%`), and slashed by Reporter busts!
2. **Hidden Stash (`PLAYS.hidden_cash`):** Raid-proof personal cash banked via `4.0 s` Hold `[E]` at Hidden Stashes (`S01–S05`) — counts toward individual rank (`JOINS.final_score`).
3. **Syndicate Quota Vault (`TEAM.vault_cash`):** Syndicate crooks deposit Pocket Cash at `B02` / `B16` / Stashes (paying a **`10%` off-book laundering fee**, preserving Feature #9 without needing the canceled `B03` VIP Pond mission!).

---

# PART V — Core Shared Gameplay Systems (Smartphone Opening, Red-Outlined Photo Evidence, Repeat-Offender Heat, Stashes & Paid Ferry)

## 5.1 Diegetic Smartphone UI (All 5 Players)
Every player carries a sleek bottom-right smartphone (`[P]` toggle) with zero bloat:
- **Politician:** Ministry Grant SMS + `20 s` bKash slider (`45%` floor) + Dalal `6 s` Reporter Radar Ping (`1,500 BDT`, `40 s` cd) + Remote Jail Bailout.
- **Contractor:** Baked-in Chairman intro chat + live bKash arrival ping + Work Fund vs. Personal Profit tracker.
- **Wholesaler:** Market onboarding alerts + Middleman Bamboo sales pings (`"+2,000 BDT!"`) + **`[T]` `0.5 s` Red-Outlined Leak Snap** (when Police grabs `চাঁদা` within `15 m`).
- **Police Officer:** Thana HQ dispatch + Personal Quota tracker + Public Breaking News district banners.
- **Press Reporter:** Editor SMS + Travel Cash balance (`500 BDT` Ferry fare) + Leaked Photo Drafts inbox (publishable at `B23`).

## 5.2 Red-Outlined Snapshot Photo Mechanic (Simple, Zero Image Uploads!)
To keep the game super fun, clear, and simple to build & network over raw MySQL:
- **Live Red Outline Shader/Brackets:** Aiming Reporter's DSLR Camera (`[RMB]`) or Wholesaler's `[T]` Phone Snap automatically draws a **bold Red Outline** around any active illegal tell in line-of-sight (`25 m` DSLR / `15 m` Phone):
  1. Uncovered Corrupt Pushcart (orange scrap / green bamboo) or `3.0 s` Middleman Boy handover.
  2. Red horseshoe magnet (`weigh_scale_magnet.glb`) hanging under Wholesaler's scale pan.
  3. Politician carrying glowing Red Relief Voucher (`B01→B02`) or cash-dripping briefcase (`≥ 45%` skim).
  4. Police taking NPC `চাঁদা` (`3.5 s`) or accepting `ঘুষ` (`0.8 s` envelope — **`2×` Double-Bust!**).
- **Zero File/Blob Sync:** Clicking `[LMB]` plays a flash + *CLICK!* (`15 m` audible tell), validates the raycast on the server, and sends ONE plain JSON event to Flask → MySQL (`ACTS`, `PLAYS`, `TEAM`, `NOTIFICATION`). **No JPEG/PNG files are saved or uploaded!**
- **False Snap Penalty:** Snapping clean work = `-10` Evidence Points + `10 s` camera jam.
- **Anti-Camping Rule:** Same target in the same cycle drops `100% → 60% → 25%` reward + `30 s` grace immunity after being busted.

## 5.3 Repeat-Offender Escalation Table (`ACTS` `COUNT(*)` — 0 Schema Change!)
Whenever a player gets caught by the Reporter OR arrested/shot down by the Police, Flask queries their prior busts in the current match (`SELECT COUNT(*) FROM ACTS WHERE target_id = %s AND match_id = %s AND action_type IN ('REPORTER_PHOTO_BUST','POLICE_ARREST_JAIL','POLICE_SHOOT_ARREST') AND success = TRUE;`) and escalates punishment:

| Times Caught in Match | Reporter Cash Fine | Reporter Heat Spike | Police Jail Duration | Police Cash Seizure | `ঘুষ` (Bribe) Bailout Cost |
| :---: | :---: | :---: | :---: | :---: | :---: |
| **1st Catch (`#1`)** | **`-10,000 BDT`** | `+30 Heat` | **`25 s`** Jail | `45%` Pocket Cash | `30%` *(min `5,000 BDT`)* |
| **2nd Catch (`#2` — Repeat!)** | **`-18,000 BDT`** | `+40 Heat` | **`40 s`** Jail | `70%` Pocket Cash | `50%` *(min `9,000 BDT`)* |
| **3rd+ Catch (`#3+` — Wanted!)** | **`-26,000 BDT`** | `+50 Heat` | **`55 s`** Jail | **`100%` Pocket Cash** | `65%` *(min `14,000 BDT`)* |

*(Protected by `30 s` post-bust & `25 s` post-jail grace immunity so no player can ever be chain-locked!)*

## 5.4 Paid Ferry Boat (`B24`) & River Current Guard
- **Strong River Current (`Cycle 1`):** While `B05` Bridge is unbuilt, an invisible `Area3D` river pushback stops swimming (`"স্রোত খুব বেশি! খেয়া নৌকা বা ব্রিজ ব্যবহার করুন!"`), forcing real river crossings via `B24` Ferry (`4.5 s` smooth boat glide Tween between South Dock `(-62, -18)` and North Dock `(-62, -38)`).
- **Ferry Pricing (Zero-Strand Proof):**
  - **Reporter South → North:** Costs **`500 BDT`** (Reporter starts with `500 BDT` = 1 ticket, and earns `+500 BDT` per verified bust, `+1,000 BDT` on Police `2×` Double-Bust; if broke at `0 BDT`, he MUST bust South Bank targets first!).
  - **Reporter North → South (Return):** **FREE** so a broke Reporter can never be stranded on the North Bank!
  - **Contractor & Village Officials:** Ride on a **Worker/Official Pass** (FREE `4.5 s` glide — slow & visible) so a jailed Contractor released on the South Bank can always get back to `B06` Supply Depot!
- **Cycles 2 & 3:** Once `B05` Bridge is built at the end of Cycle 1, everyone can walk/sprint across the river freely!

## 5.5 Clean 1st-Person Viewmodels & Lightweight 3D Animation Standard
To guarantee smooth 60 FPS performance and clean, viva-explainable GDScript without heavy Blender skeletal mocap:
- **1st-Person Viewmodels (`Camera3D → ViewmodelPivot`):** Simple Godot `Tween` animations for Smartphone, Pushcart Handles (Clean Grey vs. Corrupt Orange/Green + `[H]` Tarp), Detached Red Magnet, Police Service Revolver (holstered → `0.15 s` snap-up on Flee → recoil kick → auto-holster at `10 s`), and Reporter DSLR Camera (`[RMB]` viewfinder).
- **3rd-Person Avatars & NPCs:** One clean stylized low-poly villager mesh with 5 instantly readable role outfits (readable from `40 m`) animated via lightweight procedural sinusoidal walk swing, `90°` fall Tween on 3rd pistol hit, and parabolic flying gold envelope Tween for `ঘুষ`/`চাঁদা`.
- **Map Building Scenery Notes:** `B03` VIP Fish Pond Pavilion is **visual scenery only (no mission)**. `B18` Union Health Clinic is a **visual showpiece & Cycle 3 Contractor renovation target** (no playable Clinic Worker role).
- **Optional Vintage Vespas:** Parked at civic hubs as optional fast traversal (`13.5 m/s`, disabled while pushing a cart or fleeing a `10 s` Police pistol chase!).

---

# PART VI — Role #1: Politician / Local Chairman (Union Parishad Boss)

## 6.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Politician Front A-Pose](../assets/characters/politician_chairman/politician_front_apose.png) | ![Politician Body Turnaround](../assets/characters/politician_chairman/politician_body_turnaround.png) | ![Politician Head Turnaround](../assets/characters/politician_chairman/politician_head_turnaround.png) |

- **Silhouette & Outfit (`40 m` Readable):** Crisp white **Panjabi & pajama**, dark olive/black **Mujib Coat / Neta vest**, gold wristwatch, and leather Taka briefcase.
- **Team Assignment:** `team_no = 1` (**Corruption Syndicate** — shares Cycle Quotas `45k → 52k → 75k BDT` with Contractor & Wholesaler; competes individually for `#1` personal wealth!).

## 6.2 Opening Experience (`0:00–0:20`) & 4 Active Physical Loops
Spawns inside **`B01` Chairman's Office (`X=-7.3, Z=59.9`)** at his desk. To make playing Politician genuinely exciting and essential throughout all 15 minutes, he acts as the **Syndicate Boss, Money Runner, Heat Cleaner & Spy Commander**:

1. **Opening `20 s` Ministry Grant & bKash Skim (Cycles 1, 2, 3):**
   - Phone lights up with a **wide randomized Government Ministry SMS** (`36k–56k` C1, `46k–68k` C2, `58k–84k` C3 — **only Chairman sees the exact rolled figure**; others only hear Tight/Standard/Mega tier hints!).
   - Has **`20.0 s`** to slide/type the bKash Work Fund sent to Contractor (**`45%` hard minimum floor** so Contractor is never softlocked; auto-sends **`60%` Contractor / `40%` Chairman** at `0 s` if AFK).
   - **Visual Tell:** Skimming `≥ 45%` causes his leather briefcase to **visibly drip fluttering 1000-BDT notes** for `25 s` (Reporter Red-Outline photo target!).
2. **Physical Fake Relief Voucher Runs (`B01` → `B02` Treasury Vault `27.5 m` & `B16` Bazaar Tax `90.4 m`):**
   - Grabs a **glowing Red Relief File** at `B01` desk → physically walks `27.5 m` outside across the plaza to **`B02` Govt Treasury Vault** to cash it (**`+6,000 BDT`**, `+12 Heat`, `35 s` cd).
   - Sets **Bazaar Tax (`10%–35%`)** on Wholesaler revenue and walks `90.4 m` to **`B16` Bazaar Management Office Safe** to physically collect accumulated tax (**`~5,000 BDT`**, `+10 Heat`).
   - *Note:* `B03` VIP Fish Pond Pavilion inside the compound is **visual scenery ONLY (no mission)**.
3. **Political Rally Heat Wipe (`B04` Welcome Gate, `29 m` South, `60 s` cd):**
   - Walks to `B04` and holds `[E]` for `4.0 s` (megaphone speech animation) → **wipes `-20 Heat` from himself AND `-12 Heat` from Syndicate teammates within `30 m`!** Teammates sprint to Chairman's speech to cool below `Heat 40` before Police catches them!
4. **Dalal Spy Ping & Jail Bailout (`B22` Police Checkpost, `56.2 m` North):**
   - **Dalal Radar Ping (`1,500 BDT`, `40 s` cd on Phone):** Pings the **Reporter's live location for `6 s`** for the whole Syndicate (`"সাংবাদিক এখন খেয়া ঘাটে!"`), giving Contractor & Wholesaler time to hide!
   - **Thana Jail Bailout:** Sprints `7.5 s` to **`B22` Thana Lockup (`হাজতখানা`)** (or pays via phone) to hand Police **`ঘুষ`** (`30% / 50% / 65%` Repeat-Offender tier) and spring jailed teammates before the Quota bell!

### Godot 4 GDScript State Variables (Simple & Viva-Clear)
```gdscript
# Politician (Chairman) runtime state variables
var pocket_cash_taka = 0
var hidden_stash_taka = 0
var heat_level = 0.0                          # >= 40.0 makes Chairman legally arrestable by Police!
var current_cycle_grant_taka = 42000
var current_bazaar_tax_percent = 20           # 10% to 35% siphoned from Wholesaler into B16 Safe
var is_carrying_red_voucher_file = false      # Red-Outline camera target between B01 and B02!
var is_briefcase_dripping_cash = false        # True for 25s when skim >= 45%
var dalal_ping_cooldown_seconds = 0.0         # 40.0s cooldown
var rally_heat_wipe_cooldown_seconds = 0.0    # 60.0s cooldown at B04 Welcome Gate
```

---

# PART VII — Role #2: Construction Worker / Contractor (Nirman Shromik / Mistri)

## 7.1 Character Visual Reference & 3D Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Construction Worker Front A-Pose](../assets/characters/construction_worker/construction_worker_front_apose.jpeg) | ![Construction Worker Body Turnaround](../assets/characters/construction_worker/construction_worker_body_turnaround.jpeg) | ![Construction Worker Head Turnaround](../assets/characters/construction_worker/construction_worker_head_turnaround.png) |

- **Asset Files:** `assets/characters/construction_worker/construction_worker_model.blend` (`12.1 MB` baseline proportion reference) + 2D turnarounds.
- **Silhouette & Outfit (`40 m` Readable):** **Yellow hard hat (`হেলমেট`)**, orange hi-vis vest, rolled work shirt, pushing a visible 3D Pushcart.
- **Team Assignment:** `team_no = 1` (**Corruption Syndicate**).

## 7.2 Opening Experience (`0:00–0:20`) & Real Tender Scam Loop
- **Spawn:** **`B06` Material Supply Depot (`X=71.5, Z=-83.7`, North Bank — across the river!)**, facing his empty pushcart and the **UNBUILT `B05` Village Bridge holographic blueprint** glowing over the river.
- **Opening `0:00–0:20` on Phone:** Plays baked-in Chairman intro messages (*"ওই মিস্ত্রি! বড় ব্রিজের কাজটা তোমাকে দিলাম, ফান্ড বিকাশে পাঠাচ্ছি..."* + `"Chairman is typing..."`) while 3D HUD tags highlight `B07` Clean Rod/Cement (`8.5k`), `B09` Scrap Yard (`2k`), and `B10` Bamboo Shed (`2k`) so he plans his mix immediately. At bKash arrival (*DING!*), his **Project Work Fund** activates!

### How Contractor Actually Makes Money (Real Unspent-Budget Tender Scam!)
Contractor spends from his **bKash Project Work Fund** to buy **4 sequential build pieces** per cycle. **Every unspent Taka left over from the Work Fund converts straight into Contractor's dirty `pocket_cash`** (plus a **`6,000 BDT`** completion bill upon finishing all 4 pieces):

| Cycle Project (4 Modular Animated Pieces) | Clean Material (`B07`/`B08`) | Corrupt Bamboo/Scrap via **Middleman Boy (`দালাল ছেলে`)** (`B09`/`B10`) | Real Map Round-Trip (`B06` ↔ `B05`) |
| :--- | :---: | :---: | :---: |
| **Cycle 1 — Village Bridge (`B05`)** *(starts UNBUILT!)* | **`8,500 BDT`** (`+25%` Integrity) | **`2,000 BDT`** (`+10%` Integrity; **`100%` rotates to Wholesaler!**) | Clean `38.5 s` · Scrap `48.2 s` · Bamboo `59.3 s` |
| **Cycle 2 — Village Arterial Road** *(4 Pothole Zones)* | **`10,500 BDT`** (`+25%` Quality) | **`2,500 BDT`** (`+10%` Quality; **`100%` rotates to Wholesaler!**) | `35–50 s` (Bridge `B05` now open!) |
| **Cycle 3 — Health Clinic (`B18`) Renovation** *(4 Wings)* | **`13,000 BDT`** (`+25%` Quality) | **`3,000 BDT`** (`+10%` Quality; **`100%` rotates to Wholesaler!**) | `42–55 s` via `B05` Bridge |

- **Middleman Boy (`দালাল ছেলে`) Rotation Rule:** Contractor **cannot** buy Bamboo/Scrap alone — holds `[E]` (`3.0 s` handover) with the Middleman Boy NPC beside `B09`/`B10`. `100%` of the Bamboo/Scrap price (plus `15%` wholesale commission on Clean Rod/Cement!) transfers atomically into **Wholesaler's `pocket_cash`**!
- **Visual Corrupt Pushcart Tell & `[H]` Tarp Cover:**
  - Clean load = grey steel rebar & cement bags (safe from Reporter!).
  - Corrupt load = **bright rusty-orange scrap iron or green bamboo poles** (lights up with a **Red Outline** in Reporter's camera!).
  - Contractor can press **`[H]`** to toss a grey **Tarp Cover** over the cart for **`6.0 s`** (`20 s` cooldown) when Reporter sprints off the Ferry!
- **Bridge Integrity Dilemma & Anti-Softlock Rules:**
  - `2 Clean + 2 Corrupt = 70% Integrity` (`≥ 60%` **survives the Finale Cargo Truck Test**, takes `173.4 s` out of `250 s` active time!).
  - `1 Clean + 3 Corrupt = 55%` or `0 Clean + 4 Corrupt = 40%` (huge leftover profit, but **collapses the Bridge in Finale!**).
  - **Finished Early (`~3:15`)?** Cross the new bridge to bank cash at South Bank Vault, reinforce a corrupt section (`+5,500 BDT` → `+15%` integrity), or sell leftover scrap (`B09`, `+3,000 BDT`, `+12 Heat`).
  - **Unfinished `< 4` Pieces at `4:30`?** Emergency Crew overnight-patches missing spans with flimsy bamboo (`+5%` integrity) at **`-8,000 BDT` Late Penalty** per missing piece so Cycle 2 never softlocks!
  - **Free Worker Ferry (`B24`):** If jailed on South Bank in Cycle 1, Contractor always rides the `4.5 s` Ferry back to `B06` free (zero strand!).

### Godot 4 GDScript State Variables
```gdscript
# Construction Worker (Contractor) runtime state variables
var project_work_fund_taka = 0                # Received from Politician via bKash (unspent = profit!)
var pocket_cash_taka = 0
var hidden_stash_taka = 0
var heat_level = 0.0
var cart_load_type = "EMPTY"                  # "EMPTY", "CLEAN_ROD", "CORRUPT_SCRAP", "CORRUPT_BAMBOO"
var is_cart_tarp_active = false               # 6.0s cover via [H] (20.0s cooldown)
var current_project_pieces_built = 0          # 0 to 4 modular Tween-animated pieces
var bridge_integrity_percent = 0.0            # +25% Clean, +10% Corrupt (>= 60% passes Truck Test!)
```

---

# PART VIII — Role #3: Wholesaler (Paikar / Village Haat & Black-Market Supplier)

## 8.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Wholesaler Front A-Pose](../assets/characters/wholesaler/wholesaler_front_apose.png) | ![Wholesaler Body Turnaround](../assets/characters/wholesaler/wholesaler_body_turnaround.png) | ![Wholesaler Head Turnaround](../assets/characters/wholesaler/wholesaler_head_turnaround.png) |

- **Silhouette & Outfit (`40 m` Readable):** White embroidered *tupi*, cream shirt, **blue-green checkered *lungi***, hip cash pouch, carrying the detached red horseshoe magnet (`weigh_scale_magnet.glb`).
- **Team Assignment:** `team_no = 1` (**Corruption Syndicate**).

## 8.2 Opening Experience (`0:00–0:20`) & Circular Haat Monopoly Loop
- **Spawn:** **OUTSIDE in the central Haat Market Plaza (`PL_HAAT`, `X=-95, Z=32`) — NOT inside his shop!**
- **Guided Onboarding HUD:** Phone displays `"আপনার আড়ত (B14B) খোলা হয়েছে! বাকি দোকান কিনে বাজার দখল করুন।"`. A glowing **3D golden floor arrow** walks him straight to his starting shop (`B14B` Weighing Station), while pulsing green **`"ভাড়া হবে"` (FOR RENT)** signs float above buyable shops (`B11`, `B13`, `B15B`).

### Wholesaler's 4 Interlocked Mechanics
1. **NPC Shopper Magnet Scam (`B14B` Weighing Station):**
   - Village NPC shoppers arrive every `~14 s` (`~14` visits per cycle).
   - **Honest Sale (`[E]`):** `+1,000 BDT`, `0` Heat.
   - **Magnet Scam (`[E]` during randomized `2.2–3.5 s` NPC look-away head-turn):** Physically snaps **`weigh_scale_magnet.glb`** beneath the hanging iron scale pan (`visible = true`, pan tilts!) → **`+3,000 BDT`**, `+7 Heat`!
   - **Manual Detach Skill (`[Q]`, `0.8 s`):** Must pull the magnet off BEFORE the NPC turns back! Too slow = NPC yells `"বাটপার!! চুম্বক লাগাইছস!!"` (`0 BDT` + `+18 Heat` + `45 m` loud shout!). Leaving it attached makes it glow with a **Red Outline** in Reporter's camera!
2. **Market Rotation Income From Contractor:**
   - Every time Contractor pays the Middleman Boy for Bamboo/Scrap (`2k–3k BDT`), **`100%` rotates straight into Wholesaler's `pocket_cash`** (plus `15%` wholesale commission on Clean Rod/Cement), pinging Wholesaler's phone (`"দালাল: ঠিকাদার বাঁশ কিনেছে! +২,০০০ ৳!"`)!
   - Wholesaler can optionally flip his shop ledger to **Markup Price (`2,000` → `3,500 BDT`)** to squeeze Contractor harder!
3. **Buying Out Independent Haat Shops — THE POLICE `চাঁদা` SQUEEZE!**
   - The Haat starts with **5 independent NPC shops** (`B11`, `B13`, `B15B`, `B17`, `B15T`) where Police collects `2,200 BDT` NPC `চাঁদা`.
   - Wholesaler buys out shops progressively: **Shop #2 (`B11`: `14,000 BDT`)** → **Shop #3 (`B13`: `22,000 BDT`)** → **Shop #4 (`B15B`: `30,000 BDT`)**.
   - **3D & Gameplay Effect:** `"ভাড়া হবে"` flips to `"আড়তদারের দোকান"` + spawns a physical **Cashbox** (`+2,500 BDT / 25 s`, max cap `5,000 BDT` so Wholesaler must physically walk across the Haat to collect — anti-AFK!) — **AND permanently locks Police out of NPC `চাঁদা` at that shop!**
   - Politician's Bazaar Tax (`10–35%`) auto-siphons from Wholesaler's sales into `B16` Safe!
4. **Quick Red-Outlined Leak Snap Against Corrupt Police (`[T]` — `0.5 s`, `1×` per Cycle):**
   - If Wholesaler physically spots Police taking `চাঁদা` at a nearby NPC shop within **`15 m` line-of-sight**, holding `[T]` (`0.5 s`, phone glows visibly!) snaps a **Red-Outlined Leak Photo** straight into **Reporter's Phone Drafts** (no matter where Reporter is on the map!).
   - Police receives a `"📱 Someone photographed you!"` flash. When the human Reporter swings past `B23` Press Tent and publishes it (`2 s`), Police suffers **`-10,000 BDT` fine + `+18 Heat` + `15 s` Badge Suspended**!

### Godot 4 GDScript State Variables
```gdscript
# Wholesaler runtime state variables
var pocket_cash_taka = 0
var hidden_stash_taka = 0
var heat_level = 0.0
var is_scale_magnet_attached = false          # Controls weigh_scale_magnet.glb visibility under B14B pan
var owned_haat_shop_ids = ["B14B"]            # Buying B11 (14k), B13 (22k), B15B (30k) shrinks Police Chanda!
var bamboo_markup_price_taka = 2000           # Normal 2000 or Greedy 3500 charged to Contractor
var has_used_police_leak_snap_this_cycle = false
```

---

# PART IX — Role #4: Police Officer (Thana OC — Jail, 10s Pistol Chase, Chanda & Gush)

*(Replaces legacy Clinic Worker role in `ROLE` Row #4 with ZERO database schema changes! `B18` Health Clinic remains on the map as a visual showpiece and Cycle 3 Contractor renovation project.)*

## 9.1 Character Visual Specification & Silhouette (`40 m` Readable)
- **Role Name:** Police Officer (`পুলিশ অফিসার / Thana OC`)
- **Primary Hub:** **`B22` Police Checkpost (`X=22.0, Z=12.0`)** + adjacent **Thana Lockup Jail (`হাজতখানা`)** with real iron bars, swinging Tween gate, and floating jail countdown!
- **Visual Silhouette:** Crisp **khaki / navy-blue Bangladeshi Police uniform**, peaked officer cap with brass badge, leather utility belt with **holstered Service Revolver (`পিস্তল`)** and whistle.
- **Team Assignment:** `team_no = 2` (**Village Authorities — Independent Personal Quota Rival!** Police does NOT lose if the Syndicate misses their Quota, so Police ALWAYS wants to hunt crooks!).

## 9.2 Police Personal Quota (`18k–24k → 22k–28k → 26k–34k BDT`) & Two Paths to Wealth
Police starts each cycle with a **`4,000 BDT` Base Patrol Salary** and must beat his randomly rolled escalating Personal Quota (`18k–24k / 22k–28k / 26k–34k BDT`, scaling with the match's economy roll!) via **Clean Arrests** and/or **Corrupt Hustles**:

1. **Independent NPC Shop `চাঁদা` (Extortion — Shrinking Turf!):**
   - Walks up to any **unowned NPC Haat shop** (marked with yellow `৳` icon; `5` shops at match start) and holds `[E]` for **`3.5 s`** → pockets **`2,200 BDT`**, gains **`+12 Heat`**, `60 s` cooldown per shop.
   - **Mathematical Squeeze:** Even hitting all 5 shops only yields `~19.4k` (below Cycle 1 `20k` Quota!), and as Wholesaler buys out Haat shops (`5 → 4 → 2`), Police's NPC `চাঁদা` plunges to `~10.2k` by Cycle 3 — forcing Police to aggressively hunt high-Heat crooks!
   - **Vulnerability:** Taking `চাঁদা` exposes Police for `3.5 s` to **Reporter's `2×` Double-Bust** OR **Wholesaler's `[T]` Red-Outlined Leak Snap** (`15 m`)!
2. **Heat-Gated Confrontation (`[E]` within `3.5 m`) — Zero Random Griefing!**
   - Police can ONLY confront a crook if their **`Heat ≥ 40`** (e.g., after scams or a public **Breaking News** alert!) OR caught **red-handed** (corrupt cart / attached magnet / red voucher). Confronting a clean player (`Heat < 40`) penalizes Police (`-15%` cash fine + `15 s` cooldown).
   - **Suspect's 3 Instant Choices:**
     - **`[1] SURRENDER`:** Teleported straight into **`হাজতখানা` Thana Jail** at Repeat-Offender tier (**`25 s / 40 s / 55 s`**); Police seizes **`45% / 70% / 100%`** of suspect's Pocket Cash (`0` Police Heat — 100% clean!).
     - **`[2] PAY ঘুষ (BRIBE)`:** Suspect pays **`30% / 50% / 65%`** of Pocket Cash (min `5k / 9k / 14k`) → golden cash envelope arcs visibly to Police (`0.8 s`), suspect walks free immediately (**guaranteed safe**!), Police spikes **`+22 Heat`**, and Reporter gets a **`2×` Double-Bust** photo window!
     - **`[3] FLEE! (10-SECOND SERVICE PISTOL CHASE!)`:**
       * **Whistle blows!** Fugitive gets a **`1.5 s` adrenaline burst (`8.5 m/s`)**, then `7.5 m/s` sprint (covers **`76.5 m` in `10.0 s`** — enough to weave across the entire Haat Plaza!).
       * **Service Revolver UNLOCKS for EXACTLY `10.0 seconds`** (`0.15 s` raise Tween + pulsing red HUD countdown `10.0 → 0.0 s`):
         - **6-round cylinder**, **`1.15 s` fire cadence**, `38 m` line-of-sight raycast (buildings/stalls/trees block shots; bullets **ONLY register on that fleeing suspect** — zero friendly fire!).
         - **Hit 1:** Flinch (`-15%` speed, `0.7 s`) + drops **`10%`** Pocket Cash bundle on the dirt road!
         - **Hit 2:** Heavy flinch (`-20%` speed, `0.8 s`) + drops **`15%`** Pocket Cash bundle!
         - **Hit 3 (Downed — NOT permanent death!):** `1.5 s` fall Tween → teleported straight into **Thana Jail (`25 s / 40 s / 55 s`)** with Repeat-Offender seizure (`45% / 70% / 100%`)!
         - **At `10.0 s` (or 6 bullets spent):** Revolver **auto-holsters & hard-locks** (`CLICK!`), fugitive flashes **`"ESCAPED!"`** + `25 s` arrest immunity!
         - **Loud Gunshots (`80 m`):** Audible across the village and ping the **Reporter's HUD**!
3. **Who Catches Corrupt Police?**
   - **Direct Reporter `2×` Double-Bust:** Photographing Police during `চাঁদা` or `ঘুষ` gives Reporter `+50` pts & `+1,000 BDT`, slaps Police with **`-15k / -25k / -35k`** Repeat-Offender fine + **`20 s` Badge Suspended** (cannot arrest, cannot take `চাঁদা`, pistol locked!).
   - **Wholesaler `[T]` Leak Photo (Published by Reporter at `B23`):** **`-10,000 BDT` fine + `+18 Heat` + `15 s` Badge Suspended!**

### Godot 4 GDScript State Variables
```gdscript
# Police Officer (Thana OC) runtime state variables
var pocket_cash_taka = 0
var hidden_stash_taka = 0
var heat_level = 0.0                          # Spikes +12 on Chanda, +22 on Gush
var is_pistol_unlocked_for_chase = false      # ALWAYS false except during active 10.0s Flee chase!
var chase_timer_remaining_seconds = 0.0       # Counts 10.0 -> 0.0 then auto-holsters gun!
var chase_target_player_id = -1               # Only this fleeing suspect can be hit
var chase_bullets_remaining = 6               # 6-round cylinder, 1.15s fire cadence
var chase_hits_landed_on_fugitive = 0         # 3 hits = Downed -> Instant Thana Jail!
var badge_suspended_timer_seconds = 0.0       # 15s (leak) or 20s (2x Reporter bust)
```

---

# PART X — Role #5: Press Reporter (Sangbadik / Red-Outlined Photo Investigator)

## 10.1 Character Visual Reference & Model Specification

| Front A-Pose Reference | 6-View Body Turnaround | 6-View Head Sculpt Reference |
| :---: | :---: | :---: |
| ![Reporter Front A-Pose](../assets/characters/reporter/reporter_front_apose.png) | ![Reporter Body Turnaround](../assets/characters/reporter/reporter_body_turnaround.png) | ![Reporter Head Turnaround](../assets/characters/reporter/reporter_head_turnaround.png) |

- **Silhouette & Outfit (`40 m` Readable):** Dusty-blue collared shirt, dark **PRESS** vest, charcoal trousers, DSLR Camera around neck.
- **Team Assignment:** `team_no = 2` (**Village Authorities — Independent Investigator**).

## 10.2 Core Loop, Paid Ferry Strategy & Zero-Hassle Red-Outline Camera
- **Spawn:** **`B23` Press Tent (`X=2.0, Z=10.0`)** — centrally placed (`20 m` from Police, `51 m` from Chairman, `70 m` from Ferry `B24` and Haat `B14B`) with **`500 BDT` Travel Cash (1 South→North Ferry Ticket)**.
- **Paid Ferry Tactical Choice (Cycle 1):** Crossing `B24` South→North to hunt Contractor costs **`500 BDT`** (`4.5 s` boat ride; North→South return is **FREE** so Reporter can never get stranded!). Every verified bust awards **`+500 BDT` Press Travel Stipend** (`+1,000 BDT` on Police `2×` Double-Bust). If broke (`0 BDT`), Reporter must catch South Bank crimes first until Bridge `B05` finishes!
- **Red-Outlined Camera Snap (`[RMB]` Viewfinder + `[LMB]` Snap, `25 m` LoS):**
  - Active illegal tells automatically glow with a **thick Red Outline** — NO image file saving, NO binary uploads, NO newspaper layout minigame!
  - Verified snap fires an instant **Public Breaking News Alert** (`District Name` banner + Repeat-Offender fine **`-10k / -18k / -26k`** + **`+30 / +40 / +50` Heat** pushing crooks above `Heat 40` so Police independently hunts them!).
  - **Publishing Wholesaler's Leaked Photo (`B23` Press Desk, `2 s`):** Reporter acts freely as a human player — whenever he swings back past `B23`, he can press `[E]` to publish any Leaked Police Photo sitting in his Phone Inbox (`+20` pts, `+500 BDT`, `-10k` & `15 s` suspension to Police!).
  - **False Snap Penalty:** `-10` Evidence Points + `10 s` camera jam.
  - **Win Condition:** Wins **immediately** if the Corruption Syndicate misses ANY Cycle Quota (`45k / 52k / 75k`), OR at `15:00` by reaching **`150+` Evidence Points (`PLAYS.expose_meter`)** / leading Exposed Taka!

### Godot 4 GDScript State Variables
```gdscript
# Press Reporter runtime state variables
var travel_budget_cash_taka = 500             # Pays 500 BDT South->North at B24 Ferry (North->South free!)
var evidence_points_score = 0.0               # Synced to PLAYS.expose_meter (150+ = End-of-Match Win!)
var total_exposed_taka = 0                    # Added to TEAM.vault_cash (team_no = 2)
var camera_jam_cooldown_seconds = 0.0         # 10.0s lockout on false snap
var pending_leaked_police_photos_count = 0    # Sent by Wholesaler [T], publishable at B23 Press Tent!
var per_target_bust_counts_this_cycle = {}    # Anti-camping diminishing returns: 100% -> 60% -> 25%
```

---

# PART XI — Lightweight Village NPCs, Opening Day Bridge Test & Clean Scoreboard Finale

## 11.1 Lightweight NPC Cast (Zero Heavy AI — Clean Sunday-Shippable GDScript!)

| NPC Archetype | Count | Location | Simple Deterministic Behavior |
| :--- | :---: | :--- | :--- |
| **Haat NPC Shoppers** | `4–6` | `B14B` Weighing Station | Walk up every `~14 s`, stand `5–7 s`, execute randomized **`2.2–3.5 s` Look-Away Head-Turn** (`👀` ring) for Wholesaler's Magnet Scam; shout loudly (`45 m`) if magnet is still attached when they turn back! |
| **Independent Haat Stallkeepers** | `5` | `B11`, `B13`, `B15B`, `B17`, `B15T` | Pay Police **`2,200 BDT` `চাঁদা`** (`3.5 s`) while unowned; automatically retire when Wholesaler buys out that shop (locking out Police `চাঁদা`!). |
| **Middleman Boy (`দালাল ছেলে`)** | `1–2` | Beside `B09` Scrap / `B10` Bamboo | Handles Contractor's `3.0 s` corrupt Bamboo/Scrap purchase (`2k–3k BDT`), plays simple handover Tween onto pushcart, and routes `100%` of the Taka straight to Wholesaler! |
| **Ferry Boatman (`মাঝি`)** | `1` | `B24` Ferry Ghat | Glides players smoothly across the river (`4.5 s` Tween): charges Reporter `500 BDT` South→North (return FREE); free Worker Pass for Contractor/officials. |

## 11.2 Opening Day Cargo Truck Bridge Test (`13:30 – 14:15`) & Clean Scoreboard (`14:15 – 15:00`)
- **Bridge Test (`13:30–14:15`):** A 3D **Loaded Cargo Truck** spawns on the South Approach of `B05` and drives across all 4 built sections:
  - **`bridge_integrity >= 60%`:** Truck crosses safely with horn honk → Syndicate Vault earns **`+15%` Bonus**!
  - **`bridge_integrity < 60%`:** Corrupt bamboo/scrap slabs **crack & drop into the river** via Godot `Tween` + smoke puff → Syndicate Vault suffers **`-25%` Disaster Fine**!
- **Clean Scoreboard Finale (`14:15–15:00` — Zero Heavy Newspaper UI!):**
  - Displays a crisp, fast **Match Results & MySQL Leaderboard Popup**: Winner Verdict (Syndicate Survived vs. Press Exposed vs. Police Mastermind), Cycle Quotas Met/Missed, Bridge Passed/Collapsed, each player's `final_score` & `final_rank`, Top 3 raw-SQL `ACTS` scandal lines, and **Play Again** button!

---

# PART XII — Master Architectural Map (GTA Vice City Style), Dimensions, Fences, Vegetation & Props

## 12.1 Side-by-Side Cartographic Reference Suite (`maps/`)

Every coordinate in Godot 4 (`1 unit = 1.0 meter`, `Y-up`, `-Z = North`, `+X = East`) maps 1:1 to our programmatic architectural blueprint — eliminating all spatial guesswork from the original AI concept map!

### Master Architectural Top-Down Blueprint (GTA Vice City Cartographic Style — True 90° Oriented Masterplan)
![Master Architectural Top-Down Map](../maps/village_master_architectural_map.png)

### Original AI Concept Map, OpenCV 1:1 Trace Verification Overlay & GTA Vice City HUD Radar
| Original Visual Concept Reference (`maps/village_ai_concept_map.jpeg`) | OpenCV 1:1 Pixel-Traced Verification Overlay (`maps/village_trace_overlay.png`) | Clean In-Game GTA Vice City Radar (`maps/village_minimap_vice_city.png`) |
| :---: | :---: | :---: |
| ![AI Concept Map](../maps/village_ai_concept_map.jpeg) | ![OpenCV Trace Overlay](../maps/village_trace_overlay.png) | ![Vice City Minimap](../maps/village_minimap_vice_city.png) |

### Interactive & Machine-Readable Map Deliverables
- **Interactive Offline Browser Map Viewer (with Live AI Map Opacity Slider!):** [`maps/village_interactive_map.html`](../maps/village_interactive_map.html) — Open in any browser to toggle Terrain/Forests/Water, Roads & Open Courtyard Plazas, Fences/Walls, Hero Trees, Oriented Buildings (`1–28` with front-facing arrows), Vespas/Props/Stashes, Metric Grid, and click any pin for exact Godot `(X, Z)` coordinates and facing compass direction!
- **OpenCV 1:1 Verification Overlay:** [`maps/village_trace_overlay.png`](../maps/village_trace_overlay.png)
- **Scalable Vector Blueprint:** [`maps/village_master_architectural_map.svg`](../maps/village_master_architectural_map.svg)
- **Exact Godot JSON Coordinate Loader:** [`maps/map_blueprint_coordinates.json`](../maps/map_blueprint_coordinates.json) — Godot world generator scripts parse this JSON directly to spawn every shoreline, road spline, courtyard plaza, fence collider, oriented building (with `rot` & `facing_direction`), tree, Vespa, Tube Well, and stash at exact 1:1 coordinates!

---

## 12.2 World Metric Specifications, Exact 90° Compound Orientations, All 6 Water Bodies & 16-Road Network

- **Total Playable Village Area (True 90° Orthographic Site Plan — Both North & South Banks of Village River):** **`380m (East–West: X = -190m to +190m)` × `230m (North–South: Z = -115m to +115m)`** (`8.74 hectares`).
- **Mathematical Zero-Collision Guarantee (SAT Verified):**
  - **42 total oriented structures** (Pins `1–28`, including `5` individual central Haat canopies `B15T1–T5`, `5` South Homesteads `B25A–E`, `6` East Homesteads `B26A–F`, and the North Bank Boatman's Hut `B27`).
  - Minimum Building-to-Building clearance = **`≥ 3.5m`** for solid buildings (`3.48m` between central market tent aisles) — **`0` overlaps!**
  - Building-to-Road & Building-to-Water setbacks verified via Separating Axis Theorem (SAT) — **`0` road/water collisions** (`Bridge B05`, `Ferry Docks B24`, `Twin Scrap Jetties B09`, and `Welcome Gate Arch B04` intentionally span/dock cleanly).
  - Curated Landscape Trees = **`0` trees inside buildings, roads, or water**!
- **Exact 90° Compound Architecture & Marked Front Facades (Yellow Porch Bar + Pink Directional Arrow):**
  - **Village Haat (`-28°` local compound frame):** Crisp 4-sided courtyard where the entrance road (`R05`) & ferry road (`R06`) flare seamlessly into the central market square (`PL_HAAT`). `Secret Backroom Shed (B12)` & `Wholesaler's Main Stall (B11)` sit side-by-side with a gap along the NW edge (**Face SE**); `90°` perpendicular on the SW edge sit `Rice & Onion Warehouse (B13)` & `Fish & Vegetable Shop (B15B)` with a gap (**Face NE**); `90°` perpendicular across the plaza on the NE edge sit `Wholesaler's Station (B14A)` & `Weighing Station (B14B)` (**Face SW**); `90°` perpendicular on the SE edge sit `Bazaar Management Office (B16)` & `Village Tea Stall (B17)` straddling the gateway (**Face NW toward the market courtyard & Village River**). Centered inside the plaza are **EXACTLY `3` tents (SW row: cyan, yellow, red) + `2` tents (NE row: blue, green) = `5` colorful canopies**.
  - **Construction Base (North Bank, `-24°` local frame):** Access road (`R02`) flares seamlessly into the open central work yard (`PL_CONST`). `Material Supply Depot (B06)` along the NW tin fence (**Faces SE**) sits `90°` perpendicular to `Tool & Plastering Shed (B08)` along the NE fence (**Faces SW**) and `Scrap Dealer Yard (B09)` in the SE corner (**Faces SW** into the yard, with **Twin Timber Jetties** extending south through a real dock gate into Village River). `Cement Mixers & Rebar Yard (B07)` anchors center-SW; `Bamboo Harvest Grove & Shed (B10)` sits outside the East tin fence (**Faces W**).
  - **Union Parishad Complex (South-Central, `-26°` local frame):** Enclosed by a red-brick wall (`F01A/B`) cleanly south-west of Main Brick Highway `R01`. Welcome Gate (`B04`) opens seamlessly into the flagpole plaza (`PL_UNION`). `Chairman's Office (B01)` along the NW wall (**Faces SE**) is `90°` perpendicular to `Govt Treasury Vault (B02)` along the NE wall (**Faces SW**) and the brick-walled `VIP Fish Pond (W05)` + `Pavilion (B03)` (**Faces NE**) along the SW wall.
  - **Union Health Clinic (East Bank, `-26°` local frame):** Whitewashed wall (`F04A/B`) cleanly south of Village River and north of `R10`. West Gate (`R11`) flares seamlessly into the Clinic open forecourt (`PL_CLINIC`). A true `90°` **L-Shaped `Clinic Main Building (B18)`** anchors the North corner (**Faces SE & SW**), `VIP Clinic Ward (B20)` sits along the East wing (**Faces SW**), `Medicine Storage Tent (B19)` sits along the West wall (**Faces NE**), and `Waiting Area, Syrup & Expense Board (B21)` sits along the SE wall (**Faces NW** toward Clinic Main).
  - **South & East Village Homesteads (`B25A–E`, `B26A–F`) & North Bank (`B27`):** Authentic Bangladeshi *bari* clusters oriented at `90°` facing inward around shared central yards (`PL_SHOME`, `PL_EHOME`), plus `North Bank Boatman's Hut (B27)` (**Faces S** toward the North Ferry Dock & Village River) alongside 3 NW terraced paddy fields (`P01`, `P02`, `P09`).
- **Seamless Road-to-Courtyard Plaza Flares:** Collector roads and all 6 courtyard plazas (`PL_HAAT`, `PL_CONST`, `PL_UNION`, `PL_CLINIC`, `PL_SHOME`, `PL_EHOME`) share unified dark road casings and identical surface fills so every road flares smoothly into its compound yard without squarish road end-caps or stray interior border lines.
- **Tactical Reference Grid:** Columns **`A–H`** (`47.5m` per column) × Rows **`1–8`** (`28.75m` per row).
- **GTA Vice City Cartographic Styling:** Inspired by Rockstar's official printed *Vice City Sights* poster map (retro pastel district parcels, luminous cerulean coastal water with pale yellow-sand beaches `#E8DFAC`, crisp pure-white black-outlined road network with seamlessly merged junctions & courtyard plazas, bold italic district banners) and official flat 2D Vice City in-game radar (neutral concrete-grey terrain, green woodland parks, white streets & yards, dark-slate architectural footprints, neon-pink radar border).
- **Traversal Timing Verification:** Walk `3.8 m/s`, Sprint `6.5 m/s`, Loaded Wheelbarrow `3.2 m/s`, Vintage Vespa Scooter `13.5 m/s`.

### All 6 OpenCV-Traced Water Bodies (`W01 – W06`) & 9 Agricultural Paddy Fields (`P01 – P09`)
| ID | Name | Type & Elevation | Exact Map Location (Grid & Godot `X, Z`) | Architectural Bank & Shoreline Treatment |
| :--- | :--- | :--- | :--- | :--- |
| **`W01`** | **Village River** | Navigable River (`Y = -2.2m`) | Enters West edge `(-160, -49..-32)` -> flows under angled Village Bridge `(-8, -21)` -> exits East edge `(+160, -33..-12)` | OpenCV-traced continuous curved shoreline with sandy mud banks, triple Vice City bathymetry depth contours, wooden jetties at Ferry Ghat (`B24`) & Scrap Yard (`B09`). |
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

Every single enclosure across the village is specified by exact **material, height, gameplay collision, and NPC Line-of-Sight (LOS) occlusion**:

| ID | Enclosure Name | Material & Visual Spec | Height | Blocks NPC LOS? | Gameplay & Stealth Function |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`F01`** | **Union Parishad Compound Wall** | Weathered **Red-Brick Masonry Wall** with cream concrete pillar caps & brick coping | `1.8m` | **YES (Full Cover)** | Surrounds Chairman's Office, Treasury Vault & VIP Fish Pond; main entry via Welcome Gate (`B04`), plus low rear drainage gap for sneaky Reporter infiltration! |
| **`F02`** | **Construction Depot Perimeter Fence** | Oxidized rusty **Corrugated Tin Sheets** bolted to timber posts | `2.0m` | **YES (Full Cover)** | Screens Material Supply Depot (`B06`) & Mixer Yard (`B07`) from road sightlines so workers & Wholesaler can dilute cement inside. |
| **`F03`** | **Pryable Loose Tin Fence Panel** | Loose rusted tin sheet with protruding iron nails at `(X=+60..+67, Z=-88)` | `2.0m` | **YES (Until Pried)** | **Interactive Break-In Point!** Constructor/Wholesaler equips Crowbar (`Hold E`, 3-zone Tension QTE) to pry open silent stealth tunnel straight to Bamboo Grove (`B10`)! |
| **`F04`** | **Scrap Dealer Yard Riverbank Fence** | **Timber Post & Split-Bamboo Rail Fence** | `1.3m` | Partial (Crouch hides) | Frames Scrap Dealer Yard (`B09`) facing Village River while leaving wooden barge jetties open. |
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
| `B03` | `3` | VIP Fish Pond Pavilion | ভিআইপি মাছের পুকুর | `(-8.1, +88.1)` | `7.0 × 5.0 × 3.8m` | `-116°` (**Faces NE**) | Visual Scenery Only (No Mission) |
| `B04` | `4` | Welcome Gate Arch & Plaza | স্বাগতম তোরণ ও নোটিশ বোর্ড | `(+21.5, +87.0)` | `9.5 × 4.0 × 5.2m` | `-26°` (**Faces SE**) | Politician Heat-Wipe Rally |
| `B05` | `5` | Village Bridge (4 Modular Sections) | নির্মাণাধীন কেন্দ্রীয় গ্রাম সেতু | `(-5.0, -26.0)` | `39.0 × 11.0 × 6.5m` | `-52°` (**Spans N–S**) | Cycle 1 Build (Starts Unbuilt!) / Finale |
| `B06` | `6` | Material Supply Depot | উপাদান সরবরাহ ডিপো | `(+71.5, -83.7)` | `20.0 × 9.5 × 4.8m` | `-24°` (**Faces SE**) | Constructor / Wholesaler |
| `B07` | `7` | Cement Mixers & Rebar Yard | সিমেন্ট মিক্সার ও রড ইয়ার্ড | `(+85.9, -56.2)` | `18.0 × 11.0 × 2.8m` | `-24°` (**Open Yard**) | Constructor |
| `B08` | `8` | Tool & Plastering Shed | সরঞ্জাম ও প্লাস্টারিং শেড | `(+109.0, -92.7)` | `15.0 × 8.5 × 4.0m` | `+66°` (**Faces SW**) | Constructor / Wholesaler |
| `B09` | `9` | Scrap Dealer Yard & Twin Jetties | ভাঙারি ইয়ার্ড | `(+118.6, -66.3)` | `13.0 × 8.5 × 4.2m` | `+66°` (**Faces SW**) | Wholesaler / Black Market |
| `B10` | `10` | Bamboo Harvest Grove & Shed | বাঁশ সংগ্রহ ও কাটিং শেড | `(+150.0, -74.0)` | `11.0 × 7.5 × 3.8m` | `+90°` (**Faces W**) | Constructor |
| `B11` | `11` | Wholesaler's Main Stall | মেসার্স ভাই ভাই আড়ত | `(-110.2, +9.3)` | `22.0 × 9.0 × 4.5m` | `-28°` (**Faces SE**) | Wholesaler |
| `B12` | `12` | Secret Backroom Shed | প্রবেশ নিষেধ | `(-131.3, +20.5)` | `11.0 × 7.5 × 3.8m` | `-28°` (**Faces SE**) | Wholesaler / Constructor |
| `B13` | `13` | Rice & Onion Warehouse | মেসার্স সততা চাল ও পেঁয়াজ ভাণ্ডার | `(-128.1, +41.5)` | `16.0 × 9.0 × 4.8m` | `-118°` (**Faces NE**) | Wholesaler |
| `B14A` | `14` | Wholesaler's Station | পাইকারি হিসাব ও আড়ত ঘর | `(-75.3, +8.9)` | `18.0 × 8.5 × 4.2m` | `+62°` (**Faces SW**) | Wholesaler |
| `B14B` | `15` | Weighing Station (Magnet Scale) | ওজন ও পরিমাপ কেন্দ্র | `(-66.3, +25.6)` | `10.0 × 7.5 × 3.8m` | `+62°` (**Faces SW**) | Wholesaler |
| `B15B` | `16` | Fish & Vegetable Shop | তাজা মাছ ও সবজি বাজার | `(-118.7, +59.2)` | `14.0 × 8.5 × 3.6m` | `-118°` (**Faces NE**) | Haat / Villagers |
| `B15T1–T5` | `16` | Haat Central Canopies (`3+2` Tents) | হাট বাজার তাঁবু (`৩+২`) | `(-110.6,+27.6)` to `(-89.4,+33.4)` | `6.5 × 5.5 × 3.0m` ea | `-118° / +62°` (**Aisle**) | Haat / Villagers |
| `B16` | `17` | Bazaar Management Office | হাট-বাজার পরিচালনা কমিটি | `(-97.7, +60.4)` | `12.0 × 7.5 × 4.0m` | `+152°` (**Faces NW**) | Chairman / Wholesaler |
| `B17` | `18` | Village Tea Stall (Gossip Hub) | গ্রাম চা-স্টল | `(-68.5, +44.9)` | `11.0 × 7.5 × 3.5m` | `+152°` (**Faces NW**) | Shared Gossip (`S03`) |
| `B18` | `19` | Clinic Main Building (L-Shaped) | গ্রাম ইউনিয়ন স্বাস্থ্য কেন্দ্র | `(+100.0, +11.8)` | `22.0 × 17.0 × 5.2m` | `-26°` (**Faces SE+SW**) | Showpiece & Cycle 3 Build |
| `B19` | `20` | Medicine Storage Tent / Shed | ঔষধ সংরক্ষণ শেড | `(+86.5, +25.0)` | `10.0 × 7.0 × 3.8m` | `-116°` (**Faces NE**) | Showpiece / Cycle 3 Clinic |
| `B20` | `21` | VIP Clinic Ward (Under Construction) | ভিআইপি ক্লিনিক ওয়ার্ড | `(+126.4, +11.1)` | `13.0 × 8.5 × 6.8m` | `+64°` (**Faces SW**) | Showpiece / Cycle 3 Clinic |
| `B21` | `22` | Waiting Area & Expense Board | রোগী অপেক্ষা ও খরচের বোর্ড | `(+115.5, +32.0)` | `16.0 × 7.5 × 3.6m` | `+154°` (**Faces NW**) | Showpiece / Cycle 3 Clinic |
| `B22` | `23` | Police Checkpost & Thana Jail (`হাজতখানা`) | পুলিশ চেকপোস্ট ও হাজতখানা | `(+22.0, +12.0)` | `8.5 × 6.0 × 3.6m` | `+12°` (**Faces S**) | Police Officer (Playable Role #4) |
| `B23` | `24` | Reporter Press Tent | প্রেস ও গণমাধ্যম বুথ | `(+2.0, +10.0)` | `9.0 × 6.5 × 3.5m` | `0°` (**Faces S**) | News Reporter (`S05`) |
| `B24` | `25` | Village Ferry Ghat (South & North Docks) | খেয়া ঘাট | `(-62.0, -23.0)` & `(-80.0, -52.0)` | `11.5 × 6.0 × 3.5m` | `+166°` (**Faces N**) | Shared River Transit |
| `B25A–E` | `26` | South Village Homesteads (`×5` Bari Lots) | দক্ষিণ পাড়া বাড়ি `১–৫` | `(-106,+80)` to `(-64,+106)` | `10.0 × 6.5 × 3.8m` ea | `90°` (**Inward Yard**) | Villagers / Worker `S02` |
| `B26A–F` | `27` | East Village Homesteads (`×6` Bari Lots) | পূর্ব পাড়া বাড়ি `১–৬` | `(+105,+67)` to `(+138,+109)` | `10.0 × 6.5 × 3.8m` ea | `90°` (**Inward Yard**) | Villagers / Clinic `S04` |
| `B27` | `28` | North Bank Boatman's Hut | উত্তর পাড় মাঝির ঘর | `(-104.0, -70.0)` | `8.5 × 6.0 × 3.6m` | `+10°` (**Faces S**) | Villagers / North Bank |

---

## 12.5 Vegetation, Roadside Props & Vespa Placement Schedule (Mapped 1:1 to Copied 3D Assets!)

The botanical matrix below records the original asset plan. See [Village landscape](village_landscape.md) for the current playable map, active meshes, planting counts and rebuild commands. The live map uses four lighter broadleaf models and leaves mango and Krishnachura out of the planting list.

### Botanical Placement Matrix (`assets/models_3d/vegetation/`)
| Vegetation Species | Exact Copied 3D Model Path | Count | Placement Zones on Map | Gameplay & Visual Role |
| :--- | :--- | :--- | :--- | :--- |
| **Mango Trees** | `assets/models_3d/vegetation/godot_ready/Mango_A.gltf` & `Mango_B.gltf` | `24` hero trees | Union Parishad courtyard, Village Tea Stall, Clinic lawn, Homestead yards, perimeter forests | Broad shady village canopies; trunks break NPC raycast LOS; dappled late-afternoon shadows. |
| **Krishnachura (Flame Trees)** | `assets/models_3d/vegetation/godot_ready/Krishnachura_A/B/C.gltf` | `14` avenue trees | Flanking Main Brick Road (`R01`), Welcome Gate (`B04`), Checkpost verge, Bridge ramps, Haat road | Iconic vivid burnt-orange/crimson blossoms acting as navigation landmarks against the warm peach-rose sky! |
| **Coconut Palms** | `assets/models_3d/vegetation/godot_ready/Coconut.gltf` | `33` palms | Strictly along dry North & South banks of Village River (`W01`), Ferry Ghat (`B24`), VIP Pond (`W04`), Market Pond (`W03`), NW/SE Ponds (`W02`,`W05`) | Defines authentic Bengal riverine silhouette on the horizon! |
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

1. `chairmans_office_concept.jpeg` (`2688×1512`) — Full environment view of 2-story red-brick & cream-plaster Union Parishad HQ with arched colonnade veranda, balcony, Bangladesh flagpole, bicycles, sign `"ইউনিয়ন পরিষদ কার্যালয় — চেয়ারম্যান কার্যালয়, গ্রাম ইউনিয়ন"`.
2. `chairmans_office_isolated.png` (`2688×1512`) — Clean studio-isolated model view of `B01` for exact Blender base geometry.
3. `chairmans_office_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B01`.
4. `govt_treasury_vault_concept.jpeg` (`2688×1512`) — Full environment view of single-story fortified red-brick Treasury Vault with green corrugated roof, heavy iron-barred vault door & guard stool, sign `"সরকারী কোষাগার — ট্রেজারি ভল্ট, গ্রাম ইউনিয়ন পরিষদ"`.
5. `govt_treasury_vault_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B02`.
6. `govt_treasury_vault_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B02`.
7. `vip_fish_pond_concept.jpeg` (`2688×1512`) — Environment view of Chairman's red-brick bordered ornamental pond (`W04`) + covered timber/tin lakeside pavilion (`B03`) with sign `"ভিআইপি মাছের পুকুর — চেয়ারম্যান সাহেবের প্রাইভেট পুকুর"`, steps, rowboat, and sub-floor laundering vault location. *(Note: isolated & turnaround views pending — see Section 13.5!)*

---

## 13.2 Zone 2 — Construction Base & Village Bridge (`assets/buildings_reference/construction_zone/`)

| Village Bridge (`B05` Isolated) | Material Supply Depot (`B06` Concept) | Tool & Plastering Shed (`B08` Concept) | Scrap Dealer Yard (`B09` Concept) | Bamboo Cutting Shed (`B10` Isolated) |
| :---: | :---: | :---: | :---: | :---: |
| ![Village Bridge](../assets/buildings_reference/construction_zone/village_bridge_isolated.png) | ![Material Depot](../assets/buildings_reference/construction_zone/material_supply_depot_concept.jpeg) | ![Tool Shed](../assets/buildings_reference/construction_zone/tool_and_plastering_shed_concept.jpeg) | ![Scrap Yard](../assets/buildings_reference/construction_zone/scrap_dealer_yard_concept.jpeg) | ![Bamboo Shed](../assets/buildings_reference/construction_zone/bamboo_harvest_shed_isolated.png) |

1. `village_bridge_isolated.png` (`2688×1512`) — Clean 3D model render of under-construction RCC bridge piers, protruding steel rebar rods, bamboo scaffolding, sign `"নির্মাণাধীন কেন্দ্রীয় গ্রাম সেতু — সেতু প্রকল্প, গ্রাম ইউনিয়ন"`.
2. `village_bridge_turnaround.png` (`2688×1512`) — 6-view orthographic blueprint of `B05` (split into 5 modular Godot sections `BR1–BR5`!).
3. `material_supply_depot_concept.jpeg` (`2688×1512`) — Environment concept of large corrugated tin warehouse on brick plinth with front steps, cement sacks, sign `"উপাদান সরবরাহ ডিপো"`.
4. `material_supply_depot_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B06` *(formerly misnamed `Construction\emptyVersion.png`)*.
5. `tool_and_plastering_shed_concept.jpeg` (`2688×1512`) — Environment view of open-front tin & brick shed with sign `"সরঞ্জাম ও প্লাস্টারিং শেড"`, tool shelves, grey paint buckets, workbench, wheelbarrow.
6. `tool_and_plastering_shed_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B08`.
7. `scrap_dealer_yard_concept.jpeg` (`2688×1512`) — Environment view of riverside open rusted-tin shed with sign `"ভাঙারি ইয়ার্ড — পুরাতন লোহা, রড ও ভাঙ্গারি ক্রয়-বিক্রয়"`, oil drums, scrap iron, workbench, docked riverboat.
8. `scrap_dealer_yard_isolated.png` (`2688×1512`) — Clean studio-isolated render of `B09`.
9. `bamboo_harvest_shed_isolated.png` (`2688×1512`) — Clean studio-isolated render of open timber/tin rack shed `"বাঁশ সংগ্রহ ও কাটিং শেড — গ্রাম ইউনিয়ন"` with stacked green bamboo poles & sawhorse.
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
  1. `clinic_main_building_concept.jpeg`, `clinic_main_building_isolated.png`, `clinic_main_building_turnaround.png` (`2688×1512`) — Complete trio for `"গ্রাম ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র"` (`B18`).
  2. `vip_clinic_ward_concept.jpeg`, `vip_clinic_ward_isolated.png`, `vip_clinic_ward_turnaround.png` (`2688×1512`) — Complete trio for under-construction 2-story brick & bamboo-scaffolded VIP Clinic Ward (`B20`).
  3. `waiting_area_and_syrup_tent_concept.jpeg`, `waiting_area_and_syrup_tent_isolated.png` (`2688×1512`) — Concept + isolated render of twin white tents (`B21`: `"রোগী অপেক্ষা এলাকা"`, `"নিবন্ধন ও টিকিট কাউন্টার"`, `"খাবার স্যালাইন ও সিরাপ পয়েন্ট"`, red syrup cooler jugs, and freestanding black **Clinic Expense Board**).
- **Village Landmarks (`assets/buildings_reference/village_landmarks/`):**
  1. `police_checkpost_isolated.png`, `police_checkpost_turnaround.png` (`2688×1512`) — Clean model + 6-view turnaround of blue-and-white striped `"পুলিশ চেকপোস্ট ও অডিট বুথ"` (`B22`) with boom barrier & STOP sign.
  2. `reporter_press_booth_isolated.png`, `reporter_press_booth_turnaround.png` (`2688×1512`) — Clean model + 6-view turnaround of bamboo-pole canvas `"প্রেস ও গণমাধ্যম বুথ"` (`B23`) with desk, chairs, mics, tripod.
  3. `ferry_ghat_concept.jpeg`, `ferry_ghat_isolated.png`, `ferry_ghat_turnaround.png` (`2688×1512`) — Complete trio for `"খেয়া ঘাট"` (`B24`) timber jetty, ticket booth, and traditional *nouka* ferry boat.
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

### 1. `DirectionalLight3D` (Sun Rig — Dynamic Over Each 4:30 Cycle)
| Parameter | Phase 1: Phone Opening (`0:00–0:20`) | Phase 2: Main Action (`0:20–3:50`) — *Core Dawson Oaks Look* | Phase 3: Sunset Vault Dash (`3:50–4:30`) |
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
   - On success: Shows celebratory toast *"Welcome to Village_Map_corruption! Check your email for your welcome message."* and transitions cleanly to **Match Lobby**!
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
  2. **Welcome / Thank You Email (Sent Immediately After Account Creation!)** — Subject: `Welcome to Corruption Simulator — Thank You for Creating Your Account!` — Body explicitly thanks the user: *"Hello [Username], thank you for creating your Corruption Simulator account with this email ([user_email_address])! Your account is verified and ready to enter Village_Map_corruption."*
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
        "- Village_Map_corruption Support Team"
    )
    return send_email_message(recipient_email_address, subject_line, body_text)


# Send the Thank You Welcome Email immediately after OTP verification succeeds
def send_account_created_welcome_email(recipient_email_address, chosen_username):
    subject_line = "Welcome to Corruption Simulator - Account Created!"
    body_text = (
        "Hello " + chosen_username + ",\n\n"
        "Thank you for creating a Corruption Simulator account with this email ("
        + recipient_email_address + ")!\n\n"
        "Your account is now verified and active. Sign in anytime to join the village.\n\n"
        "- Village_Map_corruption Support Team"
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
        "- Village_Map_corruption Support Team"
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

-- 5. Match Master Record (15-Minute Single-Village Matches: PRIVATE_ROOM or PUBLIC_RANDOM)
CREATE TABLE GAME_MATCH (
    match_id       INT AUTO_INCREMENT PRIMARY KEY,
    join_code      VARCHAR(10) NOT NULL UNIQUE,
    mode           VARCHAR(20) NOT NULL CHECK (mode IN ('PRIVATE_ROOM', 'PUBLIC_RANDOM')),
    status         VARCHAR(20) NOT NULL CHECK (status IN ('LOBBY', 'IN_PROGRESS', 'FINISHED', 'ABORTED')),
    treasury_total BIGINT      NOT NULL DEFAULT 158000,
    started_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 6. Team Weak Entity (team_no=1: 3-Player Corruption Syndicate Quota Vault; team_no=2: 2 Village Authorities)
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
    map_name     VARCHAR(60) NOT NULL DEFAULT 'Village_Map_corruption',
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

-- Seed the 5 Canonical Village Edition Roles (ZERO schema change — Row #4 renamed to Police Officer!)
INSERT INTO ROLE (role_name, type, special_power) VALUES
('Politician (Chairman)',    'Syndicate', '20s Ministry bKash Skim, B02 Fake Vouchers, B16 Bazaar Tax, B04 Heat-Wipe Rally & Dalal Ping'),
('Construction Worker',      'Syndicate', 'Unspent Work Fund Profit, 4-Stage Modular Bridge/Road/Clinic, Middleman Bamboo & 6s Cart Tarp'),
('Wholesaler',               'Syndicate', 'Haat Magnet Scam, Contractor Bamboo Rotation, Shop Buyouts (Starves Police Chanda) & [T] Leak Snap'),
('Police Officer (Thana OC)','Authority', 'Personal Quota, NPC Chanda, Heat>=40 Arrest & Thana Jail, Gush Bribes & 10s Service Pistol Chase'),
('News Reporter',            'Authority', 'Red-Outlined Photo Snap, Paid 500 BDT Ferry, Breaking News Heat Spikes & 2x Police Double-Bust');
```

---

## 16.3 Five-Checkpoint RAM-to-SQL Synchronization Strategy
**Golden Performance Rule:** NEVER call MySQL inside Godot's `60 FPS` `_process()` or `_physics_process()`. Keep movement, `10 s` pistol chase timers, `2.2–3.5 s` NPC look-away cycles, red-outline shaders, shop ownership, `4.5 s` boat rides, and `25–55 s` jail timers strictly in **Godot Server RAM**, and POST asynchronously to Python Flask ONLY at these **5 checkpoints**:

| Checkpoint | Trigger Timing | Simple Raw SQL Operation Inside Python Flask (`mysql-connector-python`, NO ORM) |
| :--- | :--- | :--- |
| **1. Auth & Lobby** | Player signs up / logs in / creates or joins room | `SELECT` on `USER`/`PLAYER`/`PLAYER_MODERATION`; `INSERT` into `GAME_MATCH` (`PRIVATE_ROOM`/`PUBLIC_RANDOM`), 2× `TEAM`, `JOINS`. |
| **2. Cycle Start** | `0:00`, `4:30`, `9:00` (Cycles 1, 2, 3 begin) | `INSERT` into `PROJECT` (`budget` = grant/quota) & `ROUND` (`daily_event`); `INSERT` 5 rows into `PLAYS` carrying prior state. |
| **3. Major Action (Async)** | bKash Skim, Middleman Bamboo, Magnet Scam, Shop Buyout, `চাঁদা`, `ঘুষ`, Arrest/10s Shot, Red-Outline Photo, Leak Snap | Async non-blocking HTTP POST -> `SELECT COUNT(*)` Repeat-Offender check + `UPDATE PLAYS` + `INSERT` 1 row into `ACTS` (+ `NOTIFICATION` on alerts). |
| **4. Cycle End** | `4:30`, `9:00`, `13:30` (Quota bell locks Cycle) | `UPDATE` `PLAYS` (`pocket_cash`, `hidden_cash`, `heat`, `expose_meter`) & `TEAM.vault_cash`; check Quota met (`45k/52k/75k`)! |
| **5. Match Finale** | `13:30–15:00` (After Cargo Truck Bridge Test) | `UPDATE` `ROUND.outcome`, `JOINS` (`final_score`, `final_rank`), and `GAME_MATCH.status = 'FINISHED'`. |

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

-- Query 6: Repeat-Offender Escalation Count (1st / 2nd / 3rd+ Catch in Same Match!)
SELECT COUNT(action_log.act_id) AS prior_catches_count
FROM ACTS AS action_log
WHERE action_log.target_id = %s
  AND action_log.match_id = %s
  AND action_log.action_type IN ('REPORTER_PHOTO_BUST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST')
  AND action_log.success = TRUE;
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
1. **Overview & Live Matches Panel:** Total registered users, email-verified percentage, active matches count, `PRIVATE_ROOM` vs. `PUBLIC_RANDOM` split, current Cycle/Phase clock (`0:00–15:00`), and one-click **Abort Match** button.
2. **All-Users & Everyone Directory (Staff Visibility Hub):** Searchable table showing **EVERY registered user** (`user_id`, `username`, `display_name`, `email`, `Verified ✓/✗`, `Account Status: Active/Warned/Banned`, `Matches Played`, `Total Wins`, `Last Role`, `Current Heat`). Clicking any player opens their **Full Player Dossier** (match history, per-cycle cash/heat progression, recent scam actions, moderation log, and instant **Warn / Ban / Unban / Note** form!).
3. **Top Players & All-Time Leaderboard:** Ranked career table by `total_wins`, `matches_played`, win percentage, and total `final_score`.
4. **Role Win-Rate Balance Analytics:** Visual bar chart comparing win percentages across all 5 roles (`Politician`, `Construction Worker`, `Wholesaler`, `Police Officer`, `News Reporter`) to spot imbalance quickly.
5. **Most-Used Scams & Economy Report:** Ranked breakdown of every action (`CONTRACT_BKASH`, `BUY_BAMBOO_MIDDLEMAN`, `MAGNET_SCALE_SCAM`, `BUY_HAAT_STALL`, `POLICE_STALL_CHANDA`, `POLICE_GUSH_BRIBE`, `POLICE_SHOOT_ARREST`, `REPORTER_PHOTO_BUST`, `POLICE_LEAK_BUST`, etc.) showing attempts, success count, total Taka moved, and average Heat change.
6. **Raids, Arrests & Repeat-Offender Trail:** Filterable real-time feed of all Police Jail arrests, `10 s` pistol chase captures, `ঘুষ` double-busts, Reporter Breaking News busts, and Repeat-Offender escalations.
7. **Role, Event & Staff Settings (`GAME_ADMIN` / `SUPER_ADMIN`):** Clean CRUD forms for `ROLE` rows, toggling Daily Events, adjusting Grant/Quota bounds, and managing `ADMIN` tiers.

## 17.4 Complete Python Flask REST API Endpoint Map

| Group | Method & Route | Caller | Purpose |
| :--- | :--- | :--- | :--- |
| **Auth** | `POST /api/auth/register-request-otp` | Godot Login UI | Validates username/email/password, creates 6-digit OTP, emails OTP via SMTP. |
| **Auth** | `POST /api/auth/register-verify-otp` | Godot OTP UI | Verifies 6-digit OTP -> creates `USER` + `PLAYER` -> emails **Thank You Welcome Email** -> returns session token. |
| **Auth** | `POST /api/auth/login` | Godot / Admin Web | Verifies credentials, `is_email_verified`, and ban status -> returns token & `is_admin` flag. |
| **Auth** | `POST /api/auth/forgot-password-request` | Godot Forgot UI | Generates & emails 6-digit Password Reset OTP. |
| **Auth** | `POST /api/auth/forgot-password-confirm` | Godot Reset UI | Verifies Reset OTP -> updates password hash -> clears old sessions -> sends confirmation email. |
| **Auth** | `POST /api/auth/logout` | Godot / Admin Web | Deletes active session token. |
| **Game** | `POST /api/game/lobby/create` & `/join` | Godot Lobby UI | Creates/joins `PRIVATE_ROOM` or `PUBLIC_RANDOM` room with unique `join_code` (up to 5 seats). |
| **Game** | `POST /api/game/match/day-start` | Godot Match Host | Inserts `PROJECT`, `ROUND`, and initial `PLAYS` rows at `0:00`, `4:30`, `9:00`. |
| **Game** | `POST /api/game/match/log-action` | Godot Match Host | Asynchronously logs bKash skims, Middleman Bamboo, Magnet scams, `চাঁদা`, `ঘুষ`, arrests, 10 s shots & photo busts into `ACTS` (with Repeat-Offender `COUNT(*)` check!). |
| **Game** | `POST /api/game/match/day-end` | Godot Match Host | Updates `PLAYS` & `TEAM.vault_cash` at each `4:30` Cycle bell & checks Quota. |
| **Game** | `POST /api/game/match/finish` | Godot Match Host | Saves Cargo Truck Bridge Test outcome, final `JOINS` scores/ranks, and marks `GAME_MATCH.status = 'FINISHED'`. |
| **Game** | `GET /api/game/leaderboard` & `/profile` | Godot Lobby UI | Returns clean player stats, titles, notifications & rankings (strictly abstracted JSON!). |
| **Admin** | `GET /admin` | Staff Browser | Serves standalone HTML/CSS/JS Admin & Moderator Console. |
| **Admin** | `GET /api/admin/overview` | Staff Browser | Live matches, KPIs, `PRIVATE_ROOM` vs `PUBLIC_RANDOM` stats. |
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
| **4** | **Lobby & Match Management** | Join-code single-village rooms (`PRIVATE_ROOM` with friends, `PUBLIC_RANDOM` online, plus auto-scaled 1–4P practice) mapping `team_no=1` Syndicate (3P) & `team_no=2` Village Authorities (2P). | `GAME_MATCH`, `TEAM`, `JOINS` |
| **5** | **Role Management** | 5 canonical Village Edition roles seeded cleanly (`Politician`, `Construction Worker`, `Wholesaler`, **`Police Officer (Thana OC)`**, `News Reporter`) + Admin CRUD extensibility. | `ROLE`, `PLAYS` |
| **6** | **15-Minute Quota Cycle & State Tracking** | **3 Quota Cycles × `4:30` + `1:30` Finale = EXACTLY `15:00` min** (`Bridge B05 → Road → Clinic B18`) tracking Pocket Cash, Hidden Cash, Heat & Evidence Points per cycle. | `ROUND`, `PROJECT`, `PLAYS` |
| **7** | **Corruption Action Management** | All circular-economy actions across Politician, Contractor, Wholesaler, Police Officer & Reporter logged cleanly into `ACTS`. | `ACTS` |
| **8** | **Heat, Police Arrests, 10 s Pistol Chase & Repeat Offenders** | `Heat ≥ 40` legal arrest gating, `25/40/55 s` Thana Jail (`হাজতখানা`), `10.0 s` Service Revolver flee chase (`3 hits` = Downed → Jail), `2×` Police Double-Busts, and SQL `COUNT(*)` Repeat-Offender escalation (`1st / 2nd / 3rd+`). | `PLAYS.heat`, `ACTS` |
| **9** | **Vault Laundering & Hidden Stashes** | Physical Pocket Cash -> `4.0 s` Hidden Stash banking (`S01–S05`) or **Syndicate Quota Vault (`TEAM.vault_cash`, `-10%` off-book laundering fee)** powering Quotas (`45k/52k/75k`). *(No `B03` VIP Pond mission.)* | `PLAYS.hidden_cash`, `TEAM.vault_cash` |
| **10** | **Player Interaction & Betrayals** | Opening `20 s` bKash skims, Middleman Bamboo rotation (`Contractor → Wholesaler`), `B16` Bazaar Tax (`Wholesaler → Politician`), Police `ঘুষ` bribes, and Wholesaler's `[T]` Red-Outlined Leak Photo against corrupt Police! | `ACTS (initiator_id, target_id)` |
| **11** | **Random Cycle Events** | 6 non-repeating Daily Bulletin events rolled each Cycle (Calm Morning, Haat Monsoon, Onion Shortage, Surprise Audit, Ministerial Visit, Festival Day). | `ROUND.daily_event` |
| **12** | **Cargo Truck Finale, Scoring & Clean Leaderboard** | 4-Stage Bridge Cargo Truck Test (`≥ 60%` `+15%` bonus vs `< 60%` collapse `-25%` fine) + `final_score` / `final_rank` + Clean Scoreboard & All-Time Leaderboard (no heavy newspaper UI!). | `JOINS`, `PLAYER`, `TEAM`, `ROUND.outcome` |
| **13** | **Notifications** | In-game HUD toast banners & database alerts for lobby invites, morning radio hints, raids, busts, and staff warnings. | `NOTIFICATION` + Godot RPC |
| **14** | **GTA Vice City Architectural Map + Copied 3D Assets** | `320m×220m` PNG/SVG/HTML/JSON architectural map + Vice City HUD minimap + copied Vegetation, Roadside Props & self-contained Vespa glTF! | `maps/*`, `assets/models_3d/*` |
| **15** | **Dawson Oaks Lighting & Color Grading** | Verified 3-video photometric palette + exact Godot 4 `WorldEnvironment`, sun curves, and 35mm grain/rose-grade post-process shader. | `assets/color_grading_reference/*` |
| **16** | **Beginner Coding Style, MySQL-Only (No ORM) & Strict Abstraction** | Full descriptive variable names, comments on everything, simple Flask + Godot + **raw MySQL via `mysql-connector-python` (STRICTLY NO ORM!)**, flat simple SQL, ZERO SQL/schema exposed in UI! | `docs/coding_style_guide.md` |

---

## 18.2 Fast-Track Production & Visual Fix Roadmap (Pre-Sunday Submission Plan)

1. **Step 1 — Documentation Lock (Complete):** Master Doc v4.0, `PROJECT_FEATURES.md`, and `TEAM_WORK_SPLIT.md` aligned 100% with **0 schema/ER changes**.
2. **Step 2 — Phase 1 Fast Visual & Map Cleanups (`godot_client/`):**
   - Replace non-seamless `b01_plinth_concrete_albedo.png` floor seam across `B14A`, `B14B`, `B01`, etc.
   - Tighten Haat perimeter buildings (`B11`, `B13`, `B14A`, `B14B`, `B15B`, `B16`, `B17`) inward around `B15T1–T5` + re-bake `meadow_field.res` so zero grass pokes through plinths.
   - Remove legacy cargo rickshaw vans (`B11`, `B13`, `B14A`), remove ugly hurricane lanterns (`B14A`), remove white plastic chairs (`B16`, `B17`), detach `B14B` horseshoe magnet into standalone `weigh_scale_magnet.glb`, fix `B14A` diagonal tin light leak, and add lightweight vertex-wave wind shader to flags (`B01`, `B04`, `B16`).
3. **Step 3 — Phase 2 Essential 3D Remodels (Live Blender, 1-by-1, Kathamo-First):**
   - Remodel `B11` Aroth (proper Sal `Kathamo` + curved `76.2 mm` Dheu Tin) & remodel `B18` Health Clinic Main Building & Pharmacy.
   - Build compact **Thana Lockup Jail (`হাজতখানা`)** beside `B22` Police Checkpost.
   - Split `B05` Bridge into **4 modular animated buildable sections** (starts unbuilt!) + simple Cargo Truck prop.
   - Create 1 clean reusable stylized villager mesh (5 colored role outfits) + lightweight 1st-person props (Smartphone, Pushcart Clean/Corrupt, Detached Magnet, Service Revolver, DSLR Camera).
4. **Step 4 — Raw MySQL 8 Backend (`backend/`, `mysql-connector-python`, ZERO ORM):**
   - Freeze `backend/schema_setup.sql` (exact 11 core 3NF tables + 3 support tables) and build Maruf's 7 features (`#4, #6–#11`) in parallel with Abrar's 6 features (`#1–#3, #5, #12–#13`).
5. **Step 5 — Simple Modular Godot Gameplay & Lobby (`godot_client/`):**
   - Wire Login/OTP/Lobby (`PRIVATE_ROOM`, `PUBLIC_RANDOM`, 1–4P auto-scaled practice) + `15:00` master clock (`3 Cycles × 4:30 + 1:30` Finale), opening `20 s` phone flow, all 5 roles, `10 s` Police pistol chase, Red-Outlined Photo snaps, Truck Bridge Test, and Clean Scoreboard!
6. **Step 6 — End-to-End CSE370 Viva QA (Optional Polish If Extra Time):**
   - Verify ZERO SQL/table text in Godot UI, clean commented code, live Web Admin Console sync, and (only if extra time remains) reworked Cargo Van & extra taste-checked trees.
