# Daily Roll

This is a win reward, not a login streak or a second claim button. Run a real, unlocked course and win to bank 20 additional earned coins on the first eligible win per UTC calendar day. Every seventh claimed day adds 60 coins (80 total that day). Missing any number of days does not reset the meter. Daily Roll grants no Pearls or gameplay advantages.

## Ledger and settlement

- `DailyRoll.today()` derives the whole UTC day from system Unix time. Timezone offsets and daylight saving do not change it.
- `DailyRoll.sanitize(raw)` reads the two-field native save record (`last_day`, `claims`); an absent record is a never-claimed player. A bad count never removes a valid recorded date.
- `DailyRoll.quote(raw, day)` is deterministic and side-effect-free. The top-level `claims` and `last_day` are the **current** sanitized save, used for UI. If `eligible`, `coins` is the award for that win and `state` is the proposed new save. Otherwise the award is zero and `state` does not advance. A recorded day at or ahead of the device date cannot pay again.
- Settle the proposed ledger in the same save transaction as the victory payout and existing earned-coin wallet. Only report a Daily Roll award on successful commit. UTC is offline device time, so a deliberately advanced clock cannot be distinguished from a genuinely later day; the saved maximum date prevents paying again when it is turned back.
- `DailyRollCard.build(menu, parent)` samples `menu.game.daily_reward_quote()` when attached. The card's ready, banked, bonus and clock states are display only. `DailyRollCard.win_line(coins)` formats the committed reward for Victory; returns an empty string for no Daily Roll payout.

## Repeatable checks

Run `godot --headless --script res://tests/daily_roll.gd` from the project root. This covers UTC midnight, missing days, fourteen claims and two bonuses, replays, reversed dates, malformed input, native save format, and all card states at 375×667 and 390×844. The card probes verify layout and absence of input interception in Godot; these are not physical-iPhone tests.

## Candidate phone smoke
On an existing career, check coins and the latest level before updating. Open Levels,
then clear one course and compare the displayed base and Daily Roll bonus to the new
wallet total. Restart the app, replay the course, and verify that only the ordinary
reward applies. Also check a fresh installation separately. Daily Roll requires no
connection; a bad device date can keep the daily bonus on hold without blocking play.
