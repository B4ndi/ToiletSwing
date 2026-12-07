# 81.1 release preflight

This is the playable Daily Roll candidate (build 81.1). No changes to the app were made as part of this QA pass.

## Evidence
- Replayed all 50 launch courses headless through their route-specific checks. The first 47 succeeded without changes. Bakery, Sewing Studio and Dragon Parade initially stopped before play because their fixture seeded one clear and assumed Continue would ignore earlier uncleared stops. Their fixture now seeds the entire preceding campaign; all three then won through the actual Continue → Go entry point. Their compact signature replays passed too. The fixture change is test-only.
- The early venue suite passed 61 targeted structure/rider checks, including Water Park footing and slide backing, the mall skylight, and the Retry sequence. This is not a whole-map proof of contact or art quality.
- Reviewed start, mid-course and finish samples from earlier native Godot recordings across all 50 courses. Those are reference renders, not new 81.1 screenshots. The later park, mall and terminal join fixes are checked in the current source. Recheck those joins visually on the current binary, plus the selected marketing screenshot routes. Did not change any grapple target or collision rule.

## Before calling it a release candidate
1. Update the existing TestFlight app in place. Do not delete an existing save. Note the current stop, number of clears and coin balance, then recheck after update and reopen.
2. On a first clear of the UTC day, verify the separate Daily Roll bonus on Victory. Retry in the same day and verify no duplicate bonus. Open Pearls and check unlocked/locked rewards. Check the wheel price and outfits without spending unless you want to.
3. Separately try a clean install: both Bathroom tutorial prompts, one Wipeout → Retry with audio, first clear → Dog Groomer, and offline relaunch.
4. Visual priority: look at pool footing/bridge, mall escalator rail opening, and airport roof joins; check the real phone camera at normal speed and during a wipeout. Then capture listing artwork on the frozen candidate.
5. Use the App Store listing draft only after comparing it against the actual production binary. No App Review submission without owner approval.
