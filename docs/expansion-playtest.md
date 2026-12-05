# Course expansion playtest

The five new courses are playable prototypes, not final art. They use existing rope physics and the same 40 m maximum reach. The regular Levels list shows them after Shopping Atrium, behind the same sequential clear check as the original courses. Existing clears, cosmetics and coin balances are not migrated or reset.

| Course | Swing test |
| --- | --- |
| Porta-Potty Festival | Three physical chicanes force east, west, then east through stage rigging. |
| Laundromat | Five close catches and solid dryer ducts reward short ropes and rapid recatches. |
| Clocktower | Lead the moving pendulum or take a fixed ledge; both routes can finish. |
| Alpine Gondolas | Gain elevation, dive from the saddle, or cut back to a lower cabin. |
| Orbital Restroom | Release into an open bay and catch the solar array before falling. |

Existing layouts: Water Park's return leg alternates a taller bucket and a lower off-axis ring; its slide remains unchanged. Crane Yard adds the blue suspended crate as an optional low grip, leaving the red crate and container grind unchanged. Cruise Ship's optional Port Cut makes a short-short rhythm out of the longer sheltered swing, without filling the exposed gap. The Bathroom tutorial and recent Shopping Atrium finish are unchanged.

The tested route scripts live in `tests/prototype_*.gd`; use a fresh `XDG_DATA_HOME` for every run. Input replays use a 390 × 844 Godot viewport and real screen events; Godot rendering captures and Linux replays are not physical iPhone tests.
