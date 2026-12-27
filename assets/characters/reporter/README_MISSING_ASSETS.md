# Reporter (Investigative Journalist) — Character Asset Status

## Completed 2D Reference Sheets (Verified)
All three character reference sheets are now complete and standardized to match the other four playable roles:
1. `reporter_front_apose.png` (`1728×2304`) — Full-body front A-pose (dusty-blue short-sleeve button-up shirt with left chest pocket, brown leather belt, charcoal formal trousers, brown leather Oxford shoes, silver analog wristwatch, pencil mustache, tousled dark brown hair, expressive wide eyes).
2. `reporter_body_turnaround.png` (`2688×1512`) — 6-view full-body orthographic turnaround (`Left Profile`, `Right Profile`, `Front`, `3/4 View`, `Top-Down`, `Top-Front High Angle`).
3. `reporter_head_turnaround.png` (`2688×1512`) — 6-view orthographic head sculpt turnaround (`Top`, `Left Profile`, `Right Profile`, `Bottom`, `Front`, `3/4 View`).

## Remaining 3D Production Item
- `reporter_model.blend` / `.glb` — Sculpt and rig the 3D humanoid mesh matching `../construction_worker/construction_worker_model.blend` bone hierarchy & height scale (`~1.72m`), plus toggleable accessory child meshes:
  - **Press Mode (`is_wearing_press_vest = true`):** Sleeveless khaki/navy **PRESS** utility vest, laminated Press ID lanyard, crossbody messenger bag, scuffed Nokia keypad phone on neck cord, notepad + pen, handheld microphone.
  - **Undercover Civilian Disguise (`is_wearing_press_vest = false`):** Clean base dusty-blue shirt (matching `reporter_front_apose.png`) + faded checkered cotton *gamcha* draped over the shoulder.
