# Corruption Simulator • The municipal works yard

One crooked yellow hard hat, one enormous envelope and a cow chewing the inspection form. The joke should be visible from the other side of the river. The screenshot references guide the warm light, solid shapes and tactile interface. Keep the people, signage and fictional city original.

## Visual direction

Use the village picture in HUD/village.png as a lighting and proportion study. Aim for chunky adult silhouettes with angular noses, strong brows, bulky shoes, rolled cuffs and expressive hands. One shared skeleton, interchangeable hair, glasses, moustaches, hats and shirt swatches. Keep role outfits optional until the reveal. Actions give away a secret role. A wide stance and tiny corrective steps should sell the weight of a bundle.

Use broad flat faces with a bevel along sunlit edges. Warm apricot key light, soft plum shadows, pale sky fill. Group dust at feet and chipped paint around handles. Keep distant roofs muted so the green end of a bamboo bundle reads. No heavy outlines in the world. On the HUD use printed cream tickets, thick espresso edges, crooked stamps and petrol blue phone plastic. Pair each colour with text, a shape or a pattern.

| Shared surface | Base colour | Reuse |
|---|---|---|
| Fired clay | #B7593E | Brick face, tile roof, dusty shoulder |
| Lime cement | #C8BAA4 | Slab, pipe, kerb, plaster, hospital wall |
| Weathered teal | #287B78 | Shutters, boats, metal frames, clinic trim |
| Mango enamel | #FFBE36 | Hard hats, lift edges, active controls |
| Plum ink | #382433 | Shadows, tyres, lettering |
| Ticket paper | #FFEAC0 | Bills, sacks, tender cards |
| Reed green | #82994F | Bamboo core, grass, tarps |
| River blue | #56A7AE | Water, frosted panes, phone screen tint |

## Shared parts before any map-specific work

Treat the letters as kit references in the map table. Counts are suggested unique pieces, not scene limits. Use metres in Godot, 2 m snapping, 3 m storeys, bottom pivots for buildings and hinge pivots for doors. Use simple separate collision. Keep a hand grip and a placement point on each carried prop. Use swappable material slots for body, trim and dirt.

| Kit | Build once | Assembly and reuse |
|---|---|---|
| A · Building | 2 m wall, window bay, door bay, corner post, slab, pitched roof half, stair, railing, shutter | Rotate two roof halves. Brick or plaster for a school, corrugated metal for homes. Stack floors for wards. |
| B · Street | Straight road, bend, ramp, kerb, path, fence, gate, pole, lamp, striped barrier, arrow sign | Rotate road for crossroads. Raise on posts for a flyover. Mirror fence runs and vary signs. |
| C · Work site | Footing, column, beam, deck, scaffold bay, ladder, plank, rope, hook, build slot, crack overlay, ribbon | Show foundation, frame, body and finish in order. Reuse intact pieces as falling debris. Close slots until award. |
| D · Seven destinations | Stall frame, awning, counter, sign plate, board, phone handset, safe, workbench, test pillar | Site uses C. Depot gets mixer and stock. Tender gets tea counter, bid board, desk and sample yard. Inspector gets tools. Hotline gets handset. Scrap gets scales. Safe houses get numbered locks, 4–8 Solo or 3–4 team. |
| E · Materials | Rod bundle, sack, brick, wet pour, beam, sand heap, gravel pile, mixer, pallet, cart, paint tin, light | Real and fake share geometry where possible. Make carrying, stacked and installed versions from the same source. |
| F · People and props | Shared adult rig, phone, camera lens, envelope, stamp, hammer, tape, folder, coins, clue footprints, badge, newspaper hat | Swap accessories for auditor, press, workers and spectators. Keep a separate first-person hand grip. Add thick envelope, dust and handshake poses. |
| G · Landscape | Bank tile, water plane, stump, grass clump, leafy crown, palm fan, bamboo stem, cloud, rock | Combine stems for grove or raft. Mirror bank meshes. Tint grass for dry and flooded edges. |
| H · Transport | Wheel, axle, chassis, cab, box body, bench, canopy, scooter, boat hull | Fit a cargo bed for truck, stretch box for bus, change roof light for ambulance. Bench and canopy make rickshaw. |
| I · Match extras | Podium, camera stand, cell grille, bed, alert beacon, trophy, ticking scandal parcel, flotation ring | Use podium for press and winner. Reuse bed in VIP Jail. Add a crown, gold pillow, complaint slip and confetti as variants. |

**Every map starts with A–G and I.** H supplies traffic, the roaming auditor and escapes as needed. Build the stations as scene instances. No new full building for a sign change.

| Stock | Real read | Fake tell |
|---|---|---|
| Rod | Straight steel with solid ends | Grey bamboo bends with green hollow ends |
| Cement | Dense bag, clean pour | Sandy mix leaves a puff |
| Brick | Solid face, dull impact | Hollow underside, ringing tap |
| Concrete | Holds its form | Watery surface jiggles |
| Beam | Thick straight flange | Thin strip sags under load |
| Sand | Clean pale mound | Dark pile with leaf and bottle |

## Eight locations, six rounds

Keep River Village first and Downtown last. Use the four original middle maps by default. Ferry Market and Waterworks are proposed substitutes for one middle slot each. No repeat within a match. Keep the full match around 25–30 minutes.

| Location | Recombine | Extra pieces and material | Scheme, obstacle and public test |
|---|---|---|---|
| 01 River Village | A tin homes, B dirt approaches, C spans, D tea stall, G grove, H truck and skiff | Cow, lashed log, rope bridge segment, wedding garland, bamboo | Swap rods. Cows scatter stock and the tide takes the logs. Send the truck and wedding party across. |
| 02 City Junction | B crossroads, C raised deck, H bus, car and rickshaw | Tar drum, asphalt sheet, pothole inset, traffic signal | Skim tar. Rain exposes thin patches. Run the bus convoy. |
| 03 District Hospital | A three stacked corridors, H ambulance, I beds, D price board | Lift cage, pillow, curtain rail, monitor, folding bed hinge | Inflate a pillow bill. Power fails for 15 seconds. Patients test the beds. |
| 04 Town School | A classroom wings, B gated print room, D desks | Exam bundle, printer, torch cone, swing, slide, climbing bars | Sell papers while dodging patrols. Jumping students test floors. |
| 05 Riverbank | G stepped banks, H boats, C block wall, E sacks | Tied sandbag, water marker, foam crest, plot flag | Divert bags to private land. Flood one terrace per minute. Hit wall with a wave. |
| 06 Downtown | A stacked floors, C scaffolds, B closed avenue, D airport counter | Crane arm, helicopter, helipad marking, plane silhouette, payroll sheet | Double material quantities and budget. Bill ghost workers or fly cash out. VIP detour and repeat inspections precede landing. |
| 07 Ferry Market · new | C deck, D striped stalls, H hull with bus cabin, G river | Mooring cleat, ticket roll, pier bolt, produce basket | Sell bolts and fit painted pegs. Wakes rock the landing. Load a ferry with shoppers. |
| 08 Waterworks · new | C tower frame, H cab, G bank, A pump shed | Tank ring, elbow pipe, valve wheel, gasket, water jet | Fit paper seals and sell rubber. Pressure bursts reveal leaks. Open every tap at once. |

## River Village playtest

The drawing uses a 96 × 64 m footprint. North is the far bank in the HUD illustration. Start groups at the four lettered gates. For smaller lobbies alternate banks. The public rope path stays open. Logs are a risky shortcut until halfway through Build. The locked centre can accept work from either bank after award, with no through route until completion. Keep the west crossing at least 3 m wide. Give the truck a clear 8 m lane and keep spawns outside it.

Solo awards the whole site. With three teams use the span and both ramps grouped together as two separate jobs. With four teams split the ramps. The ruling team watches. Put houses 1–4 in use for four Solo players, then add 5–8. Use one per team in team modes. Alternate gate assignments between matches. On the first test, time each spawn to the counter and watch for a player blocking the only late crossing. Shift gates or widen the rope deck if crowds stall.

## HUD beyond the prototype

Keep the centre clear for aiming. Show exact strength only to the Inspector after testing. Live photos and money are private. A Runner gets a second carry slot. A team gets its vault and section label. A thick public bid shows only the bulge. The Politician may open it privately.

The future lobby is a bus ticket counter with host, join code, mode, seats and ready punches. Briefing uses a news strip. Tender pins bid slips on cork. Build uses the live meter and phone. Opening Day pulls the HUD back for the test. Settlement pins evidence with report, sell or keep choices. The scoreboard prints a receipt. Judgment Day reveals betrayals and stamps the awards. Reserve narrow warning space for a 15-second scandal, 45-second jail or active investigation. Never put the reel captions or social buttons into the HUD.
