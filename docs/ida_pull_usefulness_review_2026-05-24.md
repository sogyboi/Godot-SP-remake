# IDA Pull Usefulness Review - 2026-05-24

Reviewed from `ref/recovered_notes/ida_pulls/`:

- `og_scene_quest_pull_2026-05-24.md`
- `og_scene_inven_pull_2026-05-24.md`
- `og_scene_medal_pull_2026-05-24.md`
- `og_scene_battle_hub_pull_2026-05-24.md`
- `og_scene_myinfo_pull_2026-05-24.md`
- `og_scene_option_pull_2026-05-24.md`
- `og_intro_title_login_pull_2026-05-24.md`

## Bottom Line

The most useful pulls are `SceneMedal`, `SceneBattle`, `SceneQuest`, and `SceneInven`. They expose real contracts where the remake either has a simplified version, a broader offline replacement, or hardcoded assumptions that differ from the original client.

`SceneMyInfo` and `SceneOption` are also useful, but mostly as polish and fidelity guides because large parts already exist. `SceneIntro/Title/Login` is the lowest priority because the remake already has a working boot/profile setup path and the pull is mostly presentation detail.

## Priority Findings

| Priority | Pull | Usefulness | Current Repo Cross-Check |
|---|---|---|---|
| High | `SceneMedal` | Gives the missing model shape for normal/premium medals: 8-byte normal entries, lock byte, three visual states, separate normal/premium chest endpoints, and MEDALBOX lock cost. | `scripts/main_menu_ida_reconstruction.gd` has an emblem screen, but it is a simplified six-slot level/lock system using `emblem_levels`, `emblem_locks`, and ticket-driven random upgrades. This pull is the best source for making it closer to OG. |
| High | `SceneBattle` | Confirms Battle hub gate, timer, grade popup, and the six grade thresholds: Bronze, Silver, Gold, Platinum, Emerald, Diamond at 50/200/500/1000/2000. | Battle Mode is already substantial in `scripts/game_state.gd`, `scripts/main_menu_ida_reconstruction.gd`, and `data/battle_mode_config.json`, but current weekly reward tiers are score buckets like top 100/top 1000/participant rather than OG grade thresholds. |
| High | `SceneQuest` | Confirms QuestModel fields and the normal/hard tree: worlds 0/1 use 6 stages, world 2 hard uses 4 stages, with `HARD_TYPE`, `HARD_NUM`, and `LIMIT_LV`. Also gives a reward icon taxonomy. | `scripts/quest_campaign_catalog.gd` currently exposes a global `stages_per_dungeon()` and clamps stages to `STAGES_PER_DUNGEON`, so hard-mode 4-stage dungeons need explicit modeling before hard mode is added. |
| High | `SceneInven` | Corrects scope: OG SceneInven is only two hardcoded rows, Wine and Locker Key. Battle consumables live as AccountModel counters but are displayed elsewhere. | The remake Inventory menu is intentionally broader and account-wide. Keep that if desired, but do not treat it as exact OG SceneInven. Battle consumables already exist in `GameState` and `BattleItemTray`; this note validates keeping them out of the SceneInven-equivalent row list. |
| Medium | `SceneMyInfo` | Useful for fixed panel order, 14-resource 7x2 resource panel, three wine panels, friend-code copy, and attendance exchange costs 10/30/50/70. | The remake already has MyInfo, friend-code clipboard copy, consumable rows, and 10/30/50/70 attendance exchanges. Current resource list is broader than OG, so this is mostly a fidelity pass if we want the screen closer to original. |
| Medium | `SceneOption` | Confirms OG option sections, local persistence, 14 language entries, and the original server-backed push toggles. | The remake has a larger offline/local push system and 13 language buttons. OG has separate simplified/traditional Chinese entries, so language options are one concrete mismatch. Withdrawal maps conceptually to the existing account reset flow, not a literal server `leaveGame`. |
| Low | `SceneIntro/Title/Login` | Good presentation reference: `title_0.jpg`, blinking "Tap to start", first-run intro phases, nickname `CCEditBox`. | The remake already has `BootFlow`, splash, and profile setup. Use this later for boot polish, not core gameplay fidelity. |

## Best Next Uses

1. Convert `SceneMedal` into a proper emblem/medal backlog item: normal entry count, lock byte, acquired/locked/unlocked states, normal vs premium chest behavior, and MEDALBOX cost.
2. Add Battle Mode grade data beside the offline ladder: Bronze/Silver/Gold/Platinum/Emerald/Diamond thresholds and a grade popup/snapshot.
3. Before hard mode work, adjust quest data helpers so stage count can depend on world/hard mode instead of only `STAGES_PER_DUNGEON`.
4. Treat `SceneInven` as a scope guard: if an OG-exact inventory screen is made, it should show Wine and Locker Key only; battle consumables belong in battle item or MyPage item surfaces.
5. Use `SceneMyInfo` and `SceneOption` for later visual/fidelity cleanup, especially the MyInfo resource count/order and the missing simplified/traditional Chinese split.

## Do Not Over-Apply

- Do not collapse the current broad Inventory menu unless the goal is explicitly "exact OG SceneInven"; the current account inventory is useful as a remake/debug-facing surface.
- Do not replace the current local push system with the older server push assumptions. The IDA pull is useful for labels and legacy behavior, but the offline remake needs local scheduling.
- Do not spend a gameplay milestone on Intro/Title/Login unless the user asks for boot polish. It is mostly atmosphere and first-run flow detail.
