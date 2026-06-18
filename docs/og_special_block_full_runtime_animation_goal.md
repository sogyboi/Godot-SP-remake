# OG Special Block Full Runtime And Animation Goal

Use this as a paste-ready `/pursue` goal or swarm handoff for the next major special-block implementation pass.

## Goal

Make every OG special block family from Spirit Stones work in the Godot remake with correct behavior, art, animation states, debug visibility, visual proof, and automated verification.

Start from the registry/gallery pass that already landed:

- Registry source of truth: `data/og_special_block_registry.json`
- Runtime currently at risk: `scripts/battle_scene.gd`
- Debug gallery adapter: `scripts/og_block_gallery_scene.gd`
- Reference doc: `docs/special_blocks_og_reference.md`
- Video audit doc: `docs/og_video_deep_dive.md`
- Focused evidence pack: `artifacts/video_driven_block_polish/`
- Current corrected gallery capture: `artifacts/screenshots/og_block_gallery_full.png`

Do not treat this as a broad rewrite. Build a behavior-preserving runtime adapter first, then turn on families one by one only when source evidence, art, animation, and smokes are ready.

## Hard Rules

- Use Godot MCP first and confirm the project is working before Godot work.
- Use swarm/subagents for independent lanes.
- Do not send Discord completion updates.
- Save a short, secret-free Signet recap after finishing each major slice.
- Take end-result pictures for visual/gameplay work.
- Do not expose secrets in chat, files, logs, artifacts, or Signet.
- Do not revert unrelated dirty work.
- Keep `data/og_special_block_registry.json` as the source of truth.
- Preserve current gameplay behavior unless an OG behavior replacement is evidence-backed and covered by smokes.
- Do not implement from enemy-only, status-only, reward, UI, or AI-term false positives.
- Do not wire campaign data directly to raw recovered IDs; route through registry mappings.
- If evidence is not strong enough, mark the family blocked/reference-only with the exact missing proof instead of half-implementing it.

## Definition Of Done

The goal is complete only when every registry family is in exactly one of these states:

1. Implemented in battle runtime, with correct behavior, art, animation, captures, docs, and smokes.
2. Explicitly blocked/reference-only, with exact missing evidence/art/behavior notes and a recovery plan.
3. Rejected as false-positive/non-board evidence, with source links and no runtime path.

Completion also requires:

- `TODO.md` updated with landed work and remaining blocks.
- `docs/special_blocks_og_reference.md` updated with behavior and animation truth.
- Registry fields updated for implementation status, animation keys, sound keys, and behavior proof.
- Visual captures saved under a new artifact folder.
- Targeted Godot smokes passed.
- `tools/task_verifier.ps1 --changed-only --fast --ui --battle --max-runs 12 --timeout 180` passed or a precise verifier-blocker note was written.
- Secret-free Signet recap saved.
- No Discord update sent.

## Swarm Structure

### Agent 1: Source Truth And Registry Audit

Owns evidence and registry correctness.

Tasks:

- Read `data/og_special_block_registry.json`.
- Read `docs/special_blocks_og_reference.md`.
- Read recovered notes:
  - `ref/recovered_notes/ida_pulls/og_block_sprite_and_gimmick_full_pull_2026-05-24.md`
  - `ref/recovered_notes/og_special_gimmick_block_full_pull_2026-05-12.md`
- Inspect atlas metadata:
  - `ref/assets/block_reconstructed_parsed.json`
  - `ref/assets/medium/puzzle_parsed.json`
  - `ref/assets/medium/hellboss_parsed.json`
- For every registry row, classify:
  - current runtime implemented
  - reference-only but source-confirmed
  - art mapped
  - animation frames mapped
  - behavior understood
  - false-positive/no-board proof
- Add or recommend registry fields:
  - `animation_key`
  - `sound_key`
  - `fall_behavior`
  - `floor_behavior`
  - `hit_count`
  - `turn_timer`
  - `spawn_rule`
  - `clear_rule`
  - `selection_rule`
  - `damage_rule`
  - `state_transitions`
  - `implementation_status`
  - `blocking_reason`

Output:

- Registry patch or precise patch plan.
- Per-family evidence table.
- Blocked/rejected list with evidence.

### Agent 2: Runtime Adapter Architecture

Owns safe battle integration.

Tasks:

- Inspect `scripts/battle_scene.gd` around current special specs, gimmick specs, overlay creation, link blocking, hit counters, turn timers, shift selection, pipe conversion, X2 damage, and debug tools.
- Design a registry-backed adapter that can resolve:
  - base tile visual
  - overlay visual
  - idle/selected/activated animation
  - per-turn animation
  - hit reaction
  - clear/remove animation
  - behavior handler
- Keep existing current-local IDs stable:
  - lock `1`
  - ivy `8`
  - ice `9`
  - eye `17`
  - X2 `21`
  - bone `22`
  - shift `25`
  - pipe `26`
  - door `32`
- Add adapter code in the smallest surface possible.
- Do not enable new recovered behavior families until their lane confirms behavior and tests.

Output:

- Runtime adapter implementation.
- Minimal new helper APIs.
- Behavior-preserving smokes.

### Agent 3: Animation And Asset Mapping

Owns visual fidelity.

Tasks:

- Confirm usable frames for each animation family.
- Prefer existing recovered atlas frames and crops over generated art.
- If a recovered frame references an unmapped sheet source, document it and do not fake it as complete.
- Build reusable animation specs for:
  - idle
  - selected
  - activated
  - hit
  - cleared
  - loop
  - spawn/create
  - remove/break
- Begin with `Shift / Moveable`, because off/on/base state keys are mapped cleanly.
- Then attempt Bone, Lock, Ivy, and timers only after mapped frames are verified.

Output:

- Animation spec data or code adapter.
- Gallery and battle captures proving nonblank animated states.
- Missing-frame manifest.

### Agent 4: Current Implemented Gimmick Behavior

Owns current behavior preservation and polish.

Families:

- Chain / Lock
- Ivy
- Ice Enhanced
- Eye
- X2 Damage
- Bone
- Shift / Moveable
- Pipe
- Door

Tasks:

- Write or update smokes before changing visuals.
- Confirm current semantics stay stable:
  - overlays stay overlays, not tile replacements
  - lock/ivy/ice/eye/bone/door block links
  - X2 and pipe do not block links
  - shift remains manual-selection/swap driven
  - hit counters decrement correctly
  - turn timers advance and clear correctly
  - pipe conversion behavior remains correct
  - X2 damage multiplier remains correct
- Add proper visual states and animations after the adapter is ready.

Output:

- Per-family smoke coverage.
- Before/after captures.
- Runtime behavior notes in docs.

### Agent 5: Player-Generated Specials

Owns player special block correctness.

Families:

- Sword
- Double Sword
- Potion
- Adv Potion
- Bomb
- Bomb Power / Dynamite Alias
- Arrow
- Triple Arrow
- Ignite
- Hammer
- Holy Water
- Paint
- Any separately proven player-spawned Skull behavior

Tasks:

- Confirm current runtime rules against recovered notes and video evidence.
- Polish idle/selected/activated art and animation.
- Resolve alias risks:
  - Bomb Power vs Dynamite
  - Rainbow wildcard vs Rainbow Tool / Effect
  - Holy Water player special vs Holy Water Timer
  - Paint player special vs brush stage handler
- Do not create new duplicate rows for aliases unless source proof requires it.

Output:

- Player special behavior/animation pass.
- Debug board captures for every player special.
- Smokes for link rules and activation effects.

### Agent 6: Timer And Countdown Hazards

Owns timer hazard families.

Families:

- Skull Timer
- Devil Timer
- Holy Water Timer
- Countdown
- Lightning / Blackhole variants
- Dark Holy Water / poison variant
- X Block if it behaves as a timed/blocking hazard

Tasks:

- Confirm spawn, counter, decrement, damage, clear, and visual state rules.
- Keep Skull Timer separate from Bone and player Skull.
- Keep Holy Water Timer separate from player Holy Water.
- Keep X Block separate from X2 Damage.
- Implement only when behavior and visuals are backed by recovered notes or clear video proof.

Output:

- Timer behavior specs.
- Runtime implementation for confirmed families.
- Captures showing counter states and clear/removal.
- Smokes for first turn, decrement, hit/clear, and repeat behavior.

### Agent 7: Fixed And Floor Hazards

Owns fixed/floor families.

Families:

- Bubble
- Wood
- Smog / Fog
- Cannon
- Shield
- Ghost
- Fixed Red Floor
- Fixed Blue Floor
- Fixed Green Floor
- Fixed Yellow Floor
- Anchor / Weight / Iron variants

Tasks:

- Determine whether each family falls, blocks links, can be matched, has hit points, hides underlying tiles, fires projectiles, or is locked.
- Implement only after registry fields describe the fall/floor/hit/clear behavior.
- Correct visual states:
  - normal
  - selected if applicable
  - hit
  - cracked/damaged
  - active loop
  - cleared
  - locked
- Treat Ghost, Shield, and Cannon video hits as false-positive until board-cell proof exists.

Output:

- Behavior implementation for source-confirmed families.
- Blocked notes for unconfirmed families.
- Captures and smokes for each implemented family.

### Agent 8: Visual QA, Capture, And Docs

Owns proof artifacts and durable notes.

Tasks:

- Generate captures under `artifacts/og_special_block_runtime_animation/`.
- Required captures:
  - full debug gallery after each phase
  - all current implemented gimmicks on a board
  - player specials board
  - timer hazards board
  - fixed/floor hazards board
  - per-family before/after contact sheet
  - animation contact sheet or short frame-strip where possible
- Update:
  - `TODO.md`
  - `docs/special_blocks_og_reference.md`
  - `docs/og_video_deep_dive.md`
  - registry implementation fields
- Save a Signet recap at the end of each completed phase.
- Do not send Discord updates.

Output:

- Pictures the user can inspect.
- Final doc/TODO state.
- Verification summary.

## Implementation Order

### Phase 0: Baseline And Safety Harness

Purpose: make sure future changes are measurable.

Steps:

1. Verify Godot MCP project info.
2. Run current baseline:
   - `tools/run_godot_tool.ps1 --expect-marker OG_BLOCK_GALLERY_REGISTRY_SMOKE_OK tools/og_block_gallery_registry_smoke.gd`
   - `tools/run_godot_tool.ps1 --expect-marker COMBAT_DEBUG_BLOCK_TOOLS_SMOKE_OK tools/combat_debug_block_tools_smoke.gd`
   - `tools/run_godot_tool.ps1 --expect-marker COMBAT_BOARD_RULES_SMOKE_OK tools/combat_board_rules_smoke.gd`
   - `tools/run_godot_tool.ps1 --no-headless --expect-marker OG_BLOCK_GALLERY_CAPTURE_OK tools/og_block_gallery_capture.gd`
3. Create `artifacts/og_special_block_runtime_animation/baseline/`.
4. Save baseline gallery and battle debug captures.
5. Update registry with missing implementation/animation fields if safe.

Exit criteria:

- Baseline smokes pass or existing failures are documented.
- Baseline images exist.
- Registry can express runtime/animation status.

### Phase 1: Registry-Backed Visual Adapter

Purpose: make battle visuals data-driven without changing behavior.

Steps:

1. Add a small runtime resolver that can map current-local gimmick IDs and player special IDs to registry rows.
2. Add animation/art spec resolution from registry `art_key` or `animation_key`.
3. Keep current behavior handlers exactly as-is.
4. Add smoke proving current local IDs still resolve to one row each.
5. Add smoke proving no reference-only family is accidentally enabled.

Exit criteria:

- Current runtime behavior is unchanged.
- Existing implemented families can pull visual state through adapter.
- Reference-only families cannot spawn in normal gameplay by accident.

### Phase 2: Shift / Moveable First

Reason: safest first animation candidate. `block_move_off.png`, `block_move_on.png`, and `block_move.png` are mapped cleanly.

Steps:

1. Implement idle/off, selected/on, and active/base visuals.
2. Add gallery and runtime animation if the existing overlay path supports it safely.
3. Preserve shift manual-selection and swap behavior.
4. Capture before/after board state.
5. Add smoke:
   - shift appears on intended cell
   - selection works
   - swap works
   - no link-block regression
   - animation is nonblank and advances if animated

Exit criteria:

- Shift / Moveable is fully implemented visually and behavior still passes.

### Phase 3: Current Gimmick Visual Fidelity

Order:

1. Bone
2. Chain / Lock
3. Ivy
4. Ice Enhanced
5. Eye
6. X2 Damage
7. Pipe
8. Door

Rules:

- If full animation frames are missing, implement only correct static/partial states and document missing frames.
- Do not claim OG parity for Ice until a design decision is made between recovered enhanced-block behavior and current timed overlay behavior.
- Keep Door current-local until the recovered ID conflict is resolved.

Exit criteria:

- Every current implemented gimmick has correct source-backed visual states.
- Behavior smokes pass after each family.
- Captures exist for every family.

### Phase 4: Player-Generated Specials

Order:

1. Sword / Double Sword
2. Potion / Adv Potion
3. Bomb / Bomb Power
4. Arrow / Triple Arrow
5. Ignite
6. Hammer
7. Holy Water
8. Paint
9. Proven player Skull only if evidence supports it

Rules:

- Do not split Dynamite from Bomb Power unless source proof requires it.
- Do not merge Paint with Rainbow Tool.
- Do not merge Holy Water with Holy Water Timer.

Exit criteria:

- Every player special has source-backed idle/selected/activated visual states.
- Activation behavior is smoke-tested.
- Debug board and gallery captures exist.

### Phase 5: Timer / Countdown Hazards

Order:

1. Skull Timer
2. Holy Water Timer
3. Devil Timer
4. Generic Countdown
5. X Block
6. Lightning / Blackhole
7. Dark Holy Water / poison variant

Rules:

- Implement only when counter/timer/clear behavior is known.
- Use registry to avoid raw-ID mistakes.
- Keep X Block separate from X2 Damage.

Exit criteria:

- Implemented timer families show counter states, decrement behavior, clear behavior, and visual feedback.
- Unconfirmed timer families remain blocked/reference-only with exact evidence gaps.

### Phase 6: Fixed / Floor Hazards

Order:

1. Fixed Red/Blue/Green/Yellow Floor
2. Wood
3. Bubble
4. Smog / Fog
5. Shield
6. Cannon
7. Ghost
8. Anchor / Weight / Iron

Rules:

- Implement floor/fall behavior only after registry fields are explicit.
- Do not use enemy-only Ghost or Shield footage as board proof.
- Do not implement Cannon from empty-board AI hits.

Exit criteria:

- Implemented fixed/floor families have correct fall, block, hit, clear, and visual rules.
- Unknown families remain blocked with proof gaps.

### Phase 7: Final Integration And Cleanup

Steps:

1. Run full focused smoke suite.
2. Run changed-file verifier:
   - `tools/task_verifier.ps1 --changed-only --fast --ui --battle --max-runs 12 --timeout 180`
3. Generate final visual proof:
   - `artifacts/og_special_block_runtime_animation/final/contact_sheet.png`
   - final gallery capture
   - per-family board captures
4. Update docs and TODO.
5. Save Signet recap.
6. Do not send Discord.

Exit criteria:

- The registry tells the truth for every family.
- All implemented families work in runtime.
- All blocked families have exact blocking evidence.
- The user has pictures for the end result.

## Required Smokes

Add or update targeted Godot smokes as implementation lands:

- `og_block_gallery_registry_smoke.gd`
- `combat_debug_block_tools_smoke.gd`
- `combat_board_rules_smoke.gd`
- `special_block_runtime_registry_smoke.gd`
- `special_block_animation_smoke.gd`
- `special_block_shift_moveable_smoke.gd`
- `special_block_current_gimmicks_smoke.gd`
- `special_block_player_specials_smoke.gd`
- `special_block_timer_hazards_smoke.gd`
- `special_block_fixed_floor_hazards_smoke.gd`

Smoke requirements:

- Registry row exists for every implemented family.
- Runtime ID maps to exactly one row.
- Reference-only rows cannot spawn accidentally.
- Art resolves nonblank.
- Animation advances where animation is claimed.
- Link-blocking behavior matches expected families.
- Hit counters and turn timers change correctly.
- Repeat clears/removals do not crash.
- Existing special-link/combo rules still pass.

## Required Visual Artifacts

Save under:

- `artifacts/og_special_block_runtime_animation/baseline/`
- `artifacts/og_special_block_runtime_animation/phase_1_adapter/`
- `artifacts/og_special_block_runtime_animation/phase_2_shift_moveable/`
- `artifacts/og_special_block_runtime_animation/phase_3_current_gimmicks/`
- `artifacts/og_special_block_runtime_animation/phase_4_player_specials/`
- `artifacts/og_special_block_runtime_animation/phase_5_timer_hazards/`
- `artifacts/og_special_block_runtime_animation/phase_6_fixed_floor/`
- `artifacts/og_special_block_runtime_animation/final/`

Each phase should include:

- gallery capture
- battle board capture
- contact sheet
- short markdown index
- notes about missing art/animation frames

## Current Family Status At Goal Start

### Implemented Current Runtime, Needs Visual/Animation Adapter

- Red
- Blue
- Green
- Yellow
- Rainbow (Wildcard)
- Sword
- Double Sword
- Potion
- Adv Potion
- Bomb
- Bomb Power / Dynamite Alias
- Arrow
- Triple Arrow
- Ignite
- Hammer
- Holy Water
- Paint
- Chain / Lock
- Ivy
- Ice Enhanced
- Eye
- X2 Damage
- Bone
- Shift / Moveable
- Pipe
- Door

### Reference-Only Or Unconfirmed Runtime

- Skull Timer
- Devil Timer
- Holy Water Timer
- Countdown
- Bubble
- Wood
- Smog / Fog
- Cannon
- Shield
- Ghost
- X Block
- Fixed Red Floor
- Fixed Blue Floor
- Fixed Green Floor
- Fixed Yellow Floor
- Lightning / Blackhole
- Dark Holy Water
- Buff / Power-Up Fire
- Soldering
- Anchor / Weight / Iron
- Bonehead
- Rainbow Tool / Effect

### Rejected / False-Positive Board Evidence

- Enemy Buff
- Enemy-only Ghost evidence
- Enemy/status Shield evidence
- Enemy-only Skull evidence
- Empty-board Cannon AI hits
- Ice-area footage as direct ice-block proof

## First Slice To Execute

Name: Shift / Moveable Runtime Visual Adapter.

Why:

- It is already implemented as current runtime behavior.
- It has the cleanest mapped state art.
- It exercises the adapter without adding a new behavior family.
- It is the best proof that the registry can drive runtime visuals safely.

Tasks:

1. Add baseline behavior smoke for shift selection/swap.
2. Add adapter mapping from current shift ID `25` to `stage_shift_moveable`.
3. Use mapped art states:
   - `block_move_off.png`
   - `block_move_on.png`
   - `block_move.png`
4. Add runtime/gallery captures.
5. Run focused smokes and verifier.
6. Update docs/TODO.
7. Save Signet recap.

Do not move to Bone/Ivy until the already-landed Shift / Moveable and Lock / Chain slices stay green.

### First Slice Status - 2026-06-10

Shift / Moveable runtime visual adapter is implemented and should be treated as the baseline pattern for the next adapter slice.

Implemented artifacts:

- Runtime adapter hook: `scripts/battle_scene.gd`
- Registry row update: `data/og_special_block_registry.json` row `stage_shift_moveable`
- Smoke: `tools/special_block_shift_moveable_smoke.gd`
- Capture: `tools/special_block_shift_moveable_capture.gd`
- Visual output: `artifacts/og_special_block_runtime_animation/phase_2_shift_moveable/`

Behavior boundary:

- Shift keeps current local ID `25`.
- Shift remains manual-selection based.
- Shift still does not block normal links as a blocking gimmick.
- Swap behavior is preserved.
- No other recovered block family was enabled by this slice.

### Second Slice Status - 2026-06-10

Lock / Chain runtime visual adapter is implemented as the second behavior-preserving adapter slice.

Implemented artifacts:

- Runtime adapter hook: `scripts/battle_scene.gd`
- Registry row update: `data/og_special_block_registry.json` row `stage_lock_chain`
- Smoke: `tools/special_block_lock_chain_smoke.gd`
- Capture: `tools/special_block_lock_chain_capture.gd`
- Visual output: `artifacts/og_special_block_runtime_animation/phase_3_lock_chain/`

Behavior boundary:

- Lock keeps current local ID `1`.
- Lock remains a blocking gimmick.
- Lock keeps the current two-hit countdown: `2` -> `1` -> cleared.
- The adapter uses the video-matched chain ring atlas region, not the misleading recovered sprite named `lock_block_0.png`.
- No new recovered block family was enabled by this slice.

Next safest slices:

1. Bone runtime visual adapter.
2. Ivy runtime visual adapter.
3. Skull Timer prototype plan only after behavior is specified and video proof is high enough.

## Final Completion Audit

Before marking complete, inspect current state and prove each explicit requirement:

- Godot MCP was used.
- Swarm lanes completed or produced usable results.
- Every family is implemented, blocked, or rejected.
- Registry statuses match runtime truth.
- Runtime behavior smokes pass.
- Animation/capture artifacts exist.
- Docs and TODO are updated.
- Signet recap is saved.
- Discord was not used.

If any item lacks direct evidence, the goal is not complete.
