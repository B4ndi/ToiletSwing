# Winding course pass

**Goal:** Keep the five concepts from the first prototype, but rebuild the layout rather than adding an extra straight lane. A good new bend changes when or where you release, and takes you into a recognizable new space. Stretch duration only by introducing a useful beat or giving the previous one room to breathe.

## Layout brief

| Course | Shape | Swing decision |
| --- | --- | --- |
| Porta-Potty Festival | Sweeping S across the grounds and a curl backstage | Change sides around the stages rather than threading a straight row of beams |
| Laundromat | Wide washer hall, narrow service curve, shipping-room hook | Quick low recatches, then a moment to line up the next squeeze |
| Clocktower | Works to pendulum, exterior wrap around the dial, behind the belfry | Time the moving weight or take the reliable fixed grip |
| Alpine Gondolas | Traverse the ridge, cross the notch, crest and dive to the lodge | Build height in controlled swings, then commit to the downhill release |
| Orbital Restroom | Around the survey drum, exposed transfer, around the observatory | See the next catch early enough to choose when to commit into space |

## Team workflow

1. The gameplay designer owns geometry, targets, finish, and test replays. The environment artist owns the landmarks, silhouette, and materials that make the geometry readable. Agree on a plan and sightlines together; edit separate files.
2. Prove the route with stock input in a bare pass. Check the swing decision at each bend, not just the lap result. Vary the releases and confirm that a tight line is not the only winning one.
3. Review the dressed route in the portrait chase camera. Make the next useful object visually distinct before the last viable moment to react. Use the wider overview to catch footprints that still look like a box. A route that only works from above is not done.
4. The lead compares all five in one build. Reject repeated rhythm, unreadable turns, overlays posing as grabbable objects, and regressions in original courses or saves.

References: [Nintendo's Mario Kart World developer interview](https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-18-mario-kart-world-part-4/) on landmark use; [DICE's Nick Channon on Mirror's Edge](https://www.gamedeveloper.com/design/the-philosophy-of-faith-a-mirror-s-edge-interview) on readable usable objects; [Valve's original Left 4 Dead pacing slides](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf#page=78) on peaks and valleys; [Anthropic's evaluator-optimizer pattern](https://www.anthropic.com/engineering/building-effective-agents) on separating production and critique with concrete criteria.

A script that wins is useful evidence about physics and timing. It's not evidence that a first-time player on a real iPhone can read the route. The first hands-on playtest should watch where the player hesitates, grabs a decorative object, or sees a turn too late.

## Portrait replay results

| Prototype | Old representative run | Expanded representative run | New course distance |
| --- | ---: | ---: | ---: |
| Festival | 7.07 s | 19.85 s | 505 m |
| Laundromat | 5.05 s | 15.42 s | 400 m |
| Clocktower | 5.6 s | 15.55 s | 384 m |
| Alpine | 10.32 s | 27.02 s | 553 m |
| Orbital | 12.15 s | 29.97 s | 688 m |

Distances are authored centerlines, not the sum of the actual rider's path. The five routes run from actual screen events in portrait; test scripts are in `tests/prototype_*.gd`. Earlier and delayed releases, Clocktower's fixed fallback, Festival/Laundromat alternate swing lines, Alpine rescue/icefield variations and Orbital diagonal gap all have repeatable wins. Separate regression tests cover the five older levels, intact cosmetics and coins, and full sequential progression. Both versions' records are kept: old clears still unlock their successor, but an old short-route time no longer competes with the new layout.
