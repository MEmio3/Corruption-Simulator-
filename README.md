# Corruption Simulator: Village Edition

> **CSE370 Database Systems & Multiplayer Game Rebuild**
> **Stack:** Godot 4 (`GDScript`) + Python `Flask` Backend + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM!)** + Standalone Web Admin Console + SMTP Email OTP Verification

---

## Start Here (Master Bible & CSE370 Database Feature Split)

- **[TEAM_WORK_SPLIT.md](docs/TEAM_WORK_SPLIT.md)** — Exact **12-Feature CSE370 Database Split** (6 Core Match/Economy DB Features for **Maruf (`MEmio3`)** + 6 Auth/OTP/Moderation/Analytics DB Features for **Abrar**), strict zero-conflict file boundaries, and branch map (`main`, `legacy-main-v1`, `feature-maruf-game`, `feature-abrar-db-backend`).
- **[CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md](docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)** — Complete, exhaustive top-to-bottom Game Design, Asset Catalog, 15-Minute Pacing, Role Mechanics, Email OTP Auth, Flask Admin Dashboard, 3NF SQL Schema, Dawson Oaks Color Grading, and Godot Architecture Bible.
- **[coding_style_guide.md](docs/coding_style_guide.md)** — Beginner-friendly coding standards, full descriptive variable naming rules, mandatory commenting rules, simple SQL conventions, and strict database abstraction rules.

---

## Current Build Progress (`main`)

- **3D World & Core Match/Economy SQL (Maruf — DB Features `F1–F6`):** `380m × 230m` 3D map ([Village_Map_corruption.tscn](godot_client/scenes/Village_Map_corruption.tscn)) with POM roads & courtyards, animated river + 5 ponds + shoreline reeds/stones, 3-ring dense short grass, clean vine-free forest canopy, Dawson Oaks lighting/color grading, and **Building #1 (`Village Homestead` — Hybrid 9,668 tris)** deployed across all 11 South & East Bari pads; owns 3NF DDL (`schema_setup.sql`) + Lobby/Match/Action/Scoring SQL.
- **Auth/OTP, RBAC, Moderation & Analytics SQL (Abrar — DB Features `A1–A6`):** Ready to branch from `main` onto `feature-abrar-db-backend` for atomic Email OTP Signup/Welcome/Forgot-Password SQL, RBAC `LEFT JOIN` Login/Ban check, All-Users `LEFT JOIN` Directory + Transactional Warn/Ban/Unban, Multi-Table `JOIN` + `GROUP BY` Role/Scam/Raid Analytics, and Live Match Abort / Role CRUD.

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
