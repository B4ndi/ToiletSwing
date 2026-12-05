# Toilet Swing: the next ten

These are playtest courses, not final release maps. Start with a choice about how to swing. Build the sightline, route turn and scenery that explain the choice; add decoration only after the player's next grip is readable. Each course retains stock rope controls and offers a recoverable route past its signature. No global boost or new practice mode.

| # | Course | What changes on this run |
| ---: | --- | --- |
| 11 | Neon Pinball | Choose the forgiving outside bank or dive into a real slingshot that changes your exit direction. |
| 12 | Mini-Golf After Hours | Swing low through curling greens; time the rotating windmill or go around it. |
| 13 | Midnight Aquarium | Sweep past reef bays and choose a bubble-assisted climb toward the high feeder. |
| 14 | Canopy Observatory | Wrap giant trees at different heights; ride a branch that visibly sags and breaks, then recatch lower. |
| 15 | Baggage After Dark | Race the carousel S or drop to the sorting belt for an inner line. |
| 16 | Haunted Hotel | Wrap the multi-floor courtyard and choose a rising service-lift grip to cut to a gallery. |
| 17 | Night Museum | Loop the rotunda and choose the picture-wall opening or normal gallery balcony. |
| 18 | Desert Rest Stop | Curve through a dry wash then ride a marked horizontal gust across open space. |
| 19 | Stormwater Works | Follow a tight drainage channel or time the surge through the overflow. |
| 20 | Foundry Run | Climb to the furnaces, catch a moving hot-metal ladle and turn between the cooling stacks. |

## Review and signoff

- Test a fresh profile and an upgrade profile. A real predecessor clear unlocks the next level; old clears and unlocks do not move. The Levels menu should offer a quick Continue action without making the player scroll through all twenty courses.
- From the normal portrait menu and actual stock touch inputs, validate ordinary clearance, signature clearance, timing margin, a rejected/missed entry, and clean Retry. Measure course geometry and path playstyle, not just completion.
- Before release, review representative chase views for false grabbable scenery, a cue occluded at commitment, and squared-in or repetitive footprints. Note when a render is a staged view. Native Godot replays are not substitutes for a first-time physical iPhone playtest.

The current touch replays range from roughly 14 seconds (the windmill/overflow courses) to 23 seconds (the museum); course centerlines range from about 335 to 535 m. Route shape and playstyle are not interchangeable: the aquarium replay trades a rising arc for a feeder grip, the hotel ride trades several grips for a longer lift, and Pinball changes direction rather than simply awarding forward speed.
