# Full-skin wheel playtest

- The bottom bar opens **Skins** directly to **Spin**. **Collection** is for previewing Shitter or Toilet looks, equipping owned looks, and toggling trails. Locked previews aren't purchase buttons.
- One 500-earned-coin spin awards one whole, not-yet-owned skin. The three starting looks are not prizes; all 64 others, including the former coin and pearl unlocks, are in the pool until owned. No cards, pinned skin, or duplicates.
- The odds sheet shows the current tier and per-skin probabilities. The wheel represents those same tier weights: 45/28/16/8/3 with all tiers available, renormalized over nonempty tiers. Equal chance inside a tier. A complete collection ends spinning.
- A successful spin saves the coin debit and ownership before revealing the result. A player can leave during the reveal and see the same skin via **Last skin** after relaunch. Equipping is free.
- Existing skins, equips, trail preferences, clears, paid coin balances and receipts carry forward. Legacy cards convert once to earned credit in proportion to former unlock requirements (120 divided by the skin's old card target); legacy tickets are worth 40 earned coins per three.
- Paid-coin purchases aren't offered in this build because there is no remaining paid-coin sink. Previously paid coins are retained, not used for spins.

## Preflight

Import assets with Godot 4.7.2. Run the dedicated pool and portrait tests (each portrait case needs an empty `XDG_DATA_HOME`) or run `python tests/batch30_release_gate.py --logs BACKUP_DIR`. The portrait script accepts `--small` for 375×667 and `--pictures=DIR` in a native window. Phone UI review: open the wheel, inspect odds without paying, spin, equip, compare both collection categories, and relaunch to check the last reveal.
