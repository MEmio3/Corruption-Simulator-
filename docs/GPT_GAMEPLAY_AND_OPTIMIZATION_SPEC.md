# Corruption Simulator: Village Edition — Master Gameplay, Animation & Optimization Spec (For ChatGPT / Codex)

> **HOW TO USE THIS FILE (READ FIRST — STRICT TOKEN RULES):**
> 1. **Follow this specification strictly.** Do not redesign features, do not invent extra roles, do not add bloat UI, and do not rewrite systems that already work.
> 2. **PRIORITY ORDER:** Build **PHASE 1 (Core Gameplay + Essential Animations)** completely first. **PHASE 2 (FPS & Shadow Optimization)** is strictly **OPTIONAL / LATER** — do not spend tokens on Phase 2 until Phase 1 is playable end-to-end.
> 3. **DO NOT MODIFY:** `backend/schema_setup.sql` (14-table 3NF MySQL schema is frozen), `MainMenu.tscn`, `LobbyStage3D.tscn`, `PlayerProfile.tscn`, `village_ferry_system.gd`, building models, or fixed building staircases.
> 4. **NO ORM / NO DB JARGON IN UI:** All backend calls go through the already-built methods on `GameSession.api_client` (`godot_client/scripts/backend_api_client.gd`) talking to Flask (`127.0.0.1:5000`). Never display SQL table names, URLs, IP boxes, or raw error codes inside Godot UI.
> 5. **CLEAN VISUALS ONLY:** Never use giant wall-of-text HUDs, emojis, bright plastic orange cones, or untextured boxes. Keep UI minimal, icon/badge-driven, and tactile.

---

## 1. Existing Repo Hooks You MUST Reuse (Do Not Rebuild)

All of these already exist and work with zero errors in `e:\0_correption_redo`:

- **Main 3D World Scene:** `godot_client/scenes/Village_Map_corruption.tscn`
- **Player First-Person Controller:** `godot_client/scripts/first_person_test_controller.gd` (already computes `in_water_submersion`, `WATER_SWIM_START_DEPTH`, `water_zones`).
- **Buildings & Key Landmarks** (`godot_client/scripts/village_buildings_loader.gd`):
  - `VillageBridge_B05` — **5 modular spans** (`BR1` South Ramp, `BR2`, `BR3`, `BR4` Elevated River Spans, `BR5` North Ramp) + matching colliders (`BR1_SouthRampCollider`, `BR5_NorthRampCollider`, main river roadway deck).
  - `MaterialSupplyDepot_B06` — Legit Steel Rod & Road Material pickup (North Bank).
  - `BambooHarvestShed_B10` — Cheap Corrupt Bamboo pickup (North Bank).
  - `WeighingStation_B14B` — Wholesaler market weighing counter.
  - `UnionParishad_B01` & `GovtTreasuryVault_B02` — Chairman's office, flagpole, & Syndicate Vault.
  - `PoliceCheckpost_B22` & `ThanaLockupJail_B22B` — Police station & Lockup Jail (already has `animate_thana_jail_gate(jail_root, open_gate)`!).
  - `ReporterPressBooth_B23` — News Reporter spawn & press base.
  - `VillageFerryGhat_B24` & `NorthBankBoatmanHut_B27` — Working 2-boat `500 BDT` ferry (`village_ferry_system.gd`).
  - `Roadworks_*` — Textured timber sawhorses & brick pallets (`village_roadworks.gd`, `materials/village_roadworks.tres`).
- **Characters & Built-In Animations** (`godot_client/models/characters/*.glb` & `godot_client/scripts/clay_character_animator.gd`):
  - Models: `Builder.glb`, `Chairman.glb`, **`Police.glb` (NOTE: we are reusing the Clinic/Doctor clay character model as the Police Officer — keep and use `Police.glb` as-is, do NOT build a new Police model!)**, `Reporter.glb`, `Wholesaler.glb`, `Villager01.glb`..`Villager03.glb`.
  - Clips already present: `Idle`, `Walk`, `Run`, `Push`, `Sidestep`, `Glance`, `Flinch`, `Ragdoll` (supports forward fall AND reverse ragdoll get-up).
  - Head tracking helper already present: `ClayHeadLookModifier` (`set_head_look_angles(yaw_rad, pitch_rad)`).
  - Universal jail transfer helper already present in `godot_client/scripts/village_market_villagers.gd`: `arrest_character_to_jail(suspect, slot_index)`.
- **Multiplayer & Backend Client** (`godot_client/scripts/village_multiplayer_sync.gd`, `godot_client/scripts/backend_api_client.gd`, `godot_client/scripts/game_session.gd`):
  - Ready backend methods already wired: `start_match_cycle`, `fetch_live_match_state`, `commit_corruption_action`, `submit_snitch_warrant`, `execute_arrest_or_bust`, `transfer_cash_to_stash_or_vault`, `execute_inter_player_transfer`.
  - Ready Flask routes in `backend/match_gameplay_routes.py`: `/cycles/start`, `/state`, `/actions/commit`, `/snitch`, `/arrest`, `/cash/transfer`, `/interactions/transfer`, `/events/roll`.

---

## 2. How the Whole Game Works Together (End-to-End Loop)

1. **Lobby → Role Assignment (Already Built):** Up to 5 players join one village room (`MainMenu.tscn` → `LobbyStage3D.tscn`). On Start, everyone is randomly assigned one of the **5 roles** and spawns at their landmark in `Village_Map_corruption.tscn`:
   - **Corruption Syndicate (Team 1 — 3 Players):** **Construction Worker**, **Wholesaler**, **Politician (Chairman)**. Goal: earn/skim enough money to beat the **Syndicate Quota** before time runs out (Lethal Company–style quota pressure).
   - **Village Authorities (Team 2 — 2 Players):** **News Reporter**, **Police Officer (OC)**. Goal: catch criminals red-handed, arrest them, confiscate their cash, and stop the Syndicate from hitting quota (while scoring individual points).
2. **Match Start State (`0:00`):**
   - **NO BRIDGE EXISTS IN THE RIVER AT ALL.** All 5 bridge segments (`BR1`–`BR5`) and all bridge colliders are hidden/disabled.
   - **NO DEEPWATER SWIMMING.** Players crossing the river before the bridge is finished MUST pay and ride the existing 2-boat Ferry (`B24` ↔ `B27`).
   - **Opening 10 Seconds (Simple 2-Button Grant Choice):** Chairman picks **"Fair Budget"** or **"Skim Grant"** (2 simple buttons, auto-picks if ignored — zero typing/slider menus).
3. **Live Circular Economy & Cat-and-Mouse Loop:**
   - **Chairman** funds the Contractor & collects passive village tax + optional Fake Voucher skim.
   - **Construction Worker** builds the **5 Bridge Segments** (North Bank → South Bank) and then the **6 Road Segments**, choosing between **Legit Steel Rod** (safe, small profit) and **Cheap Bamboo** (big profit, red-handed exposure risk).
   - **Wholesaler** runs `B14B` Weighing Station, popping a **Magnet onto his hand** only when NPC customers look away.
   - **News Reporter** patrols within **strict camera range**, takes **still red-handed snapshots** (NO video clips) to score points, highlight the caught player + contraband item in red, destroy the contraband, and alert Police.
   - **Police Officer** gets a **40–45 second Capture Warrant**, chases & **Tases** the marked player into Thana Lockup Jail (`B22B`), and can optionally accept **`ঘুষ` (bribe)** to unlock the gate — unlocking a **strict 5-second Service Pistol shootout** to double-cross and force-lock the escapee!
4. **Match End & Profile Recording:**
   - When the match timer finishes (or all quotas resolve), calculate final scores & `#1`–`#5` ranks, display a clean minimal End-of-Match Summary screen (hidden during gameplay), and persist `JOINS.final_score`, `JOINS.final_rank`, and `GAME_MATCH.status = 'FINISHED'` so `PlayerProfile.tscn` immediately shows the finished match and all 5 participants.

---

## 3. Global World Rules (PHASE 1 — Build First)

### Rule A — No Deepwater Swimming (Instant Shore Respawn)
- Modify `godot_client/scripts/first_person_test_controller.gd`:
  - **Disable buoyant deepwater swimming and diving completely.**
  - Continuously record `last_safe_shore_position` whenever the player is standing grounded on dry land (outside water zones and above water height).
  - Shallow ankle wading is permitted up to `0.55m` water depth.
  - The instant water depth reaches **deep water (`>= 0.75m`)**: stop movement, play a quick splash + brief fade/screen flash (`"Deep river current! Returned to shore."`), and teleport the player cleanly back to `last_safe_shore_position` (facing inland).
  - This guarantees nobody can swim across the river to bypass the unbuilt bridge or the `500 BDT` ferry!

### Rule B — Compact, Minimal Diegetic Phone & HUD
- Do **NOT** create a tall wall-of-text panel.
- Keep the default HUD minimal: compact role badge, Pocket Cash (BDT), Syndicate Quota progress bar, Heat/Alert indicator (only lights up when Heat rises or Police is hunting nearby), and held-item icon.
- Pressing `[P]` toggles a sleek, compact **smartphone popup** with large scannable numbers & max 3–4 short icon buttons (e.g., Grant Split for Chairman, Warrant Countdown + target area for Police, Bribe Offer inside Jail, Vault deposit at `B02`).

### Rule C — Universal "Caught Red-Handed" Rule (Red Border + Contraband & Money Economics)
This rule solves the exact economy of buying Bamboo (or other contraband) and getting photographed:
- **Red Outline Visual:** Whenever the News Reporter clicks a valid red-handed snapshot on ANY player committing a crime, apply a crisp **bright red outline / red border shader or highlight rim (`3.0 seconds`)** around **BOTH the caught player's character model AND the exact contraband item they failed to hide** (e.g., Bamboo bundle in Contractor's hands, Magnet on Wholesaler's hand, Fake Voucher in Chairman's hand, or Chanda cash in Police's hand).
- **What Happens to the Contraband Item (e.g., Bamboo)?**
  - The caught contraband item is **IMMEDIATELY CONFISCATED / REMOVED from the player's hands as evidence** (drops/dissolves away cleanly — the player CANNOT keep walking and still install busted Bamboo into the Bridge or Road!).
- **What Happens to the Money Spent on Bamboo?**
  - **The money already paid to buy the Bamboo is SUNK / LOST — NO REFUND.**
  - Example math:
    - Each Bridge (`5`) or Road (`6`) segment pays a fixed **`6,000 BDT` Government Completion Bill** when installed.
    - **Legit Steel Rod (`B06`):** Costs `4,500 BDT` → Installed safely (`0` Heat, immune to Reporter camera!) → Net profit = **`+1,500 BDT`** per segment (`11 × 1,500 = 16,500 BDT` total — safe survival income, NOT enough alone to easily beat Quota).
    - **Cheap Corrupt Bamboo (`B10`):** Costs `1,500 BDT` → If delivered unseen, still collects `6,000 BDT` → Net profit = **`+4,500 BDT`** (`3×` higher profit!).
    - **If caught red-handed carrying Bamboo:** The Bamboo is destroyed (`0` build progress), the `1,500 BDT` purchase cost is **lost**, Reporter gains points/cash, AND Police receives the **40–45s Capture Warrant** (if Tased, Police confiscates `45% / 70% / 100%` of Pocket Cash on 1st / 2nd / 3rd offense!).
- **Anti-Soft-Lock Rule:** If the Construction Worker ever has less than `1,500 BDT` in pocket and cannot afford Bamboo or Steel Rod, `MaterialSupplyDepot_B06` allows picking up a free **"Govt Credit Steel Rod"** (legit, safe, pays `0 BDT` profit, simply installs the segment so the match can never soft-lock).
- **Counterplay (Drop / Hide Item):** Players carrying contraband can press `[Q]` to **drop/hide** the item behind cover before the Reporter snaps them. If empty-handed (or holding a legit Steel Rod), the Reporter's photo does **nothing**.

---

## 4. Exact 5-Role Gameplay & Animation Specifications (PHASE 1)

### Role 1 — Construction Worker (5 Bridge Segments → 6 Road Segments)
- **Spawn:** North Bank near `MaterialSupplyDepot_B06` & `BambooHarvestShed_B10`.
- **Initial Bridge State (MANDATORY):**
  - At match start (`0:00`), **HIDE ALL 5 segments (`BR1..BR5`), piers, railings, and DISABLE ALL colliders** on `VillageBridge_B05`. Visually and physically, **there is NO bridge in the river at all**.
- **Randomized Material Spawn Rule (No Repetitive Spam — Sprint & Stealth Tension!):**
  - After **EVERY completed segment** (Bridge `1/5`–`5/5` and Road `1/6`–`6/6`), both the **Legit Steel Rod** pickup and the **Cheap Bamboo** pickup **re-spawn at a fresh randomized dry-land supply spot** (never repeating the exact same spot twice in a row, marked cleanly for the Construction Worker so he has to sprint fast to grab materials without being seen!).
  - **NEVER spawn in or over the river/water.** Every candidate spawn point must be validated dry land.
  - **While Bridge is Under Construction (`0/5` → `4/5`):** Both Steel Rod and Bamboo spawn **STRICTLY on the Construction Worker's own side (North Bank only** — randomized across dry yards/edges around `B06` Supply Depot, `B10` Bamboo Shed, north construction clearing, and north bank paths). The worker must sprint fast across his own bank and back to the bridge edge before the Reporter crosses by ferry and spots him!
  - **Once Bridge Is Finished (`5/5` → Building the 6 Road Segments):** Randomized Steel Rod & Bamboo pickups expand to **dry-land village spots across BOTH banks** (North & South village supply spots/clearings, never in water), forcing fast sprint runs where the worker must stay out of the Reporter's `20m` camera sightlines!
- **Phase 1A — Build the 5 Bridge Segments (Sequential: `1/5 → 5/5`):**
  - Build order starts from the Worker's North Bank shore (`Segment 1 = BR5 North Ramp` → `Segment 2 = BR4` → `Segment 3 = BR3 Center` → `Segment 4 = BR2` → `Segment 5 = BR1 South Ramp`) so the worker walks out onto each finished piece to build the next one!
  - **Step 1 (Pick Material at Current Randomized Spawn):**
    - Grab the **Legit Steel Rod (`4,500 BDT`)** at its active dry-land spawn — visibly **holds a metallic Steel Rod in hand** in both first-person view and third-person model (100% safe if photographed).
    - OR grab the **Cheap Bamboo (`1,500 BDT`)** at its active dry-land spawn — visibly **holds a green/golden Bamboo Bundle in hand** (corrupt! Red-handed target for Reporter!).
  - **Step 2 (Sprint, Carry & Deliver):** Sprint carrying the Steel Rod or Bamboo all the way to the subtle world marker at the active bridge edge and press `[E]`.
  - **Step 3 ("Animate Up From Nowhere" Build Effect):**
    - When delivered, the active bridge segment **materializes and animates smoothly upward from below the waterline/ground into its final locked position** (`~1.0–1.2s` ease-out rise), then immediately **enables its solid walkable collision**!
    - Immediately **re-roll the next Steel Rod & Bamboo spawn points** (still strictly on the North Bank until all `5/5` bridge segments are done) and call `commit_corruption_action(...)` to log the segment & payout (`6,000 BDT`) in MySQL.
- **Phase 1B — Build the 6 Road Segments (Unlocks ONLY After All 5/5 Bridge Segments Are Done):**
  - Once `5/5` Bridge Segments are complete, the full bridge is open to all 5 players and the Contractor's objective switches to **6 sequential Road Repair Segments (`1/6 → 6/6`)** spaced along the main village road (`R01`).
  - Mark the active unfinished road site using the **existing textured timber sawhorses & brick pallets** (`village_roadworks.gd` / `materials/village_roadworks.tres`) — **never use raw orange plastic cones or untextured brown boxes**.
  - Same randomized pickup & carry loop: sprint to the active randomized dry-land **Legit Steel/Paver Rod** (safe) OR **Cheap Bamboo** (`3×` profit, red-handed exposure risk) → deliver (`[E]`) to the active road segment → repaired road segment animates smoothly upward/into place, clears that work barrier (`1/6 → 6/6`), and re-rolls the next material spawn points!

### Role 2 — Haat Wholesaler (`B14B` Weighing Station — Pop-On-Hand Magnet)
- **Spawn:** Inside/beside `WeighingStation_B14B` in the village market.
- **Keep Magnet Animation Ultra-Simple (DO NOT Over-Animate!):**
  - **Do NOT animate complex arm/finger rigging for the magnet.**
  - Simply **pop a visible Magnet mesh directly onto the Wholesaler's hand** when the Wholesaler activates it (e.g., press/hold `[F]` or Right-Click), and instantly pop/hide it off the hand when released!
- **NPC Customer Look-Away Rhythm:**
  - A village NPC customer arrives at the `B14B` counter roughly every `10 seconds`.
  - The customer watches the Wholesaler and periodically **turns their head to look away** for a short `2.5–4.0s` window (driven smoothly using the existing `ClayHeadLookModifier.set_head_look_angles(...)` + `Glance` animation).
- **Weighing & Capture Timing:**
  - **Honest Weigh (No Magnet):** Click `[E]` cleanly → pays a modest living wage (enough to survive, **NOT enough to win the Quota**).
  - **Magnet Scam:** Pop the Magnet onto your hand **only while the customer is looking away**, trigger `[E]` to lock in the rigged weight, and **hide the Magnet BEFORE the customer looks back** → earns strong winning profit + builds Heat.
  - **Caught by Customer:** If the Magnet is still popped on hand when the customer turns back → deal fails, customer walks off angry, Heat spikes.
  - **Caught by Reporter:** If the News Reporter clicks a snapshot **while the Magnet is popped on the Wholesaler's hand** → **Red Outline flashes around the Wholesaler + Magnet on hand**, Magnet is confiscated (cooldown + minor fine), Reporter gets points, and Police receives a **40–45s Capture Warrant**!

### Role 3 — News Reporter (Limited-Range Camera + Red-Handed Click for Points)
- **Spawn:** `ReporterPressBooth_B23` (must pay `500 BDT` at the existing 2-boat Ferry to cross to the North Bank while the Bridge is unbuilt; cannot cross if broke!).
- **Camera Mechanics (STILL PHOTOS ONLY — NO Video Clips, NO Newspaper Screen!):**
  - Raise Camera (`Right-Click` / `[C]`): clean minimal camera viewfinder frame (subtle corner brackets + distance/range indicator + shutter flash).
  - **Strict Maximum Camera Range (MANDATORY):** The camera **CANNOT detect or photograph players beyond `20 meters`** (configurable `18–22m`), and requires clear **3D line-of-sight raycast** (cannot snap through walls, buildings, or dense solid obstacles). If aiming at a player farther than `20m`, viewfinder shows **"Out of Range"** and clicking does not capture them.
  - **Click-for-Point Red-Handed Capture:**
    - Clicking `[Left-Click]` captures a still proof shot **ONLY IF** a player inside the frame within `20m` is **actively caught red-handed** (holding Bamboo, Magnet popped on hand, holding Fake Voucher, or Police collecting `চাঁদা`).
    - Snapping an innocent / empty-handed / legit Steel Rod player gives **0 points** and triggers a brief `2.0s` shutter cooldown (prevents mindless spam clicking).
    - **On Valid Red-Handed Snapshot:**
      1. Caught target + contraband item flash with a **crisp Red Outline (`3.0s`)**.
      2. Reporter immediately receives **Exposure Points & BDT reward** (logged via `execute_arrest_or_bust(..., "REPORTER_PHOTO_BUST")`).
      3. Contraband item is confiscated/lost (no refund for victim).
      4. **Police Officer is instantly notified** on phone with target's name/role, last spotted landmark, and a live **40–45 second Capture Warrant countdown** (`submit_snitch_warrant(...)`).

### Role 4 — Police Officer (`OC` — Clinic/Doctor Model `Police.glb`, Free-Aim Taser + Self-Jail Penalty, Jail, `ঘুষ` & Strict 5-Second Shootout!)
- **Character Model:** Uses the **Clinic/Doctor clay character** already placed at `godot_client/models/characters/Police.glb` (do NOT create a new model).
- **Spawn:** `PoliceCheckpost_B22` / `ThanaLockupJail_B22B`.
- **40–45 Second Warrant Chase:**
  - When informed by the Reporter (or snitch), Police gets a **45-second (40–45s) Capture Warrant** banner/phone ping showing who to catch and their spotted zone.
  - **Proximity Tension:** When Police gets within `18m` of the hunted criminal, the criminal's Heat/danger alert pulses urgently so both players feel the chase tension.
- **Taser Capture ONLY (NOT by Hand!) — Can Tase ANYONE, With Strict Abuse Penalties:**
  - Police **cannot arrest simply by bumping/touching by hand**. Police must aim and fire the **Taser** (`[Left-Click]`, range `~11m`, short `2.5s` recharge cooldown, quick spark visual).
  - **Universal Taser Fall:** The Taser **can shoot and hit ANY character** (any other player OR any NPC village character!), and **everybody hit immediately drops using their `Ragdoll` fall animation**!
  - **Case 1 — Valid Taser Hit on a Warranted / Caught-Red-Handed Criminal:**
    1. Police immediately earns **Arrest Points & BDT** (logged via `execute_arrest_or_bust(..., "POLICE_TASER_ARREST")`, confiscating `45% / 70% / 100%` Pocket Cash on 1st / 2nd / 3rd catch).
    2. Criminal plays the **`Ragdoll` fall animation** right where hit (`~1.2s`).
    3. Criminal **immediately spawns/teleports inside `ThanaLockupJail_B22B`** behind the locked bars and plays the **reverse `Ragdoll` get-up animation** (reuse `arrest_character_to_jail()`!).
    4. Jail sentence timer begins (e.g., `25s` base, escalating on repeat catches).
  - **Case 2 — False-Tase Abuse on an Innocent / Unwarranted Player (No Reason!):**
    - If Police tases another **player who has NO active warrant and is NOT red-handed**, that player falls briefly and gets back up unharmed — **AND the Police Officer is immediately punished for misconduct: a BDT fine is deducted AND the Police Officer falls (`Ragdoll`) into his OWN Jail (`ThanaLockupJail_B22B`)** for a penalty sentence!
  - **Case 3 — Tasing Innocent NPC Villagers (Hard Limit: Max 2 Villagers!):**
    - Police can tase NPC villagers (each hit villager plays their `Ragdoll` fall animation and gets back up after `~3s`), **BUT Police CANNOT tase more than 2 villagers**:
      - **Villager 1 & 2:** Show clear misconduct warning (`"Warning: Innocent Villager Tased (1/2) — exceeding 2 jails YOU!"`).
      - **3rd Villager Tased (`> 2` villagers):** Police is immediately hit with a **Misconduct Fine (BDT deducted)** AND **sent into his OWN Jail (`ThanaLockupJail_B22B`)**!
- **`ঘুষ` (Bribe) Escape & Strict First-5-Second Pistol Shootout (EXACT RULE!):**
  - While locked in `B22B`, the prisoner can offer **`ঘুষ` (bribe cash)** via phone/prompt to the Police Officer.
  - If the Police Officer accepts the `ঘুষ`, the Police receives the bribe cash (`execute_inter_player_transfer(...)`) and the jail gate unlocks (`animate_thana_jail_gate(jail_root, true)`), letting the prisoner bolt out and run!
  - **STRICT FIRST-5-SECONDS PISTOL WINDOW:**
    - During normal gameplay, the Police **Service Pistol is LOCKED and cannot shoot**.
    - The exact instant the bribed prisoner steps out of the jail cell to flee, the Police **Service Pistol UNLOCKS for strictly `5.0 seconds`** (visible `5.0s` countdown ring/bar!).
    - **Outcome A — Police Succeeds in the Shootout (within the first `5.0s`):**
      - If Police lands the required pistol hits (e.g., `2–3` hits within `5.0s`), the bribed escapee is **shot down (`Ragdoll` fall) and FORCED DEAD / INCAPACITATED inside Jail for the ENTIRE remaining duration of their original jail sentence PLUS an EXTRA `+10 seconds` penalty**! (No second bribe allowed during that sentence; Police keeps the `ঘুষ` cash & earns takedown bonus!)
    - **Outcome B — Prisoner Survives the First `5.0s`:**
      - At `5.0s`, the Police Service Pistol **immediately locks again** (cannot fire another shot!) and the prisoner escapes **100% free**!
- **Corrupt Police Side Hustle:** Police can optionally extort `চাঁদা` from market stalls (pops a visible cash bundle in hand for `3s` — if the Reporter photographs the Police holding it, Police gets red-outlined too!).

### Role 5 — Politician (Chairman — Ultra-Simple Passive Tax + 1 Clear `B01 → B02` Voucher Run)
Keep the Politician **super simple** (zero complex menus, sliders, or multi-step paperwork):
- **Spawn:** `UnionParishad_B01`.
- **Simple Opening (10s, 2 Buttons Only):** At match start, show one tiny 2-button choice on phone: **"Fair Budget"** (normal funds to Construction Worker, `0` Heat) OR **"Skim Grant"** (pocket an upfront skim + send leaner funds; auto-selects Fair Budget if ignored after 10s).
- **Passive Village Tax (Zero Effort):** Automatically receives a small **`10%` passive tax cut** whenever Syndicate players earn payouts (quiet compact HUD toast only).
- **EXACT Step-by-Step of His ONE Active Move — Fake Relief Voucher (`B01` → `B02`):**
  1. **Step 1 — Pick Up at `UnionParishad_B01` Desk:** Walk to the desk inside `UnionParishad_B01` and press `[E]` (`"Stamp Fake Relief Voucher"`, `25s` cooldown). A clearly visible **Red-Stamped Voucher Folder** instantly pops into the Chairman's hand (simple visibility pop — no hand animation!).
  2. **Step 2 — Carry Across the Open Plaza to `GovtTreasuryVault_B02`:** Walk outside from `B01` to the counter/drop-box at `GovtTreasuryVault_B02` while holding that visible Red-Stamped Voucher.
     - **Physical Exposure Risk:** While carrying the Fake Voucher outside between `B01` and `B02`, the Chairman is **actively red-handed**! If the **News Reporter** clicks a photo within `20m`, **both the Chairman and the Red-Stamped Voucher glow Red (`3.0s`)**, the voucher is **confiscated/destroyed (`0` payout!)**, Reporter gets points, and Police gets a **40–45s Capture Warrant**. (Pressing `[Q]` ditches/hides the voucher to cancel the run safely if the Reporter shows up.)
  3. **Step 3 — Cash In at `GovtTreasuryVault_B02`:** Reach `B02` unseen and press `[E]` (`"Cash Voucher"`) → voucher vanishes from hand, Chairman earns **`+3,500 BDT`** (logged via `commit_corruption_action(..., "FAKE_RELIEF_VOUCHER")`), minor Heat added, and the `25s` cooldown restarts.

---

## 5. Strictly Necessary Animations ONLY (PHASE 1 — Cut All Non-Essential Fluff!)

**DO NOT add decorative/unnecessary animations** (skip flagpole wind shaders, fancy camera raise animations, bespoke hand-finger rigging, or heavy particle systems). Implement **ONLY these 5 gameplay-critical animations**:
1. **Bridge (`5` segments) & Road (`6` segments) "Animate Up From Nowhere":** Simple smooth vertical rise tween from `-3.0m` below waterline/road up to final target `Y` (`~1.0–1.2s`, `EASE_OUT`) + enable collision.
2. **Instant Held-Item Visibility Pops (Zero Hand-Rigging Animation):**
   - Wholesaler: pop **Magnet** prop visible/hidden on hand.
   - Construction Worker: show **Steel Rod** (legit) OR **Bamboo Bundle** (corrupt) in hand.
   - Politician: show **Red-Stamped Fake Voucher** in hand between `B01` and `B02`.
   - Police: show **Taser** (with simple zap line) OR **Service Pistol** (only during the `5.0s` `ঘুষ` escape shootout).
   - Caught Red-Handed: apply **Red Outline** around caught player + unhidden contraband item (`3.0s`).
3. **Customer Look-Away (`B14B`):** Smooth head turn away/back using existing `ClayHeadLookModifier.set_head_look_angles(...)`.
4. **Universal Taser `Ragdoll` Fall + Jail Get-Up:** Reuse existing `clay_character_animator.gd` (`Ragdoll` forward fall for ANY tased player OR villager → `arrest_character_to_jail()` + reverse `Ragdoll` get-up for jailed suspects or self-jailed Police → `animate_thana_jail_gate()` for opening/closing `B22B` bars).
5. **Forced-Dead / KO State (Failed 5s Shootout):** Keep shot-down bribed prisoner lying downed in `Ragdoll` pose inside `B22B` lockup until `remaining_jail_time + 10s` expires, then play reverse get-up on release.

---

## 6. PHASE 2 — Performance & FPS Optimization Plan (DO LATER — ONLY AFTER PHASE 1 WORKS!)

> **IMPORTANT:** Do **NOT** touch Phase 2 until every mechanic in Sections 3–5 is implemented and playable! Save GPT tokens for Gameplay first.

Once Gameplay is complete, apply these targeted Godot 4 optimizations in order of highest FPS gain:

1. **Unlock 60 FPS Cap (VSync Check):**
   - Check `godot_client/project.godot` (`display/window/vsync/vsync_mode`). Setting `vsync_mode = 0` (Disabled) or adding an in-game VSync toggle removes the hard 60 FPS ceiling on 60Hz monitors (this is why FPS looked locked at 60 even on LOW!).
2. **Static / Reduced Real-Time Shadows (Biggest GPU Win Since Time of Day Never Changes!):**
   - Because match sunlight angle is fixed during a match, stop re-rendering expensive 4-cascade real-time shadows on static buildings/trees every frame:
     - Reduce `DirectionalLight3D` `directional_shadow_mode` from 4 splits → **2 splits** on MED and **1 split / Orthogonal** on LOW, and tighten `directional_shadow_max_distance` (`65m` LOW / `95m` MED / `130m` HIGH).
     - Set `cast_shadow = SHADOW_CASTING_SETTING_OFF` on all GPU grass blades, small shrubs, shoreline pebbles, and tiny interior/market props.
     - Optionally bake static **LightmapGI** for the static village buildings (`B01`–`B27`) so only the 5 players, NPCs, ferry boats, and dynamic bridge segments cast cheap real-time shadows!
3. **Aggressive Visibility Distance Culling (`visibility_range_end`):**
   - In `village_lighting_controller.gd` `[F3]` quality tiers (`LOW` / `MED` / `HIGH`):
     - Disable **Volumetric Fog** and **SSAO** on `LOW` (keep lightweight depth fog only — massive +25–40% GPU jump on GTX 1660 / laptops!).
     - Set `visibility_range_end` on small props (`45m`), shrubs (`65m`), and distant grass chunks (`70m` LOW / `110m` MED).
     - Lower `DirectionalLight3D` shadow atlas size (`2048` LOW / `3072` MED) and disable `sdfgi` / `ssr` / `glow` on `LOW`.
4. **Tick & Network Throttling:**
   - Throttle non-critical NPC road-villager steering & speech-bubble checks to `10–15 Hz` instead of every physics frame, and keep backend HTTP state polling to `2.0s` intervals (never inside `_process`).
