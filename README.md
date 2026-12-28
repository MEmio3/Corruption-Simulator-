# Corruption Simulator: Village Edition (Nadia Union — River Ichamati)

> **CSE370 Database Systems & Multiplayer Game Rebuild**
> **Stack:** Godot 4 (`GDScript`) + Python `Flask` Backend + **MySQL 8.x ONLY (`mysql-connector-python`, STRICTLY NO ORM!)** + Standalone Web Admin Console + SMTP Email OTP Verification

---

## Start Here (Master Bible & Team Split)

- **[TEAM_WORK_SPLIT.md](docs/TEAM_WORK_SPLIT.md)** — Exact **Maruf (`MEmio3`) vs. Abrar** work split, zero-conflict folder ownership, branch map (`main`, `legacy-main-v1`, `feature-maruf-game`, `feature-abrar-backend`), and shared REST API integration checkpoints.
- **[CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md](docs/CORRUPTION_SIMULATOR_MASTER_DOCUMENTATION.md)** — Complete, exhaustive top-to-bottom Game Design, Asset Catalog, 15-Minute Pacing, Role Mechanics, Email OTP Auth, Flask Admin Dashboard, 3NF SQL Schema, Dawson Oaks Color Grading, and Godot Architecture Bible.
- **[coding_style_guide.md](docs/coding_style_guide.md)** — Beginner-friendly coding standards, full descriptive variable naming rules, mandatory commenting rules, simple SQL conventions, and strict database abstraction rules.

---

## Current Build Progress (`main`)

- **Game World & Core Game SQL (`godot_client/` + Core Match SQL — Maruf):** `380m × 230m` Nadia Union 3D Village Map (`Village_Map_corruption.tscn`), POM roads & courtyards, River Ichamati + 5 ponds + shoreline reeds/stones, 3-ring dense short grass, clean vine-free village canopy, Dawson Oaks lighting/color grading, and **Building #1 (`Village Homestead` — Hybrid 9,668 tris)** deployed across all 11 South & East Bari residential pads with runtime veranda collisions.
- **Auth/OTP, Web Admin Console & Analytics SQL (`backend/` — Abrar):** Ready for Milestones `A1`–`A4` (Flask + MySQL 8 connection setup, 6-digit SMTP Email OTP + Welcome Email + Forgot Password, 7-module Standalone Web Admin Console at `/admin`, Moderation & Analytics SQL, and API smoke tests).

---

## Interactive & Architectural Maps (`maps/`)

- **[Master Architectural Top-Down Map (PNG)](maps/river_ichamati_master_architectural_map.png)** — True 90° orthographic **GTA Vice City-styled** architectural masterplan of Nadia Union (`380m × 230m`, both North & South banks of River Ichamati) with exact 90° compound orientations, front-door/shopfront facing arrows, `3+2 = 5` central Haat tents, seamless road-to-courtyard plaza flares, and SAT mathematically verified **ZERO collisions** across all `42` structures!
- **[In-Game Vice City Flat HUD Radar (PNG)](maps/river_ichamati_minimap_vice_city.png)** — Authentic GTA Vice City flat 2D radar (cerulean water, neutral concrete-grey terrain, seamless white black-outlined roads & open courtyard plazas, dark-slate architectural footprints, neon-pink frame).
- **[Interactive Architectural Map Viewer (HTML)](maps/river_ichamati_interactive_map.html)** — Offline interactive browser viewer with layer toggles, front-facing direction arrows, click-to-inspect exact Godot `(X, Z)` coordinates for all `42` structures (`Pins 1–28`), and Original AI Map opacity toggle.
- **[Master Architectural Map (SVG Vector)](maps/river_ichamati_master_architectural_map.svg)** & **[Godot Coordinate Blueprint (JSON)](maps/map_blueprint_coordinates.json)** — Scalable vector blueprint and machine-readable Godot 4 level loader (including exact `rot` and `facing_direction` per building).
- **[OpenCV 1:1 Trace Overlay (PNG)](maps/river_ichamati_trace_overlay.png)** & **[Original AI Concept Map (JPEG)](maps/river_ichamati_ai_concept_map.jpeg)** — Original reference artwork and topology trace.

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
