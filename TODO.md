# Spirit Stones Feedback To-Do

Source: player feedback pasted into Codex chat on 2026-06-03.

## Next Work / Menu Card UI Polish Items 4-7 - 2026-06-10

- [x] Polished Evolve screen readability.
  - Added visible `MAIN CARD` / `SUB CARD` slot badges over the OG add-card art.
  - Added `TAP TO SELECT` state badges and made the existing evolve guidance/status line visible.
  - Kept evolve rules and animation behavior unchanged.

- [x] Polished Enchant material readiness.
  - Added `MATERIALS 0/8` counter and per-slot `ADD MATERIAL` / `SELECTED` state labels.
  - Updated helper text to reflect selected material count, preview state, and gold requirement.
  - Disabled the Enchant button when the same logic says the action is unavailable.

- [x] Polished Equipment picker/readiness.
  - Card equipment picker now explains slot target, current item, available/equipped counts, and empty source guidance.
  - Equipment picker rows expose class label plus ready/current/move/half-bonus state when equipment exists.
  - Standalone Equipment menu remains behavior-stable.

- [x] Cleaned shared card-family picker navigation.
  - Card picker mode now shows a visible context strip such as `PICK MATERIAL CARD FOR ENCHANT - PARTY CARDS ARE HIDDEN`.
  - Existing collection tabs remain hidden during picker mode, preserving the current route model.

- [x] Visual proof captured.
  - Verified captures: `artifacts/menu_card_ui_polish/after_verified/`.
  - Key images: `evolve.png`, `enchant.png`, `cards_enchant_picker.png`, `equipment.png`, `card_equipment_picker_crop.png`.

- [ ] Optional next polish if desired.
  - Add a seeded equipment-row capture with real gear rows, not just the empty equipment state.
  - Add a selected-material visual capture where Enchant shows 2-3 selected material cards and the EXP preview delta.

## Next Work / Missing OG Special Block Video Pull - 2026-06-10

- [x] Ran a swarm-assisted deeper pull for reference-only and unresolved OG block families.
  - Timer lane: Devil Timer, Holy Water Timer, Countdown, Lightning/Blackhole, and Dark Holy Water.
  - Fixed/floor lane: Bubble, Wood, Smog/Fog, fixed color floors, and X Block.
  - Heavy/structure lane: Cannon, Anchor/Weight/Iron, Shield, Ghost, and Bonehead.
  - Tool/effect lane: Rainbow Tool / Effect and noisy block-looking power/UI effects.

- [x] Generated a rerunnable evidence pack.
  - Generator: `tools/og_missing_block_video_pull.py`.
  - Output root: `artifacts/og_missing_block_video_pull/`.
  - Full payload: `artifacts/og_missing_block_video_pull/candidates.json`.
  - Matrix CSV: `artifacts/og_missing_block_video_pull/candidate_matrix.csv`.
  - Overview contact sheet: `artifacts/og_missing_block_video_pull/overview_contact_sheet.jpg`.
  - Summary doc: `docs/og_missing_special_block_video_pull.md`.

- [x] Recorded the implementation decision.
  - The deeper pull did not find clean board-cell proof for any requested missing family.
  - Candidate hits are useful manual-playback leads, but remain weak because many are ordinary board frames, enemy/status art, area effects, or base Rainbow tile sightings.
  - Do not implement new Bubble, Wood, Smog/Fog, Cannon, Ghost, Shield, Anchor/Weight/Iron, X Block, timer, Lightning/Blackhole, Dark Holy Water, Bonehead, or Rainbow Tool gameplay from this video pull alone.

- [ ] Follow-up if we want to keep digging.
  - Manual raw playback from the candidate sheets, starting with Cannon, Shield, Ghost, X Block, and Rainbow Tool because they have the highest false-positive risk.
  - Search for additional late-game captures outside the 162-video cache if these families are important for production.

## Next Work / OG Block Taxonomy Correction Audit - 2026-06-10

- [x] Ran a second swarm-assisted pass focused on whether current gallery blocks are in the correct sections.
  - Taxonomy lane: every current gallery row got a recommended section or uncertainty label.
  - Behavior lane: separated current runtime behavior from recovered OG behavior and noted no-video cases.
  - Art/animation lane: identified static/misplaced art and the safest animation order.
  - False-positive lane: rejected enemy/status/UI-only hits from block taxonomy.

- [x] Generated the corrected block classification artifacts.
  - Output root: `artifacts/og_block_taxonomy_audit/`.
  - Matrix JSON: `artifacts/og_block_taxonomy_audit/block_classification_matrix.json`.
  - Matrix CSV: `artifacts/og_block_taxonomy_audit/block_classification_matrix.csv`.
  - Matrix Markdown: `artifacts/og_block_taxonomy_audit/block_classification_matrix.md`.
  - Swarm summary: `artifacts/og_block_taxonomy_audit/swarm_findings_summary.md`.
  - Priority family evidence: `artifacts/og_block_taxonomy_audit/priority_family_evidence.md`.
  - Visual summary: `artifacts/og_block_taxonomy_audit/block_taxonomy_contact_sheet.png`.
  - Evidence stills: `artifacts/og_block_taxonomy_audit/evidence_frames/`.
  - Evidence contact sheet: `artifacts/og_block_taxonomy_audit/evidence_frames_contact_sheet.jpg`.
  - Board crops: `artifacts/og_block_taxonomy_audit/evidence_crops/`.
  - Board crop contact sheet: `artifacts/og_block_taxonomy_audit/evidence_crops_contact_sheet.jpg`.

- [x] Confirmed current gallery coverage.
  - Current visible gallery rows audited: 50.
  - Suspected misplaced or misleading rows: 17.
  - Key corrections: split Skull, merge Moveable/Shift, move timer hazards into their own section, move Bubble/Wood/Smog/Cannon/Ghost into fixed/floor hazards, split X Block from X2 Damage, and stop treating enemy/status-only video hits as block proof.

- [x] Updated durable docs.
  - `docs/special_blocks_og_reference.md` now includes the second-pass taxonomy audit.
  - `docs/og_video_deep_dive.md` now points to the taxonomy correction addendum.

- [x] Implemented first slice: Special Block Registry + Gallery Section Cleanup.
  - Registry: `data/og_special_block_registry.json`.
  - Gallery source: `scripts/og_block_gallery_scene.gd`.
  - Registry smoke: `tools/og_block_gallery_registry_smoke.gd`.
  - Evidence pack: `artifacts/video_driven_block_polish/`.
  - Corrected sections now include base/wildcard tiles, player-generated specials, stage overlays, stage handlers/modifiers, timer hazards, fixed/floor hazards, unresolved concepts, and rejected false positives.
  - High-value fixes landed: Skull Timer moved out of player specials, Moveable/Shift merged, Holy Water Timer renamed, Smog/Fog renamed, X Block split from X2 and Anchor/Weight/Iron, Wood stopped reusing Ivy art, fixed red/blue/green/yellow floor rows were added, and Dynamite is treated as a Bomb Power alias.
  - Behavior intentionally unchanged: broader Bubble/Wood/Smog/Cannon/Ghost/Anchor/timer families remain reference-only until a runtime pass is scoped.
  - P0 gallery-animation candidates remain Shift/Moveable first, then Bone, Ivy, and Lock after missing animation sheets are mapped.

- [ ] Next implementation after registry: Special Block Runtime Visual Adapter.
  - Detailed swarm-ready goal: `docs/og_special_block_full_runtime_animation_goal.md`.
  - [x] First slice landed: Shift/Moveable runtime visual adapter.
    - Runtime adapter: `scripts/battle_scene.gd`.
    - Registry status: `stage_shift_moveable` now has `implemented_runtime_visual_adapter`.
    - Smoke: `tools/special_block_shift_moveable_smoke.gd`.
    - Captures: `artifacts/og_special_block_runtime_animation/phase_2_shift_moveable/`.
  - [x] Second slice landed: Lock/Chain runtime visual adapter.
    - Runtime adapter: `scripts/battle_scene.gd`.
    - Registry status: `stage_lock_chain` now has `implemented_runtime_visual_adapter`.
    - Smoke: `tools/special_block_lock_chain_smoke.gd`.
    - Captures/contact sheet: `artifacts/og_special_block_runtime_animation/phase_3_lock_chain/`.
    - Visual source note: the video-matched chain ring region is used; the recovered sprite named `lock_block_0.png` was checked but is not the stage-chain overlay.
  - Keep battle behavior stable while introducing registry-backed visual adapters for currently implemented gimmicks only.
  - Next candidates remain Bone and Ivy, but only after mapped animation/source evidence is strong enough.
  - Add focused behavior smokes before any runtime visual routing: lock, ivy, ice, eye, X2, bone, shift, pipe, and door.

## Next Work / OG Video Deep Dive + Special Blocks Reference - 2026-06-10

- [x] Packaged a deep-review evidence set from the 162 MP4 video audit.
  - Source cache: `<user-home>\Documents\Projects\Spiritstones Master DOC\tools\vision-scrub\cache`.
  - Output root: `artifacts/og_video_deep_dive/`.
  - Generated contact sheets and evidence JSON for special blocks, combat, menus, and rewards.
  - Packager: `tools/og_video_deep_dive_packager.py`.

- [x] Used swarm to split the review.
  - Special blocks: confirmed the recovered IDA block taxonomy is larger than the current runtime and flagged the raw ID conflict.
  - Combat/Hellgate: confirmed OG combat feel, timer-driven enemies, stacked damage bursts, and red/dark Hellgate/Hellboss flow.
  - Menus: confirmed OG hub, more-menu, shop, cards, summon, and evolve patterns.
  - Rewards: confirmed card-forward victory, boss bonus spin, Hellboss result/ranking surface, equipment reveal, and Battle Mode result patterns.

- [x] Saved durable reference docs.
  - Deep-dive overview: `docs/og_video_deep_dive.md`.
  - Special block reference: `docs/special_blocks_og_reference.md`.
  - Current block gallery reference: `artifacts/screenshots/og_block_gallery_full.png`.
  - Special block candidate contact sheet: `artifacts/og_video_deep_dive/special_blocks/special_blocks_contact_sheet.jpg`.

- [x] Verified current block reference tooling.
  - Godot MCP project check passed for `godot-spirit-stone-remake` on Godot `4.6.2.stable.official.71f334935`.
  - Passed: `COMBAT_DEBUG_BLOCK_TOOLS_SMOKE_OK` in `artifacts/godot_tool_runs/20260610-163250-combat_debug_block_tools_smoke.json`.
  - Passed with graphics: `OG_BLOCK_GALLERY_CAPTURE_OK` in `artifacts/godot_tool_runs/20260610-163302-og_block_gallery_capture.json`.
  - Refreshed gallery pictures are mirrored under `artifacts/og_video_deep_dive/special_blocks/current_gallery/`.
  - Note: the same gallery capture hit a headless dummy-rendering warning budget before the graphics rerun passed.

- [x] Completed first registry/gallery pass.
  - Added registry data that separates current local stage IDs from recovered OG stage-special IDs and OG block type IDs.
  - Updated the debug gallery to consume registry rows through GDScript art adapters.
  - Captures: `artifacts/screenshots/og_block_gallery_full.png` plus section crops in `artifacts/screenshots/`.
  - Focused evidence pack: `artifacts/video_driven_block_polish/video_driven_block_polish_contact_sheet.jpg`.
  - Remaining animation work is runtime-adapter work, not taxonomy cleanup.

- [ ] Follow-up review queue.
  - Raw playback/crop-confirm `0s59y_u_d6Q`, `2eembusldWI`, `k0opc2kM264`, `friEi4CypTw`, `3ktTymTQ4A8`, `2nqsoc9NliM`, `kH2DEwNq-FY`, `cejEl7yua7Y`, `DI8twxLUHVc`, and `8tPluOx-8XA`.
  - Keep exact server-owned reward tables, Hellgate spawn/rank data, card odds, and attendance payloads marked uncertain until source rows are recovered.

## Next Work / Video Reference Audit Index - 2026-06-10

- [x] Built a first-pass audit index for the 162 Spirit Stones reference MP4s.
  - Source cache: `<user-home>\Documents\Projects\Spiritstones Master DOC\tools\vision-scrub\cache`.
  - Output root: `artifacts/video_reference_audit/`.
  - Audit doc: `docs/video_reference_audit.md`.
  - Generated manifest, CSV index, per-video metadata, 162 contact sheets, 162 keyframe folders, and a top-25 overview image.

- [x] Used swarm to cross-check the evidence model.
  - Existing `vision-scrub` artifacts are useful for combat/stage leads and coarse menu/reward labels.
  - Special blocks are not reliably structured in the old data, so `special_blocks_candidate` is treated as a manual-review lead only.

- [x] Picked the first deep-review queue.
  - Queue artifact: `artifacts/video_reference_audit/deep_review_queue.json`.
  - Overview image: `artifacts/video_reference_audit/deep_review_queue_overview.jpg`.
  - Top candidates currently emphasize boss/combat, reward/reveal, Hellgate, Spirit Stone/menu, and possible special-block clips.

- [ ] Next pass: manually review the first 10-15 queue videos, crop confirmed OG behavior stills, and compare against the Godot remake before implementing gameplay/menu changes.

## Next Work / Main Menu Production QA Pass - 2026-06-10

- [x] Ran a swarm-assisted main-menu QA audit across the major menu surfaces.
  - Screens reviewed from captures: Main, Cards, Party, Summon, Shop, Evolve, Enchant, Hellgate, Battle Mode, Guild, Emblem, Legend Stone, My Info, Notices, More, and adjacent popups/crops.
  - Capture folder: `artifacts/main_menu_production_qa/after_focus/`.
  - Contact sheet: `artifacts/main_menu_production_qa/after_focus/contact_sheet.png`.

- [x] Fixed high-impact visual/state polish found by the pass.
  - Main hub no longer shows the expired May 22 Gold Discount banner; `gold_discount` remains in data as hidden reference content.
  - Party selected-card skill value is visible on first render.
  - Emblem grid icon/level spacing no longer overlaps the level label.
  - Legend Stone selected/owned/slotted status text now says `Previewing slot`, `Already slotted`, or `Owned, ready to set`.
  - My Info resource rows now include `EMBLEM SHARD`, use distinct mix-stone labels, and avoid the blank paired cell.
  - Shop free bonus button becomes disabled and reads `CLAIMED` after the daily free bonus is claimed.
  - Battle Mode daily/weekly reward buttons now say `LOCKED`, `CLAIM`, or `CLAIMED` truthfully.
  - Notice-detail capture crop now targets the real notice detail view instead of the generic info popup.

- [x] Verification passed for the touched systems.
  - Passed: `PARTY_MENU_INITIAL_RENDER_SMOKE_OK`, `EMBLEM_REWARD_READINESS_SMOKE_OK`, `BATTLE_MODE_RIVAL_WAR_ROOM_SMOKE_OK`, `ATTENDANCE_CALENDAR_MAIN_MENU_SMOKE_OK`, `EVENT_BANNER_READINESS_SMOKE_OK`, `SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK`, `OG_EVENT_LIST_OVERLAY_SMOKE_OK`, and `OG_EVENT_BANNER_TOUCH_SCROLL_SMOKE_OK`.
  - Changed-file verifier passed: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260610-045320-task_verifier.json`.

- [ ] Follow-up: Guild Discover still needs a small contract decision.
  - Current state method `set_guild_selected_mode()` forces `joined`, while the UI exposes discover/create-style actions. Fixing this cleanly should be scoped as a Guild mode readiness pass instead of sneaking it into unrelated polish.

- [ ] Follow-up: `tools/menu_capture_runner.gd` now times out when rerun as a fresh full/single capture from the runner wrapper, although the earlier after-focus capture set exists and was visually checked.
  - Timeout reports: `artifacts/godot_tool_runs/20260610-045749-menu_capture_runner.json`, `artifacts/godot_tool_runs/20260610-050321-menu_capture_main.json`, and `artifacts/godot_tool_runs/20260610-050545-menu_capture_main.json`.
  - The likely follow-up is a capture-harness reliability pass before the next broad visual QA sweep.

## Next Work / Event Banner Readiness + Christmas Payoff - 2026-06-10

- [x] Added the event/banner readiness matrix.
  - Matrix: `docs/event_banner_readiness_matrix.md`.
  - Covers all 13 recovered OG event banners, hidden reasons, live CTA/card behavior, seasonal proof cases, screenshots, and remaining unlock questions.

- [x] Made every currently live banner either route to implemented content or present honest preview/info.
  - `gold_discount` is now hidden because the recovered sale art itself contains an expired May 22 timer.
  - `hellgate_loot` now points to currently implemented Hellgate rewards instead of promising unrecovered OG loot tables.
  - Non-card banners no longer show an empty `EVENT CARDS` section in the rich popup.
  - `daily_event` now exposes a visible `DAILY` CTA from the rich popup, even without a specific `attendance_event_id`.

- [x] Finished the Christmas payoff routing proof.
  - Christmas `SUMMON` routes to the card summon tab and targets the first linked Christmas offer, `christmas_anxo_pack_1`.
  - The targeted Christmas summon offer is visually marked as `EVENT OFFER`.
  - Christmas `DAILY` routes to December attendance, where day 10 grants Christmas ANXO `703`.
  - Christmas ANXO+ `704` remains an evolution preview/source-hint card, not a normal direct reward.

- [x] Added banner readiness verification and refreshed stale banner smokes.
  - New smoke: `EVENT_BANNER_READINESS_SMOKE_OK`.
  - Updated popup-first coverage: `OG_EVENT_LIST_OVERLAY_SMOKE_OK`, `SEASONAL_CHRISTMAS_BANNER_SMOKE_OK`, `SEASONAL_SUMMON_OFFER_VISIBILITY_SMOKE_OK`, and `SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK`.
  - Changed-file verifier passed: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260610-015855-task_verifier.json`.

- [x] Captured end-result pictures.
  - Folder: `artifacts/banner_cleanup_rich_popup/`.
  - Includes carousel/list, every live OG banner popup, routed screens for Shop/Hellgate/Evolve/Enchant/Attendance, card-detail captures for preview banners, and Christmas summon/attendance/card-detail captures.

## Next Work / Legend Stone Visual QA - 2026-06-10

- [x] Captured before/current references and final after set for Legend Stone reward UX.
  - Before/current: `artifacts/legend_stone_visual_qa/current/`, `artifacts/legend_stone_visual_qa/current_battle/`, `artifacts/legend_stone_visual_qa/current_map/`, `artifacts/legend_stone_visual_qa/control_overlay/`.
  - After: `artifacts/legend_stone_visual_qa/after/` with `quest_stage_legend_stone_preview`, `quest_stage_legend_stone_claimed`, `battle_victory_legend_stone`, `legendstone_fresh`, `legendstone_owned_partial`, crops, and `contact_sheet.png`.

- [x] Polished visual states.
  - Mission preview now marks milestone boss stones as `FIRST CLEAR UNIQUE` or `CLAIMED`, shows `SPIRIT STONE 1` / `STONE 1 CLAIMED`, and displays the Stone 1 art from the real milestone clear-bonus row.
  - Battle reward reveal now presents `legend_stone` as `SPIRIT STONE FOUND`, `LEGEND`, and `UNIQUE` with large stone art and acquisition copy.
  - Legend Stone menu locked cells now show short source names instead of vague `Boss source`, fresh profiles show `LOCKED`, and disabled SET/UNSET buttons read more clearly as unavailable.

- [x] Verification passed.
  - Visual captures: `GODOT_TOOL_RUNNER_OK` in `artifacts/godot_tool_runs/20260610-005513-menu_capture_runner.json`.
  - Milestone smoke: `SPIRIT_STONE_MILESTONE_SMOKE_OK` in `artifacts/godot_tool_runs/20260610-005542-spirit_stone_milestone_smoke.json`.
  - Changed-file UI/battle verifier: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260610-005555-task_verifier.json`.

- [ ] Future polish question: the mission preview stone icon is intentionally compact to avoid crowding the existing boss/weakness/attack layout; revisit only if the stage card gets a broader redesign.

## Regression Verification Sweep - 2026-06-09

- [x] Re-tested the 2026-06-09 Discord bug cluster.
  - Passed: `SUMMON_REVEAL_OVERLAY_SMOKE_OK`, `SUMMON_MENU_POLISH_SMOKE_OK`, `SUMMON_DRAW_DISTRIBUTION_SMOKE_OK`, `STAMINA_LEVEL_CAPS_SMOKE_OK`, `BATTLE_MODE_EDGE_CASES_SMOKE_OK`, `BATTLE_MODE_RIVAL_WAR_ROOM_SMOKE_OK`, `PARTY_MENU_INITIAL_RENDER_SMOKE_OK`.
  - Reports: `artifacts/godot_tool_runs/20260609-195548-summon_reveal_overlay_smoke.json` through `artifacts/godot_tool_runs/20260609-195627-party_menu_initial_render_smoke.json`.

- [x] Re-tested the older 2026-06-03 menu/economy/audio fixes.
  - Passed: `CARD_BROWSER_12_SLOT_LAYOUT_SMOKE_OK`, `CARD_BROWSER_CACHE_SMOKE_OK`, `MENU_TRANSITION_PERFORMANCE_SMOKE_OK`, `MAIN_MENU_TALL_SHELL_LAYOUT_SMOKE_OK`, `ROULETTE_SPIN_RANDOMIZATION_SMOKE_OK`, `BATTLE_END_REWARD_FLOW_SMOKE_OK`, `OPTION_VOLUME_SLIDER_SMOKE_OK`, `MENU_BGM_VOLUME_PROFILE_SMOKE_OK`, `MENU_AUDIO_FEEDBACK_SMOKE_OK`, `SPLASH_PIANO_HANDOFF_SMOKE_OK`.
  - Reports: `artifacts/godot_tool_runs/20260609-195719-card_browser_12_slot_layout_smoke.json` through `artifacts/godot_tool_runs/20260609-195823-splash_piano_handoff_smoke.json`.

- [x] Re-tested the older 2026-06-03 card/evolution/combat/skill fixes.
  - Passed: `EVOLUTION_FEEDBACK_REGRESSION_SMOKE_OK`, `COLLECTION_EVOLUTION_PREVIEW_SMOKE_OK`, `COMBAT_NUMBER_POPUP_SMOKE_OK`, `ACTIVE_PARTY_SKILL_SMOKE_OK`, `PASSIVE_BATTLE_SKILL_SMOKE_OK`, `PARTY_SKILL_POPUP_SMOKE_OK`, `BATTLE_SKILL_NORMALIZATION_SMOKE_OK`.
  - Reports: `artifacts/godot_tool_runs/20260609-195841-evolution_feedback_regression_smoke.json` through `artifacts/godot_tool_runs/20260609-195917-battle_skill_normalization_smoke.json`.

- [x] Re-tested the older 2026-06-03 world boss, raid, Hellboss, map, and system/UI fixes.
  - Passed: `WORLD_BOSS_RAID_PRODUCTION_CONTRACT_SMOKE_OK`, `WORLDBOSS_RAID_DAMAGE_COMMIT_SMOKE_OK`, `WORLD_BOSS_RAID_MENU_LAYOUT_SMOKE_OK`, `BOSSRAID_SOCIAL_INTEGRATION_SMOKE_OK`, `WORLDBOSS_RAID_REWARD_TIERS_SMOKE_OK`, `HELLBOSS_ENCOUNTER_FLOW_SMOKE_OK`, `MAP_REGION_PANEL_SMOKE_OK`, `MAP_UNLOCK_PROBE_OK`, `FIRST_MAP_COMBAT_REVIEW_PROBE_OK`, `MISSION_MAP_2_3_FULL_REVIEW_OK`, `SYSTEM_INTEGRITY_OK`, `MOBILE_TOUCH_READINESS_SMOKE_OK`, `MAIN_MENU_UI_AUDIT_OK`, `CONTROL_OVERLAY_CAPTURE_SMOKE_OK`.
  - Reports: `artifacts/godot_tool_runs/20260609-195930-world_boss_raid_production_contract_smoke.json` through `artifacts/godot_tool_runs/20260609-201537-control_overlay_capture_smoke.json`, plus the long full map report `artifacts/godot_tool_runs/20260609-201546-mission_map_2_3_full_review_probe.json`.
  - Note: the Land 2/3 full review exceeded the default 180s timeout and a 600s retry while still progressing with `issues=0`; it passed when rerun with a 1200s timeout.

- [x] Final verifier sweeps passed.
  - Changed-file verifier: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260609-202706-task_verifier.json`.
  - Broader fast UI/battle verifier: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260609-202800-task_verifier.json`.

## Discord Bug Cluster - 2026-06-09

Source: player feedback links pasted into Codex chat on 2026-06-09.

- [x] Fix Windows summon reveal "tap to skip" doing nothing.
  - Reports:
    - "tap to skip not working on windows"
    - "Does nothing for me either"
  - Fix: the summon reveal overlay now treats a primary mouse click or screen tap on the overlay/backdrop/card surface as a skip request while the reveal is playing.
  - Verify: `SUMMON_REVEAL_OVERLAY_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182111-summon_reveal_overlay_smoke.json`; changed-file verifier `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260609-182457-task_verifier.json`.

- [x] Fix account level-up stamina restore behavior.
  - Report: "After leveling up, stamina was not restored. I'm not sure if this is a bug or a feature."
  - Fix: level-up stamina resources with a cap increase now restore current/baseline to the new cap, and the level-up notice records the restore policy.
  - Verify: `STAMINA_LEVEL_CAPS_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182150-stamina_level_caps_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

- [x] Fix shop summon crash after summoning a card.
  - Report: "After summoning card in the shop game crashes."
  - Fix: hardened the reveal input path used immediately after buying a summon and verified the shop/summon buy-to-reveal bridge plus summon draw data path.
  - Verify: `SUMMON_MENU_POLISH_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182127-summon_menu_polish_smoke.json`; `SUMMON_DRAW_DISTRIBUTION_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182433-summon_draw_distribution_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

- [x] Fix Battle Mode freeze/pending lockout recovery.
  - Report: "Freezing during battle locks you out of doing battles again."
  - Fix: Battle Mode now shows a RECOVER button when a pending duel exists. It calls the existing abandon path, records the stuck duel as a loss, clears `pending_match`, and re-enables Battle Mode immediately.
  - Verify: `BATTLE_MODE_EDGE_CASES_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182206-battle_mode_edge_cases_smoke.json`; `BATTLE_MODE_RIVAL_WAR_ROOM_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182408-battle_mode_rival_war_room_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

- [x] Fix freeze after trying to change party leader.
  - Report: "Also game freezes after trying to change party leader for me."
  - Fix: card-popup leader assignment is now deferred out of the button signal stack, guarded against repeat clicks, closes the card popup before refreshing menus, and avoids unnecessary heavy card-browser refreshes when the card screen is not active.
  - Verify: `PARTY_MENU_INITIAL_RENDER_SMOKE_OK` in `artifacts/godot_tool_runs/20260609-182351-party_menu_initial_render_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

## Discord Bug Cluster - 2026-06-15

Source: player feedback reviewed in Chrome from `#general` and `#testing-bug-reports` on 2026-06-15. Screenshot evidence: `artifacts/discord_chrome_testing_bug_reports.png`.

- [x] Harden battle tiles against invisible gem sprites.
  - Reports:
    - "got invisible gem"
    - "another one"
  - Fix: battle tile visual refresh now falls back to a visible basic-gem template whenever a normal, selected, or activated tile template is missing/empty instead of leaving the sprite textureless.
  - Verify: `COMBAT_DEBUG_BLOCK_TOOLS_SMOKE_OK` in `artifacts/godot_tool_runs/20260615-164523-combat_debug_block_tools_smoke.json`; changed-file verifier `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260615-164543-task_verifier.json`.

- [x] Add regression coverage for rainbow gem chaining into another color or ability special.
  - Reports:
    - "cant choose another color gem after using rainbow gem"
    - "i can choose ability only if i choose firstly gem"
  - Fix: current rules already allow the reported rainbow paths; `COMBAT_BOARD_RULES_SMOKE_OK` now covers rainbow-to-color, rainbow-to-special, special-to-rainbow-to-color, and multi-rainbow color bridges so a future change cannot silently break this.
  - Verify: `COMBAT_BOARD_RULES_SMOKE_OK` in `artifacts/godot_tool_runs/20260615-164516-combat_board_rules_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

- [x] Extend summon reveal retry/exit coverage.
  - Reports:
    - "it freeze each time i summon"
    - "if i click on done or summon again i dont have any way to get out expect restarting the game (windows version)"
  - Fix: the existing overlay path already emits retry and hides on finish; `SUMMON_REVEAL_OVERLAY_SMOKE_OK` now also verifies Summon Again hides the overlay and that the overlay can be reused afterward. Keep watching for a Windows-only main-menu input trap if this still reproduces in a tester build.
  - Verify: `SUMMON_REVEAL_OVERLAY_SMOKE_OK` in `artifacts/godot_tool_runs/20260615-164531-summon_reveal_overlay_smoke.json`; changed-file verifier `TASK_VERIFIER_OK`.

- [ ] Audit summon UR-rate perception against configured rates and pity/featured guarantees.
  - Reports in `#general` described repeated 10-pulls without a UR and low rate-up perception after 600-1200 gems.
  - Current status: likely balance/RNG perception rather than a confirmed crash or blocker; compare live tester build rates against `data/economy_balance.json`, summon snapshots, and `SUMMON_DRAW_DISTRIBUTION_SMOKE_OK` before changing probabilities.

Status updated after the implementation sweep on 2026-06-03. Checked Signet, Godot MCP, project diagnostics, targeted smokes, full map probes, and the changed-file task verifier.

## Fixed And Verified

- [x] Fix card selling so sold cards stay sold after leaving the menu.
  - Fix: card sell confirmation now uses the canonical `GameState.sell_owned_cards()` path instead of only mutating local menu card arrays. Menu state refreshes from `GameState` after selling.
  - Verify: `CARD_BROWSER_12_SLOT_LAYOUT_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-191936-card_browser_12_slot_layout_smoke.json`; `CARD_BROWSER_CACHE_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-191955-card_browser_cache_smoke.json`.

- [x] Add safer bulk inventory management.
  - Fix: added safe bulk selection/sell helpers for visible cards and duplicates while still routing through canonical save/state selling.
  - Verify: `CARD_BROWSER_12_SLOT_LAYOUT_SMOKE_OK` and `MENU_TRANSITION_PERFORMANCE_SMOKE_OK`.

- [x] Improve very large card inventory loading.
  - Fix: card browser caching and refresh paths now avoid rebuilding unnecessary menu state during large inventory browsing.
  - Verify: `CARD_BROWSER_CACHE_SMOKE_OK` and `MENU_TRANSITION_PERFORMANCE_SMOKE_OK`.

- [x] Fix equipment-selling menu growing or drifting down and blocking sell.
  - Fix: equipment sell footer/buttons are anchored from visible menu bounds instead of tall root geometry.
  - Verify: `MAIN_MENU_TALL_SHELL_LAYOUT_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-183656-main_menu_tall_shell_layout_smoke.json`; task verifier `CONTROL_OVERLAY_CAPTURE_OK` in `artifacts/task_verifier/20260603-202034-todo_feedback_fix_sweep.json`.

- [x] Fix card popup opening the wrong character when tapping the green party character.
  - Fix: party slot hit areas carry rendered `owned_card_id` and `party_slot_index` metadata, so the popup opens the tapped card instead of a stale selected slot.
  - Verify: `PARTY_MENU_INITIAL_RENDER_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-183931-party_menu_initial_render_smoke.json`; task verifier `MOBILE_TOUCH_READINESS_SMOKE_OK`.

- [x] Fix roulette/slot-machine reward display saying `2500 gems` when the actual reward is gold.
  - Fix: roulette popup/list/icon/grant display now uses the same resolved `reward_grant` row.
  - Verify: `ROULETTE_SPIN_RANDOMIZATION_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-184140-roulette_spin_randomization_smoke.json`.

- [x] Fix mission reward screens ignoring low music/SFX settings.
  - Fix: reward reveal entry/exit now applies profile-aware music and SFX volume instead of restoring stale full-volume values.
  - Verify: `BATTLE_END_REWARD_FLOW_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-190036-battle_end_reward_flow_smoke.json`; `OPTION_VOLUME_SLIDER_SMOKE_OK`, `MENU_BGM_VOLUME_PROFILE_SMOKE_OK`, and `MENU_AUDIO_FEEDBACK_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-184628-*.json`.

- [x] Fix title/splash screen music returning to full volume after app restart.
  - Fix: splash music no longer autoplays before profile volume is read; `splash_screen.gd` starts it after applying saved volume.
  - Verify: `SPLASH_PIANO_HANDOFF_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-184552-splash_piano_handoff_smoke.json`.

- [x] Stop unreleased/end-status cards from evolving into hidden dual-color forms.
  - Fix: Coco and Hell Guard chains are gated with `evolution_enabled = false`; GameState and menu preview both respect the evolvability gate.
  - Verify: `EVOLUTION_FEEDBACK_REGRESSION_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-185203-evolution_feedback_regression_smoke.json`.

- [x] Normalize Hell Guard evolution/fusion state.
  - Fix: Hell Guard hidden evolution is disabled so it cannot flip into inconsistent hidden forms and then revert.
  - Verify: `EVOLUTION_FEEDBACK_REGRESSION_SMOKE_OK`; `COLLECTION_EVOLUTION_PREVIEW_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-185220-collection_evolution_preview_smoke.json`.

- [x] Make Masked Leona fusion requirements clear/fix the recipe.
  - Fix: Masked Leona now uses duplicate-copy fusion data instead of requiring unclear special materials.
  - Verify: `EVOLUTION_FEEDBACK_REGRESSION_SMOKE_OK` and `SYSTEM_INTEGRITY_OK`.

- [x] Fix damage numbers appearing underneath player/team sprites.
  - Fix: combat text now has explicit z-index lanes and party text anchors above the party sprites.
  - Verify: `COMBAT_NUMBER_POPUP_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-191543-combat_number_popup_smoke.json`.

- [x] Add visible predicted damage for the player's team in battle.
  - Fix: party damage preview labels are computed and separated from animated combat popup text.
  - Verify: `COMBAT_NUMBER_POPUP_SMOKE_OK` and `BATTLE_DAMAGE_PREVIEW_LABEL_SMOKE_OK` reports from the 20260603 run set.

- [x] Continue active/passive card skill support.
  - Fix: active/passive skill paths and cleanup were tightened, including deterministic board/effect test cleanup.
  - Verify: `ACTIVE_PARTY_SKILL_SMOKE_OK`, `PASSIVE_BATTLE_SKILL_SMOKE_OK`, `PARTY_SKILL_POPUP_SMOKE_OK`, and `BATTLE_SKILL_NORMALIZATION_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-192923-*.json`.

- [x] Center lootbox/random box icon in reward list.
  - Fix: reward summary cards use per-icon offsets for random/super/equipment box icons.
  - Verify: `BATTLE_END_REWARD_FLOW_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-190036-battle_end_reward_flow_smoke.json`.

- [x] Fix menus that grow unexpectedly or drift downward on screen.
  - Fix: equipment and related generated menu shells were checked against shared visible bounds.
  - Verify: `MAIN_MENU_TALL_SHELL_LAYOUT_SMOKE_OK`; task verifier `MAIN_MENU_UI_AUDIT_OK` and `CONTROL_OVERLAY_CAPTURE_OK`.

- [x] Retune 10-pull summon reveal presentation.
  - Fix: summon reveal overlay keeps sequential 10-pull pacing, skip behavior, and final inspect state.
  - Verify: `SUMMON_REVEAL_OVERLAY_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-190051-summon_reveal_overlay_smoke.json`.

- [x] Make world boss/raid UI use weekly shared HP that decreases over time.
  - Fix: existing commit/snapshot paths were verified for shared HP/damage state.
  - Verify: `WORLD_BOSS_RAID_PRODUCTION_CONTRACT_SMOKE_OK`, `WORLDBOSS_RAID_DAMAGE_COMMIT_SMOKE_OK`, `WORLD_BOSS_RAID_MENU_LAYOUT_SMOKE_OK`, and `BOSSRAID_SOCIAL_INTEGRATION_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-194044-*.json`.

- [x] Add raid/world boss rewards by rank or damage contribution.
  - Fix: `data/world_boss_raid_catalog.json` now defines reward tiers; claim logic chooses the best eligible tier and prevents duplicate claims.
  - Verify: `WORLDBOSS_RAID_REWARD_TIERS_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-194117-worldboss_raid_reward_tiers_smoke.json`.

- [x] Add Hellboss encounters after missions.
  - Fix: Hellboss encounter state, spawn rolls, active encounter snapshots, battle config, and quest-battle-clear event wiring are implemented. Repeated quest clears can roll a Hellboss through `register_system_event("quest_battle_clear", ...)`.
  - Verify: `HELLBOSS_ENCOUNTER_FLOW_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-195056-hellboss_encounter_flow_smoke.json`.

- [x] Scale Hellboss HP and attack by level.
  - Fix: data-driven Hellboss scaling table added in `data/hellboss_encounter_catalog.json`.
  - Verify: `HELLBOSS_ENCOUNTER_FLOW_SMOKE_OK`.

- [x] Allow online friends to help attack Hellboss encounters.
  - Fix: friend helper contributions, duplicate prevention, helper rewards, owner rewards, history rows, and social board messages are implemented.
  - Verify: `HELLBOSS_ENCOUNTER_FLOW_SMOKE_OK`.

- [x] Correct map location mappings and map progression checks.
  - Fix: internal map region routing, unlock rules, quest payloads, and full Land 2/Land 3 generated battle coverage now pass. Missing recovered monster art falls back to valid visible sprites/placeholders instead of empty texture paths.
  - Verify: `MAP_REGION_PANEL_SMOKE_OK` in `artifacts/godot_tool_runs/20260603-195335-map_region_panel_smoke.json`; `MAP_UNLOCK_PROBE_OK` in `artifacts/godot_tool_runs/20260603-195335-map_unlock_probe.json`; `FIRST_MAP_COMBAT_REVIEW_PROBE_OK` in `artifacts/godot_tool_runs/20260603-195056-normal_forest_full_map_review_probe.json`; full map review script exited 0 with `MISSION_MAP_2_3_FULL_REVIEW_OK` in `artifacts/godot_tool_runs/20260603-200421-mission_map_2_3_full_review_probe.json` and wrote `issues=0`.

- [x] Clean verifier warning from system integrity.
  - Fix: `tools/system_integrity_probe.gd` now safely handles non-scalar `upgrade_to_id`/material values.
  - Verify: `SYSTEM_INTEGRITY_OK` in `artifacts/godot_tool_runs/20260603-202020-system_integrity_probe.json`.

## Final Verification Sweep

- [x] Changed-file verifier sweep passed.
  - Verify: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260603-202034-todo_feedback_fix_sweep.json`.
  - Included: `SYSTEM_INTEGRITY_OK`, `MOBILE_TOUCH_READINESS_SMOKE_OK`, `MAIN_MENU_UI_AUDIT_OK`, `CONTROL_OVERLAY_CAPTURE_OK`.

- [x] Godot MCP project check passed before work.
  - Project: `<project-root>`
  - Godot: `4.6.2.stable.official.71f334935`

## External Source Follow-Up

- [ ] Review the original Discord screenshots if/when the actual image files are available.
  - Current status: the pasted feedback only included `Image` placeholders, not the image files. Fixes were verified through hitbox/control overlay captures, layout smokes, and menu evidence instead.

- [ ] Confirm exact original-game behavior for design-heavy or source-authoritative items.
  - Current status: the code is now internally consistent and verified, but exact OG truth still needs source screenshots/server rows/wiki confirmation for map location order, Coco/Hell Guard public evolution rules, original world boss/raid/Hellboss reward tables, and exact summon reveal pacing.

- [x] Save a useful summary to Signet after finishing.
  - Status: saved with `signet remember` after this file update. No secrets included.
