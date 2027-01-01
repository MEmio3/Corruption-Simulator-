# Village landscape

Run [Village_Map_corruption.tscn](../godot_client/scenes/Village_Map_corruption.tscn) from the Godot project in `godot_client`. The game loads the saved meshes, plant locations and ground textures directly. The landscape was checked with Godot 4.7.2 and Forward+.

## Where to look

| In the game | What to check |
| --- | --- |
| Walk mode, use Tab to reach **Central Checkpoint & Concrete Road** | Walk west past the barricade. Cross the depression and the shoulder, then turn back toward the checkpoint. |
| Fly mode, use V then Tab to reach **Union Meadow** | Look east across the meadow toward the vault at X 2.3, Z 37. In walk mode the grass moves in waves, parts around the player and springs back. |
| **Chairman's Office Garden** at X 2.1, Z 47.7 | Face the rear corner of the Chairman’s Office, B01. Check the mix of bushes and grass under the windows. The front steps and plaza stay clear. |
| **Roadside Tin & Trees** | Check the light through the leafy crowns and the gaps in the fence on both sides of the road. |
| X 16.2, Z 27.3 | Walk toward positive Z between two sections of tin. The gap is open. The adjacent panels block the player. |
| Fly mode, use V then Tab to reach **Checkpoint Road Repairs** | Check the sunken paving, exposed dirt and transitions to the verge. Use 1, 2 and 3 to compare the light. |

F3 cycles Low, Medium and High. All three keep wind, player interaction, grass at three distances and the same trees inside the village. Measure the same route at the same resolution when comparing settings.

| Setting | Sun shadows | Ground and lighting |
| --- | ---: | --- |
| Low | 50 m | Wider grass blades, FXAA, ground haze and baked shadows under the plants |
| Medium | 120 m | Full grass density, temporal anti-aliasing on Forward+, ambient occlusion and volumetric haze |
| High | 190 m | Medium effects plus 2× MSAA, screen-space indirect light and screen-space reflections |

## Editing the village

- [The live blueprint](../godot_client/data/map_blueprint_coordinates.json) supplies roads, building locations and courtyards. [The planting map](../godot_client/scripts/village_planting_map.gd) traces the actual ground-level collision boxes, including rotated buildings. The red, green, blue and alpha channels of `meadow_field.res` hold terrain height, growth, warm colour variation and blade length. Both the [terrain](../godot_client/shaders/village_terrain.gdshader) and [grass](../godot_client/shaders/village_grass.gdshader) sample this field.
- [The road profile](../godot_client/scripts/village_road_profile.gd) defines the crown, depressions, shoulders and excavations. The visible concrete blocks and walking surface share this profile. The player follows the relief with a continuous collider so individual joints do not catch a foot. [The fence layout](../godot_client/scripts/village_roadside_fences.gd) gives distance along each bank in metres, signed lateral offset and sheet count. Each of the 38 runs has its own collision box.
- [The grove layout](../godot_client/data/village_groves.json) sets each model, X and Z in metres, yaw in degrees and scale. Bamboo also has a stem count. Edit this file to move trees. [The loader](../godot_client/scripts/village_trees_loader.gd) samples the terrain and adds trunk collisions. The playable area contains 159 broadleaf trees, 129 coconut palms, 19 betel palms and 27 bamboo stands. The decorative skyline uses separate placements.
- [The shrub bake](../godot_client/scripts/bake_village_shrubs.gd) places irregular groups around fence posts, side and rear walls, and broadleaf trunks. It writes [the shrub layout](../godot_client/data/village_shrubs.json) and a small contact shadow map, `plant_shade.res`. Of 738 shrubs, 167 follow the tin, 398 surround 35 buildings and 173 sit under tree crowns. B01 has 29. Shrubs can be walked through.
- [The tree batches](../godot_client/scripts/village_tree_batches.gd) share one mesh per model and use smaller index buffers at a distance. The coconut crown never switches to a different tree. Broadleaf meshes use complete leaf cards, with fewer overlapping cards farther away. The 738 shrubs share a single mesh and texture. No per-blade physics runs.

## Plant sources

The broadleaf trees and hedge come from `assets/models_3d/vegetation/source_packs/realistic_trees_collection/source/Trees collection.fbx`. Heights are measured before per-instance scaling. The final column gives triangle counts for one instance at the most reduced level.

| Game mesh | Source object | Height | Close | Distant |
| --- | --- | ---: | ---: | ---: |
| `broadleaf_a` | `Tree EZTree0.Medium011` | 9.8 m | 6,806 | 2,288 |
| `broadleaf_b` | `Tree EZTree1.Medium002` | 11.2 m | 11,072 | 3,794 |
| `broadleaf_c` | `Tree EZTree0.Large` | 12.2 m | 15,352 | 6,434 |
| `broadleaf_d` | `Tree EZTree0.Medium010` | 10.6 m | 13,806 | 3,146 |
| `hedgerow` | `Tree EZTree1.Bush006` | 1.1 m | 2,769 | 889 |

The bamboo comes from `bambooBlock.009` and `bambooBlock.014` in the project's `bamboo_pack_3_blend` source pack. Palms use the project's existing meshes. The two coconut variants share the same geometry at different scales. The live batches exclude the mango and Krishnachura assets.

## Rebuilding and testing

From `godot_client`, substitute your Godot console executable for `godot`. Import once on a fresh checkout. Use only the bakes affected by a change.

```sh
godot --headless --import
godot --headless --script res://scripts/bake_village_grass.gd
godot --headless --script res://scripts/bake_village_road.gd
godot --headless --script res://scripts/bake_village_shrubs.gd
godot --headless --fixed-fps 60 --script res://scripts/verify_village_landscape.gd
```

Moving a tree only requires the shrub bake and verification. After editing foundations or paths, rebuild the grass before the shrubs. After editing roadworks or fence positions, rebuild the road before the shrubs. The road bake saves `scenes/village_concrete_road.scn`. These commands leave the playable scene and its building and character nodes in place.

After replacing a tree mesh in `meshes/trees`, run `godot --headless --script res://scripts/bake_tree_distances.gd`. This adds missing distance levels and assigns a solid shader to bark and modelled palm fronds so only the leaf cards test transparent pixels. It preserves existing levels. Append `-- --rebuild` to recalculate them after editing the reduction algorithm. The shrub mesh already includes its own distance data.

The older full map and tree catalog builders are separate tools and can overwrite the playable scene or mesh resources.

The verification script checks placement, triangle limits, grass interaction and nine movement and collision routes. It isolates the landscape and player. Run it again without `--headless` to check the actual MultiMesh transforms against the saved shrub positions. Inspect the complete village visually to check facades, entrances and shading.

## Measuring frame time

Close any other running copy of the game. From `godot_client`, run the [landscape profile](../godot_client/scripts/profile_village_landscape.gd) on the PC you want to measure.

```sh
godot --disable-vsync --fixed-fps 60 --script res://scripts/profile_village_landscape.gd
```

The profile runs the village with its buildings and NPCs on Medium and Low. It skips the lobby and multiplayer connection. Each route has 40 settling frames and 150 timed frames. The fixed step controls simulated time. The report uses elapsed wall time to give median frame time, equivalent FPS and the 95th percentile frame time. For a 60 FPS target, a frame budget is about 16.7 ms. Check both the median and the slower frames.
