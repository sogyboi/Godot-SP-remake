# Special Blocks OG Reference

Generated on 2026-06-10 from recovered IDA notes, current Godot runtime inspection, OG block art sheets, and the first OG video deep-dive package.

## Source Stack

| Source | Path | Use |
|---|---|---|
| Full recovered block pull | `ref/recovered_notes/ida_pulls/og_block_sprite_and_gimmick_full_pull_2026-05-24.md` | Strongest block taxonomy, stage-special IDs, fixed/floor flags, animation frame counts. |
| Earlier gimmick pull | `ref/recovered_notes/og_special_gimmick_block_full_pull_2026-05-12.md` | Current-style stage route IDs and handler names. |
| Current system roadmap | `docs/systems_deep_dive_roadmap.md` | Existing known gaps and ID conflict warning. |
| Runtime implementation | `scripts/battle_scene.gd` | Current supported specials, gimmick behavior, and debug gallery definitions. |
| Current gallery capture | `artifacts/screenshots/og_block_gallery_full.png` | Current visual inventory in the remake. |
| Deep-dive package | `artifacts/og_video_deep_dive/special_blocks/` | Video candidate frames, reference art copies, and contact sheet. |
| Second taxonomy audit | `artifacts/og_block_taxonomy_audit/` | Corrected gallery classification matrix, swarm findings, and evidence frames. |

![Current OG block gallery](../artifacts/screenshots/og_block_gallery_full.png)

![Special block video candidates](../artifacts/og_video_deep_dive/special_blocks/special_blocks_contact_sheet.jpg)

![Taxonomy audit contact sheet](../artifacts/og_block_taxonomy_audit/block_taxonomy_contact_sheet.png)

## Second-Pass Taxonomy Audit

The second swarm pass audited all 50 visible current gallery rows and saved the corrected matrix here:

- Matrix JSON: `artifacts/og_block_taxonomy_audit/block_classification_matrix.json`
- Matrix CSV: `artifacts/og_block_taxonomy_audit/block_classification_matrix.csv`
- Matrix Markdown: `artifacts/og_block_taxonomy_audit/block_classification_matrix.md`
- Swarm summary: `artifacts/og_block_taxonomy_audit/swarm_findings_summary.md`
- Priority family evidence: `artifacts/og_block_taxonomy_audit/priority_family_evidence.md`
- Evidence frames: `artifacts/og_block_taxonomy_audit/evidence_frames/`
- Evidence contact sheet: `artifacts/og_block_taxonomy_audit/evidence_frames_contact_sheet.jpg`
- Board crops: `artifacts/og_block_taxonomy_audit/evidence_crops/`
- Board crop contact sheet: `artifacts/og_block_taxonomy_audit/evidence_crops_contact_sheet.jpg`

Main corrections:

- `Skull` should not sit only in generic player specials. Split it into `Skull Timer` and any separately proven player-spawned skull behavior.
- `Moveable` and `Shift` are the same family/state set. Merge them into one canonical Shift/Moveable row.
- `Devil Timer`, `Holy Water Timer`, and `Countdown` should be a timer/countdown hazard section, not ordinary stage overlays.
- `Ice` should be labeled as Ice Enhanced or an enhancement modifier. Recovered OG behavior reloads advanced skill sprites, while the current runtime treats ice as a blocking timed overlay.
- `Bubble`, `Wood`, `Smog/Fog`, `Cannon`, and `Ghost` should move out of vague extended concepts into fixed/floor hazard families.
- `Wood` currently reuses ivy art and should be treated as wrong-art until corrected.
- `Buff Red/Blue/Green/Yellow` should collapse into one unresolved Buff/Power-Up Fire research row instead of four normal-color-looking block rows.
- `Iron / X` must split into `X Block` and any separate Iron/Anchor/Weight family. It must not be aliased with `X2 Damage`.
- `Blackhole` is a naming conflict with Lightning/blackhole asset strings. Do not treat it as a standalone production block until reconciled.
- `Devil Potion` should be treated as Dark Holy Water or poison-variant research unless a standalone Devil Potion block is proven.
- `Rainbow Tool` is not the same as the base `Rainbow` tile; keep it separate from wildcard tile behavior.
- Enemy-only, status-only, reward, and UI hits are rejected as block evidence. This matters most for skull, ghost, shield, and ice-area footage.
- `Fixed colored floor blocks` are recovered from the fuller IDA table but are not visible as standalone current gallery rows yet; they should be added to the future fixed/floor section when implemented.

## Registry And Gallery Cleanup Pass

Implemented on 2026-06-10 as a reference/tooling pass, not a battle behavior pass.

New source files and artifacts:

- Registry data: `data/og_special_block_registry.json`
- Gallery adapter: `scripts/og_block_gallery_scene.gd`
- Registry smoke: `tools/og_block_gallery_registry_smoke.gd`
- Focused evidence pack: `artifacts/video_driven_block_polish/`
- Corrected gallery capture: `artifacts/screenshots/og_block_gallery_full.png`

The registry now keeps current-local IDs, recovered OG stage-special IDs, OG block type IDs, behavior keys, art keys, confidence, and evidence paths in one place. The gallery resolves those rows through a GDScript art adapter, because JSON should not try to store Godot textures, preloads, `Rect2`, or scene-node references.

Corrected gallery sections:

1. Base / Wildcard Tiles
2. Player-Generated Specials
3. Stage Overlay Gimmicks
4. Stage Handlers / Modifiers
5. Timer / Countdown Hazards
6. Fixed / Floor Hazards
7. Unresolved Concepts
8. Rejected False Positives

Important cleanup from this pass:

- `Skull` is now represented as `Skull Timer` in timer hazards, not as a generic player special.
- `Moveable` and `Shift` are merged as `Shift / Moveable`.
- `Holly Timer` is now `Holy Water Timer`.
- `Smoke` is now `Smog / Fog`.
- `Iron / X` is split into `X Block` plus unresolved `Anchor / Weight / Iron`.
- `Wood` uses recovered wood art instead of the misleading Ivy crop.
- Fixed red, blue, green, and yellow floor rows were added from the recovered table.
- `Buff Red/Blue/Green/Yellow` collapsed into one unresolved `Buff / Power-Up Fire` row.
- `Dynamite` is treated as a local `Bomb Power` alias until a separately proven OG block is found.

Battle behavior stayed unchanged. The swarm lanes agreed this should remain gallery/reference-only until a later runtime visual-adapter pass, because current battle overlays are tied to link-blocking, hit counters, turn timers, ivy spread, and shift selection/swap behavior.

Safest next runtime order:

1. Add behavior-preserving visual adapters for currently implemented gimmicks only.
2. Start with `Shift / Moveable`; its off/on/base state keys are mapped cleanly.
3. Keep `Bone`, `Ivy`, and `Lock` gallery/static until the missing animation-sheet sources are mapped or exported.
4. Do not implement Bubble/Wood/Smog/Cannon/Ghost/Anchor/timer gameplay from this registry alone.

Detailed swarm handoff for that runtime work: `docs/og_special_block_full_runtime_animation_goal.md`.

## Runtime Visual Adapter Slice

First slice implemented on 2026-06-10: `Shift / Moveable`.

What changed:

- `scripts/battle_scene.gd` now has a behavior-preserving runtime visual adapter for registry-backed gimmick art.
- Only current-local shift ID `25` is routed through the new registry/art-key path in this slice.
- `stage_shift_moveable` in `data/og_special_block_registry.json` now records `animation_key`, `sound_key`, behavior fields, state transitions, and `implemented_runtime_visual_adapter`.
- Shift uses recovered mapped states:
  - idle/off: `block_move_off.png`
  - selected/on: `block_move_on.png`
  - activated/base: `block_move.png`
- Existing selection and swap behavior was preserved.

Proof:

- Smoke: `tools/special_block_shift_moveable_smoke.gd`
- Capture tool: `tools/special_block_shift_moveable_capture.gd`
- Captures: `artifacts/og_special_block_runtime_animation/phase_2_shift_moveable/`

Important boundary:

- This does not enable new recovered timer/fixed/floor families.
- Other current gimmicks still use the previous static specs until their own focused adapter slice lands.

Second slice implemented on 2026-06-10: `Chain / Lock`.

What changed:

- `scripts/battle_scene.gd` now routes current local lock ID `1` through the same registry-backed runtime visual path.
- `stage_lock_chain` in `data/og_special_block_registry.json` now records `animation_key`, behavior fields, state transitions, and `implemented_runtime_visual_adapter`.
- Lock keeps the current local two-hit blocking behavior:
  - idle/locked: chain overlay + count `2`
  - damaged: chain overlay + count `1`
  - cleared: overlay removed and the existing `BREAK` float text appears
- The hit badge is slightly larger/gold for Lock only, then the shared gimmick label style resets for other overlays.

Visual source note:

- The video-backed chain ring region from `block.png` is used because it matches the OG/reference lock-chain overlay.
- The recovered sprite named `lock_block_0.png` was inspected during this pass, but its crop is a different multi-icon energy effect and is not used for this stage lock.

Proof:

- Smoke: `tools/special_block_lock_chain_smoke.gd`
- Capture tool: `tools/special_block_lock_chain_capture.gd`
- Captures/contact sheet: `artifacts/og_special_block_runtime_animation/phase_3_lock_chain/`

Important boundary:

- This does not add new missing block families such as Skull Timer, Cannon, Ghost, Bubble, Wood, or floor hazards.
- Bone and Ivy remain static until their own focused adapter slices land.

## Confidence Labels

- Recovered-binary: backed by IDA/recovered code notes.
- Recovered-art: backed by extracted sprite/crop names or atlas images.
- Current-runtime: implemented in the Godot remake now.
- Video-confirmed: visually obvious in a contact sheet/keyframe.
- Candidate: old AI/OCR term hit or visually plausible but not manually confirmed.

## Critical ID Conflict

Do not wire future content directly to raw numeric stage IDs without a registry.

The current remake and older recovered route notes use a compact local mapping:

| Local/current-style ID | Concept |
|---:|---|
| 1, 2, 3 | Chain/lock family |
| 8 | Ivy |
| 9 | Ice/enhanced |
| 17 | Eye |
| 21 | Double damage/X2 |
| 22 | Bone |
| 25 | Moveable/shift |
| 26 | Pipe |
| 32 | Door |

The later recovered OG table uses a fuller stage-special mapping where several same numbers mean different concepts:

| OG stage-special ID | Concept |
|---:|---|
| 1, 2, 3 | Random color chain/lock |
| 4, 5 | Devil count 3/5 |
| 6, 7 | Holy count 3/5 |
| 8 | Ivy-wrap normal |
| 9 | Ice-enhance skill |
| 10 | X block |
| 11 | Dark holy water |
| 12, 13, 14 | Lightning/count variants |
| 15 | Skull 3-turn |
| 16 | Bubble |
| 17 | Bone-wrap normal |
| 18 | Shield count 5 |
| 19 | Paint brush |
| 20 | Ignition |
| 21 | Double damage handler |
| 22 | Shift-wrap normal |
| 23 | Wood |
| 24 | Power-up fire |
| 25 | Random sword/bomb |
| 26 | Pipe handler |
| 27, 28, 29, 30 | Fixed colored blocks |
| 31 | Smog/fog |
| 32, 33, 34 | Anchor Lv2 3-hit/5-hit/locked |
| 35 | Anchor Lv1 locked |
| 36, 37 | Ghost 3-hit/locked |
| 38 | Cannon |
| 39 | Debuff |
| 40 | Ignored/zero |

Recommended registry fields:

```gdscript
{
  "registry_id": "og_lock_chain",
  "current_stage_ids": [1, 2, 3],
  "og_stage_special_ids": [1, 2, 3],
  "og_block_type_ids": [],
  "art_key": "lock",
  "behavior_key": "lock_countdown",
  "animation_key": "lock_layers_core_unlock",
  "confidence": "recovered-binary"
}
```

## Current Runtime Coverage

Current battle code exposes player special specs and nine stage gimmick specs in `scripts/battle_scene.gd`. Stage configs can apply gimmicks, hit-blocking gimmicks can decrement and clear, X2 can modify damage, and per-turn updates handle ivy/ice/eye/pipe/shift-style changes.

| Concept | Current state | Notes |
|---|---|---|
| Red/blue/green/yellow/rainbow base tiles | Supported | Base visual set exists. |
| Sword/double sword | Supported | Player special/debug gallery. |
| Potion/advanced potion | Supported | Player special/debug gallery. |
| Bomb/bomb power/dynamite | Supported | Player special/debug gallery. |
| Arrow/triple arrow | Supported | Player special/debug gallery. |
| Ignite | Supported | Player special/debug gallery. |
| Hammer | Supported | Player special/debug gallery. |
| Skull | Supported as player/special concept | OG also has timer/skull stage behavior. Needs registry split. |
| Holy water | Supported as player/special concept | OG has holy timer variants too. Needs registry split. |
| Paint/brush | Supported as player/special concept | OG stage-special ID 19. |
| Lock | Supported as local stage gimmick | Needs OG layer/core/unlock animation. |
| Ivy | Supported as local stage gimmick | Needs OG static/create/remove animation and sound timing. |
| Ice/enhanced | Supported as local stage gimmick | Current behavior differs from OG enhanced sprite reload. |
| Eye | Supported as local stage gimmick | Needs deeper visual/timing review. |
| Double damage/X2 | Supported as local stage gimmick | Needs exact presentation/label polish. |
| Bone | Supported as local stage gimmick | Needs OG 5-frame create/remove behavior. |
| Shift/moveable | Supported as local stage gimmick | Needs OG off/on/ring animation behavior. |
| Pipe | Supported as local stage gimmick | Needs better video evidence and state/animation review. |
| Door | Supported as local stage gimmick | Needs better video evidence and state/animation review. |
| Devil timer | Gallery/reference only | Not production-ready as OG timer block. |
| Holly/holy timer | Gallery/reference only | Not production-ready as OG timer block. |
| Countdown families | Gallery/reference only | Needs timing and damage/clear contract. |
| X, lightning, dark holy water | Missing or reference-only | Do not conflate with X2. |
| Shield | Reference-only | Needs OG rules. |
| Bubble | Reference-only | Recovered notes say fixed/floating/pops at top. |
| Wood | Reference-only | Recovered notes say destructible fixed barrier. |
| Smog/fog | Reference-only | Recovered notes say obscures blocks beneath. |
| Fixed colored floor blocks | Reference-only | Recovered notes say floor/fixed/matchable color. |
| Cannon | Reference-only | Recovered notes say unbreakable structure that fires cannonballs. |
| Anchor/heavy/light | Reference-only | Recovered notes include 3-hit, 5-hit, locked variants. |
| Ghost | Reference-only | Recovered notes include 3-hit and locked/floor behavior. |
| Debuff, power-up fire, blackhole, devil potion, buffs, soldering, weight | Reference-only or concept-only | Leave unimplemented until more evidence. |

## OG Animation Requirements

High-confidence animation clues from recovered notes:

| Concept | OG art/animation clue | Implementation note |
|---|---|---|
| Ivy | Static `block_ivy`; creation `block_ivy_ani0..7`; remove `ivy_eff0..4`; sounds `sb_ivy_on`, `sb_ivy_remove`. | Use SpriteFrames/AnimatedSprite style overlays, not only a static crop. |
| Bone | `block_bone0..4`, `block_bone%d`; creation fades in and sequences; sound `block_bone1.mp3`. | Current static overlay should become create/remove layered animation. |
| Lock | Layers `lock_block_0..2`, core `lock_block_core`, unlock `lock_block_ani0..4`; core jumps from above. | Separate visual layer count from hit/count state. |
| Shift | `block_move_off`, `block_move_on`, `block_move`; off rotates forever, on blinks. | Treat as active/inactive animated state, not just one icon. |
| Ice/enhanced | Uses advanced table for sword/potion/bomb/arrow power variants. | Current clear-after-timer behavior should not be considered OG exact. |
| Fixed/floor families | Some blocks never fall or have floor behavior. | Registry must record fallability/floor/fixed flags. |

General recovered guidance says gimmick overlays should become sprite/animation assets with short frame durations around 0.2 seconds where no better timing is known. Raw MP4 playback is still needed for exact pacing.

## Video Evidence Leads

These are not all confirmed mechanics. They are the strongest packaged leads from the first pass.

| Rank | Video | Time | Evidence | Artifact |
|---:|---|---:|---|---|
| 1 | `fNzfsoCqBLU` | `07:19` | AI terms: skull, shield, anchor | `artifacts/og_video_deep_dive/special_blocks/frames/001_fNzfsoCqBLU_439s_snapshot_special_blocks.jpg` |
| 2 | `2eembusldWI` | `07:50` | AI terms: bomb, skull | `artifacts/og_video_deep_dive/special_blocks/frames/002_2eembusldWI_470s_snapshot_special_blocks.jpg` |
| 3 | `friEi4CypTw` | `02:46` | AI terms: skull, anchor | `artifacts/og_video_deep_dive/special_blocks/frames/003_friEi4CypTw_166s_snapshot_special_blocks.jpg` |
| 4 | `friEi4CypTw` | `04:02` | AI terms: skull, anchor | `artifacts/og_video_deep_dive/special_blocks/frames/004_friEi4CypTw_242s_snapshot_special_blocks.jpg` |
| 5 | `3ioHeDQ_uSA` | `01:46` | AI terms: stone block, skull | `artifacts/og_video_deep_dive/special_blocks/frames/005_3ioHeDQ_uSA_106s_snapshot_special_blocks.jpg` |
| 6 | `3ktTymTQ4A8` | `09:06` | AI terms: bomb, shield | `artifacts/og_video_deep_dive/special_blocks/frames/006_3ktTymTQ4A8_546s_snapshot_special_blocks.jpg` |
| 7 | `a_aGtDazzuk` | `08:05` | AI terms: skull, ghost | `artifacts/og_video_deep_dive/special_blocks/frames/007_a_aGtDazzuk_485s_snapshot_special_blocks.jpg` |
| 8 | `seOoA-Q-S9Y` | `01:31` | AI terms: dynamite, skull | `artifacts/og_video_deep_dive/special_blocks/frames/008_seOoA-Q-S9Y_91s_snapshot_special_blocks.jpg` |

Additional high-value manual-review stills from swarm:

| Video | Time | What to check |
|---|---:|---|
| `0s59y_u_d6Q` | `14:54` | Clear lock/chain overlays on colored blocks. |
| `2eembusldWI` | `07:19` | Skull timer blocks with visible numbers. |
| `2eembusldWI` | `09:51` | Rainbow/potion/special mix. |
| `8tPluOx-8XA` | `04:17`, `05:03` | Skull timers and X2/special-heavy board. |
| `3ioHeDQ_uSA` | `00:00`, `08:50` | Repeated ivy overlays. |
| `TvVYf1ZEzCI` | multiple | Ice-area gameplay; area-theme evidence, not definitive ice-block behavior. |

## Recommended First Implementation Slice

Name: Special Block Art/Animation Registry Pass.

Do this before changing campaign stage configs:

1. Add a data-driven block registry that maps current stage IDs and recovered OG IDs separately.
2. Preserve all current local gameplay behavior while routing visuals through the registry.
3. Implement animated visual states for lock, ivy, bone, shift, and ice/enhanced.
4. Add debug gallery captures for each new animation state.
5. Add battle smokes that assert existing stage gimmicks still apply, clear, block, and advance correctly.
6. Only after the registry is stable, add timer/countdown families and missing OG block types.

Reason: this fixes the most visible mismatch without creating another raw-ID conflict. It also gives every future block a home for art, animation, behavior, source evidence, and confidence.

## Focused Smokes For That Slice

- Registry smoke: every current gimmick ID resolves to one registry row and one art key.
- Gallery smoke: lock, ivy, bone, shift, ice, skull timer, and countdown render nonblank in the debug gallery.
- Battle behavior smoke: existing lock/ivy/ice/eye/X2/bone/shift/pipe/door stages still behave as before after registry routing.
- Animation smoke: animated overlays advance at least one frame in a no-headless capture.
- Current/OG compare capture: save before/after gallery contact sheets under `artifacts/special_block_registry_pass/`.

## Open Questions

- Should the remake use English player-facing names while preserving OG/German labels only in source docs?
- Should skull remain both a player special and a stage timer block under separate registry IDs?
- Should holy water and holly/holy timer share art or be separated immediately?
- Which missing family should come after the first slice: anchors/ghosts, timer/countdown, or bubble/wood/smog?
