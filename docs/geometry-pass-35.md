# 35-course geometry inspection

This pass included the 30 existing courses and five new ones. Review used
real touch replays in Godot portrait, aimed impacts against player-only
structures, and sampled sweeps of visible meshes. Check body, head and
camera separately. Native portrait is not a physical iPhone; the replays
cover selected normal, feature, miss and recovery routes, not every possible
trajectory or the cosmetic physics after a crash.

| Courses | Main issues addressed |
| --- | --- |
| Giant Public Bathroom, Water Park, Crane Yard, Cruise Ship, Shopping Atrium, Porta-Potty Festival | Kept Bathroom geometry unchanged; added slide backing, anchored pool fixtures, backed the signs/decks and storefronts, seated scenery, and moved solid ship parts out of the swing lines. Six off-route impacts tested Wipeout and the real Try again button. |
| Laundromat, Clocktower, Alpine Gondolas, Orbital Restroom, Neon Pinball, Mini-Golf After Hours | Backed curved facades, paving, ramps and gates; seated signage and Pinball structures; moved obstructions and corrected attachment/support gaps. |
| Midnight Aquarium, Canopy Observatory, Baggage After Dark, Haunted Hotel, Night Museum, Desert Rest Stop | Backed tank/glazing, walls and walkways; connected feeder, canopy, terminal and forecourt scenery to supports. Make sure old public, staff and painting Museum returns are still reachable. |
| Stormwater Works, Foundry Run, Cliffside Roadworks, Giant Hardware Store, Pottery Studio, Garden Centre | Moved interfering overflow masonry, shelf uprights and glass; grounded raised pieces, supported signs and set backdrop/display pieces outside reachable paths. |
| Giant Record Shop, Mountain Mail Train, Backstage Theatre, Rainy Rooftops, Giant Sushi Bar, Mountain Radio Array | Added real furniture collision, train trestles, backdrop connections, brackets, hanging ticket support and aerial braces; verified both winning routes and nearby off-route faces. |
| Giant Bakery, Fossil Dig, Movie Backlot, Kite Beach, After-Hours Library | Grounded the mixer, seated Fossil jaw/sieve slings, mounted the lunar backdrop and stars, connected beach grips to davits, and fastened gallery hangers to the roof. Corrected real animated-head contact at the Bakery sieve and a beach sightline obstruction. |

The route and geometry gate is `python tests/batch35_release_gate.py --logs DIR`.
For native portraits, run `tests/visual_roster_audit.py` under a working
OpenGL display. The registry enumerates all 35 courses, and the release
gate will reject any future roster entry without an inspection replay.
Additional rollout checks are in [the course release checklist](course-release-checklist.md).

## Known edges to revisit before the public release

- **Giant Sushi Bar:** The early blue return can still brush through the
  underside of the Cobalt Saucer with the animated head and torso near
  12.83–12.87 s. The player body does not tunnel through a wall or floor and
  the run completes. Raising or shaving the full saucer changed the nearby
  bailout; those candidates were not shipped. Keep this as a public-release
  art clearance follow-up, and preserve the working standard and bailout
  paths when fixing it.
- **Haunted Hotel:** A compact chase sample near the lobby desk canopy
  brings the framing close to the safe margin. This is a camera edge, not a
  rider/geometry crossing, and was also present before this pass.
