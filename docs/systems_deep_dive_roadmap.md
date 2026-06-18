# Spirit Stones Systems Deep Dive Roadmap

Last updated: 2026-06-10

## Purpose

This document is the working research and roadmap artifact for the next broad Spirit Stones systems pass. It is intentionally not a final design bible. It captures what exists in the current repo, what is missing or risky, and which implementation epics should happen next.

The current priority is all three tracks together:

1. Foundations first: unify contracts for events, banners, rewards, drops, and block IDs.
2. Christmas banner milestone: ship a December-only event that feels integrated, shows card drops clearly, and routes into summon/attendance/content correctly.
3. Endgame longevity: turn bare-bones local/fixture systems into longer-lived loops through data-first expansion before larger online/server authority.

## Current System Map

### Boot And State Flow

- Project boot points to `scenes/BootFlow.tscn` through `project.godot`, then reaches `scenes/MainMenuIDAReconstruction.tscn`.
- `scripts/game_state.gd` is the central autoload/state owner. It owns profile defaults, save sanitization, time-gated resets, currencies, rewards, summons, missions, battle completion, Battle Mode, WorldBoss/Raid/BossRaid, Hellboss, guild state, and equipment.
- `scripts/main_menu_ida_reconstruction.gd` is the main UI shell. It owns most reconstructed menus, including event banners, notice feed, summon menu, attendance, emblem, legend stone, Battle Mode, guild, WorldBoss/Raid, inventory, and debug visual targets.
- `scripts/battle_scene.gd` consumes battle configs, board layouts, gimmick layouts, active/special block behavior, PvP/worldboss variants, and battle-end routing.
- `scripts/quest_campaign_catalog.gd` builds quest battle configs and reward rows from recovered/local data.

### Shared Reward Flow

Most grantable rewards should pass through:

- `scripts/game_state.gd::_apply_reward_rows()`
- `scripts/game_state.gd::_apply_reward_row()`

Known row styles already in use include:

```gdscript
{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 25000}
{"grant_kind": "legend_stone", "stone_id": 3, "amount": 1}
{"grant_kind": "catalog_card", "catalog_id": 703, "amount": 1}
{"grant_kind": "random_equipment", "filters": {...}}
{"grant_kind": "equipment_item", "item_id": 12, "amount": 1}
```

Battle victory rewards can arrive through repeatable rows, clear bonus rows, perfect bonus rows, and stage reward slots. This means future mission rewards should use existing reward-row plumbing whenever possible, instead of adding one-off menu grants.

## Event, Banner, Notice, Attendance, And Summon Systems

### Current Files

| Area | Current source | Notes |
| --- | --- | --- |
| Custom event banners | `data/event_banner_definitions.json` | Month/day-gated schema exists, currently only Valentine SR cards. |
| OG event carousel/list | `data/og_event_banner_list.json` | 13 visible OG-style banner entries with routes such as shop, cards, hellgate, evolve, enchant, attendance, and info. |
| Notices | `data/notices/notice_feed.json` | Powers Notice/Patch Notes. |
| Update center | `data/update/update_config.json` | Powers update/version information. |
| Summon tabs/offers | `data/summon_snapshot_data.json` | Owns summon tab banners, offer IDs, prices, dates, draw counts, pools, featured ids/rates, rarity weights, pity, and sale text. |
| Card drop policy | `data/card_drop_policies.json` | Defines drop-form policy behavior for summon and quest rewards. |
| Attendance | `data/attendance_calendar_events.json` | Uses real-month rotation and already has a December event with Christmas Anxo. |

### Current UI And Runtime Owners

- `main_menu_ida_reconstruction.gd` owns `_ensure_event_banner_ui`, `_refresh_event_banner_ui`, `_active_event_banner_definition`, `_event_banner_is_active`, `_load_og_event_banner_entries`, `_open_og_event_list_overlay`, `_handle_og_event_banner_pressed`, `_open_event_banner_popup`, and `_populate_event_banner_popup`.
- `main_menu_ida_reconstruction.gd` also owns notice loading/display and summon UI/reveal routing.
- `game_state.gd` owns `get_summon_snapshot`, `get_summon_tab_snapshot`, `perform_summon`, offer windows, pool/rarity selection, featured selection, pity, purchase state, and summon banner runtime state.
- `scripts/summon_reveal_overlay.gd` owns the reveal overlay and summon-again flow.

### Important Finding

There are two banner concepts today:

- `data/event_banner_definitions.json` has month/day gating.
- `data/og_event_banner_list.json` is the visible carousel/list source.

The main hub currently prefers the OG event list whenever it has entries. That means the custom active-banner path is effectively fallback-only while `og_event_banner_list.json` is populated. A December banner should not be implemented as "just add one JSON row" until the carousel/source priority is unified.

### Christmas Banner Current Truth

- December attendance already exists as `daily_december_10_day`.
- The featured December card is catalog/card `703`, label `Christmas Anxo`.
- Christmas card assets exist through the normal card/unit asset paths, including `card_703`, `card_t_703`, and `unit_703` references.
- There is no confirmed `ref/events` Christmas event banner image in the current repo.
- `summon_snapshot_data.json` can already model a Christmas offer with featured IDs, offer windows, pool weights, rates, and pity, but the event banner and summon banner are not currently tied together.

### Required Foundation Before Christmas Implementation

Create a single event/banner contract that can answer:

- Is this event active right now?
- Should it appear in the hub carousel?
- Should it appear in the OG event list overlay?
- What route does it open: popup, attendance, summon tab, shop, card list, notice, or info?
- Which card IDs are featured?
- Which summon tab/offer IDs are linked?
- What drop/rate table should the player see?
- Which art should be used for the hub banner, popup header, and summon tab?

Recommended minimal v1 fields:

```json
{
  "id": "christmas_cards_december",
  "title": "Christmas Cards",
  "active_window": {
    "mode": "local_month_day",
    "start_month": 12,
    "start_day": 1,
    "end_month": 12,
    "end_day": 31
  },
  "visibility": {
    "hub_carousel": true,
    "event_list": true,
    "notice_feed": false
  },
  "route": {
    "kind": "summon",
    "tab_id": "card",
    "offer_id": "christmas_card_pack"
  },
  "banner_path": "res://ref/events/christmas_banner.png",
  "featured_catalog_ids": [703, 704],
  "drop_display": {
    "source": "summon_offer",
    "show_featured_cards": true,
    "show_rarity_rates": true,
    "show_pool_preview": true
  }
}
```

This shape is a planning target, not a confirmed final schema. It should be adapted to the current JSON style during implementation.

## Gimmick And Special Block Systems

### Current Runtime Support

`scripts/battle_scene.gd` currently supports these broad groups:

- Normal color blocks: red, blue, green, yellow.
- Special/player tiles: rainbow, bomb/dynamite, arrow/triple arrow, sword/double sword, potion/advanced potion, ignite, hammer, skull, holywater, paint.
- Stage gimmick overlays/fixed concepts: lock `1`, ivy `8`, ice `9`, eye `17`, X2 `21`, bone `22`, shift `25`, pipe `26`, door `32`.

Current production visuals are mostly static atlas/crop regions in `battle_scene.gd`, with authored templates in `scenes/battlescene.tscn` and extra authored blocks in `block_type.tscn`.

### Current Asset Sources

- `ref/assets/block_reconstructed_parsed.json`: parsed block atlas manifest.
- `ref/assets/medium/puzzle_parsed.json`: puzzle/effect frames, including holywater-style effects.
- `ref/assets/og_gimmick_crops/`: cropped OG gimmick art.
- `scripts/og_block_gallery_scene.gd`: reference/gallery view of OG block concepts.
- `ref/recovered_notes/og_special_gimmick_block_full_pull_2026-05-12.md`: recovered OG behavior/art notes.
- `ref/recovered_notes/ida_pulls/og_block_sprite_and_gimmick_full_pull_2026-05-24.md`: later recovered mapping notes.

### Coverage Gaps

The recovered OG/gallery data includes more concepts than production runtime currently supports:

- blackhole
- devil potion
- bubble
- wood
- buff/enemy buff
- smoke/smog
- cannon
- ghost
- iron/X
- bonehead
- rainbow tool
- devil timer
- holly/holy timer
- countdown families
- shield
- soldering
- weight

Some are only gallery/reference content today. Several still have unresolved behavior or incomplete art/animation mapping.

### Major Risk: ID Mapping Conflict

The current battle runtime uses existing local IDs such as `17 = eye`, `22 = bone`, and `32 = door`. Later recovered OG pull notes describe a different stage-ID/type table. Before adding every missing block to production missions, the implementation needs one authoritative mapping layer.

Recommended rule:

- Do not directly replace current local IDs in production configs until a compatibility mapping is documented.
- Add a registry layer that can preserve current stage behavior while mapping OG names/IDs to runtime behavior types.

### Gimmick Registry Target

Future implementation should define each block/gimmick with:

- stable runtime key
- OG ID(s), if known
- current local ID(s), if any
- display name
- behavior class: tile kind, overlay gimmick, fixed block, timed block, boss/scripted effect, special player tile
- asset source and frame names
- idle animation frames
- hit/clear animation frames
- spawn/refill rules
- blocking/selection rules
- special-wave interaction rules
- test fixture expectations

### Implementation Areas To Expand

- Constants and registries in `battle_scene.gd`.
- Stage layout/group output in `quest_campaign_catalog.gd`.
- Spawn/refill paths: stage gimmick application, slot spawn, random tile selection, collapse/refill.
- Resolution paths: blocking checks, gimmick hit handling, per-turn advancement, wave targeting, fixed/floor behavior, manual selection behavior.
- Asset loading: move away from hardcoded static crop-only visuals for blocks that have multi-frame OG art.
- Tests: expand `combat_debug_block_tools_smoke`, add visual frame assertions, and use gallery capture as a reference sanity check.

## Spirit Stones, Legend Stones, Emblems, And Items

### Current Spirit Stone Truth

"Spirit Stones" now refers to the 12 finite numbered Legend Stone collectibles, not the old numeric `spirit_stone` profile counter.

The implementation uses structured reward rows:

```gdscript
{"grant_kind": "legend_stone", "stone_id": 3, "amount": 1}
```

Current policy:

- Direct unique stones come from campaign milestone bosses only.
- Each unique stone is earned once, on first clear.
- Fresh profiles start with no owned Legend Stones.
- The old numeric `spirit_stone` save field remains for migration safety, but is no longer a normal player-facing currency/reward/debug row.
- Existing numeric `spirit_stone` reward sources were converted to ordinary growth rewards.
- Events, banners, Hellgate, world boss, late-game modes, and shops should support the system with growth rewards or guidance, not unique stone grants.

Implemented campaign milestones:

- Brikeaz stones 1-4: Human City, Volcanic Island, Underwater City, and Brikeaz Volcanic Zone final bosses.
- Lysis stones 5-8: Echo Forest, Quiet Forest, Sewer, and Lysis Volcanic Zone final bosses.
- Land of Trials stones 9-12: Land of Ice, Land of Lava, Land of Heat, and Land of Miracles final bosses.

### Legend Stone Truth

The menu/profile tracks:

- `legend_slots`
- `legend_selected_stone`
- `legend_inventory`

Legend Stone grants now increment `legend_inventory[stone_id - 1]` and are skipped if the player already owns or has slotted that stone. Mission preview, battle reward reveal, and the Legend Stone menu have support for numbered stone rewards/source hints.

Current follow-up gap:

- Do a visual QA pass for the milestone mission preview, battle reward reveal, and locked/unowned Legend Stone menu states.
- Keep future reward placement checks focused on preventing non-campaign systems from accidentally granting `legend_stone`.

### Emblem Truth

Emblem progression currently lives in:

- `emblem_levels`
- `emblem_locks`
- `emblem_locked_slots`
- selected emblem state

The current player-facing progression is chest-based. Opening normal/premium emblem chests consumes tickets and upgrades emblem levels. There is no direct `grant_kind: emblem` reward row today.

Recovered quest text mentions emblem-like rewards such as Sky Emblem, Red Emblem, and Violet Emblem, but the current evidence is not enough to know exact server drop rates, amounts, or mapping.

Recommended first policy:

- Short term: grant emblem tickets from missions/events so the existing chest system remains the progression path.
- Medium term: add a structured direct emblem reward only after deciding whether an emblem reward means a level bump, an emblem shard/currency, a chest ticket, or a collectible emblem item.

Possible future direct row:

```gdscript
{"grant_kind": "emblem_ticket", "tier": "normal", "amount": 1}
```

or:

```gdscript
{"grant_kind": "emblem_progress", "emblem_id": "sky", "amount": 1}
```

Do not implement both without a clear conversion rule.

### Item And Equipment Truth

- Equipment rewards are already supported by `equipment_item` and `random_equipment`.
- Consumables and mix stones mostly behave as profile counters.
- Mix stone reward icon mapping already has special cases.
- Numbered Legend Stone reward icons now use the stone atlas path; future item/equipment work should avoid re-exposing the legacy numeric `spirit_stone` counter as a normal inventory currency.

## Late Game And Longevity Systems

### Existing Systems

| System | Current state | Main gap |
| --- | --- | --- |
| WorldBoss/Raid/BossRaid | Data-driven local fixture with attempts, shared HP style data, rankings, reward tiers, participation, duplicate-claim prevention. | Exact seasons, rotations, HP, raid keys, ranks, and reward rows are fixture truth, not server truth. |
| Hellboss | Local post-mission encounter with catalog/scaling and friend-help style state. | Needs more boss variety, rewards, and clearer long-term loop placement. |
| Battle Mode/PvP | Local rivals, weekly season, score/rating, pending matches, shop, PvP duel config. | Mostly simulated/local; reward-tier behavior has suspicious logic to verify. |
| Guild | Local guild shell with members, upgrades, explorer, guild war, rankings, attendance. | Local rows only; explorer has limited archetypes/slots; real guild/social authority is future work. |
| Daily Dungeon | Reward routes and boost/key concepts exist. | Base clears appear unlimited if only boosts consume keys; entry rules need design verification. |
| Hellgate | Separate gate/catalog/reward loop exists. | Weekly chest claim behavior may be too restrictive. |
| Attendance/Roulette/Missions | Daily/weekly cadence exists. | Needs clearer ties into events and late-game resource goals. |

### Suspicious Behaviors To Verify Before Expanding

- Battle weekly reward tier selection may overwrite the best matching tier with later/lower tiers.
- Battle reward claiming may grant a generic ranking envelope instead of the actual tier reward rows.
- Hellgate weekly rewards appear to use one `weekly_claimed` flag across all threshold chests.
- Daily Dungeon boost consumes keys, but base entry may not.
- `refresh_time_gated_profile_state()` is already broad and coupled. More timers should be added carefully.

### Data-First Longevity Expansion

Before adding backend authority, improve local longevity by expanding:

- WorldBoss/Raid rotations.
- BossRaid helper scenarios.
- Hellboss boss catalog and spawn pacing.
- Guild Explorer mission archetypes, durations, forces, and rewards.
- Guild War weekly reward tiers and boss scaling.
- Battle Mode rival pools, rank brackets, shop rotations, and reward clarity.
- Daily/weekly mission objectives tied to the above systems.
- Event-specific reward windows and drop displays.

This keeps scope controllable and gives the game more life before online/server work raises the risk.

### Future Online Direction

The existing online docs point toward Cloudflare Workers + D1 as the likely backend foundation for:

- friend profiles
- hearts/activity
- async PvP
- rankings
- event banners
- notices
- worldboss seasons
- guild membership
- guild war seasons

Do not make the Christmas or local endgame pass depend on backend work. The local contract should be shaped so backend configuration can replace or override it later.

## Roadmap Epics

### Epic 1: Foundation Contracts

Goal: make events, banners, drops, rewards, and block IDs coherent enough for content work.

Tasks:

- Define a unified event/banner contract and document migration from current custom/OG banner split.
- Decide event source priority: active seasonal entries should be able to appear alongside OG carousel entries.
- Add a drop-display contract that can read from a linked summon offer or explicit card list.
- Decide structured reward rows for legend stones and emblem progression/tickets.
- Build a block/gimmick registry that maps current local IDs and recovered OG IDs without breaking existing stages.
- Add or update contract smokes for each new contract.

Acceptance criteria:

- A banner can be active by date and still appear in the visible carousel.
- A banner can route to summon, attendance, info popup, card preview, or notice.
- Reward rows can express the next planned stone/emblem grants without one-off code.
- Block IDs have a documented compatibility layer before new production stage content uses them.

### Epic 2: Christmas Banner Milestone

Goal: ship a December-only event that feels native to the game.

Tasks:

- Add Christmas event entry using the unified event/banner contract.
- Add or generate a Christmas banner asset under `ref/events/`.
- Link the event to December attendance and/or a Christmas summon offer.
- Add Christmas summon offer/pool if the event should drop cards through summons.
- Show featured cards and relevant rates/drop sources in the event popup.
- Include Christmas Anxo `703` and likely Christmas Anxo+ `704` if design approves both.
- Verify inactive behavior outside December.

Acceptance criteria:

- In December, the Christmas banner appears in the hub carousel/list.
- Outside December, it does not appear unless a debug/test date forces it.
- Tapping the banner opens the intended event/summon/drop-detail flow.
- Featured cards show correct art and names.
- Summon/drop display matches the actual linked offer data.

### Epic 3: Legend Stone Visual QA And Emblem Reward Placement

Goal: keep Legend Stones earned through campaign milestones while making related reward/source presentation clear.

Tasks:

- Capture and inspect milestone mission preview, battle reward reveal, and Legend Stone menu locked/source-hint states.
- Confirm all 12 milestone bosses show the intended specific stone and claimed/unowned state.
- Confirm Daily Dungeon, achievements, Battle Mode shop, Hellgate, world boss, attendance, seasonal events, and banners do not grant `legend_stone`.
- Keep emblem progression ticket-based for v1, or intentionally add a direct emblem progress row if the design calls for it.
- Backfill mission/reward summaries so players can see where these resources come from.

Acceptance criteria:

- A player can earn each Legend Stone from the intended campaign boss once and see it in preview/result/menu UI.
- Non-campaign systems provide growth rewards or guidance without bypassing campaign milestone stones.
- Emblem rewards have one consistent grant path.
- No reward source silently changes unrelated currencies.

### Epic 4: Gimmick Block Production Expansion

Goal: make every intended gimmick block work with correct art, asset, behavior, and animation.

Tasks:

- Build the block/gimmick registry.
- Audit all OG/gallery block assets and mark each as production-ready, missing art, missing animation, missing behavior, or unresolved ID.
- Implement missing runtime behavior in batches, starting with blocks that have clear art and behavior.
- Replace static overlay-only visuals with frame/animation-driven visuals where assets exist.
- Expand production stage generation so new gimmicks actually appear in battle.
- Add debug gallery and battle smokes for every supported gimmick.

Acceptance criteria:

- Each supported block has visible art, no missing texture, and deterministic test coverage.
- Each supported block has documented interaction rules.
- Stage generation can emit new blocks intentionally.
- Unsupported or unresolved OG concepts are listed as backlog, not half-wired production content.

### Epic 5: Endgame Longevity Data Expansion

Goal: make late-game loops last longer before online/server authority is added.

Tasks:

- Fix suspicious reward-tier/claim/key behaviors before expanding rewards.
- Add more WorldBoss/Raid/BossRaid rotations and reward tiers.
- Add more Hellboss bosses and clearer spawn/reward pacing.
- Expand Guild Explorer missions and Guild War weekly loop.
- Expand Battle Mode reward brackets, rival variety, and shop rotations.
- Tie daily/weekly/event missions into these systems.

Acceptance criteria:

- Late-game players have multiple weekly goals with visible rewards.
- Reward claims grant the intended tier rows and cannot be double-claimed.
- Attempts/keys/stamina rules are clear in UI and state.
- Added content is data-driven where possible.

## Verification Plan

Use the project's existing verifier stack after implementation passes. The remembered broad base is:

```powershell
tools/task_verifier.ps1 --changed-only --fast --ui --battle --max-runs 12 --timeout 180
```

Targeted smokes to use or expand:

- Event/banner: `tools/event_banner_carousel_capture.gd`, `tools/og_event_list_overlay_smoke.gd`, `tools/og_event_banner_touch_scroll_smoke.gd`.
- Attendance: `tools/attendance_calendar_state_smoke.gd`, `tools/attendance_calendar_main_menu_smoke.gd`.
- Summon: `tools/summon_menu_polish_smoke.gd`, `tools/summon_pool_distribution_smoke.gd`, `tools/summon_reveal_overlay_smoke.gd`, `tools/summon_og_probability_weight_smoke.gd`.
- Rewards: `tools/reward_save_recovery_smoke.gd`, `tools/og_inventory_fidelity_smoke.gd`, targeted reward-row probes.
- Gimmicks: `tools/combat_debug_block_tools_smoke.gd`, `tools/combat_board_rules_smoke.gd`, `tools/active_party_skill_smoke.gd`, `tools/og_block_gallery_capture.gd`.
- Endgame: `tools/world_boss_raid_production_contract_smoke.gd`, `tools/worldboss_raid_damage_commit_smoke.gd`, `tools/worldboss_raid_reward_tiers_smoke.gd`, `tools/hellboss_encounter_flow_smoke.gd`, `tools/battle_mode_edge_cases_smoke.gd`, `tools/battle_pvp_duel_flow_smoke.gd`, `tools/guild_war_weekly_loop_smoke.gd`, `tools/guild_menu_smoke.gd`.

## Open Design Decisions

- Should the Christmas event card source be summon-only, attendance-only, mission/event reward, or all three?
- Should Christmas Anxo+ `704` be featured alongside Christmas Anxo `703`?
- Should event windows use local device date for offline play, server-configured windows later, or both with local fallback?
- Should emblem drops become direct progression, chest tickets, shards, or collectible emblem items?
- How much extra visual/source guidance should the milestone Legend Stone path get beyond mission preview, battle reward reveal, and Legend Stone menu hints?
- Which OG block ID table is authoritative, and how should current local IDs be preserved?
- Which late-game loop is the first "real" long-term target: Battle Mode, WorldBoss/Raid, Guild War, Hellboss, or Daily Dungeon?

## Next Implementation Order

1. Write the event/banner contract and merge custom/OG banner visibility rules.
2. Add test-date support or fixture injection for seasonal banner smokes.
3. Implement the Christmas banner and drop-display path.
4. Visually QA Legend Stone milestone reward presentation and decide emblem reward rows.
5. Build the gimmick registry and resolve ID mapping.
6. Expand one batch of gimmick blocks with art/animation/tests.
7. Fix suspicious late-game reward/key behaviors.
8. Expand late-game content data in small, tested batches.
