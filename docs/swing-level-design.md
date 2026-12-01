# Swing course layouts

The bathhouse stays the first course. Later courses give the player more room, more consecutive swings, and a choice of where to shoot next. Dimensions below are blockout targets in Godot units. Route distances follow the playable line and can exceed the site's straight-line length.

## Research and tradeoffs

- **Stellar Swing** builds its courses around when to grab, when to release, and how much velocity carries into the next swing. Its open layouts usually allow more than one line. Give each Toilet Swing course a readable chain and side routes that reconnect while the rider is still moving. A huge flat gap with one valid shot offers fewer choices than a smaller gap with several useful targets. [Stellar Swing developer repository](https://github.com/Pillowdrift/StellarSwing)
- **Last Hook** treats a level as a sequence of reachable anchors, authored turns, and branches. Its level pipeline checks reachability and rhythm before adding terrain, and distinguishes route, obstacles, and rest areas. Block out Toilet Swing's anchor sightlines before adding props. Reserve timed or disappearing targets for optional lines until players can read them at speed. [Last Hook level pipeline](https://github.com/DrShapaya/last-hook/blob/HEAD/docs/LEVEL_PIPELINE.md)
- **HookLine** is an early prototype that prioritizes keeping momentum and finding creative shortcuts. It offers a useful design question for this project: does a shortcut let the player keep speed through a new line, or merely bypass geometry? Its development status does not establish that a particular layout works. [HookLine developer repository](https://github.com/denverEs/HookLine)

These are observations from developer materials. Toilet Swing's anchor spacing, camera framing, and recovery routes still need playtesting on a portrait phone.

## Water park blockout

The course starts 250 m from the landing ring. The park deck is 100 m wide by 280 m long.

| Sector | Progress from spawn | Route |
| --- | --- | --- |
| Wave pools | 0–83 m | Start with a low, wide beam ahead of the launch deck. Follow gold gantries, or move left toward the teal beams and the pool flume. |
| Slide towers | 83–165 m | The gold route climbs over the middle basin. Teal beams drop toward the low spillway. A right-side orange line runs higher above the side flume. |
| Splashdown | 165–250 m | The side lines merge into lower gold spans. The last span leads into an open landing apron with the linen kiosk beyond it. |

The blockout has 14 gold, 10 teal, and 8 orange targets. Main beams are 16–18 m apart along the route. The lower beams and sloped channels provide places to look for a fresh shot after a poor release. The main line uses broad, solid targets spaced within the existing 32 m rope limit.

## Layouts for later courses

Each row describes a separate course. Geometry and moving fixtures below are design targets for future blockouts.

| Course and footprint | Main swing chain | Alternate, recovery, and finish |
| --- | --- | --- |
| **Shopping centre**, 145 × 125 m over three floors, 290 m route | Start on a balcony, sweep around the central atrium, cross through the food court, then swing back above the escalator well. Put broad handholds on balcony undersides and skylight girders every 14–18 m. | A timed glass-lift crossover can skip the food-court dogleg. The cinema canopy offers a lower fixed chain back to the atrium. Land in the fountain plaza below the skylight. |
| **Festival square**, 170 × 145 m, 310 m route | Arc around three sides of a market square, then cut inward toward the stage. Suspend broad grab surfaces on bunting poles, audio trusses, and the stage canopy. Keep most gaps at 14–19 m. | Swing through a pair of uprights to cut across the square. A perimeter of low tent frames gives late releases a recovery line. Leave the final approach over the open crowd apron. |
| **Construction site**, 185 × 110 m with 35 m of relief, 325 m route | Descend diagonally into a long excavation, follow suspended I-beams, then climb to the far rim. Use staggered rows of fixed hooks 15–20 m apart with scaffolding lining the pit. | The moving crane crosses the upper pit as a timing shortcut. Scaffold decks and low beams give a fixed fallback before the climb. Finish in a broad materials yard. |
| **Cruise ship**, 210 × 65 m across four decks, 340 m route | Start at the stern, follow the port side, cross through the open pool deck, then return to the bow along starboard. Use lifeboat davits, canopy ribs, and mast crossbars 14–18 m apart. | The high funnel line cuts across the pool deck. Lower davits connect both sides after a bad release; prototype any deck roll after checking the static route. Land on the bow helipad. |
| **Car wash**, 155 × 120 m, 285 m horseshoe route | Follow a wide U through intake gantries, wash arches, and a drying yard. Place fixed cable trays overhead every 12–17 m and leave room beneath them to carry speed through the bend. | The maintenance passage cuts across the U and reconnects before the dryers. Low hoses provide recovery shots. Moving brushes telegraph a closing gap and stay clear of the main overhead chain. Finish on the drying apron. |
| **Museum**, 155 × 140 m, 320 m route | Sweep around a tall foyer and a gallery wing, then return through the whale hall. Use roof rafters, lighting rails, and broad fixed mounts at 14–19 m spacing. | Swing through openings in the suspended skeleton for a shortcut. The balcony underside lets players take a lower route around it. Put the goal in the open entrance court. |
| **Haunted house**, 145 × 125 m, 300 m figure-eight route | Loop through a tall ballroom, cross an upper passage, then take the conservatory ridge into a courtyard. Use fixed rafters and lit arches with 13–18 m gaps. | A swinging chandelier offers a faster ballroom exit. Lower archways reconnect to the main line through a side gallery. Keep the courtyard opening visible on the last two swings and land at the fountain. |
| **Space station**, 140 × 130 m with 95 m of vertical relief, 360 m route | Circle a central hub, rise through a cargo truss, then descend into the docking ring. Start with 16–20 m gaps and visible crossbars before tuning low gravity. | Cross the hub through a cargo bay or take the lower service ring. Wide targets between modules let players correct lateral drift. Finish in the docking cradle. |
| **Rocket launch**, 165 × 130 m around a 95 m tower, 390 m route | Start in the service yard, spiral up three faces of the tower, cross the gantry, then swing back toward the viewing platform. Cross-braces sit roughly 14–20 m apart and stay visible through each turn. | Time a grab onto a rising fixture for a shortcut. A fixed inner scaffold gives a second line up the tower. Finish on a wide service platform with clear space past the last anchor. |

## Blockout checks

- From the approach to each release, look for the next two useful targets in the portrait viewport. Check world-space range and ray visibility from several points along the real swing arc.
- Aim for 12–16 m between lower targets and 16–20 m between main targets as a starting point. Height and sideways distance count against the 32 m rope limit. Adjust spacing with a complete run at gameplay speed.
- Leave open space below the main route. Give each turn a lower or wider shot that can rejoin the chain. Keep the challenge in release timing and route choice before adding visual clutter or moving hazards.
- For iPhone testing, record where players miss their first shot, lose speed, or can no longer see a reachable target. Compare clean runs with deliberate late releases and at least one side-route rejoin.
