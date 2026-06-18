#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import subprocess
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT = REPO_ROOT / "artifacts" / "signet_summaries"
SECRET_RE = re.compile(r"(?i)(token|secret|api[_-]?key|authorization|bearer)\s*[:=]\s*[^\s]+")


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Generate a concise Signet-safe task memory payload.")
    parser.add_argument("--project-root", type=Path, default=REPO_ROOT)
    parser.add_argument("--report", action="append", default=[], help="Task verifier or runner JSON report. Repeatable.")
    parser.add_argument("--title", default="Godot Spirit Stone remake task")
    parser.add_argument("--out-root", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--remember", action="store_true", help="Send the summary to Signet with `signet remember`.")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    project_root = args.project_root.expanduser().resolve()
    out_root = args.out_root if args.out_root.is_absolute() else project_root / args.out_root
    out_root.mkdir(parents=True, exist_ok=True)
    reports = [load_json(Path(item)) for item in args.report]
    changed = run_text(["git", "diff", "--name-only"], project_root).splitlines()
    status = "unknown"
    markers: list[str] = []
    artifacts: list[str] = []
    next_actions: list[str] = []
    for report in reports:
        if not report:
            continue
        status = str(report.get("status", status))
        if report.get("most_likely_next_action"):
            next_actions.append(str(report["most_likely_next_action"]))
        for result in report.get("results", []):
            markers.extend(str(item) for item in result.get("ok_markers", []))
            if result.get("runner_report"):
                artifacts.append(str(result["runner_report"]))
        markers.extend(str(item) for item in report.get("ok_markers", []))
        for artifact in report.get("artifacts", []):
            if isinstance(artifact, dict) and artifact.get("path"):
                artifacts.append(str(artifact["path"]))
    summary = {
        "title": args.title,
        "created_at": datetime.now().isoformat(timespec="seconds"),
        "project": str(project_root),
        "status": status,
        "changed_files": changed[:40],
        "proved_by_markers": sorted(set(markers))[:30],
        "key_artifacts": sorted(set(artifacts))[:30],
        "next_actions": next_actions[:5],
    }
    text = redact(render_summary(summary))
    path = out_root / f"{datetime.now().strftime('%Y%m%d-%H%M%S')}-signet-summary.md"
    path.write_text(text, encoding="utf-8")
    if args.remember:
        subprocess.run(["signet", "remember", text[:3500]], cwd=project_root, text=True)
    print("SIGNET_TASK_SUMMARY_OK")
    print(f"summary={path}")
    return 0


def render_summary(summary: dict[str, Any]) -> str:
    lines = [
        f"{summary['title']}: status {summary['status']}.",
        f"Project: {summary['project']}",
    ]
    if summary["changed_files"]:
        lines.append("Changed files: " + ", ".join(summary["changed_files"][:20]))
    if summary["proved_by_markers"]:
        lines.append("Verified by markers: " + ", ".join(summary["proved_by_markers"]))
    if summary["key_artifacts"]:
        lines.append("Key artifacts: " + ", ".join(summary["key_artifacts"][:10]))
    if summary["next_actions"]:
        lines.append("Next action: " + summary["next_actions"][0])
    lines.append("Memory hygiene: concise project lesson only; no secrets or raw logs included.")
    return "\n".join(lines) + "\n"


def redact(text: str) -> str:
    return SECRET_RE.sub(r"\1=<redacted>", text)


def load_json(path: Path) -> dict[str, Any]:
    try:
        parsed = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return parsed if isinstance(parsed, dict) else {}


def run_text(command: list[str], cwd: Path) -> str:
    try:
        completed = subprocess.run(command, cwd=cwd, text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return completed.stdout if completed.returncode == 0 else ""


if __name__ == "__main__":
    import sys

    raise SystemExit(main(sys.argv[1:]))
