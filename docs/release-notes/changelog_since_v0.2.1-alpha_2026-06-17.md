# Changelog Since v0.2.1-alpha

Generated: 2026-06-17

Scope: local changelist for work in `<user-home>\Documents\godot-spirit-stone-remake` since the last verified pushed tester APK and Windows package.

## Baseline Used

Best available pushed baseline: `0.2.1-alpha`, version code `13`.

- GitHub release: `https://github.com/sogyboi/spirit-stone-tester-builds/releases/tag/0.2.1-alpha`
- Published: `2026-05-27T23:53:55Z` (`2026-05-27 16:53:55` PDT)
- Local release folder: `build/release/v0.2.1-alpha/`
- Public latest manifest: `https://github.com/sogyboi/spirit-stone-tester-builds/releases/latest/download/release_manifest.json`
- Local publish proof:
  - `build/release/logs/publish_0.2.1-alpha_20260527_164746.log` says the draft release was created, assets uploaded, README updated, and the release published.
  - `build/release/logs/publish_0.2.1-alpha_20260527_165359.log` says the public manifest was verified.

Baseline artifact hashes:

| Artifact | Local path | Size | SHA-256 |
|---|---|---:|---|
| Android APK | `build/release/v0.2.1-alpha/SpiritStone-android-v0.2.1-alpha.apk` | 491,166,680 | `7FA1FC2AD0E983991803E6B93F46836D3A3504B81D2095A89C8FD73292C52E4D` |
| Windows zip | `build/release/v0.2.1-alpha/SpiritStone-windows-v0.2.1-alpha.zip` | 445,311,861 | `C181DB13F3E3B41DBD6A7DD9C952C8FC1A11F387AEEDD74680541E97CB4158D4` |
| Windows EXE | `build/release/v0.2.1-alpha/SpiritStoneRemake-v0.2.1-alpha.exe` | 104,697,344 | `D4E00F28CFFE6EC2B324740A313792336E9502343BB0E3313BDFCE02611A2335` |

Notes on baseline confidence:

- The active project checkout itself has no configured git remote, so "pushed" was confirmed through the tester-release GitHub API, local release manifest, and local publish logs.
- A local `<user-home>\Documents\spirit-stone-tester-builds` checkout still shows `origin/main` at the older `0.1.4` README commit, but the live GitHub release and public latest manifest both point to `0.2.1-alpha`.

## High-Level Player-Facing Changes

### Stability, Saves, And Data Hardening

- Hardened `GameState` against malformed save sections, invalid owned-card entries, compact-save edge cases, and live-plus-backup save recovery failures.
- Added stress smokes for data integrity, compact owned-card saves, legacy save compatibility, card picker extremes, sell-owned-cards persistence, and deeper stress scouting.
- Improved profile and boot handling around first-run/default state, invalid data repair, and runtime persistence safety.

Local evidence:

- `scripts/game_state.gd`
- `tools/data_integrity_torture_smoke.gd`
- `tools/owned_card_compact_save_smoke.gd`
- `tools/legacy_save_compatibility_smoke.gd`
- `tools/sell_owned_cards_persistence_smoke.gd`
- Signet recall returned June 17 data-integrity stress notes for bad section types, compact save retention, and double-invalid live/backup recovery.

### Startup, Package Size, And Release Tooling

- Added a load-time scout that separates first boot/menu instantiation cost from post-boot screen-open cost.
- Identified main-menu instantiation and all-resource export settings as the main APK/Windows package concerns, not battle entry.
- Added or updated release tooling around tester publishing, Android notification custom build prep, update-center metadata, `.gdignore` sentinels for generated folders, and release verification.
- Documented `RuntimeLayoutMover` as a release decision point because it is autoloaded while export presets exclude `addons/*`.

Local evidence:

- `docs/load_time_scout_2026-06-15.md`
- `tools/load_time_performance_probe.gd`
- `tools/publish_tester_release.ps1`
- `tools/publish_tester_release_gui.ps1`
- `tools/run_godot_tool.py`
- `data/update/update_config.json`
- `export_presets.cfg`
- `.ida-mcp/.gdignore`, `SDTs/.gdignore`, `cloudflare/.gdignore`, `ref/recovered_notes/.gdignore`

### Events, Notices, Attendance, And Seasonal Content

- Reworked the event-banner contract so live banners open useful popup-first flows and hide recovered OG banners that would promise unavailable Facebook, invite, friend-code, unrecovered reward, or expired sale behavior.
- Added seasonal/Christmas banner proof cases, December attendance hooks, summon-offer visibility checks, and card preview/source language for Christmas Anxo content.
- Improved Notice/Patch Notes and update-center coverage.
- Added attendance calendar main-menu coverage and event-list/carousel verification tools.

Local evidence:

- `docs/event_banner_readiness_matrix.md`
- `docs/systems_deep_dive_roadmap.md`
- `data/event_banner_definitions.json`
- `data/og_event_banner_list.json`
- `data/attendance_calendar_events.json`
- `data/notices/notice_feed.json`
- `tools/event_banner_readiness_smoke.gd`
- `tools/seasonal_event_banner_contract_smoke.gd`
- `tools/seasonal_christmas_banner_smoke.gd`
- `tools/seasonal_summon_offer_visibility_smoke.gd`
- `tools/notice_menu_patch_notes_smoke.gd`
- `tools/notice_update_center_smoke.gd`

Current caveat: the latest release verifier found a regression or fixture gap in `seasonal_event_banner_contract_smoke.gd`: event card tiles `703` and `704` did not open card detail in the current checkout.

### Summon, Cards, Drops, Evolution, And Catalogs

- Expanded summon and event offer data, including seasonal summon offer visibility and OG probability-weight checks.
- Added drop policy and probability-field coverage so quest/summon rewards can use more explicit card source rules.
- Added card-set, multicolor, card-face crop, and card portrait systems for richer card presentation across UI surfaces.
- Improved evolution feedback and badge consistency coverage.

Local evidence:

- `data/summon_snapshot_data.json`
- `data/card_drop_policies.json`
- `data/og_card_probability_fields.json`
- `data/card_set_catalog.json`
- `data/card_multicolor_catalog.json`
- `data/card_face_crop_manifest.json`
- `scripts/card_catalog.gd`
- `scripts/card_drop_policy.gd`
- `scripts/card_set_catalog.gd`
- `scripts/card_multicolor_catalog.gd`
- `scripts/card_face_crop_catalog.gd`
- `scripts/card_face_portrait.gd`
- `tools/summon_og_probability_weight_smoke.gd`
- `tools/summon_menu_polish_smoke.gd`
- `tools/summon_reveal_overlay_smoke.gd`
- `tools/card_drop_policy_rework_smoke.gd`
- `tools/card_set_catalog_contract_smoke.gd`
- `tools/multicolor_card_catalog_contract_smoke.gd`
- `tools/card_face_crop_catalog_smoke.gd`

### Combat, Rewards, Special Blocks, And Battle Feel

- Added or extended combat board rule coverage, combat debug block tooling, reward-flow smokes, damage preview checks, battle result/reward reveal work, boss dialogue, and first-monster discovery popup coverage.
- Added a data-driven OG special-block registry and moved the OG block gallery toward truthful sections and labels.
- Added visual/runtime proof passes for shift/moveable and lock-chain special block families while keeping broader uncertain block behavior reference-only.
- Added battle mode, PvP duel, rival war room, worldboss handoff/runtime, reward tier, guild war, hellboss, and hellgate coverage.

Local evidence:

- `scripts/battle_scene.gd`
- `scripts/battle_end_chest_reward_reveal.gd`
- `scripts/battle_end_reward_reveal_test.gd`
- `scripts/combat_boss_dialog_popup.gd`
- `scripts/combat_first_monster_discovery_popup.gd`
- `data/battle_mode_config.json`
- `data/battle_skill_new_normalized.json`
- `data/og_special_block_registry.json`
- `docs/special_blocks_og_reference.md`
- `docs/large_goal_video_driven_block_and_combat_polish.md`
- `tools/combat_board_rules_smoke.gd`
- `tools/combat_debug_block_tools_smoke.gd`
- `tools/battle_end_reward_flow_smoke.gd`
- `tools/battle_mode_rival_war_room_smoke.gd`
- `tools/battle_pvp_duel_flow_smoke.gd`
- `tools/battle_boss_encounter_dialog_smoke.gd`
- `tools/battle_first_monster_discovery_smoke.gd`
- `tools/special_block_lock_chain_smoke.gd`
- `tools/special_block_shift_moveable_smoke.gd`

### Menus, Social, Equipment, And Visual/UI Polish

- Added visual proof and smokes for Social/Friends online states, profile popup, heart actions, mailbox states, and backend/error states.
- Added equipment/menu capture artifacts around sell/equip/unequip/page controls and post-reopen behavior.
- Improved main-menu shell and submenu coverage, including tall-shell layout, menu evidence bundles, MyInfo/party/evolve/card popup surfaces, and bottom bar/menu transition behavior.
- Added runtime layout mover support and smoke coverage for layout overrides.

Local evidence and visual proof:

- `artifacts/screenshots/social_friends/manifest.json`
- `artifacts/screenshots/social_friends/social_friends_main_menu_online.png`
- `artifacts/screenshots/social_friends/social_friends_online_enabled.png`
- `artifacts/screenshots/social_friends/social_friends_profile_popup.png`
- `artifacts/screenshots/social_mailbox/manifest.json`
- `artifacts/screenshots/social_mailbox/mailbox_rewards.png`
- `artifacts/screenshots/social_mailbox/mailbox_backend_error.png`
- `artifacts/menu_capture/2026-06-17 04-15-36_equipment_perf_fix_png_main_menu_equipment/notes.md`
- `artifacts/menu_capture/2026-06-17 04-15-36_equipment_perf_fix_png_main_menu_equipment/phases/after_reopen/screenshot.png`
- `scripts/social_friends_scene.gd`
- `scripts/runtime_layout_mover.gd`
- `addons/layout_mover/`
- `tools/social_friends_scene_smoke.gd`
- `tools/social_friends_visual_capture.gd`
- `tools/social_mailbox_visual_capture.gd`
- `tools/menu_evidence_bundle.gd`
- `tools/main_menu_tall_shell_layout_smoke.gd`

### World Boss, Hellboss, Hellgate, Guild, And Late-Game Loops

- Added or refined local data and smokes for world boss/raid, hellboss encounters, hellgate weekly chests, guild menu flows, guild war weekly loop, battle mode rewards, stamina state, and related late-game rewards.
- Documented roadmap risks around weekly reward tiers, claim flags, keys, and local-vs-backend authority before further expansion.

Local evidence:

- `data/world_boss_raid_catalog.json`
- `data/hellboss_encounter_catalog.json`
- `data/hellgate_gate_catalog.json`
- `docs/systems_deep_dive_roadmap.md`
- `tools/worldboss_raid_reward_tiers_smoke.gd`
- `tools/world_boss_raid_catalog_smoke.gd`
- `tools/world_boss_raid_battle_framework_smoke.gd`
- `tools/hellboss_encounter_flow_smoke.gd`
- `tools/hellgate_weekly_chest_claim_smoke.gd`
- `tools/guild_menu_smoke.gd`
- `tools/guild_war_weekly_loop_smoke.gd`
- `tools/stamina_state_smoke.gd`
- `tools/stamina_level_caps_smoke.gd`

### OG Research, Provenance, Video Evidence, And Documentation

- Added video-reference audit docs and tools for recovering OG behavior from cached gameplay/reference media.
- Added special-block taxonomy evidence, focused block-polish contact sheets, and registry-backed gallery work.
- Added docs for video knowledge mining, local Qwen/Hermes VLM experiments, OG event pulls, OG combat reward payoff, missing special block videos, and broad systems roadmap/TODO tracking.
- Added provenance and warning-budget tooling to make future audits repeatable.

Local evidence and visual proof:

- `docs/video_reference_audit.md`
- `docs/video_knowledge_mining.md`
- `docs/video_knowledge_system_goal.md`
- `docs/local_qwen3vl_hermes_smoke.md`
- `docs/og_video_deep_dive.md`
- `docs/og_extra_video_pulls.md`
- `docs/og_combat_reward_payoff_pull.md`
- `docs/og_missing_special_block_video_pull.md`
- `artifacts/video_reference_audit/manifest.json`
- `artifacts/video_driven_block_polish/manifest.json`
- `artifacts/og_special_block_runtime_animation/phase_2_shift_moveable/manifest.json`
- `artifacts/og_special_block_runtime_animation/phase_3_lock_chain/lock_chain_contact_sheet.png`
- `tools/video_reference_audit.py`
- `tools/video_knowledge_miner.py`
- `tools/video_knowledge_hermes_batch.py`
- `tools/video_driven_block_polish_packager.py`
- `tools/provenance_index.py`
- `tools/warning_budget.py`

### Diagnostics And QA Harness

- Expanded the repo-native verifier stack around release, UI, battle, state fixtures, gestures, warning budgets, provenance, menu captures, visual diff triage, and Godot tool runs.
- Added many focused smoke scripts for current systems so future patches can run targeted proof instead of relying on manual inspection.

Local evidence:

- `tools/task_verifier.py`
- `tools/run_godot_tool.py`
- `tools/bug_bundle.py`
- `tools/state_fixture_forge.gd`
- `tools/gesture_input_recorder.gd`
- `tools/visual_diff_triage.py`
- `tools/provenance_index.py`
- `tools/menu_capture_runner.gd`
- `data/warning_budget_baseline.json`
- `docs/task_verifier.md`
- `docs/godot_tool_runner.md`
- `docs/bug_bundle.md`
- `docs/state_fixture_forge.md`
- `docs/gesture_input_recorder.md`
- `docs/visual_diff_triage.md`
- `docs/warning_budget.md`

## Verification Performed For This Changelist

- Godot MCP project check:
  - Godot version: `4.6.2.stable.official.71f334935`
  - Project: `godot-spirit-stone-remake`
  - Current MCP project info: 55 scenes, 299 scripts, 7119 assets, 23794 other files.
- Signet:
  - `signet status` reported daemon `v0.99.3` running.
  - Recall was used for release workflow, v0.2.1-alpha tester release, data-integrity stress, social/worldboss context, and event-banner work.
  - Two parallel recall calls briefly failed with "Could not reach Signet daemon"; a later `signet status` showed the daemon running again.
- Baseline release:
  - GitHub API returned release `0.2.1-alpha`, `draft=false`, `published_at=2026-05-27T23:53:55Z`, and 7 assets.
  - Public latest manifest returned `latest_version=0.2.1-alpha`, `latest_version_code=13`, Windows zip hash `c181db13...`, and Android APK hash `7fa1fc2...`.
  - Local hashes were checked for the APK, Windows zip, and Windows EXE.
- Repo verifier:
  - Command: `.\tools\task_verifier.ps1 --fast --release --skip-captures --max-runs 8 --name changelist_since_v0_2_1_alpha --timeout 180`
  - Report: `artifacts/task_verifier/20260617-201646-changelist_since_v0_2_1_alpha.json`
  - Result: 22 of 23 selected checks passed.
  - Passing checks included system integrity, mobile touch, main-menu UI audit, notice patch notes, notice update center, map region panel, quest payload/context, combat board, battle reward flow, reward save recovery, card drop policy, card economy, stamina state, guild menu, social friends, social menu embed, summon reveal, state fixture forge, and gesture input recorder.
  - Failing check: `seasonal_event_banner`.
  - Failure report: `artifacts/task_verifier/tool_runs/20260617-201705-seasonal_event_banner.json`
  - Failure detail: `SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_FAIL`; event card tiles `703` and `704` did not open card detail.

## Known Gaps Before Uploading A New Build

- No new APK, Windows zip, or EXE was built during this changelist pass.
- The shared checkout is very dirty. Local git history cannot represent a clean "since v0.2.1-alpha" diff because the source repo has no configured remote and many changes are uncommitted.
- This changelist used a mix of Signet recall, local file timestamps after the baseline publish time, local docs/artifacts, local publish logs, and live GitHub release metadata. It should be treated as a practical release-note inventory, not as a commit-perfect diff.
- Fix or consciously waive the current `seasonal_event_banner` failure before uploading a new tester build.
- Re-run a release verifier after any seasonal-event fix.
- Run fresh export/build validation for Android and Windows before upload, including public manifest verification after publish.
- Consider a fresh visual capture pass for any UI surfaces that changed after the newest existing captures.
