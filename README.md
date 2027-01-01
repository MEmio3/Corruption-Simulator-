# Corruption Simulator: Village Edition

> **CSE370 Database Systems & Multiplayer Game Rebuild**
> **Stack:** Godot 4 (`GDScript`) + Python `Flask` Backend + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM!)** + Standalone Web Admin Console + SMTP Email OTP Verification

---

## Start Here (Official Features, Master Bible & CSE370 Split)

- **[PROJECT_FEATURES.md](docs/PROJECT_FEATURES.md)** — **Updated Official 13 CSE370 Database Features** for the rebuilt 5-Role / 15-Minute Village Edition (replaces the outdated 12-role prototype PDF, detailing every MySQL table, `JOIN`, `GROUP BY`/`HAVING`, subquery, and atomic transaction!).
- **[TEAM_WORK_SPLIT.md](docs/TEAM_WORK_SPLIT.md)** — Exact 1-to-1 team split across all 13 features (**7 Core In-Game SQL Features `#4, #6–#11`** for **Maruf (`MEmio3`)** + **6 Account/Admin/Profile/Role/Scoring/Notification SQL Features `#1–#3, #5, #12–#13`** for **Abrar**), strict zero-conflict file boundaries, and branch map (`main`, `legacy-main-v1`, `feature-maruf-game`, `feature-abrar-db-backend`).
- **[CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md](docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)** — Complete, exhaustive top-to-bottom Game Design, Asset Catalog, 15-Minute Pacing, Role Mechanics, Email OTP Auth, Flask Admin Dashboard, 3NF SQL Schema, Dawson Oaks Color Grading, and Godot Architecture Bible.
- **[coding_style_guide.md](docs/coding_style_guide.md)** — Beginner-friendly coding standards, full descriptive variable naming rules, mandatory commenting rules, simple SQL conventions, and strict database abstraction rules.

---

## Current Build Progress (`main`)

- **3D World & Core Gameplay SQL (Maruf — Official Features `#4, #6–#11`):** `380m × 230m` 3D map ([Village_Map_corruption.tscn](godot_client/scenes/Village_Map_corruption.tscn)) with [raised concrete paving, damaged verges, tin fences, windblown grass and village planting](docs/village_landscape.md), an animated river, 5 ponds, shoreline reeds and stones, Dawson Oaks lighting and **Building #1 (`Village Homestead` — Hybrid 9,668 tris)** deployed across all 11 South & East Bari pads; owns prerequisite DDL (`schema_setup.sql`) + Features `#4` Lobby/Match, `#6` Round Tracking, `#7` Corruption Actions, `#8` Heat/Raids/Arrests, `#9` Laundering/Stashes, `#10` Backstabbing, and `#11` Random Events.
- **Auth/OTP, Admin Analytics, Profiles, Roles, Scoring & Notifications SQL (Abrar — Official Features `#1–#3, #5, #12–#13`):** Ready to branch from `main` onto `feature-abrar-db-backend` for `#1` Login/OTP/Forgot Password, `#2` Admin Dashboard & Multi-Table Reports, `#3` Player Profile Management, `#5` Role Management, `#12` Scoring & All-Time Leaderboard, and `#13` Notifications.

---

## Interactive & Architectural Maps (`maps/`)

- **[Master Architectural Top-Down Map (PNG)](maps/village_master_architectural_map.png)** — True 90° orthographic **GTA Vice City-styled** architectural masterplan of the village (`380m × 230m`, both North & South banks of Village River) with exact 90° compound orientations, front-door/shopfront facing arrows, `3+2 = 5` central Haat tents, seamless road-to-courtyard plaza flares, and SAT mathematically verified **ZERO collisions** across all `42` structures!
- **[In-Game Vice City Flat HUD Radar (PNG)](maps/village_minimap_vice_city.png)** — Authentic GTA Vice City flat 2D radar (cerulean water, neutral concrete-grey terrain, seamless white black-outlined roads & open courtyard plazas, dark-slate architectural footprints, neon-pink frame).
- **[Interactive Architectural Map Viewer (HTML)](maps/village_interactive_map.html)** — Offline interactive browser viewer with layer toggles, front-facing direction arrows, click-to-inspect exact Godot `(X, Z)` coordinates for all `42` structures (`Pins 1–28`), and Original AI Map opacity toggle.
- **[Master Architectural Map (SVG Vector)](maps/village_master_architectural_map.svg)** & **[Godot Coordinate Blueprint (JSON)](maps/map_blueprint_coordinates.json)** — Scalable vector blueprint and machine-readable Godot 4 level loader (including exact `rot` and `facing_direction` per building).
- **[OpenCV 1:1 Trace Overlay (PNG)](maps/village_trace_overlay.png)** & **[Original AI Concept Map (JPEG)](maps/village_ai_concept_map.jpeg)** — Original reference artwork and topology trace.

---

## Clean Workspace Directory Structure

```text
E:\0_correption_redo\
├── README.md
├── godot_client\                                      <- Godot 4.7 3D Village Map (POM roads, terrain, grass, Dawson Oaks lighting, ground markers)
├── docs\
│   ├── CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md   <- Master Bible (Parts I–XVIII)
│   ├── coding_style_guide.md                          <- Coding rules & strict abstraction
│   ├── schemas\                                       <- EER, Initial Schema, 3NF Schema (.png + .drawio.xml)
│   └── source_pdfs\                                   <- Original archived PDFs & DOCX (01–08)
├── maps\                                              <- Architectural PNG/SVG, HUD Minimap, Interactive HTML, JSON, AI Concept
└── assets\
    ├── characters\                                    <- Base Head + All 5 Playable Role Turnarounds (incl. Reporter) + Construction Worker .blend
    ├── buildings_reference\                           <- All 64 building concept/isolated/turnaround sheets grouped by 5 village zones
    ├── models_3d\
    │   ├── vegetation\                                <- Godot-ready BD trees (Mango, Krishnachura, Coconut, Betel, Verge) + 16 raw packs
    │   ├── roadside_props\                            <- Godot-ready Rickshaw, TubeWell, Bicycle, NoticeFrame, Posters + 3 raw packs
    │   └── vehicles\vespa_scooter\                    <- Self-contained Godot glTF Vespa Scooter + raw OBJ + 7z archive
    ├── ui_login_reference\                            <- Original praised Login/Signup art, LilitaOne font & Glint/Shine shaders
    └── color_grading_reference\                       <- Dawson Oaks Trailer Park reference frames + generated RGB/HEX Palette Card
```
