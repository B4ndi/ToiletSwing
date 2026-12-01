# Plunge Park redesign plan

| Deliverable | Plan |
|---|---|
| Name and theme | Plunge Park. An outdoor wave pool, a slide tower, and a shaded splashdown service area. |
| Primary shape | S-curve with a final return across the west bank, plus an east play court. |
| Player journey | Leave the raised stall, bank left around the wave pool, cross right beneath the tower bridge, sweep left through the maintenance bay, then turn back right and drop onto the linen deck. |
| Main route | Gold beams A–S. Go west, east, west, then east again. Heights build toward the tower, descend to the breather, rise for the spillway, then descend into the goal. |
| Risky shortcut | Orange narrow pipes from the wave-pool turn to the maintenance exit, cutting across the middle from north to south. Tune and time the route against the main line for a 15–30% saving. |
| Recovery | Low teal shore pipes and blue return gantries run beside or under the gold route, with dry decks. A failed shortcut can drop to the service bridge instead of the pool. |
| Landmark | Striped slide tower, visible from both banks, with the upper orange bridge crossing over the route at the tower. |
| Anchors | Centers below. Use broad gold beams and lower side backups, with unobstructed lines of sight from the swing approaches. Tighten beam spacing around turns and keep the main line well inside 40 m. |
| Obstacles | Flume lips and pool edges. Introduce water beside the safe launch shore before crossing a deep basin. Keep the bridge overhead with room below. |
| Checkpoints | Launch stall, dry service bridge at z −107, and the west deck at z −195. |
| Final sequence | Lower from the west-bank turn, swing right toward the lit ring on a raised deck at x −4, z −250, and reveal the roll inside a linen kiosk behind a side screen. |

Coordinates are (x, y, z), with negative z advancing down the park. Letters mark actual main beam centers.

```text
Top-down, north to south

west bank                  pool                             east bank
      Stall → A
       B — C — D
                 E — F — G — H       Tower / upper bridge
                              I — J
                     M — L — K       Dry service bridge below
       P — O — N
       Q — R — S → raised goal       Splashdown service yard
```

```text
Elevation, along the main route

 22 m                    F G H                         O P
 19 m           C D E          I J                 N       Q
 16 m      A B                     K L M                     R S
 12 m   stall                                                 
  2 m                                          west deck        goal deck
  0 m  ─────────────── dry bridge / pool edges ─────────────────────
 -4 m          deep water               deep water
```

| Beat | Entry → exit | Intended and backup targets | Momentum and height | Failure destination | Sightline and change |
|---|---|---|---|---|---|
| 1. Stall launch | Stall (−8,12,1) → B (−17,17,−26) | A–B. Low west pipe if the release is early. | From rest, broad first catch. +5 m beam elevation above launch. | Dry launch paving. | See the gold lip and the first pool edge. Learn the off-axis shot. |
| 2. Wave-pool bank | B → D (−27,19,−52) | C–D. Teal bank pipe. | Moderate speed, shallow left bend, +2 m. | West deck or pool wipeout. | Follow wide spans around a blue basin. The tower starts to appear to the right. |
| 3. Tower crossover | D → H (15,22,−105) | E–H. Lower teal targets and upper orange bridge. | Build through diagonals and climb +3 m. | Dry service bridge below H. | Traverse under the shortcut crossing and see the tower across the water. |
| 4. Tower turn | H → J (25,19,−132) | I–J. Blue outer return anchors. | Carry speed around the outside, then start left. −3 m. | East bank. | The tower gives way to a view back across the basin. |
| 5. Maintenance breather | J → M (−5,16,−172) | K–M. Large service beam and lower pipes. | Shorter, forgiving swings. −3 m. | Dry crosswalk near the water, with a low relaunch target. | Enter below the raised walkway, with an optional pause underneath. |
| 6. Spillway sweep | M → P (−28,21,−213) | N–P. Bank gantries and west deck below. | Build again, rise +5 m, bank around the flume mouth. | West deck checkpoint. | See the splashdown flume and turn toward the finish. |
| 7. Linen-deck finish | P → S (−8,16,−249) → ring (−4,2,−260) | Q–S. A broad last beam provides a second launch. | Turn right, descend 5 m across the anchors, release toward the elevated ring. | Wide dry apron with shots back up. | The linen kiosk is revealed after the turn. |

Two jokes sit out of the rope arc: a lifeguard stand marked “No Diving. Swinging Fine.” and an empty emergency paper shelf on the service bridge. The main line and the three banks must be distinguishable in greybox before those details are added.

## Greybox verification

- A 60 Hz simulated run caught all 19 main beams and landed on the raised deck in 16.7 seconds. The route changes lateral direction three times. The main-anchor camera ray check found a visible, unoccluded, in-range target at 106 of 126 samples (84%).
- A second run used all five orange anchors and rejoined at M, then finished in 14.4 seconds with 15 catches. That is roughly 14% faster than the simulated main route, just shy of the 15–30% target. Phone timing will vary.
- Both dry checkpoints registered on contact, restored Shitter after a failed run, and offered an aimable relaunch shot. The far side also retains a free-swing turning court.
- A portrait iPhone playtest is still needed to judge readability at speed and whether the greybox is fun enough to dress.
