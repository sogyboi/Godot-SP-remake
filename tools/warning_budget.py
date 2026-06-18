#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_BASELINE = REPO_ROOT / "data" / "warning_budget_baseline.json"
WARNING_RE = re.compile(
    r"(?i)\b(script error|error|warning):\s*(?P<message>.+)$"
)
LOCATION_RE = re.compile(r"(?:res|user)://[^\s:]+(?::\d+)?")
HEX_RE = re.compile(r"0x[0-9a-fA-F]+")
NUMBER_RE = re.compile(r"\b\d{3,}\b")


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Compare Godot warnings/errors against a known-warning budget.")
    parser.add_argument("--baseline", type=Path, default=DEFAULT_BASELINE)
    parser.add_argument("--stdout", type=Path, default=None, help="Text file containing stdout.")
    parser.add_argument("--stderr", type=Path, default=None, help="Text file containing stderr.")
    parser.add_argument("--text", type=Path, default=None, help="Single combined output text file.")
    parser.add_argument("--output", type=Path, default=None, help="Optional JSON report path.")
    parser.add_argument("--update", action="store_true", help="Add currently-new warnings to the baseline.")
    parser.add_argument("--fail-on-new", action="store_true", help="Return non-zero when new warnings/errors are found.")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    stdout = _read_text(args.stdout)
    stderr = _read_text(args.stderr)
    if args.text is not None:
        stdout = _read_text(args.text)
        stderr = ""
    baseline = load_baseline(args.baseline)
    report = analyze_output(stdout, stderr, baseline)
    report["baseline_path"] = str(args.baseline)
    if args.update and report["new_warnings"]:
        update_baseline(args.baseline, baseline, report["new_warnings"])
        baseline = load_baseline(args.baseline)
        report = analyze_output(stdout, stderr, baseline)
        report["baseline_path"] = str(args.baseline)
        report["updated_baseline"] = True
    if args.output is not None:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"WARNING_BUDGET_{'OK' if report['new_count'] == 0 else 'FAIL'} new={report['new_count']} known={report['known_count']}")
    return 1 if args.fail_on_new and report["new_count"] > 0 else 0


def load_baseline(path: Path | None) -> dict[str, Any]:
    if path is None or not path.exists():
        return {"version": 1, "known_patterns": []}
    try:
        parsed = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {"version": 1, "known_patterns": []}
    return parsed if isinstance(parsed, dict) else {"version": 1, "known_patterns": []}


def analyze_output(stdout: str, stderr: str, baseline: dict[str, Any] | None = None) -> dict[str, Any]:
    baseline = baseline or {"known_patterns": []}
    entries = extract_warning_entries(stdout, "stdout") + extract_warning_entries(stderr, "stderr")
    known_patterns = list(baseline.get("known_patterns", [])) if isinstance(baseline, dict) else []
    known: list[dict[str, Any]] = []
    new: list[dict[str, Any]] = []
    for entry in entries:
        matched = _matching_pattern(entry, known_patterns)
        if matched:
            enriched = dict(entry)
            enriched["matched_baseline_id"] = str(matched.get("id", matched.get("match", "")))
            known.append(enriched)
        else:
            new.append(entry)
    return {
        "version": 1,
        "status": "pass" if not new else "fail_new_warnings",
        "created_at": datetime.now().isoformat(timespec="seconds"),
        "total_count": len(entries),
        "known_count": len(known),
        "new_count": len(new),
        "known_warnings": known,
        "new_warnings": new,
        "known_patterns_count": len(known_patterns),
    }


def extract_warning_entries(text: str, stream: str) -> list[dict[str, Any]]:
    entries: list[dict[str, Any]] = []
    for index, raw_line in enumerate(text.splitlines(), start=1):
        line = raw_line.strip()
        if not line:
            continue
        match = WARNING_RE.search(line)
        if not match:
            continue
        severity = _severity_for_line(line)
        message = match.group("message").strip()
        canonical = canonicalize_warning(message)
        entries.append(
            {
                "stream": stream,
                "line_number": index,
                "severity": severity,
                "message": message,
                "canonical": canonical,
                "raw": line,
            }
        )
    return entries


def canonicalize_warning(message: str) -> str:
    value = message.strip()
    value = LOCATION_RE.sub("<path>", value)
    value = HEX_RE.sub("<hex>", value)
    value = NUMBER_RE.sub("<num>", value)
    value = re.sub(r"\s+", " ", value)
    return value


def update_baseline(path: Path, baseline: dict[str, Any], new_warnings: list[dict[str, Any]]) -> None:
    patterns = list(baseline.get("known_patterns", []))
    seen = {str(item.get("match", "")) for item in patterns if isinstance(item, dict)}
    for warning in new_warnings:
        canonical = str(warning.get("canonical", "")).strip()
        if not canonical or canonical in seen:
            continue
        seen.add(canonical)
        patterns.append(
            {
                "id": _slugify(canonical)[:80],
                "match": canonical,
                "severity": str(warning.get("severity", "warning")),
                "note": "Added by tools/warning_budget.py --update; verify this is intentional noise.",
            }
        )
    updated = dict(baseline)
    updated["version"] = int(updated.get("version", 1) or 1)
    updated["updated_at"] = datetime.now().isoformat(timespec="seconds")
    updated["known_patterns"] = patterns
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(updated, indent=2, ensure_ascii=False), encoding="utf-8")


def _matching_pattern(entry: dict[str, Any], patterns: list[Any]) -> dict[str, Any] | None:
    raw = str(entry.get("raw", ""))
    message = str(entry.get("message", ""))
    canonical = str(entry.get("canonical", ""))
    haystacks = (raw, message, canonical)
    for pattern in patterns:
        if not isinstance(pattern, dict):
            continue
        regex = str(pattern.get("regex", "")).strip()
        if regex:
            try:
                compiled = re.compile(regex, re.IGNORECASE)
            except re.error:
                compiled = None
            if compiled and any(compiled.search(value) for value in haystacks):
                return pattern
        match = str(pattern.get("match", "")).strip()
        if match and any(match.lower() in value.lower() for value in haystacks):
            return pattern
    return None


def _severity_for_line(line: str) -> str:
    lowered = line.lower()
    if "script error" in lowered or re.search(r"\berror:", lowered):
        return "error"
    return "warning"


def _slugify(value: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", value.lower()).strip("_") or "warning"


def _read_text(path: Path | None) -> str:
    if path is None:
        return ""
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
