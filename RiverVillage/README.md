# River Village • Blender and Godot asset pack

## Start here

Open Buildings/H2_Rose.blend or Buildings/T_Tea.blend in Blender 5.2. Use Material Preview for the packed textures. Previews contains separate studio renders. The ground and studio lights are excluded from the game assets. The existing H1 project is unchanged.

For Godot copy GodotKit as a single folder. Import either the shared kit or the standalone GLBs to avoid duplicates. Keep every .bin beside its .gltf and preserve the relative Textures directory. The separate Buildings and Parts folders outside the kit hold self-contained GLBs. Each repeats its own textures for portability.

| Model | Footprint | Contents |
|---|---|---|
| H2 Rose, H3 Lagoon, H4 Sage, H5 Honey | 6 × 4 m plus veranda | Four plaster finishes of one furnished house with shutters, grille, cot, trunk, laundry and porch |
| T Tea | 8 × 4 m | Red striped awning, bidding counters, side desk, stove, kettle and cups |
| I Inspection | 6 × 4 m | Sample bundles, hammer, tape measure and stamp station |
| M1 Market | 12 × 6 m | Twin produce stalls and removable crates |
| M2 | 8 × 6 m | Labour office with wage envelopes, clock and job rail |
| M3 Bank | 10 × 6 m | Two payment windows, printers, ledgers and archives |
| C1 | 12 × 8 m | Civic hall with desks, waiting area and plan table |
| C2 | 8 × 6 m | Records office with binder shelves and street rail |
| C3 | 8 × 6 m | Press room with podium, aerial and bulletin board |

## Interaction and scale

One Blender metre equals one Godot unit. Front faces Godot +Z. Shell centre is at ground level. Snap walls along their local X axis at 2 m intervals. The floor is 0.20 m above grade with a 0.10 m step. Allow for step climbing in the eventual player controller.

The assembled buildings include a static -colonly mesh for floors, walls and larger furniture. Doorways are clear. To add moving collision, attach DoorCollisions.gd to a Node3D parent of a building instance. The script adds one panel per door. Use the imported AnimationPlayer clip names in QA/Shared.log and play backwards to close. The animations are independent of input, locks and multiplayer authority. Shutters have pivots only. Props are separate meshes without pickup scripts. Individual kit pieces need their own colliders when assembled independently.

The texture set has five 1024 px tileable color and tangent normal pairs. UVs repeat at material scale and overlap intentionally. Generate separate UV2 charts for baked lightmaps. Performance on target hardware and character traversal are untested. The market has the largest visible triangle count. Reuse instances and reduce distant produce detail before filling a large map.

## Verification and source

Inventory.csv reports geometry and animation counts. QA logs record Godot 4.7.2 headless checks. Source contains Blender generators and tests. Run surfaces.py with NumPy and Pillow to recreate maps. Run build.py in a fresh Blender background process with --factory-startup and pass the building IDs after -- followed by Parts. Run shared.py to produce shared exports and audit.py to check standalone files. Builds overwrite matching generated assets. Back up manual edits first. The preview renderer skips existing PNGs.
