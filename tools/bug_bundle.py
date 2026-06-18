#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
RUNNER = REPO_ROOT / "tools" / "run_godot_tool.py"
DEFAULT_OUT_ROOT = REPO_ROOT / "artifacts" / "debug_bundles"


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Collect a focused Godot debug bundle.")
    parser.add_argument("--project-root", type=Path, default=REPO_ROOT)
    parser.add_argument("--out-root", type=Path, default=DEFAULT_OUT_ROOT)
    parser.add_argument("--name", default="debug_bundle")
    parser.add_argument("--screen", default="main_menu")
    parser.add_argument("--target", default="main")
    parser.add_argument("--x", type=float, default=320.0)
    parser.add_argument("--y", type=float, default=960.0)
    parser.add_argument("--fixture", default="")
    parser.add_argument("--skip-captures", action="store_true")
    parser.add_argument("--skip-git-diff", action="store_true")
    parser.add_argument("--timeout", type=int, default=240)
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    project_root = args.project_root.expanduser().resolve()
    out_root = args.out_root.expanduser()
    if not out_root.is_absolute():
        out_root = project_root / out_root
    bundle_dir = out_root / build_run_id(args.name)
    bundle_dir.mkdir(parents=True, exist_ok=True)

    started = time.time()
    tool_reports: list[dict[str, Any]] = []
    write_text(bundle_dir / "git_status.txt", run_text(["git", "status", "--short"], project_root))
    write_text(bundle_dir / "git_diff_name_only.txt", run_text(["git", "diff", "--name-only"], project_root))
    if not args.skip_git_diff:
        write_text(bundle_dir / "git_diff.patch", run_text(["git", "diff", "--binary"], project_root, timeout=60))

    snapshot_args = ["--screen", args.screen, "--target", args.target, "--out", "res://artifacts/debug_bundles/snapshots"]
    if args.fixture:
        snapshot_args.extend(["--fixture", args.fixture])
    tool_reports.append(run_godot_tool(project_root, bundle_dir, "debug_snapshot", "tools/debug_snapshot_capture.gd", "DEBUG_SNAPSHOT_CAPTURE_OK", snapshot_args, args.timeout, no_headless=False))

    if not args.skip_captures:
        overlay_args = ["--screen", args.screen, "--target", args.target, "--out", "res://artifacts/debug_bundles/control_overlay"]
        tool_reports.append(run_godot_tool(project_root, bundle_dir, "control_overlay", "tools/control_overlay_capture.gd", "CONTROL_OVERLAY_CAPTURE_OK", overlay_args, args.timeout, no_headless=True))
        hitbox_args = [
            "--screen", args.screen,
            "--target", args.target,
            "--x", str(args.x),
            "--y", str(args.y),
            "--event", "mouse_click",
            "--out", "res://artifacts/debug_bundles/hitbox",
        ]
        tool_reports.append(run_godot_tool(project_root, bundle_dir, "hitbox_probe", "tools/input_hitbox_blackbox_recorder.gd", "HITBOX_BLACKBOX_RECORDER_OK", hitbox_args, args.timeout, no_headless=True))
        gesture_args = [
            "--screen", args.screen,
            "--target", args.target,
            "--gesture", "tap",
            "--event-kind", "mouse",
            "--x", str(args.x),
            "--y", str(args.y),
            "--out", "res://artifacts/debug_bundles/gesture",
        ]
        tool_reports.append(run_godot_tool(project_root, bundle_dir, "gesture_trace", "tools/gesture_input_recorder.gd", "GESTURE_INPUT_RECORDER_OK", gesture_args, args.timeout, no_headless=True))

    recent_logs = copy_recent_logs(bundle_dir / "godot_logs")
    copied_reports = copy_recent_runner_reports(project_root, bundle_dir / "runner_reports", started)
    manifest = {
        "version": 1,
        "created_at": datetime.now().isoformat(timespec="seconds"),
        "duration_seconds": round(time.time() - started, 3),
        "project_root": str(project_root),
        "screen": args.screen,
        "target": args.target,
        "probe_point": {"x": args.x, "y": args.y},
        "fixture": args.fixture,
        "bundle_dir": str(bundle_dir),
        "tool_reports": tool_reports,
        "recent_logs": recent_logs,
        "copied_runner_reports": copied_reports,
    }
    manifest_path = bundle_dir / "bug_bundle.json"
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    (bundle_dir / "summary.md").write_text(render_summary(manifest), encoding="utf-8")
    status = "pass" if all(str(item.get("status", "")).startswith("pass") for item in tool_reports if item.get("status")) else "partial"
    print(f"BUG_BUNDLE_OK status={status}")
    print(f"bundle={bundle_dir}")
    print(f"manifest={manifest_path}")
    return 0


def run_godot_tool(project_root: Path, bundle_dir: Path, name: str, script: str, marker: str, script_args: list[str], timeout: int, no_headless: bool) -> dict[str, Any]:
    report_root = bundle_dir / "tool_runs"
    command = [
        sys.executable,
        str(RUNNER),
        "--project-root",
        str(project_root),
        "--report-root",
        str(report_root),
        "--expect-marker",
        marker,
        "--timeout",
        str(timeout),
        "--name",
        name,
    ]
    if no_headless:
        command.append("--no-headless")
    command.append(script)
    if script_args:
        command.append("--")
        command.extend(script_args)
    completed = subprocess.run(command, cwd=project_root, text=True, encoding="utf-8", errors="replace", stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    report_path = parse_report_path(completed.stdout)
    payload: dict[str, Any] = {}
    if report_path and report_path.exists():
        try:
            payload = json.loads(report_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            payload = {}
    return {
        "name": name,
        "script": script,
        "status": payload.get("status", "runner_failed" if completed.returncode != 0 else "unknown"),
        "exit_code": completed.returncode,
        "runner_report": str(report_path) if report_path else "",
        "artifacts": payload.get("artifacts", []),
        "stdout_tail": payload.get("stdout_tail", completed.stdout[-3000:]),
        "stderr_tail": payload.get("stderr_tail", completed.stderr[-3000:]),
    }


def parse_report_path(stdout: str) -> Path | None:
    for line in stdout.splitlines():
        if line.startswith("report="):
            return Path(line.removeprefix("report=").strip())
    return None


def copy_recent_logs(destination: Path) -> list[str]:
    destination.mkdir(parents=True, exist_ok=True)
    copied: list[str] = []
    candidates = [
        Path.home() / "AppData" / "Roaming" / "Godot" / "app_userdata" / "Godot spirit stone remake" / "logs",
        REPO_ROOT / ".godot",
    ]
    cutoff = time.time() - 24 * 60 * 60
    for root in candidates:
        if not root.exists():
            continue
        for path in root.rglob("*.log"):
            try:
                if path.stat().st_mtime < cutoff:
                    continue
                target = destination / path.name
                shutil.copy2(path, target)
                copied.append(str(target))
            except OSError:
                continue
    return copied


def copy_recent_runner_reports(project_root: Path, destination: Path, started: float) -> list[str]:
    destination.mkdir(parents=True, exist_ok=True)
    copied: list[str] = []
    report_roots = [project_root / "artifacts" / "godot_tool_runs", project_root / "artifacts" / "task_verifier"]
    for report_root in report_roots:
        if not report_root.exists():
            continue
        for path in report_root.rglob("*.json"):
            try:
                if path.stat().st_mtime < started - 3600:
                    continue
                target = destination / f"{path.parent.name}_{path.name}"
                shutil.copy2(path, target)
                copied.append(str(target))
            except OSError:
                continue
    return copied


def render_summary(manifest: dict[str, Any]) -> str:
    lines = [
        "# Debug Bundle",
        "",
        f"- Screen: `{manifest['screen']}`",
        f"- Target: `{manifest['target']}`",
        f"- Probe: `{manifest['probe_point']}`",
        f"- Bundle: `{manifest['bundle_dir']}`",
        "",
        "## Tool Runs",
        "",
    ]
    for item in manifest.get("tool_reports", []):
        lines.append(f"- `{item.get('name')}`: `{item.get('status')}` report `{item.get('runner_report', '')}`")
    if manifest.get("recent_logs"):
        lines.extend(["", "## Logs", ""])
        for path in manifest["recent_logs"]:
            lines.append(f"- `{path}`")
    return "\n".join(lines) + "\n"


def run_text(command: list[str], cwd: Path, timeout: int = 30) -> str:
    try:
        completed = subprocess.run(command, cwd=cwd, text=True, encoding="utf-8", errors="replace", stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return str(exc)
    return completed.stdout


def write_text(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", errors="replace")


def build_run_id(name: str) -> str:
    safe = "".join(ch if ch.isalnum() or ch in "._-" else "_" for ch in name.strip()).strip("_") or "debug_bundle"
    return f"{datetime.now().strftime('%Y%m%d-%H%M%S')}-{safe}"


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
