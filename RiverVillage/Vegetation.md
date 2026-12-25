# Tea Lane • planting study

Open TeaLane.blend and use camera view for the street composition. Previews/TeaLane.png is a Cycles render. The Godot study uses simple ground colors and a directional light. Its appearance depends on the active environment. There is no player, gameplay, terrain collision, tree collision or wind simulation in the study.

## Art direction

The flowering krishnachura marks the turn between a home and the tea counter. Keep red-orange blossoms sparse so the striped canopy still reads as the shop marker. Use the dark rounded mango variants beside yards and as background shade. Cluster the thinner betel silhouettes behind roof ridges. Coconut fronds work well above the tin roofs where the sky outlines them. Place short, broken runs of grass at fence bases and along the road shoulders. Leave the steps and route across the shopfront bare. Avoid alpine firs and pine silhouettes for this river settlement.

## Assets and provenance

The original AfterHours working files are in E:/AfterHours_Assets/trees. This collection's export scripts point to C:/1_LAB_Unreal/SourceArt/Annex/trees. The kit uses its seven existing SM_Tree exports and matching diffuse, normal and leaf opacity maps. The original color channel was removed on the working copies to avoid tinting foliage with the source vertex data. Revisit the source channel if adding custom wind later. Blender packed leaf and flower masks into the color texture alpha channel. The Godot materials use alpha scissor at 0.44. Smaller stem and fruit surfaces use flat tints. No plant meshes were modeled for this study.

Verge1–3 use the three volumetric clumps in Tree and vegitations/lowpoly-grass-link-in-description/source/sketchfab.glb. The original geometry has been grounded, scaled to 0.42 m high and given a muted dry-season tint. Confirm the original downloaded pack's redistribution terms before publishing. No external asset service was used.

## Engine handoff

Keep Vegetation/Maps and each matching glTF and BIN together alongside Buildings, Parts and Textures in GodotKit. TeaLane.tscn is a placement example in metres. Use it for visual comparison. The imported trees have approximately 19k–54k triangles each before engine-generated LOD. Profile on the target device before scaling to a town. Use MultiMesh for repeated clumps in production and a small number of simplified distant canopies. Blender's procedural ground and sky are for preview only.

Source/greenery.py reattaches the local texture maps and exports the selected variants. Source/lane.py builds the scene, Blender file and preview. Run these in fresh background Blender processes with factory startup. They overwrite matching generated outputs.
