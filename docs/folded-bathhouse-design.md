# Folded Bathhouse — traversal greybox design

## Premise and architecture

A municipal bathhouse sits above an old pumping station. Guests enter through ground-level stalls and move around a central bathing atrium on balconies. Water arrives through a high reservoir pipe, feeds showers and baths, and drains into the pump room below. Maintenance workers enter behind the sink wall and climb a service shaft to the ventilation plant. A pressure failure flooded the lower floor, split the starting stall ceiling, and left a section of the luxury balcony hanging over the atrium. The last paper roll is in a glass-fronted archive above the opposite side of the atrium. Its delivery rail passes the central ventilation tower.

The proposed footprint is 110 m long, 78 m wide, and 52 m high. Coordinates below are conceptual metres. X runs west to east, Z runs north to south, and Y is elevation. The existing rope reaches 40 m. All initial target distances and elevations are design values to validate against actual rope dynamics.

## Spatial plan

```text
TOP VIEW: north at top

       WEST (-X)                  ATRIUM                   EAST (+X)
  z -45  SERVICE WALL     ┌──────────────────┐    PAPER ARCHIVE
         pipe shaft  ↕    │ vent tower / hub │    glass front, rail
                          │       ↗  ↘       │
  z   0  START STALL ───→ │   primary loop   │ ←─ LUXURY BALCONY
         ceiling breach   │      ↖  ↙        │    hanging slab
                          └──────────────────┘
  z +40  lower pumps ───── flooded recovery ───── VENT CHAMBER

  Main line rises from west, crosses north, loops east and returns
  across the atrium below the upper crossing. Recovery links both banks.
```

```text
SIDE ELEVATION: west to east

 y 48     service exhaust ─── delivery rail ─── archive
 y 34           technical pipes   tower   luxury slab
 y 22   upper breach ─────── atrium ─────── upper balcony
 y 10   stall / guest deck ─ lower bridge ─ guest deck
 y  0   pump gallery ───── flooded recovery ─ vent basin
 y -4   pool bed
```

## Zones and connected swing volumes

| Zone | Bounds and elevations | Entries and exits | Volume, targets, speeds | Camera and clearance | Recovery, appearance, connections |
| --- | --- | --- | --- | --- | --- |
| Stall cluster | 20 × 18 m, y 8–17 | Stall south-west, breach to atrium y 16 | Compression. Stall frames and low pipes, 0–10 m/s, turn north then rise. | Interior camera. Preserve a 3 m clear chase pocket and retract against partitions. | Ground stall deck. Cool green tile, empty paper rack and broken ceiling. Links directly to atrium and pump stair. |
| Main atrium | 54 × 48 m, y 4–48 | West breach, north service opening, east balcony, lower bridge | Atrium and orbit. Trusses and broad ducts, 8–24 m/s, turn around tower and cross at two elevations. | Swing/cornering. Clear a 6–10 m chase corridor along both arcs. | Lower bridge and side pipes. Blue-white tile, visible ventilation tower and suspended walkways. Adjoins all zones. |
| Pump room | 45 × 35 m, y −4–12 | Drop from atrium, side openings from stall and service wall | Undercroft. Reinforced pipes, 4–14 m/s, cross below earlier route. | Dive then compression. Keep 4 m clearance below bridges. | Water basin and two dry pump platforms reconnect to west and east. Cyan water, red pressure lights, grouped pumps. |
| Service wall | 14 × 50 m, y 4–40 | Low pump entry, mid atrium gap, upper exhaust | Shaft and compression. Dense pipe supports, 4–12 m/s, diagonal ascent and return inward. | Interior camera with 3–4 m chase clearance. | Intermediate maintenance shelves and side exits to atrium. Warm orange pipes, valves, storage cages. |
| Vent chamber | 45 × 32 m, y 10–42 | South atrium, pump basin, east balcony | Launch and canyon. Duct rings and wide crossbars, 10–24 m/s, curve north through fan opening. | Dive and swing. Reserve a 10 m chase corridor and unobstructed low point. | Two ledges above water. Turquoise airflow, fan housing and vent louvers. Connects directly to atrium. |
| Luxury balcony | 36 × 26 m, y 12–38 | East atrium, vent chamber, high return | Orbit. Bath supports and hanging beams, 8–20 m/s, wrap around suspended slab. | Cornering. Keep outer camera side open over atrium. | Balcony shelf and low duct to pump room. Purple and gold tile, broken mirror, hanging bath. |
| Archive | 22 × 20 m, y 27–49 | Upper atrium and cargo rail | Launch. Rail fixture and archive lintel, 12–24 m/s, bank around tower into the upper opening. | Release then spectacle. 8 m behind the main arc; sightline through the opening. | Balcony below reconnects to central anchors. White light and clean shelves behind glass. |

## Route network

The primary flow climbs through the stall breach, loops clockwise around the atrium, passes the luxury balcony, crosses the tower at a lower elevation, and climbs toward the archive. The technical line branches into the service wall and returns through the exhaust. The high-speed line dives through the vent chamber and loops the tower before reaching the cargo rail. The pump room offers a slower lower circuit with exits to the stall side, service wall, and vent chamber.

At each major release provide a large structural target and a smaller alternative within the camera frame. Begin with 12–22 m adjacent target distances and 5–12 m height differences. Use broad undersides at high speed and narrow pipes only at low speed. The exact trajectories and the two-visible-anchor rule require physics and visibility tests.

## Swing-volume map

The stall compression feeds the atrium. The atrium feeds the service shaft, the vent canyon, and the balcony orbit. The pump undercroft connects the shaft and vent canyon. The shaft and balcony return to the atrium. The vent launch leads back to the tower orbit and the archive. Avoid repeating the same volume on consecutive transitions.

For each volume, use a rope length of roughly 8–28 m in the first greybox, validate the low point against collision geometry, and provide a second visible target at transitions. Mark entry velocity, actual exit directions, lowest arc position, and camera sweep from simulated runs. The current physics cap is 24 m/s attached and 26 m/s detached. No arc or clearance has yet been validated for this design.

## Camera plan

Grounded framing uses about 70° and 4–6 m distance. Attached swing, sustained dive, release, cornering, and interior compression blend continuously based on motion and nearby surfaces. A 0.4–1.0 s prediction combines velocity, gravity, rope constraint, and steering, with the camera target responding faster than the body. FOV and distance increase with speed. Camera collision uses a sphere sweep, immediate inward correction, and damped outward recovery. Keep Shitter behind the camera's viewing direction, respect the user's directly-behind preference, and preserve manual turning.

The proposed spectacle view is an optional short composition bias that never locks control. Do not trigger it during precision releases. Obstruction duration, state transitions, camera displacement, and frame time need instrumentation and device testing.

## Lighting and storytelling

Cool stall lighting opens into a bright atrium. Cyan reflections and red warning lights identify the flooded pump floor, orange light identifies the service wall, purple and gold identify the luxury balcony, and a distinct white glow marks the archive. Large pipes and the tower give orientation, valves and service walkways explain the machinery, and an empty emergency-paper cabinet and “Plan Ahead” poster provide small jokes.

## Dynamic systems and spectacle

The pump room has a timed pressure plume with a clear warning and a dry bypass. The vent chamber has a slow fan with a safe margin and fixed backup anchors. A suspended balcony module shifts after a crossing and offers a route around it. The final cargo rail moves through a limited, visible range and always has a fixed backup.

Three authored moments are proposed: a pressure burst opens the stall ceiling while the player retains control; the suspended balcony moves as Shitter swings around it; and a high-speed dive feeds a cargo-rail catch around the tower toward the archive. These need prototypes with recovery and cannot be assumed fun from the plan.

## Validation and performance

Build collision massing and target volumes before dressing. Record rope length, speed, camera state and obstruction, visible targets, failed shots, recovery outcomes, and route transitions in a debug-only overlay. Run deterministic trajectory probes at low and high arrival speeds, then playtest manually on iPhone. Measure frame time, draw calls and memory on device; use low-poly shared materials, simple collision and controlled dynamic objects. Required acceptance includes a playable primary route, technical and high-speed variations, successful recovery, camera clearance, and actual completion of all three spectacle moments.

The concept elevations above preceded the traversal greybox. The playtest layout below records the build dimensions and the validation section records measured runs.

## Playtest layout and release windows

The plan below revises the concept coordinates for a shorter climbing arc. Coordinates are (x, y, z) in metres. The gameplay footprint runs from x −50 to 50 and z −38 to 38. North is −z. The highest exhaust is 44 m above the pump bed. The guest deck is at 8 m, the lower catwalks at 1 m, the premium suites at 16 m and the archive sill at 18 m. The reachable climbing increments take precedence over the concept elevation.

| Beat | Entry → exit | Intended / alternative attachments | Entry speed, working rope, low point | Release cue, view and failure destination |
|---|---|---|---|---|
| Pressure breach | (−32,8,18) → (−32,16,3) | Broken header / roof lip | Rest, 8–17 m, deck at 8 | Hold the header to erupt through the open roof. The tower crown and archive light appear above the partition. Restart on the stall deck. |
| West canyon | (−32,16,3) → (−26,13,−18) | Guest main / orange service supply | 7–16 m/s, 9–22 m, y 5 | Release as the west wall peels away. Left forks into maintenance. The low west gallery catches short releases. |
| Northern crossing | (−26,13,−18) → (4,17,−24) | Broad eastward header / upper service line | 8–21 m/s, 12–26 m, y 5 | Bank east with the tower on the right. The archive back blocks the roll. A low bridge allows another shot. |
| Balcony orbit | (4,17,−24) → (32,16,1) | Gallery elbow / bath suspension | 8–20 m/s, 10–23 m, y 5 | Turn south around the archive. At speed, the damaged suite gives way. The suite shelf is a checkpoint. |
| Fan launch | (32,16,1) → (22,15,25) | Cyan duct portal / outer balcony return | 9–24 m/s, 12–28 m, y 4 | Turn inward through the fan chamber mouth. Airflow assists the crossover. The low pump pier sits below. |
| Pump crossover | (22,15,25) → (7,7,9) | Inner tower arm / pump headers | 8–24 m/s, 9–24 m, y 1 | Dive under the earlier balcony line. From the lower level two pressure lifts and a dry gantry return to the high routes. |
| Paper dispatch | (7,7,9) → (22,18,−14) | Moving cargo carriage / stationary rail beam | 8–24 m/s, 8–25 m, y 3 | Rise around the tower, release toward the framed glass, and break through into the roll. A ledge below the sill gives a repeat attempt. |

The technical shortcut cuts from the west canyon to the northern crossing through the open-backed service wall. The fast route cuts from the luxury corner across the fan mouth and back toward the cargo beam. Both skip a bend and rejoin the lower crossing. The dry recovery loop runs outside the water basins. Its western and eastern piers are checkpoints. Keep at least 4 m behind the compression line and 8 m behind open turns, subject to collision probes. The archive faces south, away from the starting stall. The tutorial remains the first course and the bathhouse is accessible from its opening menu.

## Art and camera in the playtest build

The main route uses wide brass supply headers with steel collars. Small orange pipes mark the maintenance shortcuts. Glazed tile breaks at the grout, the sink wall pairs oversized bowls with ordinary soap dispensers, and pump deposits sit below the leaking flanges. Purple tile and the suspended brass bath mark the luxury corner. The archive is the only opening with paired warm-white vertical lights and a cracked pane. A pair of dispatch nozzles lifts low, fast arrivals toward the sill. The carriage travels beside a fixed pipe that serves as its backup.

The camera follows the rider from behind. A hold anywhere grips a broad pipe and lifting releases it. The current pipe guides the incoming view and the following pipe guides the turn. The service shaft compresses the camera arm and the fan bend gives it more room. In the debug overlay, cyan shows the predicted arc, green marks the intended grip region, gold shows the rope and pink shows the camera sweep. Add `-- --traversal-debug` for this overlay or `-- --bathhouse-greybox` for the stripped-down scene.

## One-finger traversal checks

Import once with `godot --headless --editor --import`. Run `godot --headless --fixed-fps 60 --script tests/bathhouse_flow.gd` for the guest loop. Append `-- --branch` for the late northern release or `-- --recovery` to delay a catch at the fan bend. The same test runs Public Baths with `-- --baths` and Plunge Park with `-- --park`. Add `--393` or `--412` to vary the portrait viewport and `--right-thumb` to inject drags and a second touch during a swing.

The pilot opens the stall and start card through touch input and then presses the same thumb position on every swing. It compares each catch to the intended region and tests the sightline to the following beam or goal at release. A thumb-sized disc excludes occluded parts of the screen. Each catch produces a row with its role, time to first clear view of the exit and release frame. The iPhone playtest measures whether people recognise and trust those cues.

For a first-play session, hand over the phone on the starting screen and let the player discover the route unaided. Record the screen and the player's thumb with their permission. After each attempt, replay uncertain moments and ask which beam they expected and what they thought caused the miss. For each lane record time to recognition, whether it was within half a second, intended and actual target, unexpected catches, missed valid presses, camera drags, stops to search, thumb obstruction, exit visibility at release, and the player's account of the failure. Leave a field unknown if the recording and the player's account cannot establish it.
