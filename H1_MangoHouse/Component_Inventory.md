# H1 — Mango Safe House | Component Inventory & Technical Spec

**Project:** Corruption Simulator (Godot 4)  
**Coordinate System (Exported GLB):** `+Y` Up, `+Z` Front (facing street), `X` across facade, real-world metres.  
**Assembled Origin:** `(0, 0, 0)` at ground level below the centre of the `6.0 × 4.0 m` enclosed shell (`X ∈ [-3, +3]`, `Z ∈ [-2, +2]`, porch extends to `Z = +3.5`, front step to `Z = +3.94`).  
**Key Dimensions:** Shell `6.0 × 4.0 m` | Porch `6.0 × 1.5 m` | Foundation `0.20 m` | Wall + Top Plate `3.00 m` (`Y = 0.20..3.20 m`) | Roof Ridge `4.21 m` | Porch Beam Clearance `2.35 m` | Door Opening `1.40 × 2.30 m` | Window Openings `1.00 × 1.15 m`.

## Shared PBR Material System (All Maps Packed & Embedded in GLB)

Every material ships with tileable `1024×1024` **Base Color**, **OpenGL Tangent-Space Normal Map**, and **Roughness Map** (zero baked directional lighting or shadows). Tintable slots export native glTF `baseColorFactor` × `baseColorTexture` (Godot `albedo_color` × `albedo_texture`) so wall, roof, shutter, and door colours can be changed independently without remodelling or repainting textures.

| Material Slot | Role | Default Hex | Independently Tintable | Maps |
|---|---|---|---|---|
| `M_Wall_Plaster` | Primary wall finish (swappable) | `#FFB724` Mango Yellow | Yes (`baseColorFactor`) | Base + Normal + Roughness |
| `M_Wall_Brick` | Foundation plinth, wall skirt & swappable brick walls | `#C25B3B` Fired Clay | Swappable slot | Base + Normal + Roughness |
| `M_Cement` | Floor tiles, porch deck, step & swappable cement walls | `#D9C9B4` Lime Cement | Swappable slot | Base + Normal + Roughness |
| `M_Roof_Corrugated` | Main corrugated roof, ridge cap, gables & porch awning | `#2E8C86` Weathered Teal | Yes (`baseColorFactor`) | Base + Normal + Roughness (Metallic 0.28) |
| `M_Timber` | Corner/joint/porch posts, beams, braces, rafters, frames & bars | `#965B34` Chestnut Timber | Shared timber slot | Base + Normal + Roughness |
| `M_Wood_Shutter` | Hinged wooden window shutters | `#5E9A36` Shutter Green | Yes (`baseColorFactor`) | Base + Normal + Roughness |
| `M_Wood_Door` | 6-plank wooden entrance door | `#1D6E6B` Deep Teal | Yes (`baseColorFactor`) | Base + Normal + Roughness |
| `M_Brass` | Oversized sliding bolt, padlock, door handle & plate studs | `#FFD43D` Golden Brass | Hardware slot | Base + Normal + Roughness (Metallic 0.72) |
| `M_DarkIron` | Keyhole, hinges, door rivets, shutter pegs & plaque rim | `#2F242C` Plum Iron | Yes (`baseColorFactor`) | Base + Normal + Roughness (Metallic 0.62) |
| `M_Terracotta` | Clay flowerpot with painted wavy ochre band | `#C25C2A` Terracotta | Prop slot | Base + Normal + Roughness |
| `M_Foliage` | 3-leaf stylized porch sprout | `#5F9E2E` Sprout Green | Prop slot | Base + Normal + Roughness |
| `M_Soil` | Potting soil fill inside clay pot | `#4A3525` Soil | Yes (`baseColorFactor`) | Base + Normal + Roughness |
| `M_NumberPlate` | Blank enamel house number plaque (zero baked text) | `#F7E5BE` Ticket Cream | Yes (`baseColorFactor`) | Base + Normal + Roughness |

## Reusable Module Inventory (48 Unique Modules)

| Group | Module GLB (`Modules/<name>.glb`) | Instances in H1 | Dimensions W × D × H (m, Godot X×Z×Y) | Tris (per unit) | Material Slot(s) | Origin / Pivot |
|---|---|---:|---|---:|---|---|
| Base | `BaseSkirt_Bay.glb` | 2 | 1.72 × 0.02 × 0.10 | 20 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `BaseSkirt_DoorFlank.glb` | 2 | 0.16 × 0.02 × 0.10 | 20 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `EntranceStep_3_6m.glb` | 1 | 3.60 × 0.44 × 0.10 | 52 | `M_Cement` | Local modular snap origin (0,0,0) |
| Base | `Floor_2x2.glb` | 6 | 2.00 × 2.00 × 0.20 | 12 | `M_Cement` | Bottom-front-left corner (0,0,0) |
| Base | `PlinthBrick_1_2m.glb` | 2 | 1.20 × 0.06 × 0.16 | 12 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `PlinthBrick_1_5m.glb` | 2 | 1.50 × 0.06 × 0.16 | 12 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `PlinthBrick_2m.glb` | 7 | 2.00 × 0.06 × 0.20 | 20 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `PlinthBrick_Corner.glb` | 2 | 0.06 × 0.06 × 0.20 | 36 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `PlinthBrick_PorchCorner.glb` | 2 | 0.06 × 0.06 × 0.16 | 20 | `M_Wall_Brick` | Local modular snap origin (0,0,0) |
| Base | `PorchCapEdge_1_5m.glb` | 2 | 1.50 × 0.07 × 0.04 | 28 | `M_Cement` | Local modular snap origin (0,0,0) |
| Base | `PorchCapEdge_2m.glb` | 3 | 2.00 × 0.07 × 0.04 | 28 | `M_Cement` | Local modular snap origin (0,0,0) |
| Base | `PorchCapEdge_Corner.glb` | 2 | 0.07 × 0.07 × 0.04 | 52 | `M_Cement` | Local modular snap origin (0,0,0) |
| Base | `PorchFloor_2x1_5.glb` | 3 | 2.00 × 1.50 × 0.20 | 12 | `M_Cement` | Bottom-front-left corner (0,0,0) |
| Walls | `Wall_Door.glb` | 1 | 2.00 × 0.15 × 2.84 | 76 | `M_Wall_Plaster` | Bottom-left exterior snap (0,0,0); 1.40x2.30m opening |
| Walls | `Wall_Plain.glb` | 7 | 2.00 × 0.15 × 2.84 | 12 | `M_Wall_Plaster` | Bottom-left exterior snap (0,0,0) |
| Walls | `Wall_Window.glb` | 2 | 2.00 × 0.15 × 2.84 | 96 | `M_Wall_Plaster` | Bottom-left exterior snap (0,0,0); 1.00x1.15m opening |
| Frame | `Beam_SidePlate_2m.glb` | 4 | 2.01 × 0.22 × 0.16 | 76 | `M_Timber` | Local modular snap origin (0,0,0) |
| Frame | `Beam_TopPlate_2m.glb` | 6 | 1.86 × 0.22 × 0.16 | 44 | `M_Timber` | Local modular snap origin (0,0,0) |
| Frame | `Post_Corner_3m.glb` | 4 | 0.22 × 0.22 × 2.84 | 44 | `M_Timber` | Local modular snap origin (0,0,0) |
| Frame | `Post_Joint_3m.glb` | 2 | 0.14 × 0.22 × 2.84 | 44 | `M_Timber` | Local modular snap origin (0,0,0) |
| Frame | `RafterTail_0_45m.glb` | 12 | 0.10 × 0.29 × 0.12 | 76 | `M_Timber` | Local modular snap origin (0,0,0) |
| Openings | `DoorFrame_1_4x2_3.glb` | 1 | 1.57 × 0.22 × 2.38 | 428 | `M_Timber` | Local modular snap origin (0,0,0) |
| Openings | `DoorHandle_Brass.glb` | 2 | 0.04 × 0.07 × 0.19 | 680 | `M_Brass`, `M_DarkIron` | Back mounting plate center |
| Openings | `DoorLeaf_1_36x2_27.glb` | 1 | 1.36 × 0.09 × 2.27 | 3,204 | `M_Wood_Door`, `M_DarkIron` | Left hinge axis (rotate Y in Godot / Z in Blender) |
| Openings | `Padlock_Brass.glb` | 1 | 0.19 × 0.10 × 0.36 | 968 | `M_Brass`, `M_DarkIron` | Top of shackle hook pivot (swing/detach) |
| Openings | `SlidingBolt_Brass.glb` | 1 | 0.75 × 0.09 × 0.21 | 2,452 | `M_Brass`, `M_DarkIron` | Center lock-eye mounting plane (slide along X) |
| Openings | `WindowBars_3x.glb` | 2 | 0.87 × 0.05 × 0.63 | 132 | `M_Timber` | Local modular snap origin (0,0,0) |
| Openings | `WindowFrame_1x1_15.glb` | 2 | 1.20 × 0.27 × 1.28 | 688 | `M_Timber` | Local modular snap origin (0,0,0) |
| Openings | `WindowShutter_Left.glb` | 2 | 0.44 × 0.08 × 1.08 | 1,188 | `M_Wood_Shutter`, `M_DarkIron` | Left hinge pin (rotate Y in Godot / Z in Blender) |
| Openings | `WindowShutter_Right.glb` | 2 | 0.44 × 0.08 × 1.08 | 1,188 | `M_Wood_Shutter`, `M_DarkIron` | Right hinge pin (rotate Y in Godot / Z in Blender) |
| Roof | `RoofGable_End_4m.glb` | 2 | 0.12 × 4.02 × 0.94 | 1,156 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofOverhang_End_0_3m.glb` | 2 | 0.30 × 2.35 × 1.06 | 236 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofOverhang_End_L_0_3m.glb` | 2 | 0.30 × 2.35 × 1.06 | 236 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofPanel_2m.glb` | 6 | 2.00 × 2.34 × 1.04 | 968 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofRidgeCap_2m.glb` | 3 | 2.01 × 0.34 × 0.11 | 436 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofRidgeCap_End_0_3m.glb` | 2 | 0.31 × 0.33 × 0.09 | 128 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Roof | `RoofTrim_Eave_2m.glb` | 6 | 2.00 × 0.08 × 0.04 | 44 | `M_Timber` | Local modular snap origin (0,0,0) |
| Roof | `RoofTrim_GableRake.glb` | 2 | 0.11 × 4.63 × 1.06 | 152 | `M_Timber` | Local modular snap origin (0,0,0) |
| Porch | `Beam_PorchFront_2m.glb` | 3 | 2.00 × 0.18 × 0.16 | 44 | `M_Timber` | Local modular snap origin (0,0,0) |
| Porch | `Brace_Diagonal_0_65m.glb` | 2 | 0.54 × 0.10 × 0.54 | 108 | `M_Timber` | Local modular snap origin (0,0,0) |
| Porch | `PorchAwning_2m.glb` | 3 | 2.00 × 1.72 × 0.38 | 968 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Porch | `PorchAwning_End_0_25m.glb` | 2 | 0.25 × 1.72 × 0.38 | 128 | `M_Roof_Corrugated` | Local modular snap origin (0,0,0) |
| Porch | `PorchAwning_Ledger_2m.glb` | 3 | 2.00 × 0.04 × 0.09 | 28 | `M_Timber` | Local modular snap origin (0,0,0) |
| Porch | `PorchAwning_SideRafter.glb` | 2 | 0.09 × 1.67 × 0.43 | 76 | `M_Timber` | Local modular snap origin (0,0,0) |
| Porch | `Post_Porch_2_35m.glb` | 2 | 0.24 × 0.24 × 2.35 | 120 | `M_Timber` | Local modular snap origin (0,0,0) |
| Props | `ClayPot_Terracotta.glb` | 1 | 0.42 × 0.42 × 0.44 | 648 | `M_Terracotta`, `M_Soil` | Bottom-center ground contact |
| Props | `HouseNumberPlate_Blank.glb` | 1 | 0.36 × 0.03 × 0.13 | 472 | `M_NumberPlate`, `M_DarkIron`, `M_Brass` | Back-center mounting face (blank texture) |
| Props | `Plant_Sprout.glb` | 1 | 0.35 × 0.16 × 0.26 | 150 | `M_Foliage` | Stem soil base center |

## Godot 4 Collision Proxies & Markers (`H1_MangoHouse.glb`)

- **`StashPoint`** (Empty `Node3D` marker under `Props`): Located on the porch floor at Godot `(0.24, 0.20, 2.65)` facing directly toward the brass padlock (`-Z` toward door).
- **`Collision/` Group (`13` lightweight `-colonly` meshes)**: Automatically imported by Godot 4 as invisible `StaticBody3D` + `CollisionShape3D` nodes:
  - `Col_Plinth_Main-colonly`, `Col_Plinth_Porch-colonly`, `Col_Step_Ramp-colonly` (smooth walkable ramp over front step)
  - `Col_Wall_Back-colonly`, `Col_Wall_Left-colonly`, `Col_Wall_Right-colonly`, `Col_Wall_Front_L-colonly`, `Col_Wall_Front_R-colonly`, `Col_Wall_Front_Header-colonly` (leaves actual `1.40 × 2.30 m` doorway open)
  - `Col_Door_Closed-colonly` (toggleable independently when the door unlocks/opens)
  - `Col_Post_Porch_L-colonly`, `Col_Post_Porch_R-colonly`, `Col_Roof_Gable-colonly`
