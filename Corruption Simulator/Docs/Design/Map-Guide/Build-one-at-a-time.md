# River Village | Gemini and AntiGravity handoff

## Art direction to reuse

> Make one modular building for a fictional Bangladeshi riverside town in a playful third-person 3D game. Give it a strong low-poly silhouette, broad matte colour, chunky bevels, exposed timber joints, a low clay-brick base and a teal corrugated tin roof. Use warm plaster and restrained wear at the edges. Keep the main doorway, work counter and one signature prop readable across a busy street. Show warm afternoon light and cool contact shadows in the preview. Keep lighting out of the textures. Match the supplied village and house images.

## First request to paste

Attach **01-Style.png**, **08-House.png** and **09-House-plan.png**. Use the art direction above followed by this paragraph.

> Build only H1, the mango safe house. Use metres and separate reusable parts. Start with a 6 × 4 m shell on a 0.2 m brick plinth. Fit 3 m walls in 2 m bays, with a shuttered window, a central teal door and another window across the front. Set the ridge 4.2 m above ground. Add a 6 × 1.5 m porch, two posts, braces and a shallow awning. Put a separate brass bolt and lock on the door. Keep the centre of the porch clear. Give me front, side and three-quarter previews and the named pieces. Stop after H1. No street, people, UI, baked lettering or extra buildings.

For a mesh-producing tool add this line.

> Provide one assembled GLB with named child meshes and the reusable modules. Use Y up, front toward +Z, origin on the ground under the shell centre, real-world scale, simple collision shapes, material slots for walls, roof and trim, and hinge pivots on moving parts. Verify it against a 1.8 m person.

## Piece checklist for H1

| Order | Reusable part | H1 count and dimensions |
|---|---|---|
| 1 | Floor, porch and step | Six 2 × 2 m floor units, three 2 × 1.5 m porch units, one centred step |
| 2 | Wall bays | Seven solid, two window, one door. Each bay is 2 × 3 m |
| 3 | Frame | Four corners plus two front joins. Keep posts inside bay bounds |
| 4 | Openings | One 1.4 × 2.3 m door, two 1 × 1.15 m openings, four shutter leaves, a bolt and a padlock |
| 5 | Roof | Two 4 m gables with 1 m rise. Six 2 m strips, three per slope. Add edge trim, ridge and eaves |
| 6 | Porch | Two posts, two diagonal braces, one 6 m beam and three awning strips. At least 2.35 m clear overhead |
| 7 | Markers | One removable number plaque, a small pot and a clear 2 m interaction area in front of the latch |

**H1 review.** Put it beside a 1.8 m mannequin. Check whether a carried bundle hits either post, whether the latch is recognizable at 12 m and whether the overhang hides the camera. Try a roof fade before changing the proportions. Recolour H1 once before making a second shell. If a material swap requires remodelling, split that material now.

## Building queue

Send only one row per request with the shared art direction. The size is footprint width along X by depth along Z. The 2 m bay stays constant. The drawings govern measurements. The art images govern mood.

| Order | ID and footprint | Single-building instruction |
|---|---|---|
| 01 | H1, 6 × 4 | Build and check the first house as above. |
| 02 | T, 8 × 4 | Open the front, replace shutters with a striped tea awning, add two bid slots, kettle, board and a discreet side desk. |
| 03 | C1, 12 × 8 | Join six bays under a civic gable. Add two separate desks, a bell, a plan table, two exits and an open public waiting area. |
| 04 | M2, 8 × 6 | Use the office shell with a job rail, wage envelopes and a time clock. Keep a second door for hired labour. |
| 05 | D, 8 × 6 | Remove the centre walls for a 4 m loading opening. Add the mango hoist, brick knee wall, two rod racks, mixer and sack stack. |
| 06 | I, 6 × 4 | Use the small shell as an open test bench with blue stamp marker, hammer, tape and space to set down a sample. |
| 07 | M3, 10 × 6 | Split the hall into payment and asset windows. Add two shutters, receipt printer and chained ledger. |
| 08 | P, 4 × 4 | Assemble a purple call booth with half walls, handset, small occupancy lamp and room for a 5 s filing action. |
| 09 | C2, 8 × 6 | Repeat M2 with file shelves, stamp tray and street-facing public invoice rail. |
| 10 | C3, 8 × 6 | Repeat M2 with a short aerial, bulletin board and a clear press podium. Leave space for two cameras. |
| 11 | C4, 10 × 6 | Reuse M3 with a hearing bench, complaint slot, public seats and two side doors. |
| 12 | M1, 12 × 6 | Connect two market stalls. Use removable produce crates with visible empty sockets. Keep a public queue lane. |
| 13 | M4, 10 × 6 | Split M3 into a scooter garage and VIP room. Include grille, phone, beacon and bench. |
| 14 | S, 8 × 6 | Reuse D with scales, pipe piles, scrap chute and a rear exit. Separate the weighing pans for animation. |
| 15 | V1, 4 × 4 | Replace the P handset with a safe wheel and cash flap. Keep the team plate removable. Instance V2 to V4. |
| 16 | H2-H8 | Instance H1. Alternate mango, coral, sea blue and pale lime plaster. Change trim, pot or laundry line. Keep all latches equally accessible. |

## Outdoor pieces

- **Y** uses an 8 × 6 m test yard with three footings, removable cage samples and a reset lever. **G** uses a 6 × 6 m grove with three loose bundles.
- **Bridge** uses two footings, two piers, two cap beams, twenty 2 × 4 m deck units, two ramps, twenty railing units, two barriers and two stamp points. Follow page 12. Build the truck lane with 8 m clear between outer railings. Keep trigger markers outside the wheel path.
- **Crossings** use ten 4 × 2 m rope-deck modules with separate rope rails and ten floating log groups. Give each log a centre pivot. Preserve one permanent crossing.
- **Street** uses straight paths, bank edges, corner fences, a 3 m screen, sign plates, lamps, a mooring, rocks, leaf clusters and clumps of reeds. Leave routes clear of scenery. Reuse a cow, truck, boat, wedding banner and commuter queue for consequences.
- **Interaction props** include thin and thick bid cards, paperwork, stamp, phone, fake labels, solid rods, hollow bamboo, receipts, two kinds of crates and a satchel. Use a hand attachment, a surface attachment and a dropped state.

## Set dressing and assembly

Start with the tender, hiring rail, depot, ramp, inspection bench and treasury as one walkable test route. Add the market and the reporting counter before decorating more houses. Make inactive offices simple facades until a task needs the interior. Keep all roles visually anonymous. No house colour, sign, hat or spawn point indicates who was dealt a particular role.

**Placement.csv** uses the original bridge district's northwest corner as (0, 0). X increases east, Z increases south and Y is height. The expanded site runs from X 0 to 96 and Z -20 to 80. Houses have an additional 1.5 m porch beyond the listed shell. Rows H9-H12 are optional plot reservations. Keep those plots as gardens for the 2-8 player build. Face south by default and rotate north-facing instances 180 degrees. The gate letters are spawn groups, not assignments.

Use **02-Town.png** as the master. **06-Bridge-district.png** and **07-Routes.png** zoom in on its centre. Earlier drawings outside this folder show the initial bridge-only study.
