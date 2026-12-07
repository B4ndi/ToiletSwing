# Skin collection: second wave

The collection adds **30 looks**: three Shitter outfits and three toilets at each of the five rarities. The total is **67 looks**, including Original, Ocean and Classic as starters. Existing IDs, ownership, equips and rarity badges carry over. Old looks don't need to be earned again.

- **Shitter:** The same character and base model, with a recognizable hat and a readable texture. The higher tiers use more moving detail without adding gameplay geometry or hiding Shitter's eyes.
- **Toilets:** The finishes mix recognizable toilets and variations on the bowl, cistern and fixtures. Colour and texture carry the theme; higher tiers layer on motion.
- `RiderEdition.gd` and `ToiletEdition.gd` supply their own catalog entries. The collection, reward wheel, previews and gameplay use those same stable IDs. Previous toilet finishes supply their visual metadata without changing their saved IDs or badges.

[Rarity art direction](skin-rarity-art-direction.md): the first cue is the static focal design. Rare adds one readable texture event, Legendary adds two coordinated beats, and Royal Flush gives the surface a short scene. Motion can be disabled without losing the design.

## Wheel balance

At the release of this wave, a spin cost **120 earned coins** (the current playtest uses **500**). A spin awards **one complete unowned skin** and never repeats. Paid coins cannot pay for a spin. The three starters are not prizes. If any tier has no unowned skins left, its share is redistributed proportionally among the remaining tiers. The app shows the live odds before spinning.

| Tier | Fresh unowned looks | Fresh tier chance | Starting chance per look |
| --- | ---: | ---: | ---: |
| Common | 14 | 45% | 3.214% |
| Uncommon | 13 | 28% | 2.154% |
| Rare | 13 | 16% | 1.231% |
| Legendary | 14 | 8% | 0.571% |
| Royal Flush | 10 | 3% | 0.300% |

At launch a fresh player has a 44.8% chance that the first spin is a second-wave look. A player who already owns all 37 previous looks draws only from the 30 newcomers, with the same tier weights. Course payouts are still 50, 75 or 100 coins, so 500 coins means five to ten clears for a first spin (seven at 75 per clear). A full fresh collection takes exactly 64 spins (32,000 earned coins at the current price); completing it isn't needed to unlock levels.

A 20,000-career seeded model of those same weighted buckets estimated a median of 3 spins for the first Rare-or-better and 23 for the first Royal Flush (90th percentiles: 8 and 46). The new styles are more numerous within each tier, so the chance of a **particular** look falls even though tier odds are unchanged. There is no timer, reset or hidden guarantee; all eligible looks will be earned if the wheel is exhausted.

## Verification

Run `godot --headless --script res://tests/skin_reward_pool.gd` in an imported project. It checks stable IDs, old/new ownership pools, exact item odds, repeated full exhaustion, wheel pointer alignment for all 64 and the last remaining prize. Legacy-card conversion is limited to the original 20 card-era IDs. The portrait integration checks actual equip/spin touch, reload, paid-coin isolation and save rollback. Godot test results are separate from a physical iPhone check.
