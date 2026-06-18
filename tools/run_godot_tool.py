#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any

from warning_budget import analyze_output, load_baseline


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_REPORT_ROOT = REPO_ROOT / "artifacts" / "godot_tool_runs"
DEFAULT_WARNING_BASELINE = REPO_ROOT / "data" / "warning_budget_baseline.json"


def default_godot_candidates() -> tuple[Path, ...]:
    candidates: list[Path] = []
    for env_name in ("GODOT4_CONSOLE", "GODOT_CONSOLE"):
        env_value = os.environ.get(env_name)
        if env_value:
            candidates.append(Path(env_value))
    candidates.append(
        Path.home()
        / "Desktop"
        / "Godot_v4.6.2-stable_win64.exe"
        / "Godot_v4.6.2-stable_win64_console.exe"
    )
    return tuple(candidates)


DEFAULT_GODOT_CANDIDATES = default_godot_candidates()
OK_MARKER_RE = re.compile(r"\b[A-Z0-9]+(?:_[A-Z0-9]+)*_OK\b")
FAIL_MARKER_RE = re.compile(r"\b[A-Z0-9]+(?:_[A-Z0-9]+)*_FAIL\b")
PATH_RE = re.compile(
    r"(?P<path>(?:[A-Za-z]:[\\/]|res://|user://).+?\.(?:json|png|jpg|jpeg|webp|txt|md|csv|log))(?=$|[\r\n\"'<>|])",
    re.IGNORECASE,
)


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Run a Godot tool script and write a structured report."
    )
    parser.add_argument("script", help="Tool script path, for example tools/mobile_touch_readiness_smoke.gd.")
    parser.add_argument("script_args", nargs=argparse.REMAINDER, help="Arguments passed to the Godot script after --.")
    parser.add_argument("--project-root", type=Path, default=REPO_ROOT, help="Godot project root.")
    parser.add_argument("--godot", type=Path, default=None, help="Godot console executable.")
    parser.add_argument("--report-root", type=Path, default=DEFAULT_REPORT_ROOT, help="Directory for reports.")
    parser.add_argument("--timeout", type=int, default=180, help="Timeout in seconds.")
    parser.add_argument("--no-headless", action="store_true", help="Run with graphics instead of --headless.")
    parser.add_argument("--expect-marker", default="", help="Require a specific stdout/stderr marker.")
    parser.add_argument("--name", default="", help="Optional run name used in report filenames.")
    parser.add_argument("--json-only", action="store_true", help="Print only the JSON report path.")
    parser.add_argument("--scan-artifacts", action="store_true", help="Also collect files modified under artifacts/ during the run when the tool does not print paths.")
    parser.add_argument("--warning-baseline", type=Path, default=DEFAULT_WARNING_BASELINE, help="Known Godot warning baseline JSON.")
    parser.add_argument("--no-warning-budget", action="store_true", help="Do not fail on new warnings/errors.")
    parser.add_argument("--warning-report-only", action="store_true", help="Report warning-budget results without changing run status.")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    project_root = args.project_root.expanduser().resolve()
    script_path = resolve_script(project_root, args.script)
    if not script_path.exists():
        print(f"GODOT_TOOL_RUNNER_FAIL script not found: {script_path}", file=sys.stderr)
        return 2

    godot = resolve_godot(args.godot)
    if godot is None:
        print("GODOT_TOOL_RUNNER_FAIL could not find Godot console executable", file=sys.stderr)
        return 2

    report_root = args.report_root.expanduser()
    if not report_root.is_absolute():
        report_root = project_root / report_root
    report_root.mkdir(parents=True, exist_ok=True)

    run_id = build_run_id(args.name or script_path.stem)
    report_json = report_root / f"{run_id}.json"
    report_md = report_root / f"{run_id}.md"
    command = build_command(godot, project_root, script_path, args.script_args, args.no_headless)
    started = time.time()
    started_iso = datetime.now().isoformat(timespec="seconds")

    try:
        completed = subprocess.run(
            command,
            cwd=project_root,
            text=True,
            encoding="utf-8",
            errors="replace",
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=args.timeout,
        )
        timed_out = False
        exit_code = completed.returncode
        stdout = completed.stdout or ""
        stderr = completed.stderr or ""
    except subprocess.TimeoutExpired as exc:
        timed_out = True
        exit_code = 124
        stdout = decode_timeout_stream(exc.stdout)
        stderr = decode_timeout_stream(exc.stderr)

    finished = time.time()
    combined_output = "\n".join(part for part in (stdout, stderr) if part)
    ok_markers = sorted(set(OK_MARKER_RE.findall(combined_output)))
    fail_markers = sorted(set(FAIL_MARKER_RE.findall(combined_output)))
    expected_marker = args.expect_marker.strip()
    expected_marker_found = bool(expected_marker and expected_marker in combined_output)
    status = classify_status(exit_code, timed_out, ok_markers, fail_markers, expected_marker, expected_marker_found)
    artifacts = collect_artifacts(project_root, report_root, started, combined_output, args.scan_artifacts)
    warning_budget = build_warning_budget(stdout, stderr, args.warning_baseline, args.no_warning_budget)
    if (
        not args.no_warning_budget
        and not args.warning_report_only
        and status.startswith("pass")
        and int(warning_budget.get("new_count", 0)) > 0
    ):
        status = "fail_warning_budget"

    payload: dict[str, Any] = {
        "version": 1,
        "status": status,
        "timed_out": timed_out,
        "exit_code": exit_code,
        "duration_seconds": round(finished - started, 3),
        "started_at": started_iso,
        "finished_at": datetime.now().isoformat(timespec="seconds"),
        "project_root": str(project_root),
        "godot": str(godot),
        "script": str(script_path),
        "script_project_path": to_project_path(project_root, script_path),
        "headless": not args.no_headless,
        "command": command_for_report(command),
        "expected_marker": expected_marker,
        "expected_marker_found": expected_marker_found,
        "ok_markers": ok_markers,
        "fail_markers": fail_markers,
        "artifacts": artifacts,
        "warning_budget": warning_budget,
        "stdout": stdout,
        "stderr": stderr,
        "stdout_tail": tail_lines(stdout),
        "stderr_tail": tail_lines(stderr),
        "report_json": str(report_json),
        "report_markdown": str(report_md),
    }
    report_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    report_md.write_text(render_markdown(payload), encoding="utf-8")

    if args.json_only:
        print(report_json)
    else:
        marker_text = ", ".join(ok_markers[:4]) if ok_markers else "<none>"
        print(f"GODOT_TOOL_RUNNER_{'OK' if status.startswith('pass') else 'FAIL'} status={status} exit={exit_code} markers={marker_text}")
        print(f"report={report_json}")
        if int(warning_budget.get("new_count", 0)) > 0:
            print(f"new_warnings={warning_budget.get('new_count', 0)}")
        if artifacts:
            print(f"artifacts={len(artifacts)}")

    return 0 if status.startswith("pass") else 1


def resolve_script(project_root: Path, script: str) -> Path:
    raw = script.strip().replace("\\", "/")
    if raw.startswith("res://"):
        return project_root / raw.removeprefix("res://")
    path = Path(script)
    if path.is_absolute():
        return path
    return project_root / path


def resolve_godot(explicit: Path | None) -> Path | None:
    candidates: list[Path] = []
    env_path = os.environ.get("GODOT_CONSOLE", "").strip()
    if explicit is not None:
        candidates.append(explicit.expanduser())
    if env_path:
        candidates.append(Path(env_path).expanduser())
    candidates.extend(DEFAULT_GODOT_CANDIDATES)
    for candidate in candidates:
        if candidate.exists():
            return candidate.resolve()
    for name in ("godot", "godot4", "Godot", "Godot_v4.6.2-stable_win64_console.exe"):
        found = shutil.which(name)
        if found:
            return Path(found).resolve()
    return None


def build_command(godot: Path, project_root: Path, script_path: Path, script_args: list[str], no_headless: bool) -> list[str]:
    command = [str(godot)]
    if not no_headless:
        command.append("--headless")
    command.extend(["--path", str(project_root), "--script", to_project_path(project_root, script_path)])
    passthrough = normalize_passthrough(script_args)
    if passthrough:
        command.append("--")
        command.extend(passthrough)
    return command


def normalize_passthrough(values: list[str]) -> list[str]:
    if values and values[0] == "--":
        return values[1:]
    return values


def to_project_path(project_root: Path, path: Path) -> str:
    try:
        relative = path.resolve().relative_to(project_root.resolve())
        return str(relative).replace("\\", "/")
    except ValueError:
        return str(path)


def build_run_id(name: str) -> str:
    timestamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    safe = re.sub(r"[^A-Za-z0-9_.-]+", "_", name.strip()).strip("_")
    if not safe:
        safe = "godot_tool"
    return f"{timestamp}-{safe}"


def decode_timeout_stream(value: bytes | str | None) -> str:
    if value is None:
        return ""
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value


def classify_status(
    exit_code: int,
    timed_out: bool,
    ok_markers: list[str],
    fail_markers: list[str],
    expected_marker: str,
    expected_marker_found: bool,
) -> str:
    if timed_out:
        return "timeout"
    if exit_code != 0:
        return "fail_exit"
    if fail_markers:
        return "fail_marker"
    if expected_marker:
        return "pass" if expected_marker_found else "missing_expected_marker"
    if ok_markers:
        return "pass"
    return "pass_no_marker"


def collect_artifacts(project_root: Path, report_root: Path, started: float, output: str, scan_artifacts: bool) -> list[dict[str, Any]]:
    seen: set[Path] = set()
    artifacts: list[dict[str, Any]] = []
    for match in PATH_RE.finditer(output):
        candidate = resolve_reported_path(project_root, match.group("path"))
        if candidate is not None:
            add_artifact(artifacts, seen, candidate, "output")
    if artifacts or not scan_artifacts:
        return artifacts
    project_artifacts = project_root / "artifacts"
    if project_artifacts.exists():
        for path in project_artifacts.rglob("*"):
            if not path.is_file():
                continue
            if report_root in path.parents:
                continue
            try:
                if path.stat().st_mtime >= started - 0.25:
                    add_artifact(artifacts, seen, path, "modified_since_start")
            except OSError:
                continue
    return artifacts


def build_warning_budget(stdout: str, stderr: str, baseline_path: Path, disabled: bool) -> dict[str, Any]:
    if disabled:
        return {
            "enabled": False,
            "status": "disabled",
            "new_count": 0,
            "known_count": 0,
            "total_count": 0,
            "baseline_path": str(baseline_path),
        }
    baseline = load_baseline(baseline_path)
    report = analyze_output(stdout, stderr, baseline)
    report["enabled"] = True
    report["baseline_path"] = str(baseline_path)
    return report


def resolve_reported_path(project_root: Path, raw: str) -> Path | None:
    cleaned = raw.strip().rstrip(".,);]")
    if cleaned.startswith("res://"):
        path = project_root / cleaned.removeprefix("res://")
    elif cleaned.startswith("user://"):
        return None
    else:
        path = Path(cleaned)
    try:
        if path.exists():
            return path.resolve()
    except OSError:
        return None
    return None


def add_artifact(artifacts: list[dict[str, Any]], seen: set[Path], path: Path, source: str) -> None:
    resolved = path.resolve()
    if resolved in seen:
        return
    seen.add(resolved)
    try:
        stat = resolved.stat()
    except OSError:
        return
    artifacts.append(
        {
            "path": str(resolved),
            "source": source,
            "size_bytes": stat.st_size,
            "modified_at": datetime.fromtimestamp(stat.st_mtime).isoformat(timespec="seconds"),
        }
    )


def command_for_report(command: list[str]) -> list[str]:
    return [str(part) for part in command]


def tail_lines(text: str, count: int = 80) -> str:
    lines = text.splitlines()
    return "\n".join(lines[-count:])


def render_markdown(payload: dict[str, Any]) -> str:
    lines = [
        f"# Godot Tool Run: {Path(payload['script']).name}",
        "",
        f"- Status: `{payload['status']}`",
        f"- Exit code: `{payload['exit_code']}`",
        f"- Duration: `{payload['duration_seconds']}s`",
        f"- Script: `{payload['script_project_path']}`",
        f"- Headless: `{payload['headless']}`",
        f"- OK markers: `{', '.join(payload['ok_markers']) if payload['ok_markers'] else '<none>'}`",
        f"- FAIL markers: `{', '.join(payload['fail_markers']) if payload['fail_markers'] else '<none>'}`",
        f"- Warning budget: `{payload.get('warning_budget', {}).get('status', 'unknown')}` new `{payload.get('warning_budget', {}).get('new_count', 0)}` known `{payload.get('warning_budget', {}).get('known_count', 0)}`",
        "",
        "## Artifacts",
        "",
    ]
    artifacts = payload.get("artifacts", [])
    if artifacts:
        for artifact in artifacts:
            lines.append(f"- `{artifact['path']}` ({artifact['source']}, {artifact['size_bytes']} bytes)")
    else:
        lines.append("- `<none>`")
    lines.extend(["", "## Stdout Tail", "", "```text", payload.get("stdout_tail", ""), "```"])
    stderr_tail = payload.get("stderr_tail", "")
    if stderr_tail:
        lines.extend(["", "## Stderr Tail", "", "```text", stderr_tail, "```"])
    warning_budget = payload.get("warning_budget", {})
    if warning_budget.get("new_warnings"):
        lines.extend(["", "## New Warnings", ""])
        for warning in warning_budget.get("new_warnings", [])[:20]:
            lines.append(f"- `{warning.get('severity', 'warning')}` {warning.get('canonical', warning.get('message', ''))}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
