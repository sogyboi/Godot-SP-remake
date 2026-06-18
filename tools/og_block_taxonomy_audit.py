#!/usr/bin/env python3
"""Build a special-block taxonomy audit package from current gallery truth.

This is an evidence artifact generator, not gameplay code. It records where the
current Godot gallery places each block-like entry and proposes a safer
classification based on recovered notes plus the first video-reference pass.
"""

from __future__ import annotations

import argparse
import csv
import json
import shutil
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont


OUT_DEFAULT = Path("artifacts/og_block_taxonomy_audit")

SOURCE_REFS = {
    "gallery_script": "scripts/og_block_gallery_scene.gd",
    "runtime": "scripts/battle_scene.gd",
    "ida_full": "ref/recovered_notes/ida_pulls/og_block_sprite_and_gimmick_full_pull_2026-05-24.md",
    "ida_gimmick": "ref/recovered_notes/og_special_gimmick_block_full_pull_2026-05-12.md",
    "current_gallery": "artifacts/screenshots/og_block_gallery_full.png",
    "video_special_sheet": "artifacts/og_video_deep_dive/special_blocks/special_blocks_contact_sheet.jpg",
}

EVIDENCE_FRAMES = [
    {
        "label": "Lock/chain overlay",
        "source": "artifacts/video_reference_audit/keyframes/0s59y_u_d6Q/06_00894s.jpg",
        "video_id": "0s59y_u_d6Q",
        "timestamp": "14:54",
    },
    {
        "label": "Skull/bomb board candidate",
        "source": "artifacts/og_video_deep_dive/special_blocks/frames/002_2eembusldWI_470s_snapshot_special_blocks.jpg",
        "video_id": "2eembusldWI",
        "timestamp": "07:50",
    },
    {
        "label": "Skull board keyframe",
        "source": "artifacts/video_reference_audit/keyframes/8tPluOx-8XA/03_00424s.jpg",
        "video_id": "8tPluOx-8XA",
        "timestamp": "07:04",
    },
    {
        "label": "Ghost false-positive candidate",
        "source": "artifacts/og_video_deep_dive/special_blocks/frames/007_a_aGtDazzuk_485s_snapshot_special_blocks.jpg",
        "video_id": "a_aGtDazzuk",
        "timestamp": "08:05",
    },
    {
        "label": "Shield/skull/anchor candidate",
        "source": "artifacts/og_video_deep_dive/special_blocks/frames/001_fNzfsoCqBLU_439s_snapshot_special_blocks.jpg",
        "video_id": "fNzfsoCqBLU",
        "timestamp": "07:19",
    },
]


CURRENT_BASE = "Base match tiles"
CURRENT_PLAYER = "Player special blocks used by quest, Hellgate, and PvP"
CURRENT_STAGE = "Stage-authored OG gimmicks"
CURRENT_EXT = "Extended NEW_BLOCK concepts with current repo art"


def row(
    name: str,
    current_section: str,
    recommended_section: str,
    category: str,
    confidence: str,
    action: str,
    *,
    overlay: bool = False,
    base_tile: bool = False,
    fixed: bool = False,
    floor: bool = False,
    timer: bool = False,
    animated: str = "unknown",
    current_issue: str = "",
    behavior: str = "",
    video: str = "",
    video_id: str = "",
    timestamp: str = "",
    artifact_path: str = "",
    sources: str = "",
    uncertainty: str = "",
) -> dict[str, Any]:
    return {
        "name": name,
        "current_section": current_section,
        "recommended_section": recommended_section,
        "category": category,
        "overlay": overlay,
        "base_tile": base_tile,
        "fixed": fixed,
        "floor": floor,
        "timer": timer,
        "animation_evidence": animated,
        "behavior_observed": behavior,
        "video_evidence": video,
        "video_id": video_id,
        "timestamp": timestamp,
        "artifact_path": artifact_path,
        "source_evidence": sources,
        "confidence": confidence,
        "uncertainty": uncertainty,
        "current_issue": current_issue,
        "recommended_action": action,
    }


ROWS: list[dict[str, Any]] = [
    row("Red", CURRENT_BASE, "Base match tiles", "base_tile", "high", "Keep in base tiles.", base_tile=True, behavior="Normal colored tile; falls and matches.", sources="IDA type 0 normal red; current gallery base row."),
    row("Blue", CURRENT_BASE, "Base match tiles", "base_tile", "high", "Keep in base tiles.", base_tile=True, behavior="Normal colored tile; falls and matches.", sources="IDA type 1 normal blue; current gallery base row."),
    row("Green", CURRENT_BASE, "Base match tiles", "base_tile", "high", "Keep in base tiles.", base_tile=True, behavior="Normal colored tile; falls and matches.", sources="IDA type 2 normal green; current gallery base row."),
    row("Yellow", CURRENT_BASE, "Base match tiles", "base_tile", "high", "Keep in base tiles.", base_tile=True, behavior="Normal colored tile; falls and matches.", sources="IDA type 3 normal yellow; current gallery base row."),
    row("Rainbow", CURRENT_BASE, "Wildcard/base match tiles", "wildcard_tile", "high", "Keep near base tiles but label as wildcard, not a normal color.", base_tile=True, behavior="Matches any color per recovered type table.", sources="IDA type 4 rainbow."),
    row("Sword", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials.", behavior="Special block; damage multiplier/attack effect.", sources="IDA type 5 sword; advanced table has sword power."),
    row("Double Sword", CURRENT_PLAYER, "Player-generated specials", "player_special_power", "high", "Keep as powered sword variant.", behavior="Advanced/powered sword variant.", sources="Advanced type 5 block_sword_power."),
    row("Potion", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials.", behavior="Healing special.", sources="IDA type 6 potion."),
    row("Adv Potion", CURRENT_PLAYER, "Player-generated specials", "player_special_power", "high", "Keep as powered potion variant.", behavior="Advanced/powered potion variant.", sources="Advanced type 6 block_potion_power."),
    row("Bomb", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials.", behavior="Area damage/smash special.", video="2eembusldWI 07:50 candidate; seOoA-Q-S9Y 01:31 dynamite/skull candidate.", video_id="2eembusldWI", timestamp="07:50", artifact_path="artifacts/og_video_deep_dive/special_blocks/frames/002_2eembusldWI_470s_snapshot_special_blocks.jpg", sources="IDA type 7 bomb."),
    row("Bomb Power", CURRENT_PLAYER, "Player-generated specials", "player_special_power", "high", "Keep as OG powered bomb variant.", behavior="Advanced/powered bomb variant.", sources="Advanced type 7 block_bomb_power."),
    row("Dynamite", CURRENT_PLAYER, "Local alias or powered bomb", "local_alias", "medium", "Do not treat as separate OG block unless raw video proves it; merge/alias with Bomb Power in docs.", behavior="Current Godot-specific naming uses same art/state as powered bomb.", current_issue="Likely duplicate/separate label without recovered OG ID.", sources="Current gallery labels ida as Godot block_type; no separate recovered type in 0..31 table."),
    row("Arrow", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials.", behavior="Ranged/hit enemy special.", sources="IDA type 8 arrow."),
    row("Triple Arrow", CURRENT_PLAYER, "Player-generated specials", "player_special_power", "high", "Keep as powered arrow variant.", behavior="Advanced/powered arrow variant.", sources="Advanced type 8 block_arrow_power."),
    row("Ignite", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials but verify art against raw video.", behavior="Ignition/chain reaction special.", sources="IDA type 17 ignition; stage ID 20 ignition."),
    row("Hammer", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep in player specials.", behavior="Breaks adjacent or targeted blocks.", sources="IDA type 14 hammer."),
    row("Skull", CURRENT_PLAYER, "Timer/countdown hazards", "timer_hazard", "high", "Move out of generic player specials or split into Skull Timer and any proven player-spawned skull.", timer=True, behavior="Recovered table says skull is a death timer countdown; stage ID 15 has Count=3. Video evidence contains real board skulls, while many other skull hits are enemy false positives.", video="2eembusldWI 07:50 and 8tPluOx-8XA keyframe candidates show board skull/timer evidence.", video_id="2eembusldWI", timestamp="07:50", artifact_path="artifacts/og_video_deep_dive/special_blocks/frames/002_2eembusldWI_470s_snapshot_special_blocks.jpg", sources="IDA type 15 skull; stage ID 15 skull 3-turn.", current_issue="Current gallery places Skull under player specials and uses bone skull/pile art, which can confuse it with Bone."),
    row("Holywater", CURRENT_PLAYER, "Player-generated specials", "player_special", "high", "Keep player Holy Water, but split from Holy Timer rows.", behavior="Burn/holy water special.", sources="IDA type 9 holy water; stage IDs 6/7 are timer variants.", uncertainty="Exact art/selected state overlaps with current Devil Potion crop."),
    row("Paint", CURRENT_PLAYER, "Player-generated specials", "player_special", "medium-high", "Keep in player specials, but mark current behavior as incomplete until a real active brush path is proven.", behavior="Brush/paint changes color of neighbors in recovered notes; current TILE_PAINT exists but active special behavior is weakly proven.", sources="IDA type 18 brush; stage ID 19 paint brush.", uncertainty="No clean current runtime or video behavior proof found in this pass."),
    row("Chain / Lock", CURRENT_STAGE, "Stage gimmick overlays", "overlay_gimmick", "high", "Keep as stage overlay; label as overlay on colored block, not standalone block.", overlay=True, timer=True, animated="lock_block_0..2, lock_block_core, lock_block_ani0..4", behavior="Overlay/countdown on colored block; unlock animation when countdown reaches zero.", video="0s59y_u_d6Q 14:54 keyframe lock/chain overlay.", video_id="0s59y_u_d6Q", timestamp="14:54", artifact_path="artifacts/video_reference_audit/keyframes/0s59y_u_d6Q/06_00894s.jpg", sources="Older stage 1-3; fuller table stage IDs 1-3 random color chain."),
    row("Ivy", CURRENT_STAGE, "Stage gimmick overlays", "overlay_gimmick", "high", "Keep as stage overlay; label as overlay on normal tile.", overlay=True, animated="block_ivy static, block_ivy_ani0..7, ivy_eff0..4", behavior="Ivy overlay on normal tile; removed before tile behaves normally. Current runtime spreads and removes ivy, but second-pass video proof is not clean.", video="First pass suggested 0s59y_u_d6Q and 3ioHeDQ_uSA candidates; second behavior lane found no clean visual proof.", sources="Stage ID 8 ivy; recovered behavior details.", uncertainty="No clean before/hit/after video found."),
    row("Ice", CURRENT_STAGE, "Stage modifiers / enhanced blocks", "modifier_gimmick", "high", "Rename/clarify as Ice Enhanced, not standalone ice obstacle; current timer-clearing behavior diverges from recovered OG note.", overlay=True, animated="Reloads sprite from advanced table; exact visual timing unresolved.", behavior="Recovered OG sets advanced flag and reloads sword/potion/bomb/arrow power sprites; current runtime models ice as blocking timed overlay.", video="TvVYf1ZEzCI ice-area candidate is theme evidence only, not direct ice-block proof.", sources="Stage ID 9 ice-enhance skill.", current_issue="Current gallery can imply a standalone ice block; recovered behavior says enhancement flag.", uncertainty="Video evidence is area context only."),
    row("Eye", CURRENT_STAGE, "Current local stage gimmicks / unresolved OG mapping", "unresolved_stage_gimmick", "medium", "Keep only as current-local/recovered-route entry until ID conflict is resolved.", overlay=True, behavior="Current runtime supports eye blink/reroll; fuller recovered table does not map stage 17 to eye.", sources="Older route table eye 17; current battle_scene GIMMICK_EYE.", uncertainty="Conflicts with fuller table where stage 17 is bone-wrap normal."),
    row("X2 Damage", CURRENT_STAGE, "Stage special handlers", "stage_handler", "high", "Keep but label as special handler/mark, not a normal board block; never alias with X Block.", overlay=True, behavior="Damage multiplier handler/mark; current runtime implements X2 overlay as nonblocking damage multiplier.", video="0s59y_u_d6Q 07:19/09:21 X2 candidates; 8tPluOx-8XA 05:03 candidate.", video_id="0s59y_u_d6Q", timestamp="07:19", artifact_path="artifacts/video_reference_audit/contact_sheets/0s59y_u_d6Q.jpg", sources="Fuller table stage ID 21 double damage handler."),
    row("Bone", CURRENT_STAGE, "Stage gimmick overlays", "overlay_gimmick", "high", "Keep as overlay; do not conflate with Skull/Bonehead.", overlay=True, animated="block_bone0..4 and bone anim sequence.", behavior="Bone overlay with create/break animation; front/back layers.", sources="Older route stage 22; fuller table stage 17 bone-wrap normal.", uncertainty="Stage ID conflict must be registry-separated."),
    row("Moveable", CURRENT_STAGE, "Stage gimmick overlays", "duplicate_shift", "medium-high", "Merge with Shift or label as Shift state; current separate row is misleading.", overlay=True, animated="block_move off/on/ring.", behavior="Same family as shift/moveable; visible move/pulse behavior.", sources="Older stage 25 moveable; fuller stage 22 shift-wrap normal.", current_issue="Duplicated with Shift row."),
    row("Shift", CURRENT_STAGE, "Stage gimmick overlays", "overlay_gimmick", "high", "Keep one canonical Shift/Moveable row with active/inactive states.", overlay=True, animated="block_move_off rotates; block_move_on blinks; block_move ring.", behavior="Shift/moveable overlay state.", sources="Recovered shift behavior; current runtime GIMMICK_SHIFT."),
    row("Pipe", CURRENT_STAGE, "Stage special handlers", "stage_handler", "medium-high", "Keep as handler/gate, but mark video evidence low until raw playback confirms.", overlay=True, behavior="Pipe handler/transport or conversion behavior in current runtime; current pipe converts tile kinds on turns.", sources="Stage ID 26 pipe handler; current runtime GIMMICK_PIPE.", uncertainty="No direct strong video hit yet."),
    row("Door", CURRENT_STAGE, "Current local stage handlers / door mission", "stage_handler", "medium", "Keep as current-local door handler; do not map to fuller OG stage ID 32 without registry.", overlay=True, behavior="Current runtime door gimmick; recovered current-style route says door 32.", sources="Older route stage 32 door; fuller table stage 32 anchor Lv2 3-hit.", uncertainty="Major ID conflict with anchor mapping."),
    row("Devil Timer", CURRENT_STAGE, "Timer/countdown hazards", "timer_hazard", "high", "Move to a timer hazard subsection.", timer=True, behavior="Devil block with Count=3/5.", sources="Stage IDs 4/5 devil count 3/5; IDA type 10 devil."),
    row("Holly Timer", CURRENT_STAGE, "Timer/countdown hazards", "timer_hazard", "high", "Rename to Holy Water Timer unless OG UI text proves Holly.", timer=True, behavior="Holy water block with Count=3/5.", sources="Stage IDs 6/7 holy count 3/5; IDA type 9 holy water.", current_issue="Name typo/ambiguity: Holly vs Holy."),
    row("Countdown", CURRENT_STAGE, "Timer/countdown hazards", "timer_hazard", "medium-high", "Keep in timer hazard subsection and link to exact family when raw video confirms.", timer=True, animated="block_num_%d style count art.", behavior="Countdown-number block family.", sources="Older notes mention countdown families 35-40; gallery uses block_num_%d.", uncertainty="Exact family mapping unresolved."),
    row("Blackhole", CURRENT_EXT, "Lightning/blackhole naming conflict", "unresolved_variant", "medium", "Do not list as standalone Blackhole yet; reconcile with Lightning/blackhole asset naming first.", behavior="Recovered type table has Lightning using block_blackhole_lightning_0 naming; older notes list NEW_BLOCK_BLACKHOLE.", sources="IDA type 12 lightning asset naming; older NEW_BLOCK_BLACKHOLE notes.", current_issue="Extended catch-all name may be wrong or incomplete.", uncertainty="Needs raw video/source proof before production listing."),
    row("Devil Potion", CURRENT_EXT, "Dark Holy Water / poison variants", "unresolved_variant", "medium", "Rename/reclassify toward Dark Holy Water or poison variant unless a standalone Devil Potion block is proven.", sources="IDA type 13 dark holy water; older NEW_BLOCK_DEVIL_POTION; current crop also used as Holywater selected state.", current_issue="Conflates with Holywater/Holy Timer art states."),
    row("Bubble", CURRENT_EXT, "Fixed/floating hazards", "fixed_hazard", "high", "Promote out of vague extended concepts into fixed/floating hazard section.", fixed=True, behavior="Recovered notes say fixed/floating bubble that pops at top.", sources="IDA type 16 bubble; isFixBlock notes."),
    row("Wood", CURRENT_EXT, "Fixed/floor hazards", "fixed_hazard", "high", "Correct art; current ivy art is wrong/misleading.", fixed=True, behavior="Destructible fixed barrier.", sources="IDA type 20 wood; isFixBlock true.", current_issue="Current gallery reuses ivy art for Wood."),
    row("Buff Red", CURRENT_EXT, "Unknown/concept-only buff family", "unresolved_concept", "low", "Do not present as four separate normal-colored blocks without buff art; merge into one Buff/Power-Up Fire research row.", base_tile=True, behavior="Likely power-up fire/buff concept, not normal red tile.", sources="IDA type 21 power-up fire; older NEW_BLOCK_BUFF.", current_issue="Uses plain red base tile art."),
    row("Buff Blue", CURRENT_EXT, "Unknown/concept-only buff family", "unresolved_concept", "low", "Merge with one Buff/Power-Up Fire research row or mark art missing.", base_tile=True, sources="IDA type 21 power-up fire; older NEW_BLOCK_BUFF.", current_issue="Uses plain blue base tile art."),
    row("Buff Green", CURRENT_EXT, "Unknown/concept-only buff family", "unresolved_concept", "low", "Merge with one Buff/Power-Up Fire research row or mark art missing.", base_tile=True, sources="IDA type 21 power-up fire; older NEW_BLOCK_BUFF.", current_issue="Uses plain green base tile art."),
    row("Buff Yellow", CURRENT_EXT, "Unknown/concept-only buff family", "unresolved_concept", "low", "Merge with one Buff/Power-Up Fire research row or mark art missing.", base_tile=True, sources="IDA type 21 power-up fire; older NEW_BLOCK_BUFF.", current_issue="Uses plain yellow base tile art."),
    row("Enemy Buff", CURRENT_EXT, "Enemy/FX false positive until proven", "false_positive_or_unknown", "low", "Keep unknown/reference only until art and behavior are recovered.", sources="Older NEW_BLOCK_ENEMY_BUFF only.", uncertainty="No recovered 0..31 type row or video proof found in first pass."),
    row("Smoke", CURRENT_EXT, "Fixed/floor hazards", "fixed_hazard", "high", "Rename to Smog/Fog and promote to fixed hazard section.", fixed=True, behavior="Obscures blocks underneath; fixed.", sources="IDA type 26 smog/fog; isFixBlock true."),
    row("Cannon", CURRENT_EXT, "Fixed/floor hazards", "fixed_hazard", "high", "Promote to fixed hazard section; behavior not implemented yet.", fixed=True, behavior="Unbreakable cannon base; fires cannonballs.", sources="IDA type 28 cannon base; isFixBlock true."),
    row("Shield", CURRENT_EXT, "Hit-count special/hazard", "hit_count_hazard", "medium-high", "Promote out of placeholder extended row; needs art and Count=5 behavior, but reject enemy/status-only video hits.", fixed=True, timer=True, behavior="Shield block with count 5; current gallery has placeholder art only.", video="fNzfsoCqBLU 07:19 candidate term; 3ktTymTQ4A8 09:06 candidate; many shield hits may be enemies/status.", video_id="fNzfsoCqBLU", timestamp="07:19", artifact_path="artifacts/og_video_deep_dive/special_blocks/frames/001_fNzfsoCqBLU_439s_snapshot_special_blocks.jpg", sources="IDA type 19 shield; stage ID 18 shield count 5.", current_issue="Current gallery placeholder unresolved.", uncertainty="Video term is AI-tagged, not visually decisive."),
    row("Soldering", CURRENT_EXT, "Unresolved concepts", "unresolved_concept", "low", "Keep unknown/reference only.", sources="Older NEW_BLOCK_SOLDERING only.", uncertainty="No strong recovered table or video proof in first pass."),
    row("Weight", CURRENT_EXT, "Unknown or anchor/weight hazards", "unresolved_concept", "medium", "Map carefully to anchor/weight only after source proof; do not use generic placeholder.", fixed=True, floor=True, behavior="Likely anchor/weight family, but current name is not in the fuller 0..31 table.", sources="Fuller table has anchor Lv1/Lv2 stage IDs 32-35; older NEW_BLOCK_WEIGHT.", uncertainty="Weight naming not reconciled with anchor types."),
    row("Ghost", CURRENT_EXT, "Fixed/floor hazards", "fixed_hazard", "high", "Promote to fixed/floor hazard; behavior not implemented yet, and reject enemy-only ghost video hits.", fixed=True, floor=True, behavior="Ghost floor block with 3-hit or locked variants.", video="a_aGtDazzuk 08:05 candidate is likely enemy ghost, not board-cell proof.", video_id="a_aGtDazzuk", timestamp="08:05", artifact_path="artifacts/og_video_deep_dive/special_blocks/frames/007_a_aGtDazzuk_485s_snapshot_special_blocks.jpg", sources="IDA type 31 ghost; stage IDs 36/37.", uncertainty="No clean board-cell video found."),
    row("Iron / X", CURRENT_EXT, "Split: X block and anchor/iron hazards", "misplaced_conflation", "high", "Split into X Block and Iron/Anchor if both are real; current door art is wrong and X2 is a separate handler.", fixed=True, behavior="X block cannot match/blocks chain; anchor/iron is separate heavy/fixed concept.", sources="IDA type 11 X block; anchor types 29/30; older NEW_BLOCK_IRON.", current_issue="Conflates X with iron and uses door gray art."),
    row("Bonehead", CURRENT_EXT, "Unresolved or enemy/FX false-positive", "unresolved_concept", "low-medium", "Do not present as confirmed block until source proof; separate from Bone and Skull.", sources="Older NEW_BLOCK_BONEHEAD only; current art reuses bone skull/pile.", uncertainty="Could be enemy/source-name concept rather than playable board block."),
    row("Rainbow Tool", CURRENT_EXT, "Tool/effect concepts", "unresolved_variant", "medium", "Separate from Rainbow tile; prove whether this is a brush/tool effect before production listing.", behavior="Current gallery combines rainbow tile with paint effect art.", sources="Older NEW_BLOCK_RAINBOW; current base rainbow type 4 is separate.", current_issue="Conflates base rainbow tile with tool/effect state."),
]


MISPLACEMENT_NAMES = {
    "Dynamite",
    "Skull",
    "Moveable",
    "Holly Timer",
    "Devil Potion",
    "Wood",
    "Buff Red",
    "Buff Blue",
    "Buff Green",
    "Buff Yellow",
    "Shield",
    "Weight",
    "Iron / X",
    "Bonehead",
    "Rainbow Tool",
}


SWARM_FINDINGS = [
    {
        "lane": "taxonomy_section_correctness",
        "summary": "Every current gallery row can be classified, but several rows are misleading: Skull belongs with timer hazards or needs a split, Moveable and Shift should merge, timer hazards should be their own section, Bubble/Wood/Smoke/Cannon/Ghost should move out of the vague extended bucket, and Iron/X conflates separate concepts.",
        "highest_value_corrections": ["Skull split", "Moveable/Shift merge", "Timer hazard section", "Fixed/floor hazard section", "Iron/X split"],
    },
    {
        "lane": "behavior_proof",
        "summary": "Current runtime has real stage-gimmick behavior for lock, ivy, ice, eye, X2, bone, shift, pipe, and door. Broader OG families are recovered-note/art confirmed but many are not implemented. Ice is especially important because recovered OG ice enhances skill blocks while current runtime models it as a blocking timed overlay.",
        "highest_value_corrections": ["Ice enhanced behavior note", "Paint current behavior weak", "No-video notes for many recovered families"],
    },
    {
        "lane": "art_animation",
        "summary": "P0 visual work should be lock, ivy, bone, and shift: each has high-confidence recovered frame/state evidence and current gallery/runtime visuals are mostly static. P1 should split ice/enhanced, skull/holy/X timers, and generic countdown. P2 should clean bomb-power aliases, rainbow/paint, and devil/dark-holy variants.",
        "highest_value_corrections": ["Lock layers/core/unlock", "Ivy create/remove", "Bone create/wrap", "Shift active/inactive", "Skull/Holy/X split"],
    },
    {
        "lane": "false_positive_source_truth",
        "summary": "Reject enemy-only and UI-only video hits from the block taxonomy. Skull, ghost, and shield hits are especially noisy. Ice-area footage is not direct ice-block proof. X Block and X2 Damage must never be aliased. Raw stage IDs need source-table fields because older/current and fuller recovered tables conflict.",
        "highest_value_corrections": ["False-positive flags", "X vs X2 separation", "source_table/stage_payload_id/block_type_id registry fields"],
    },
]

PRIORITY_FAMILIES = [
    {"family": "lock/chain", "matrix_rows": ["Chain / Lock"], "evidence_status": "video_and_recovered", "video": "0s59y_u_d6Q 14:54 lock/chain overlay", "source": "lockBlock; stage IDs 1-3", "note": "Overlay on colored tile; P0 animation target."},
    {"family": "ivy", "matrix_rows": ["Ivy"], "evidence_status": "recovered_no_clean_video", "video": "first-pass candidates only", "source": "ivyBlock; stage ID 8", "note": "No clean before/hit/after video found in second pass."},
    {"family": "ice/enhanced", "matrix_rows": ["Ice"], "evidence_status": "recovered_area_video_only", "video": "TvVYf1ZEzCI is ice-area context only", "source": "iceBlock; stage ID 9; advanced table", "note": "Recovered OG enhances skill blocks; current runtime diverges."},
    {"family": "eye", "matrix_rows": ["Eye"], "evidence_status": "current_runtime_recovered_route", "video": "none found", "source": "older route table eye 17; current GIMMICK_EYE", "note": "Conflicts with fuller table where 17 is bone-wrap."},
    {"family": "X block / X2", "matrix_rows": ["X2 Damage", "Iron / X"], "evidence_status": "recovered_split_required", "video": "X2 candidates in 0s59y_u_d6Q; no clean X block video", "source": "stage ID 10 X block; stage ID 21 X2 handler", "note": "Never alias X Block with X2 Damage."},
    {"family": "bone", "matrix_rows": ["Bone"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "boneBlock; block_bone0..4", "note": "Split from Skull and Bonehead."},
    {"family": "shift/moveable", "matrix_rows": ["Moveable", "Shift"], "evidence_status": "recovered_current_runtime", "video": "none found", "source": "shiftBlock; block_move/off/on", "note": "Merge current duplicate rows."},
    {"family": "pipe", "matrix_rows": ["Pipe"], "evidence_status": "recovered_current_runtime_no_clean_video", "video": "none found", "source": "stage ID 26 pipe handler; current GIMMICK_PIPE", "note": "Handler/gate, not normal block."},
    {"family": "door/portal", "matrix_rows": ["Door"], "evidence_status": "current_runtime_id_conflict", "video": "none found", "source": "older stage 32 door; fuller stage 32 anchor", "note": "Keep current-local until registry separates source tables."},
    {"family": "skull timer", "matrix_rows": ["Skull"], "evidence_status": "video_and_recovered", "video": "2eembusldWI 07:50; 8tPluOx-8XA board keyframe", "source": "type 15 skull; stage ID 15 count 3", "note": "Reject enemy-only skull hits."},
    {"family": "devil timer", "matrix_rows": ["Devil Timer"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "stage IDs 4/5; type 10 devil", "note": "Timer hazard section."},
    {"family": "holy/holly timer", "matrix_rows": ["Holly Timer"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "stage IDs 6/7; type 9 holy water", "note": "Rename Holly Timer to Holy Water Timer unless OG text proves Holly."},
    {"family": "countdown", "matrix_rows": ["Countdown"], "evidence_status": "recovered_unresolved", "video": "none found", "source": "block_num_%d and countdown family notes", "note": "Exact family mapping unresolved."},
    {"family": "bubble", "matrix_rows": ["Bubble"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "type 16 bubble; isFixBlock", "note": "Fixed/floating hazard."},
    {"family": "wood", "matrix_rows": ["Wood"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "type 20 wood; isFixBlock", "note": "Current gallery art is wrong because it reuses ivy."},
    {"family": "smog/fog", "matrix_rows": ["Smoke"], "evidence_status": "recovered_no_clean_video", "video": "none found", "source": "type 26 smog/fog; isFixBlock", "note": "Rename Smoke to Smog/Fog."},
    {"family": "shield", "matrix_rows": ["Shield"], "evidence_status": "binary_art_unconfirmed_video", "video": "AI candidates only; enemy/status false positives likely", "source": "type 19 shield; stage ID 18 count 5", "note": "Art unresolved in current gallery."},
    {"family": "cannon", "matrix_rows": ["Cannon"], "evidence_status": "recovered_static_candidates", "video": "0s59y_u_d6Q and ypaJJgtRNww term candidates", "source": "type 28 cannon; isFixBlock", "note": "Fixed hazard, behavior not implemented."},
    {"family": "anchor/weight/iron", "matrix_rows": ["Weight", "Iron / X"], "evidence_status": "recovered_id_conflict", "video": "AI anchor terms only", "source": "anchor types 29/30; NEW_BLOCK_WEIGHT/IRON strings", "note": "Split X Block from anchor/iron/weight concepts."},
    {"family": "ghost", "matrix_rows": ["Ghost"], "evidence_status": "recovered_enemy_false_positive_video", "video": "a_aGtDazzuk candidate likely enemy ghost", "source": "type 31 ghost; isFloorBlock", "note": "No clean board-cell video found."},
    {"family": "fixed colored floor blocks", "matrix_rows": [], "evidence_status": "recovered_not_current_gallery", "video": "none found", "source": "types 22-25 FA_R/FA_B/FA_G/FA_Y; isFloorBlock", "note": "Not visible as standalone current gallery rows; should be added to fixed/floor section when implemented."},
    {"family": "rainbow tile/tool", "matrix_rows": ["Rainbow", "Rainbow Tool"], "evidence_status": "video_and_recovered_split_required", "video": "a_aGtDazzuk and 2eembusldWI show rainbow tile presence", "source": "type 4 rainbow; separate NEW_BLOCK_RAINBOW/tool strings", "note": "Separate base wildcard tile from tool/effect."},
    {"family": "bomb/dynamite/bomb power", "matrix_rows": ["Bomb", "Bomb Power", "Dynamite"], "evidence_status": "video_and_recovered_alias_risk", "video": "2eembusldWI and many bomb frames", "source": "type 7 bomb; advanced block_bomb_power", "note": "Dynamite is a local alias risk."},
    {"family": "sword", "matrix_rows": ["Sword", "Double Sword"], "evidence_status": "video_and_recovered", "video": "sl30quCEKe0 10:06; fNzfsoCqBLU 07:19", "source": "type 5 sword; advanced sword power", "note": "Player-generated special."},
    {"family": "arrow", "matrix_rows": ["Arrow", "Triple Arrow"], "evidence_status": "video_and_recovered", "video": "fNzfsoCqBLU 07:19; 2eembusldWI contact sheet", "source": "type 8 arrow; advanced arrow power", "note": "Player-generated special."},
    {"family": "potion", "matrix_rows": ["Potion", "Adv Potion"], "evidence_status": "video_and_recovered", "video": "fNzfsoCqBLU 07:19; 2eembusldWI contact sheet", "source": "type 6 potion; advanced potion power", "note": "Player-generated heal special."},
    {"family": "hammer", "matrix_rows": ["Hammer"], "evidence_status": "recovered_current_runtime_no_clean_video", "video": "none found", "source": "type 14 hammer; current manual selection behavior", "note": "Player/manual special."},
    {"family": "holywater", "matrix_rows": ["Holywater"], "evidence_status": "recovered_current_runtime_no_clean_video", "video": "none found", "source": "type 9 holy water; type 13 dark holy water", "note": "Split player Holywater from Holy Water Timer."},
    {"family": "paint", "matrix_rows": ["Paint"], "evidence_status": "recovered_current_behavior_weak", "video": "none found", "source": "type 18 brush; stage ID 19 paint", "note": "Art/string confirmed; active current behavior weak."},
]


def _write_json(path: Path, payload: Any) -> None:
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def _write_csv(path: Path, rows: list[dict[str, Any]]) -> None:
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)


def _write_markdown(path: Path, rows: list[dict[str, Any]]) -> None:
    suspected_count = sum(1 for r in rows if r["name"] in MISPLACEMENT_NAMES or r["current_issue"])
    lines = [
        "# OG Block Taxonomy Audit Matrix",
        "",
        "Generated by `tools/og_block_taxonomy_audit.py`.",
        "",
        "This matrix is a classification aid. It does not implement gameplay changes.",
        "",
        "## Summary",
        "",
        f"- Current gallery rows audited: {len(rows)}",
        f"- Suspected misplaced or misleading rows: {suspected_count}",
        "- Highest-risk corrections: Skull, Moveable/Shift duplicate, Holywater vs Holy Timer, Wood art, Buff color rows, Shield placeholder, Iron/X conflation.",
        "",
        "## Matrix",
        "",
        "| Current name | Current section | Recommended section | Category | Confidence | Recommended action |",
        "|---|---|---|---|---|---|",
    ]
    for item in rows:
        action = str(item["recommended_action"]).replace("|", "/")
        lines.append(
            "| {name} | {current_section} | {recommended_section} | {category} | {confidence} | {action} |".format(
                name=item["name"],
                current_section=item["current_section"],
                recommended_section=item["recommended_section"],
                category=item["category"],
                confidence=item["confidence"],
                action=action,
            )
        )
    lines.extend(
        [
            "",
            "## Suspected Misplacements Or Misleading Rows",
            "",
            "| Current name | Issue | Recommended action | Confidence |",
            "|---|---|---|---|",
        ]
    )
    for item in rows:
        if item["name"] not in MISPLACEMENT_NAMES and not item["current_issue"]:
            continue
        issue = str(item["current_issue"] or "Needs clearer section/label.").replace("|", "/")
        action = str(item["recommended_action"]).replace("|", "/")
        lines.append(f"| {item['name']} | {issue} | {action} | {item['confidence']} |")
    lines.extend(
        [
            "",
            "## No-Video-Or-Unresolved Notes",
            "",
            "| Current name | Uncertainty | Source evidence |",
            "|---|---|---|",
        ]
    )
    for item in rows:
        if not item["uncertainty"]:
            continue
        uncertainty = str(item["uncertainty"]).replace("|", "/")
        sources = str(item["source_evidence"]).replace("|", "/")
        lines.append(f"| {item['name']} | {uncertainty} | {sources} |")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def _write_swarm_summary(path: Path) -> None:
    lines = [
        "# OG Block Taxonomy Swarm Findings",
        "",
        "These are the integrated conclusions from the four read-only swarm lanes.",
        "",
    ]
    for item in SWARM_FINDINGS:
        lines.append(f"## {item['lane']}")
        lines.append("")
        lines.append(item["summary"])
        lines.append("")
        lines.append("Highest-value corrections:")
        lines.append("")
        for correction in item["highest_value_corrections"]:
            lines.append(f"- {correction}")
        lines.append("")
    path.write_text("\n".join(lines), encoding="utf-8")


def _write_priority_family_evidence(out: Path) -> tuple[str, str]:
    json_path = out / "priority_family_evidence.json"
    md_path = out / "priority_family_evidence.md"
    _write_json(json_path, PRIORITY_FAMILIES)
    lines = [
        "# Priority Family Evidence",
        "",
        "Every requested priority family has either evidence or an explicit no-video/unresolved note.",
        "",
        "| Family | Matrix rows | Evidence status | Video evidence | Source evidence | Note |",
        "|---|---|---|---|---|---|",
    ]
    for item in PRIORITY_FAMILIES:
        rows = ", ".join(item["matrix_rows"]) if item["matrix_rows"] else "(not visible in current gallery)"
        lines.append(
            "| {family} | {rows} | {status} | {video} | {source} | {note} |".format(
                family=item["family"],
                rows=rows,
                status=item["evidence_status"],
                video=item["video"],
                source=item["source"],
                note=item["note"],
            )
        )
    md_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return str(json_path).replace("\\", "/"), str(md_path).replace("\\", "/")


def _font(size: int) -> ImageFont.ImageFont:
    for name in ("arial.ttf", "seguiemj.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def _wrap(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.ImageFont, width: int) -> list[str]:
    words = text.split()
    lines: list[str] = []
    line = ""
    for word in words:
        candidate = word if not line else f"{line} {word}"
        bbox = draw.textbbox((0, 0), candidate, font=font)
        if bbox[2] <= width or not line:
            line = candidate
        else:
            lines.append(line)
            line = word
    if line:
        lines.append(line)
    return lines


def _card_color(item: dict[str, Any]) -> tuple[int, int, int]:
    name = item["name"]
    confidence = item["confidence"]
    if name in MISPLACEMENT_NAMES or item["current_issue"]:
        return (92, 50, 42)
    if confidence.startswith("high"):
        return (42, 74, 54)
    if confidence.startswith("medium"):
        return (86, 72, 42)
    return (54, 58, 66)


def _make_contact_sheet(path: Path, rows: list[dict[str, Any]]) -> None:
    width = 1800
    card_w = 860
    card_h = 156
    gap = 18
    cols = 2
    rows_count = (len(rows) + cols - 1) // cols
    height = 150 + rows_count * (card_h + gap) + 30
    image = Image.new("RGB", (width, height), (24, 25, 28))
    draw = ImageDraw.Draw(image)
    title_font = _font(34)
    header_font = _font(22)
    body_font = _font(17)
    small_font = _font(15)
    draw.text((28, 24), "OG Block Taxonomy Audit", font=title_font, fill=(238, 238, 232))
    draw.text(
        (30, 72),
        "Green = likely correct. Amber = medium confidence. Red = suspected misplaced or misleading.",
        font=header_font,
        fill=(202, 205, 198),
    )
    for index, item in enumerate(rows):
        col = index % cols
        row_index = index // cols
        x = 28 + col * (card_w + gap)
        y = 126 + row_index * (card_h + gap)
        base = _card_color(item)
        draw.rounded_rectangle((x, y, x + card_w, y + card_h), radius=10, fill=base, outline=(160, 160, 150), width=2)
        draw.text((x + 16, y + 12), item["name"], font=header_font, fill=(255, 252, 236))
        draw.text((x + 16, y + 40), f"Now: {item['current_section']}", font=small_font, fill=(232, 228, 210))
        draw.text((x + 16, y + 62), f"Use: {item['recommended_section']}", font=small_font, fill=(255, 238, 173))
        flags = []
        for flag in ("overlay", "base_tile", "fixed", "floor", "timer"):
            if item[flag]:
                flags.append(flag)
        flag_text = ", ".join(flags) if flags else "normal/special"
        draw.text((x + 16, y + 84), f"{item['category']} | {flag_text} | {item['confidence']}", font=small_font, fill=(218, 226, 232))
        action_lines = _wrap(draw, item["recommended_action"], body_font, card_w - 34)
        for line_index, line in enumerate(action_lines[:2]):
            draw.text((x + 16, y + 112 + line_index * 20), line, font=body_font, fill=(250, 250, 245))
    image.save(path, quality=92)


def _copy_visual_refs(out: Path) -> list[str]:
    visual_dir = out / "visual_references"
    visual_dir.mkdir(parents=True, exist_ok=True)
    copied: list[str] = []
    for ref in (
        "artifacts/screenshots/og_block_gallery_full.png",
        "artifacts/og_video_deep_dive/special_blocks/special_blocks_contact_sheet.jpg",
        "artifacts/og_video_deep_dive/special_blocks/current_gallery/og_block_gallery_full.png",
        "ref/assets/og_block_atlas_all_types.png",
        "ref/assets/og_ida_gimmick_art_contact_sheet_2026_05_08.png",
    ):
        source = Path(ref)
        if not source.exists():
            continue
        target = visual_dir / source.name
        if target.exists():
            target = visual_dir / f"{source.parent.name}_{source.name}"
        shutil.copy2(source, target)
        copied.append(str(target).replace("\\", "/"))
    return copied


def _copy_evidence_frames(out: Path) -> tuple[list[dict[str, str]], str]:
    frame_dir = out / "evidence_frames"
    crop_dir = out / "evidence_crops"
    frame_dir.mkdir(parents=True, exist_ok=True)
    crop_dir.mkdir(parents=True, exist_ok=True)
    copied: list[dict[str, str]] = []
    for index, frame in enumerate(EVIDENCE_FRAMES, start=1):
        source = Path(frame["source"])
        if not source.exists():
            copied.append({**frame, "artifact_path": "", "status": "missing"})
            continue
        target = frame_dir / f"{index:02d}_{source.name}"
        shutil.copy2(source, target)
        crop_target = crop_dir / f"{index:02d}_{source.stem}_board_crop.jpg"
        _save_board_crop(target, crop_target)
        copied.append(
            {
                **frame,
                "artifact_path": str(target).replace("\\", "/"),
                "crop_artifact_path": str(crop_target).replace("\\", "/"),
                "status": "copied",
            }
        )
    contact_sheet = out / "evidence_frames_contact_sheet.jpg"
    _make_evidence_contact_sheet(contact_sheet, copied)
    _make_evidence_crop_contact_sheet(out / "evidence_crops_contact_sheet.jpg", copied)
    return copied, str(contact_sheet).replace("\\", "/")


def _save_board_crop(source: Path, target: Path) -> None:
    image = Image.open(source).convert("RGB")
    width, height = image.size
    top = int(height * 0.45)
    crop = image.crop((0, top, width, height))
    crop.save(target, quality=92)


def _make_evidence_contact_sheet(path: Path, frames: list[dict[str, str]]) -> None:
    thumbs: list[tuple[dict[str, str], Image.Image]] = []
    for frame in frames:
        artifact = frame.get("artifact_path", "")
        if not artifact:
            continue
        source = Path(artifact)
        if not source.exists():
            continue
        image = Image.open(source).convert("RGB")
        image.thumbnail((360, 220))
        thumbs.append((frame, image.copy()))
    width = 820
    card_h = 290
    height = 96 + max(1, len(thumbs)) * card_h
    sheet = Image.new("RGB", (width, height), (24, 25, 28))
    draw = ImageDraw.Draw(sheet)
    title_font = _font(30)
    body_font = _font(17)
    draw.text((24, 22), "OG Block Taxonomy Evidence Frames", font=title_font, fill=(238, 238, 232))
    y = 84
    for frame, thumb in thumbs:
        draw.rounded_rectangle((22, y, width - 22, y + card_h - 18), radius=10, fill=(43, 47, 54), outline=(140, 142, 132), width=2)
        sheet.paste(thumb, (42, y + 22))
        text_x = 430
        draw.text((text_x, y + 24), frame["label"], font=body_font, fill=(255, 246, 210))
        draw.text((text_x, y + 54), f"{frame['video_id']} @ {frame['timestamp']}", font=body_font, fill=(218, 226, 232))
        for line_index, line in enumerate(_wrap(draw, frame["artifact_path"], body_font, 340)[:4]):
            draw.text((text_x, y + 88 + line_index * 21), line, font=body_font, fill=(205, 207, 201))
        y += card_h
    sheet.save(path, quality=92)


def _make_evidence_crop_contact_sheet(path: Path, frames: list[dict[str, str]]) -> None:
    thumbs: list[tuple[dict[str, str], Image.Image]] = []
    for frame in frames:
        artifact = frame.get("crop_artifact_path", "")
        if not artifact:
            continue
        source = Path(artifact)
        if not source.exists():
            continue
        image = Image.open(source).convert("RGB")
        image.thumbnail((360, 220))
        thumbs.append((frame, image.copy()))
    width = 820
    card_h = 270
    height = 96 + max(1, len(thumbs)) * card_h
    sheet = Image.new("RGB", (width, height), (24, 25, 28))
    draw = ImageDraw.Draw(sheet)
    title_font = _font(30)
    body_font = _font(17)
    draw.text((24, 22), "OG Block Taxonomy Board Crops", font=title_font, fill=(238, 238, 232))
    y = 84
    for frame, thumb in thumbs:
        draw.rounded_rectangle((22, y, width - 22, y + card_h - 18), radius=10, fill=(43, 47, 54), outline=(140, 142, 132), width=2)
        sheet.paste(thumb, (42, y + 22))
        text_x = 430
        draw.text((text_x, y + 24), frame["label"], font=body_font, fill=(255, 246, 210))
        draw.text((text_x, y + 54), f"{frame['video_id']} @ {frame['timestamp']}", font=body_font, fill=(218, 226, 232))
        for line_index, line in enumerate(_wrap(draw, frame["crop_artifact_path"], body_font, 340)[:4]):
            draw.text((text_x, y + 88 + line_index * 21), line, font=body_font, fill=(205, 207, 201))
        y += card_h
    sheet.save(path, quality=92)


def build(out: Path) -> dict[str, Any]:
    out.mkdir(parents=True, exist_ok=True)
    rows = ROWS
    _write_json(out / "block_classification_matrix.json", rows)
    _write_csv(out / "block_classification_matrix.csv", rows)
    _write_markdown(out / "block_classification_matrix.md", rows)
    _write_swarm_summary(out / "swarm_findings_summary.md")
    priority_json, priority_md = _write_priority_family_evidence(out)
    _make_contact_sheet(out / "block_taxonomy_contact_sheet.png", rows)
    copied = _copy_visual_refs(out)
    evidence_frames, evidence_contact_sheet = _copy_evidence_frames(out)
    summary = {
        "version": 1,
        "row_count": len(rows),
        "suspected_misplacement_count": sum(1 for r in rows if r["name"] in MISPLACEMENT_NAMES or r["current_issue"]),
        "output_root": str(out).replace("\\", "/"),
        "matrix_json": str((out / "block_classification_matrix.json")).replace("\\", "/"),
        "matrix_csv": str((out / "block_classification_matrix.csv")).replace("\\", "/"),
        "matrix_markdown": str((out / "block_classification_matrix.md")).replace("\\", "/"),
        "swarm_findings": str((out / "swarm_findings_summary.md")).replace("\\", "/"),
        "priority_family_json": priority_json,
        "priority_family_markdown": priority_md,
        "contact_sheet": str((out / "block_taxonomy_contact_sheet.png")).replace("\\", "/"),
        "evidence_frames": evidence_frames,
        "evidence_contact_sheet": evidence_contact_sheet,
        "evidence_crop_contact_sheet": str((out / "evidence_crops_contact_sheet.jpg")).replace("\\", "/"),
        "visual_references": copied,
        "source_refs": SOURCE_REFS,
        "notes": [
            "This is an audit artifact, not gameplay implementation.",
            "Rows marked unknown or medium confidence need raw playback/source confirmation before production behavior changes.",
        ],
    }
    _write_json(out / "summary.json", summary)
    return summary


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(OUT_DEFAULT), help="Output artifact directory")
    args = parser.parse_args()
    summary = build(Path(args.out))
    print(
        "OG_BLOCK_TAXONOMY_AUDIT_OK "
        f"rows={summary['row_count']} "
        f"misplacements={summary['suspected_misplacement_count']} "
        f"out={summary['output_root']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
