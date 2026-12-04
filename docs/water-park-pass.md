# Water Park design pass
The current Water Park is a horseshoe around a crossing slide tower, not the archived S-curve in the older Plunge Park plan. The inner and outer lines converge at the shared shower before the return leg.

- The art passes retain the original flume and post colliders. A continuous faceted tube, gasket bands, underside saddles and shoes make the slides read as one supported structure. The central mass reads as a service plinth; deck fascias and two muted colors identify the turnaround island faces. New trim does not register as an aim surface.
- Only the shared shower moves: from (220, 0, −315) to (214, 0, −310). Rope reach, release, timing, touch gestures, steering, camera, and physics scripts are unchanged.
- The start card names the Water Park and displays its 840 m nominal horseshoe length and its existing 50 s / 70 s rating thresholds.

## Reproduce the 390 × 844 checks
Import once with `godot --headless --editor --import --quit`. Run `godot --headless --fixed-fps 60 --script tests/water_park.gd` with a clean or isolated user-data directory. This opens the Water Park through the Levels entry, uses real first-shot touch handlers, probes early/normal/late approaches, exercises actual tap/hold/release from both synthetic merge approach states, and exercises the finish and water wipeout through the existing physics and replay paths.

At the checked baseline, 193 collisions and aim shapes were present. The two art-only iterations and start card showed the same collision fingerprint and aim sample counts. The final change still has 193 shapes; it moves the merge shower group only. First catch remained 32.851 m from spawn with the same rider position/velocity after the first 60 ticks. Three inside merge aim sample counts improved from 2/8/13 to 27/27/33; outside counts changed from 30/37/42 to 33/42/39. The final build attached, held and released via the actual touch handlers at both merge approach states, with release speed 27.41/27.83 m/s. Finish and water-wipeout replays passed.

The approach samples use fixed starting poses, not automatic completion of the entire course. The full continuous touch pilot and iPhone playfeel remain unverified.
