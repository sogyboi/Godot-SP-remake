# OG Card Ability Correction Notes

Source anchor: `ref/recovered_notes/card_active_skill_timer_og_ida_pull_2026-05-21.md`.

## Manual Active Skills

- OG manual card skills come from the card `SK` / `SK_TURN` fields, not the `B_SK` passive table.
- `ScenePuzzle::initUnit()` builds each player unit with active skill id, current countdown, and starting countdown. The current countdown starts at the card's `SK_TURN`.
- The countdown ticks down by 1 during the battle turn-over flow. At 0, the per-unit skill indicator becomes ready.
- Using the skill calls `Unit::skillOnOff(false)`, hides the ready indicator, and sets the current countdown to `10000`.
- That means a used active skill is effectively one-use for that battle. It should not recharge after another `SK_TURN` turns inside the same battle.
- Moving between internal enemy waves/stages does not rebuild player units, so ready/spent active skill state persists through that internal transition. A separate new level/battle starts a new `ScenePuzzle` and reinitializes units.

## Passive / Automatic Battle Skills

- OG battle skills are a separate `B_SK` table path with fields like key, type, AP type, battle-skill turn, condition, parameters, position, over, and loop.
- The passive/automatic battle-skill turn check can trigger on turn 1, an exact battle turn, or repeating battle-turn intervals depending on AP type, turn, and loop.
- `B_SK` must not be treated as a manual active skill id. A card can have passive/automatic behavior without getting a tappable active skill button or active ability callout.

## Smoke Coverage

- `tools/active_party_skill_smoke.gd` should prove active skills start from `SK_TURN`, become usable when forced ready, and enter the OG one-use `10000` countdown lockout after a successful use.
- `tools/passive_battle_skill_smoke.gd` should prove B_SK-only cards register passive runtime effects while keeping `party_skill_states` inactive and avoiding the active ability callout path.

## Current Runtime Boundary

This correction pass wires the recovered active families and normalized passive static values into runtime. Passive `TYPE/AP_TYPE/OVER/LOOP` dispatch remains approximated where the exact server/runtime table has not been recovered, and those affected passive details are labeled as approximate in the battle UI.
