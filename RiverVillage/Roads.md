# Tea Lane after rain

Open TeaLaneRoads.blend for the assembled lane and RoadKit.blend for the part library. The two renders in Previews are Cycles renders. The old TeaLane.blend and TeaLane.tscn are unchanged. GodotKit/TeaLaneRoads.tscn depends on its sibling folders. Copy the kit as a unit. Roads/ contains the individual glTF files with BIN buffers and shared Maps. Keep those three together. Godot uses its own environment and light settings.

## Snap guide

Dimensions are metres in Blender. X goes along the lane, Y across and Z up. In Godot the coordinates are X, Z, -Y. The following offsets are in Blender coordinates.

- Straight sections measure 4 × 4. Space their origins 4 apart. Lane_Packed and Lane_Monsoon have the same end profile. Use Lane_Fade between tracks on its left and Lane_Plain on its right. Turn it 180 degrees for the reverse. The tread belongs to the track material, while the ruts are part of the mesh.
- For a puddle, position RutPool at (-0.09, -0.74, -0.016) relative to Lane_Monsoon. Leave it off for damp earth. Mud_Rim and Mud_Fill use the same origin on flat ground and can rotate together.
- Put Drain_Earth at Y +2.45 or -2.45 from the road centre. It is 0.9 wide, 4 long and about 0.245 deep. Add Drain_Water at local Z -0.131 and optional Drain_BrickLip at grade. Keep solid ground out from under the opening. Use Shoulder at the same offset on the dry side.
- Put Walkover_Sal at Z 0.025 or Walkover_Slab at Z 0.01 above the ditch centre. Drain_Grate sits at Z 0.01. They span the channel, with the long road axis still X. Leave room for the door swing beyond each landing.
- Bend30 has a 24/π m centre radius. Its pivot is the arc centre. Place the pivot that far in +Y from the end of a straight running +X. Snap Drain30_Inner and Drain30_Outer to the same pivot. Add the Water30 pieces there at Z -0.131. Rotate duplicate sets 30 degrees about the pivot to continue. The current lane demonstrates straights. The bend is in the library.
- Yard_4m is a flat 4 m square. Shingle_1, Shingle_2 and Windfall are optional details. Place them in broken groups near edges, away from the walking line.

## Rendering and physics

Seven 1024-square material sets use repeating UVs, albedo, tangent normals and roughness. The smaller brick, wood, metal and scatter details have bevels or modeled facets and color materials. UVs are for texture mapping, not unique lightmap charts. Generate UV2 separately for baked lighting.

The Godot scene uses simple box collisions for the road, banks, drain bed and crossings. These approximate walking surfaces and deliberately smooth over small ruts. Standalone parts have no collision. Puddles and drain water are static. No character or vehicle traversal benchmark has been run.

QA/TreeCounts.csv lists full-detail mesh counts from the existing tree files multiplied by actual Tea Lane placements. Culling and engine LOD can reduce those totals. No vegetation meshes were modified. QA/RoadAudit.txt records the geometry checks.

## Rebuild

Run Source/road_surfaces.py with NumPy and Pillow, then Source/export_road.py, Source/layout_roads.py and Source/tea_roads.py with Blender 5.2 in factory-startup background sessions. The last script reads the original TeaLane.blend and TeaLane.tscn. Run Source/road_audit.py to check exported meshes. Rebuilding replaces generated outputs.
