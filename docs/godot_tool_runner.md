# Godot Tool Runner

`tools/run_godot_tool.py` is a Codex-friendly wrapper for running one Godot tool script and getting a structured result back.

It fills the gap between the current Godot MCP lifecycle tools and the repo's many one-off smoke/capture scripts.

## What It Does

- Finds the local Godot console executable.
- Runs a tool script with optional pass-through args.
- Captures stdout, stderr, exit code, duration, and timeout status.
- Parses `*_OK` and `*_FAIL` markers.
- Collects artifact paths printed by the tool.
- Optionally collects files written under `artifacts/` during the run with `--scan-artifacts`.
- Compares Godot warnings/errors against `data/warning_budget_baseline.json`.
- Writes a JSON report and a Markdown report to `artifacts/godot_tool_runs/`.

## Common Commands

Run a normal headless smoke:

```powershell
.\tools\run_godot_tool.ps1 tools\mobile_touch_readiness_smoke.gd
```

Require a specific marker:

```powershell
.\tools\run_godot_tool.ps1 --expect-marker MOBILE_TOUCH_READINESS_SMOKE_OK tools\mobile_touch_readiness_smoke.gd
```

Run a visual/capture tool with graphics:

```powershell
.\tools\run_godot_tool.ps1 --no-headless tools\input_hitbox_blackbox_recorder.gd -- --screen main_menu --target main --x 320 --y 960
```

Use a custom timeout:

```powershell
.\tools\run_godot_tool.ps1 --timeout 300 tools\system_integrity_probe.gd
```

Disable warning-budget failure for a noisy one-off:

```powershell
.\tools\run_godot_tool.ps1 --no-warning-budget tools\system_integrity_probe.gd
```

## Console Summary

Successful runs print:

```text
GODOT_TOOL_RUNNER_OK status=pass exit=0 markers=...
report=C:\...\artifacts\godot_tool_runs\...\json
```

Failures print `GODOT_TOOL_RUNNER_FAIL` and return a non-zero exit code. The report still gets written when Godot starts and exits.

## Current MCP Reality

The Godot MCP tools available in this session can inspect project info, start/stop the project, launch the editor, create/save scenes, list projects, and update UIDs. They do not currently expose an arbitrary `--script` runner with args, marker parsing, timeouts, or artifact collection.

This wrapper is the repo-side bridge: Codex can call it today from shell, and a future MCP endpoint could call the same runner internally.
