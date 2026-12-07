# Geometry sign-off: courses 25–30

Passing a victory replay is not enough. Check the **visible head and torso**, not just the physics body's center. Verify that scenery physically stops a rider who misses a catch; its bounding box is not a substitute for the visible geometry. Check that moving fittings stay connected at both travel limits and that the solid geometry moves with them. Inspect a second capture at the same course time after any fix.

| Course | Ordinary / optional routes tested | Concrete check |
|---|---|---|
| Giant Record Shop | Outer groove and inner label cut, including late catches on both | Solid off-line record bins, VU cabinet and sleeve. The needle pivot is outside the inside swing, and the late rising finish clears the inset record-label counter. The disc and Runout jack have supports. |
| Mountain Mail Train | Gold line and carried postal exchange; skip, early, delayed and late rejoin | The finish and depots stand on trestles outside the tracks. Signal hangers meet the actual fittings. Inner tunnel trim no longer lies in the wall plane. |
| Backstage Theatre | Wing route, mooncloth and aborted fly cue | Curtain rods attach to the overhead structure, cables touch the physical cleats, and the gallery has a deck, brackets and mounted lights. Cases and cart wheels meet the floor. |
| Rainy Rooftops | High roofs, awning rebound, low alternate | Loft balcony brackets reach the building instead of stopping in air underneath the paper platform. |
| Giant Sushi Bar | Blue return, chef's cut and bailout; deliberate maki crash and retry | Folded first order ticket and raised nori tag clear the head on standard and bailout lines; closed shelf bends have continuous rims and real ceiling hangers. Sauces, dishes, printer and moving sleeve have supports. |
| Mountain Radio Array | Low saddle, tracking feed, fallback, late and early catches | The finish cap has a pedestal, the moving dish has a fork behind its bowl, and structures use the rendered terrain height. |

Re-run `godot --headless --fixed-fps 120 --script res://tests/tour25_30_solids.gd` from the imported project: 15 checks, including rider-mask rays check the cabinet, counter underside, depot/gantry posts, moving roof jib and pouch visibility, theatre ropes, roof brackets, kitchen hanger, arm, head-clearance gap and radio finish stem. Existing per-course route replays cover completion, timing, legitimate failure and retry; keep those checks in addition to the off-line rays.

Inputs are Godot portrait touch events, not physical iPhone play. Deliberately open space between fittings, fabric markings, water and effects are not phantom walls. Intended structural joinery and the post-crash gag are not clipping defects. These checks sample specific paths: they do not claim every off-route trajectory is clear.
