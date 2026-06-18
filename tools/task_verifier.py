#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import time
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_REPORT_ROOT = REPO_ROOT / "artifacts" / "task_verifier"
RUNNER = REPO_ROOT / "tools" / "run_godot_tool.py"
DEFAULT_WARNING_BASELINE = REPO_ROOT / "data" / "warning_budget_baseline.json"

GENERATED_PREFIXES = (
    "artifacts/",
    ".godot/",
    "outputs/",
    "build/",
    "android/",
    "backup/",
    "archive/",
    "ref/generated/",
    "ref/ida_pulls/",
    "ref/recovered_notes/",
)
GENERATED_SUFFIXES = (
    ".import",
    ".translation",
    ".tmp",
    ".bak",
    ".backup",
    ".idsig",
    ".mp4",
    ".mkv",
    ".apk",
    ".aab",
    ".exe",
    ".zip",
    ".7z",
)


@dataclass(frozen=True)
class ToolSpec:
    key: str
    script: str
    marker: str
    reason: str
    priority: int = 50
    no_headless: bool = False
    args: tuple[str, ...] = ()
    timeout: int = 180
    tags: tuple[str, ...] = ()


@dataclass
class PlannedRun:
    spec: ToolSpec
    matched_files: list[str] = field(default_factory=list)
    matched_rules: list[str] = field(default_factory=list)


TOOLS: dict[str, ToolSpec] = {
    "system_integrity": ToolSpec(
        "system_integrity",
        "tools/system_integrity_probe.gd",
        "SYSTEM_INTEGRITY_OK",
        "Broad data/runtime sanity probe.",
        priority=10,
        timeout=240,
        tags=("broad", "runtime"),
    ),
    "mobile_touch": ToolSpec(
        "mobile_touch",
        "tools/mobile_touch_readiness_smoke.gd",
        "MOBILE_TOUCH_READINESS_SMOKE_OK",
        "Broad finger press/scroll readiness across menu surfaces.",
        priority=20,
        timeout=240,
        tags=("ui", "touch"),
    ),
    "main_menu_ui_audit": ToolSpec(
        "main_menu_ui_audit",
        "tools/main_menu_ui_audit.gd",
        "MAIN_MENU_UI_AUDIT_OK",
        "Main menu layout, touch target, overlap, scroll, and label-fit audit.",
        priority=25,
        timeout=260,
        tags=("ui", "layout"),
    ),
    "control_overlay_main": ToolSpec(
        "control_overlay_main",
        "tools/control_overlay_capture.gd",
        "CONTROL_OVERLAY_CAPTURE_OK",
        "Annotated screenshot of the main hub controls.",
        priority=90,
        no_headless=True,
        args=("--screen", "main_menu", "--target", "main", "--out", "res://artifacts/control_overlay/task_verifier"),
        timeout=120,
        tags=("capture", "ui"),
    ),
    "control_overlay_enchant": ToolSpec(
        "control_overlay_enchant",
        "tools/control_overlay_capture.gd",
        "CONTROL_OVERLAY_CAPTURE_OK",
        "Annotated screenshot of the enchant screen controls.",
        priority=91,
        no_headless=True,
        args=("--screen", "main_menu", "--target", "enchant", "--out", "res://artifacts/control_overlay/task_verifier"),
        timeout=120,
        tags=("capture", "ui", "enchant"),
    ),
    "notice_patch_notes": ToolSpec(
        "notice_patch_notes",
        "tools/notice_menu_patch_notes_smoke.gd",
        "NOTICE_MENU_PATCH_NOTES_SMOKE_OK",
        "Notice patch notes regression probe.",
        priority=35,
        tags=("notice", "menu"),
    ),
    "notice_update_center": ToolSpec(
        "notice_update_center",
        "tools/notice_update_center_smoke.gd",
        "NOTICE_UPDATE_CENTER_SMOKE_OK",
        "Update center manifest/download routing probe.",
        priority=36,
        tags=("notice", "update"),
    ),
    "mission_shortcut_badge": ToolSpec(
        "mission_shortcut_badge",
        "tools/mission_shortcut_badge_smoke.gd",
        "MISSION_SHORTCUT_BADGE_SMOKE_OK",
        "Main hub mission shortcut badge regression probe.",
        priority=40,
        tags=("mission", "shortcut"),
    ),
    "map_region_panel": ToolSpec(
        "map_region_panel",
        "tools/map_region_panel_smoke.gd",
        "MAP_REGION_PANEL_SMOKE_OK",
        "Land/map region panel flow probe.",
        priority=42,
        tags=("map", "mission"),
    ),
    "quest_payload": ToolSpec(
        "quest_payload",
        "tools/quest_battle_payload_smoke.gd",
        "QUEST_BATTLE_PAYLOAD_SMOKE_OK",
        "Quest-to-battle payload contract probe.",
        priority=45,
        tags=("quest", "battle"),
    ),
    "quest_pending_context": ToolSpec(
        "quest_pending_context",
        "tools/quest_pending_context_smoke.gd",
        "QUEST_PENDING_CONTEXT_SMOKE_OK",
        "Quest pending context handoff probe.",
        priority=46,
        tags=("quest", "state"),
    ),
    "combat_board": ToolSpec(
        "combat_board",
        "tools/combat_board_rules_smoke.gd",
        "COMBAT_BOARD_RULES_SMOKE_OK",
        "Combat board rules and special block probe.",
        priority=48,
        tags=("battle", "combat"),
    ),
    "battle_reward_flow": ToolSpec(
        "battle_reward_flow",
        "tools/battle_end_reward_flow_smoke.gd",
        "BATTLE_END_REWARD_FLOW_SMOKE_OK",
        "Battle result and reward flow probe.",
        priority=50,
        tags=("battle", "reward"),
    ),
    "boss_encounter_dialog": ToolSpec(
        "boss_encounter_dialog",
        "tools/battle_boss_encounter_dialog_smoke.gd",
        "BATTLE_BOSS_ENCOUNTER_DIALOG_SMOKE_OK",
        "Boss encounter/clear dialog ordering and first-clear reward probe.",
        priority=51,
        tags=("battle", "boss", "reward"),
    ),
    "reward_save_recovery": ToolSpec(
        "reward_save_recovery",
        "tools/reward_save_recovery_smoke.gd",
        "REWARD_SAVE_RECOVERY_SMOKE_OK",
        "Reward/save recovery and duplicate commit probe.",
        priority=52,
        tags=("state", "reward"),
    ),
    "card_economy": ToolSpec(
        "card_economy",
        "tools/card_economy_rebalance_smoke.gd",
        "CARD_ECONOMY_REBALANCE_SMOKE_OK",
        "Card economy balance probe.",
        priority=54,
        tags=("economy", "cards"),
    ),
    "card_drop_policy": ToolSpec(
        "card_drop_policy",
        "tools/card_drop_policy_rework_smoke.gd",
        "CARD_DROP_POLICY_REWORK_SMOKE_OK",
        "Source-aware card drop policy and distribution probe.",
        priority=53,
        timeout=240,
        tags=("economy", "cards", "summon", "quest"),
    ),
    "stamina_state": ToolSpec(
        "stamina_state",
        "tools/stamina_state_smoke.gd",
        "STAMINA_STATE_SMOKE_OK",
        "Stamina state probe.",
        priority=56,
        tags=("economy", "stamina"),
    ),
    "guild_menu": ToolSpec(
        "guild_menu",
        "tools/guild_menu_smoke.gd",
        "GUILD_MENU_SMOKE_OK",
        "Guild menu flow probe.",
        priority=58,
        tags=("guild", "menu"),
    ),
    "social_friends": ToolSpec(
        "social_friends",
        "tools/social_friends_scene_smoke.gd",
        "SOCIAL_FRIENDS_SCENE_SMOKE_OK",
        "Social friends scene regression probe.",
        priority=60,
        timeout=240,
        tags=("social", "menu"),
    ),
    "social_menu_embed": ToolSpec(
        "social_menu_embed",
        "tools/social_menu_embed_smoke.gd",
        "SOCIAL_MENU_EMBED_SMOKE_OK",
        "Embedded Social and Mailbox regression probe.",
        priority=61,
        timeout=240,
        tags=("social", "mailbox", "menu"),
    ),
    "social_mailbox_visual": ToolSpec(
        "social_mailbox_visual",
        "tools/social_mailbox_visual_capture.gd",
        "SOCIAL_MAILBOX_VISUAL_CAPTURE_OK",
        "Mailbox visual capture probe for reward, empty, activity, and error states.",
        priority=92,
        no_headless=True,
        timeout=180,
        tags=("social", "mailbox", "capture", "ui"),
    ),
    "seasonal_event_banner": ToolSpec(
        "seasonal_event_banner",
        "tools/seasonal_event_banner_contract_smoke.gd",
        "SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK",
        "Seasonal event banner data, OG carousel priority, and event-card popup contract.",
        priority=22,
        tags=("seasonal", "event", "banner", "ui", "menu"),
    ),
    "seasonal_christmas_banner": ToolSpec(
        "seasonal_christmas_banner",
        "tools/seasonal_christmas_banner_smoke.gd",
        "SEASONAL_CHRISTMAS_BANNER_SMOKE_OK",
        "December Daily Event / Christmas Anxo attendance banner contract.",
        priority=23,
        tags=("seasonal", "christmas", "attendance", "event", "ui", "menu"),
    ),
    "seasonal_summon_offer_visibility": ToolSpec(
        "seasonal_summon_offer_visibility",
        "tools/seasonal_summon_offer_visibility_smoke.gd",
        "SEASONAL_SUMMON_OFFER_VISIBILITY_SMOKE_OK",
        "Seasonal summon sale-window and visible offer routing contract.",
        priority=24,
        tags=("seasonal", "summon", "shop", "ui", "menu"),
    ),
    "state_fixture_forge": ToolSpec(
        "state_fixture_forge",
        "tools/state_fixture_forge_smoke.gd",
        "STATE_FIXTURE_FORGE_SMOKE_OK",
        "Named QA fixture forge smoke.",
        priority=64,
        tags=("state", "fixture", "tooling"),
    ),
    "gesture_input_recorder": ToolSpec(
        "gesture_input_recorder",
        "tools/gesture_input_recorder_smoke.gd",
        "GESTURE_INPUT_RECORDER_SMOKE_OK",
        "Gesture/input recorder smoke.",
        priority=66,
        tags=("ui", "touch", "tooling"),
    ),
    "menu_evidence_bundle": ToolSpec(
        "menu_evidence_bundle",
        "tools/menu_evidence_bundle.gd",
        "MENU_EVIDENCE_BUNDLE_OK",
        "Unified screenshot, hitbox, tap trace, state, and provenance bundle.",
        priority=67,
        no_headless=True,
        args=("--synthetic", "--out", "res://artifacts/menu_capture/task_verifier"),
        timeout=180,
        tags=("ui", "touch", "capture", "tooling"),
    ),
    "summon_reveal": ToolSpec(
        "summon_reveal",
        "tools/summon_reveal_overlay_smoke.gd",
        "SUMMON_REVEAL_OVERLAY_SMOKE_OK",
        "Summon reveal overlay probe.",
        priority=62,
        tags=("summon", "overlay"),
    ),
}


RULES: list[tuple[str, tuple[str, ...], tuple[str, ...]]] = [
    ("broad_runtime", ("scripts/", "scenes/", "data/", "project.godot", "export_presets.cfg"), ("system_integrity",)),
    ("main_menu_ui", ("main_menu", "mainmenu", "cardinfopopup", "profile_setup", "scripts/card_face", "scenes/card", "tools/menu_capture_runner"), ("mobile_touch", "main_menu_ui_audit", "control_overlay_main")),
    ("touch_or_layout", ("touch", "layout", "scroll", "button", "hitbox", "overlay", "popup", "ui_audit"), ("mobile_touch", "main_menu_ui_audit", "control_overlay_main")),
    ("enchant_evolve_cards", ("enchant", "evolve", "card_browser", "party", "scripts/card_catalog", "data/card"), ("main_menu_ui_audit", "mobile_touch", "control_overlay_enchant")),
    ("notice_update", ("notice", "update_config", "release_manifest", "export_presets"), ("notice_patch_notes", "notice_update_center")),
    ("mission_map_quest", ("mission", "quest", "map_scene", "land_map", "quest_campaign", "quest_stage"), ("map_region_panel", "quest_payload", "quest_pending_context", "mobile_touch")),
    ("battle_combat", ("battle", "combat", "skill", "block"), ("combat_board", "battle_reward_flow")),
    ("reward_state_economy", ("game_state", "economy", "stamina", "reward", "save_system"), ("reward_save_recovery", "card_drop_policy", "card_economy", "stamina_state", "system_integrity")),
    ("guild_social", ("guild", "social", "friends", "bossraid", "world_boss"), ("guild_menu", "social_friends", "social_menu_embed", "mobile_touch")),
    ("social_mailbox", ("mailbox", "online_social", "social_mailbox"), ("social_menu_embed", "social_mailbox_visual")),
    ("seasonal_events", ("seasonal", "christmas", "xmas", "event_banner_definitions", "og_event_banner_list", "attendance_calendar_events", "summon_snapshot_data"), ("seasonal_event_banner", "seasonal_christmas_banner", "seasonal_summon_offer_visibility")),
    ("summon_shop", ("summon", "shop", "randombox", "card_drop_policy"), ("card_drop_policy", "summon_reveal", "main_menu_ui_audit")),
    ("tooling", ("state_fixture_forge", "gesture_input_recorder", "menu_evidence_bundle", "warning_budget", "bug_bundle", "debug_snapshot", "provenance_index", "visual_diff_triage"), ("state_fixture_forge", "gesture_input_recorder", "menu_evidence_bundle")),
]


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Pick and run likely Godot verification tools for a task.")
    parser.add_argument("--project-root", type=Path, default=REPO_ROOT)
    parser.add_argument("--report-root", type=Path, default=DEFAULT_REPORT_ROOT)
    parser.add_argument("--file", action="append", default=[], help="Changed file to use for selection. Repeatable.")
    parser.add_argument("--files-from", type=Path, default=None, help="Text file with one changed path per line.")
    parser.add_argument("--include-untracked", action="store_true", default=True, help="Include untracked files when auto-detecting changes.")
    parser.add_argument("--no-untracked", action="store_false", dest="include_untracked", help="Ignore untracked files.")
    parser.add_argument("--include-generated", action="store_true", help="Include generated/artifact/import files in selection.")
    parser.add_argument("--include-artifacts", action="store_true", help="Alias for --include-generated.")
    parser.add_argument("--changed-only", action="store_true", help="Use tracked source changes only; ignore untracked and generated files.")
    parser.add_argument("--skip-captures", action="store_true", help="Do not run graphical capture tools.")
    parser.add_argument("--full", action="store_true", help="Ignore max run cap and run every selected tool.")
    parser.add_argument("--max-runs", type=int, default=8, help="Maximum selected tools to run unless --full is used.")
    parser.add_argument("--timeout", type=int, default=None, help="Override timeout for every tool run.")
    parser.add_argument("--plan-only", action="store_true", help="Write the report without running tools.")
    parser.add_argument("--name", default="", help="Optional report/run name.")
    parser.add_argument("--fast", action="store_true", help="Run a small high-signal verifier profile.")
    parser.add_argument("--ui", action="store_true", help="Favor UI/touch/layout/menu checks.")
    parser.add_argument("--battle", action="store_true", help="Favor battle/combat/reward/quest checks.")
    parser.add_argument("--release", action="store_true", help="Run a broader release-oriented verifier profile.")
    parser.add_argument("--rerun-failed", action="store_true", help="Rerun failed tools from the latest task verifier report.")
    parser.add_argument("--last-report", type=Path, default=None, help="Report to use with --rerun-failed.")
    parser.add_argument("--tool", action="append", default=[], help="Explicit tool key to run. Repeatable.")
    parser.add_argument("--warning-baseline", type=Path, default=DEFAULT_WARNING_BASELINE)
    parser.add_argument("--no-warning-budget", action="store_true")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    project_root = args.project_root.expanduser().resolve()
    apply_profile_defaults(args)
    report_root = args.report_root.expanduser()
    if not report_root.is_absolute():
        report_root = project_root / report_root
    report_root.mkdir(parents=True, exist_ok=True)

    changed_info = collect_changed_files(project_root, args)
    changed_files = changed_info["selected"]
    planned = select_runs(changed_files, skip_captures=args.skip_captures)
    if args.tool:
        planned = merge_explicit_tools(planned, args.tool, "explicit_tool")
    if args.rerun_failed:
        planned = merge_explicit_tools(planned, failed_tool_keys_from_report(project_root, report_root, args.last_report), "rerun_failed")
    planned = filter_for_profiles(planned, args)
    truncated = False
    if not args.full and len(planned) > args.max_runs:
        planned = trim_planned_runs(planned, max(args.max_runs, 0))
        truncated = True

    run_id = build_run_id(args.name or "task_verifier")
    report_json = report_root / f"{run_id}.json"
    report_md = report_root / f"{run_id}.md"
    started = time.time()
    results: list[dict[str, Any]] = []
    if not args.plan_only:
        for planned_run in planned:
            results.append(run_tool(project_root, report_root, planned_run, args.timeout, args))

    status = classify_overall_status(planned, results, args.plan_only)
    next_action = most_likely_next_action(status, planned, results, args.plan_only)
    payload: dict[str, Any] = {
        "version": 1,
        "status": status,
        "plan_only": args.plan_only,
        "profile": active_profile_name(args),
        "selection_mode": "rerun_failed" if args.rerun_failed else ("explicit_tool" if args.tool else "changed_files"),
        "started_at": datetime.now().isoformat(timespec="seconds"),
        "duration_seconds": round(time.time() - started, 3),
        "project_root": str(project_root),
        "changed_files": changed_files,
        "ignored_files": changed_info["ignored"],
        "raw_changed_files": changed_info["raw"],
        "selected_count": len(planned),
        "truncated": truncated,
        "selected": [planned_run_to_json(item) for item in planned],
        "results": results,
        "artifacts": collect_result_artifacts(results),
        "most_likely_next_action": next_action,
        "report_json": str(report_json),
        "report_markdown": str(report_md),
    }
    report_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    report_md.write_text(render_markdown(payload), encoding="utf-8")

    print(f"TASK_VERIFIER_{'OK' if status.startswith('pass') or status == 'plan' else 'FAIL'} status={status} selected={len(planned)}")
    print(f"report={report_json}")
    print(f"next_action={next_action}")
    if payload["artifacts"]:
        print(f"artifacts={len(payload['artifacts'])}")
    return 0 if status.startswith("pass") or status == "plan" else 1


def apply_profile_defaults(args: argparse.Namespace) -> None:
    if args.changed_only:
        args.include_untracked = False
    if args.include_artifacts:
        args.include_generated = True
    if args.fast:
        args.max_runs = min(args.max_runs, 4)
    if args.release:
        args.full = True


def collect_changed_files(project_root: Path, args: argparse.Namespace) -> dict[str, list[str]]:
    files: list[str] = []
    files.extend(args.file or [])
    if args.files_from is not None and args.files_from.exists():
        files.extend(line.strip() for line in args.files_from.read_text(encoding="utf-8").splitlines())
    if not files:
        files.extend(git_lines(project_root, ["diff", "--name-only"]))
        files.extend(git_lines(project_root, ["diff", "--name-only", "--cached"]))
        if args.include_untracked:
            files.extend(git_lines(project_root, ["ls-files", "--others", "--exclude-standard"]))
    normalized: list[str] = []
    ignored: list[str] = []
    seen: set[str] = set()
    for file in files:
        clean = normalize_file(file)
        if not clean or clean in seen:
            continue
        seen.add(clean)
        if not args.include_generated and is_generated_file(clean):
            ignored.append(clean)
            continue
        normalized.append(clean)
    return {"selected": normalized, "ignored": ignored, "raw": [normalize_file(item) for item in files if normalize_file(item)]}


def git_lines(project_root: Path, args: list[str]) -> list[str]:
    try:
        completed = subprocess.run(["git", *args], cwd=project_root, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return []
    if completed.returncode != 0:
        return []
    return [line.strip() for line in completed.stdout.splitlines() if line.strip()]


def normalize_file(path: str) -> str:
    return path.strip().replace("\\", "/").removeprefix("./")


def is_generated_file(path: str) -> bool:
    lower = normalize_file(path).lower()
    if any(lower.startswith(prefix) for prefix in GENERATED_PREFIXES):
        return True
    if any(lower.endswith(suffix) for suffix in GENERATED_SUFFIXES):
        return True
    return False


def select_runs(changed_files: list[str], skip_captures: bool) -> list[PlannedRun]:
    selected: dict[str, PlannedRun] = {}
    for file in changed_files:
        lower = file.lower()
        for rule_name, needles, tool_keys in RULES:
            if not any(needle in lower for needle in needles):
                continue
            for tool_key in tool_keys:
                spec = TOOLS[tool_key]
                if skip_captures and spec.no_headless:
                    continue
                planned = selected.setdefault(tool_key, PlannedRun(spec))
                if file not in planned.matched_files:
                    planned.matched_files.append(file)
                if rule_name not in planned.matched_rules:
                    planned.matched_rules.append(rule_name)
    if not selected and changed_files:
        selected["system_integrity"] = PlannedRun(TOOLS["system_integrity"], changed_files[:8], ["fallback_changed_files"])
    return sorted(selected.values(), key=lambda item: (item.spec.priority, item.spec.key))


def merge_explicit_tools(planned: list[PlannedRun], tool_keys: list[str], rule_name: str) -> list[PlannedRun]:
    by_key = {item.spec.key: item for item in planned}
    for key in tool_keys:
        clean = str(key).strip()
        if not clean or clean not in TOOLS:
            continue
        existing = by_key.get(clean)
        if existing is None:
            by_key[clean] = PlannedRun(TOOLS[clean], [], [rule_name])
        elif rule_name not in existing.matched_rules:
            existing.matched_rules.append(rule_name)
    return sorted(by_key.values(), key=lambda item: (item.spec.priority, item.spec.key))


def filter_for_profiles(planned: list[PlannedRun], args: argparse.Namespace) -> list[PlannedRun]:
    if not planned:
        return planned
    wanted: set[str] = set()
    if args.ui:
        wanted.update(("ui", "touch", "layout", "capture", "menu", "notice", "social", "guild", "summon", "map", "mission", "shortcut"))
    if args.battle:
        wanted.update(("battle", "combat", "reward", "quest", "state"))
    if args.fast:
        wanted.update(("broad", "runtime", "ui", "touch", "battle", "reward", "state"))
    if args.release:
        return planned
    if not wanted:
        return planned
    filtered = [item for item in planned if set(item.spec.tags).intersection(wanted)]
    if not filtered:
        return planned
    if any(item.spec.key == "system_integrity" for item in planned) and not any(item.spec.key == "system_integrity" for item in filtered):
        filtered.insert(0, next(item for item in planned if item.spec.key == "system_integrity"))
    return sorted(filtered, key=lambda item: (item.spec.priority, item.spec.key))


def failed_tool_keys_from_report(project_root: Path, report_root: Path, report_path: Path | None) -> list[str]:
    path = report_path if report_path is not None else latest_task_report(report_root)
    if path is None:
        return []
    if not path.is_absolute():
        path = project_root / path
    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return []
    keys: list[str] = []
    for result in payload.get("results", []):
        if not isinstance(result, dict):
            continue
        status = str(result.get("status", ""))
        key = str(result.get("key", ""))
        if key in TOOLS and not status.startswith("pass"):
            keys.append(key)
    return keys


def latest_task_report(report_root: Path) -> Path | None:
    if not report_root.exists():
        return None
    reports = sorted(
        (path for path in report_root.glob("*.json") if path.is_file()),
        key=lambda path: path.stat().st_mtime,
        reverse=True,
    )
    return reports[0] if reports else None


def trim_planned_runs(planned: list[PlannedRun], max_runs: int) -> list[PlannedRun]:
    if max_runs <= 0:
        return []
    trimmed = planned[:max_runs]
    if any(item.spec.no_headless for item in trimmed):
        return trimmed
    first_capture = next((item for item in planned if item.spec.no_headless), None)
    if first_capture is None:
        return trimmed
    if len(trimmed) < max_runs:
        return [*trimmed, first_capture]
    trimmed[-1] = first_capture
    return sorted(trimmed, key=lambda item: (item.spec.priority, item.spec.key))


def run_tool(project_root: Path, report_root: Path, planned_run: PlannedRun, timeout_override: int | None, args: argparse.Namespace) -> dict[str, Any]:
    spec = planned_run.spec
    command = [
        sys.executable,
        str(RUNNER),
        "--project-root",
        str(project_root),
        "--report-root",
        str(report_root / "tool_runs"),
        "--expect-marker",
        spec.marker,
        "--timeout",
        str(timeout_override or spec.timeout),
        "--name",
        spec.key,
    ]
    if args.no_warning_budget:
        command.append("--no-warning-budget")
    else:
        command.extend(["--warning-baseline", str(args.warning_baseline)])
    if spec.no_headless:
        command.append("--no-headless")
    command.append(spec.script)
    if spec.args:
        command.append("--")
        command.extend(spec.args)

    started = time.time()
    completed = subprocess.run(command, cwd=project_root, text=True, encoding="utf-8", errors="replace", stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    report_path = parse_report_path(completed.stdout)
    runner_payload: dict[str, Any] = {}
    if report_path and report_path.exists():
        runner_payload = json.loads(report_path.read_text(encoding="utf-8"))
    return {
        "key": spec.key,
        "status": runner_payload.get("status", "runner_failed" if completed.returncode != 0 else "unknown"),
        "exit_code": completed.returncode,
        "duration_seconds": round(time.time() - started, 3),
        "script": spec.script,
        "marker": spec.marker,
        "matched_rules": planned_run.matched_rules,
        "matched_files": planned_run.matched_files,
        "runner_report": str(report_path) if report_path else "",
        "ok_markers": runner_payload.get("ok_markers", []),
        "fail_markers": runner_payload.get("fail_markers", []),
        "artifacts": runner_payload.get("artifacts", []),
        "warning_budget": runner_payload.get("warning_budget", {}),
        "stdout_tail": runner_payload.get("stdout_tail", completed.stdout[-4000:]),
        "stderr_tail": runner_payload.get("stderr_tail", completed.stderr[-4000:]),
    }


def parse_report_path(stdout: str) -> Path | None:
    for line in stdout.splitlines():
        if line.startswith("report="):
            return Path(line.removeprefix("report=").strip())
    clean = stdout.strip()
    if clean.endswith(".json") and Path(clean).exists():
        return Path(clean)
    return None


def classify_overall_status(planned: list[PlannedRun], results: list[dict[str, Any]], plan_only: bool) -> str:
    if plan_only:
        return "plan"
    if not planned:
        return "pass_no_tools"
    if not results:
        return "fail_no_results"
    for result in results:
        if not str(result.get("status", "")).startswith("pass"):
            return "fail"
    return "pass"


def active_profile_name(args: argparse.Namespace) -> str:
    names: list[str] = []
    for key in ("fast", "ui", "battle", "release"):
        if bool(getattr(args, key, False)):
            names.append(key)
    if args.changed_only:
        names.append("changed_only")
    if args.rerun_failed:
        names.append("rerun_failed")
    return "+".join(names) if names else "default"


def most_likely_next_action(status: str, planned: list[PlannedRun], results: list[dict[str, Any]], plan_only: bool) -> str:
    if plan_only:
        if not planned:
            return "No verifier tools matched; add --tool or check the changed-file filters."
        return "Run the same command without --plan-only to execute the selected checks."
    if not planned:
        return "No tools were selected; use --file or --tool for a focused verification pass."
    for result in results:
        if str(result.get("status", "")).startswith("pass"):
            continue
        report = str(result.get("runner_report", "")).strip()
        key = str(result.get("key", "tool"))
        if str(result.get("status", "")) == "fail_warning_budget":
            return f"Inspect new warnings from {key}; fix the new noise or update data/warning_budget_baseline.json only if it is intentional."
        if report:
            return f"Open the runner report for {key}: {report}"
        return f"Inspect stdout/stderr tail for failed verifier tool {key}."
    if status.startswith("pass"):
        return "Verifier passed; continue with the task or run --full for broader coverage."
    return "Inspect the first failed verifier result."


def collect_result_artifacts(results: list[dict[str, Any]]) -> list[dict[str, Any]]:
    artifacts: list[dict[str, Any]] = []
    seen: set[str] = set()
    for result in results:
        for artifact in result.get("artifacts", []):
            path = str(artifact.get("path", ""))
            if path == "" or path in seen:
                continue
            seen.add(path)
            item = dict(artifact)
            item["tool"] = result.get("key", "")
            artifacts.append(item)
    return artifacts


def planned_run_to_json(planned_run: PlannedRun) -> dict[str, Any]:
    spec = planned_run.spec
    return {
        "key": spec.key,
        "script": spec.script,
        "marker": spec.marker,
        "reason": spec.reason,
        "no_headless": spec.no_headless,
        "args": list(spec.args),
        "timeout": spec.timeout,
        "tags": list(spec.tags),
        "matched_rules": planned_run.matched_rules,
        "matched_files": planned_run.matched_files,
    }


def build_run_id(name: str) -> str:
    timestamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    safe = re.sub(r"[^A-Za-z0-9_.-]+", "_", name.strip()).strip("_") or "task_verifier"
    return f"{timestamp}-{safe}"


def render_markdown(payload: dict[str, Any]) -> str:
    lines = [
        "# Task Verifier Report",
        "",
        f"- Status: `{payload['status']}`",
        f"- Plan only: `{payload['plan_only']}`",
        f"- Profile: `{payload.get('profile', 'default')}`",
        f"- Selection mode: `{payload.get('selection_mode', 'changed_files')}`",
        f"- Selected tools: `{payload['selected_count']}`",
        f"- Duration: `{payload['duration_seconds']}s`",
        "",
        "## Selected Tools",
        "",
    ]
    selected = payload.get("selected", [])
    if selected:
        for item in selected:
            rules = ", ".join(item.get("matched_rules", []))
            lines.append(f"- `{item['key']}` -> `{item['script']}` ({rules})")
    else:
        lines.append("- `<none>`")
    results = payload.get("results", [])
    if results:
        lines.extend(["", "## Results", ""])
        for result in results:
            markers = ", ".join(result.get("ok_markers", [])) or "<none>"
            warnings = result.get("warning_budget", {})
            warning_text = ""
            if warnings:
                warning_text = f" warnings new `{warnings.get('new_count', 0)}` known `{warnings.get('known_count', 0)}`"
            lines.append(f"- `{result['key']}`: `{result['status']}` exit `{result['exit_code']}` markers `{markers}`{warning_text}")
            if result.get("runner_report"):
                lines.append(f"  report: `{result['runner_report']}`")
    if payload.get("most_likely_next_action"):
        lines.extend(["", "## Most Likely Next Action", "", str(payload["most_likely_next_action"])])
    artifacts = payload.get("artifacts", [])
    if artifacts:
        lines.extend(["", "## Artifacts", ""])
        for artifact in artifacts:
            lines.append(f"- `{artifact.get('path', '')}` from `{artifact.get('tool', '')}`")
    lines.extend(["", "## Changed Files", ""])
    for file in payload.get("changed_files", [])[:120]:
        lines.append(f"- `{file}`")
    if len(payload.get("changed_files", [])) > 120:
        lines.append(f"- ... {len(payload['changed_files']) - 120} more")
    ignored = payload.get("ignored_files", [])
    if ignored:
        lines.extend(["", "## Ignored Generated Files", ""])
        for file in ignored[:80]:
            lines.append(f"- `{file}`")
        if len(ignored) > 80:
            lines.append(f"- ... {len(ignored) - 80} more")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
