# Portrait course audit (baseline 63.1)

Native Godot 4.7.2 OpenGL Compatibility, 390×844, on a software renderer. Captures are from each shipping normal-route replay, using the unmodified game camera and rider movement. Tests use touch events or the same gameplay pointer handlers, not teleported camera poses. All 20 replay invocations passed. 173 native frames were saved from 0.38 s, then every 2.4 s of actual racing; some runs transition very quickly, so this is a sample rather than proof that no other problems exist. **This is not a physical iPhone playtest or a claim about frames per second.**

These baseline findings distinguish *what is visible* from *what has been physically proven*. A close-looking post in one frame is not a confirmed mesh pass-through. Unobstructed sky or open sea is appropriate in an outdoor course; exposed mesh ends or a floating indoor room are not.

| # | Course | Specifically visible on the ordinary route | Review / correction target |
|---|---|---|---|
| 1 | Giant Public Bathroom | At 14.8 s tiled partition takes roughly 70% of view, masking the next grip. | Inspect the true body and camera paths at the near divider; keep the lane fork readable. |
| 2 | Water Park | Final approach at 34 s has a dark rectangular cast shadow on a dotted, nearly opaque surface and an almost empty park perimeter. | Water read, shoreline edge, venue silhouette; do not cover the return shower. |
| 3 | Crane Yard | At 10–12 s the long delivery glide points straight at a gray horizon behind an isolated berth. | Build a low backdrop or dock supports below the clear glide. |
| 4 | Cruise Ship | At 14.8 s PROMENADE and PORT CUT overlap one another behind stacked thin davits; the ocean horizon itself is appropriate. | Separate silhouette and labels without blocking the lower recovery line. |
| 5 | Shopping Atrium | At 7.6 s the solid-looking cream arch leg dominates the center and the paper-store approach is partially occluded. | Preserve intent of high side shop while clearing its first sightline. |
| 6 | Porta-Potty Festival | The final roll has a labeled gantry but is perched on a bare rectangular scaffold over a quiet meadow. | Give this stage a physical backstage side/rear wall, not a random prop mid-swing. |
| 7 | Laundromat | The last long brown service run is mostly identical walls and a tile grid; the LOST & FLUSHED shelf seems freestanding. | Tie the delivery counter into a service bay, with wall fixtures away from the rider. |
| 8 | Clocktower | On the second half large empty pink areas swallow the skyline; small distant box cottages appear disconnected on the outdoor approach. | Add a continuous distant town ridge/roofline for depth without competing with the dial. |
| 9 | Alpine Gondolas | After the snow chute, 17–24 s show cable cabins clearly but large flat blue mountain facets leave little ground reference below them. | Add a lower, receding treeline with a clear gap around the ski rejoin. |
| 10 | Orbital Restroom | The skybox and wormhole read; later, pale grips end in open space and the finish docking ring has almost no surrounding silhouette. | Give the outside of the dock a service hull or radiator; preserve clear approach/aperture. |
| 11 | Neon Pinball | At 2.8 s the cyan face of a grip crosses the middle of the screen; later the sides of the playfield lose their perimeter. | Check camera-to-grip distance and add depth to the table perimeter if needed. |
| 12 | Mini-Golf After Hours | Flat fence-less fairway gives way to plain pink at the finish. Existing flag and mill do read. | Use low hedges, a clubhouse bank or another grounded depth cue away from the mill. |
| 13 | Midnight Aquarium | At 2.8 s Shitter and the underside of a cyan grip fill the lower image; the rest is flat teal wall. | Check camera clearance; strengthen glass/water contrast without hiding a feeder. |
| 14 | Canopy Observatory | Trees and winding approach read; at the upper observatory the platform edge terminates into pale sky with minimal mid-distance canopy. | Carry canopy below/behind the destination, preserving tall-tree silhouettes. |
| 15 | Baggage After Dark | A large blank gray surface occludes the left and central view at 12.4 s as the route turns; outer wall reads as an abrupt slab. | Check camera vs terminal wall and give it recessed bays/panels that cue direction. |
| 16 | Haunted Hotel | At 14.8 s the hallway/carpet visibly stops before the floating objective against a lavender void. | Complete the architectural threshold or balcony, without bridging a playable gap. |
| 17 | Night Museum | Gilt frames and columns read, but overlapping uprights around the Hall Pass and finish compete with the next grip. | Retain the hall landmark, simplify sightline/contrast at the first decision. |
| 18 | Desert Rest Stop | Strong canyon bands until the final suspended platform, which points into a nearly empty tan backdrop. | Extend a distant mesa/roadside silhouette, not a flat end wall. |
| 19 | Stormwater Works | The curved culvert and green channel read; the last vault is an arch with no convincingly continuing tunnel behind it. | Add dark tunnel depth and retaining banks; preserve surge timing. |
| 20 | Foundry Run | The ladle and furnace read, but the final platform visibly floats behind a frame above a hard cut in the floor. | Ground the gantry/finish with steel and a rear casting bay below the landing. |

To reproduce the pictures from a real viewport: run `python3 tests/visual_roster_audit.py --project . --out /tmp/toilet-visual` on a machine with native Godot and an active X11 display. The output includes per-frame positions, shot names, and complete per-course replay logs.
