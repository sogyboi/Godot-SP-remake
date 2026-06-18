# Task Verifier

`tools/task_verifier.py` is the one-button verification picker for Codex work in this project.

It looks at changed files, selects likely Godot smokes/captures, runs them through `tools/run_godot_tool.py`, and writes one combined report.

## Common Commands

Auto-detect current git changes and run the selected verifier set:

```powershell
.\tools\task_verifier.ps1
```

Preview the selected tools without running them:

```powershell
.\tools\task_verifier.ps1 --plan-only
```

Verify a specific file or narrow task:

```powershell
.\tools\task_verifier.ps1 --file scripts\main_menu_ida_reconstruction.gd --file tools\mobile_touch_readiness_smoke.gd
```

Skip graphical captures:

```powershell
.\tools\task_verifier.ps1 --skip-captures
```

Run every selected tool instead of the default cap:

```powershell
.\tools\task_verifier.ps1 --full
```

Run a profile:

```powershell
.\tools\task_verifier.ps1 --fast
.\tools\task_verifier.ps1 --ui
.\tools\task_verifier.ps1 --battle
.\tools\task_verifier.ps1 --release
```

Rerun only failures from the latest verifier report:

```powershell
.\tools\task_verifier.ps1 --rerun-failed
```

Use tracked source changes only:

```powershell
.\tools\task_verifier.ps1 --changed-only
```

## What It Writes

Reports go to:

```text
artifacts/task_verifier/
```

Each report includes:

- changed files used for selection
- ignored generated/artifact files
- selected tools and matched rules
- each tool runner report
- pass/fail markers
- warning-budget status
- stdout/stderr tails
- collected artifact paths
- a one-line most likely next action

## Selection Rules

The first version favors the recurring project hotspots:

- main menu/UI/touch changes -> `mobile_touch_readiness_smoke.gd`, `main_menu_ui_audit.gd`, and a main control-overlay capture
- enchant/evolve/card changes -> menu audit, touch smoke, and enchant overlay capture
- notice/update changes -> Notice patch notes and update center smokes
- quest/map/mission changes -> map region and quest payload/context smokes
- battle/combat changes -> combat board and reward flow smokes
- economy/save/state changes -> reward save, card economy, stamina, and system integrity probes
- guild/social changes -> guild/social smokes plus touch readiness

The default run is intentionally capped so one button stays practical. Use `--full` when you want everything selected by the rules.

When captures are selected, the cap keeps at least one graphical capture in the plan unless you pass `--skip-captures`.

Generated files such as `artifacts/` output and Godot `.import` sidecars are ignored by default for selection. Use `--include-generated` or `--include-artifacts` when you intentionally want those files to influence the plan.
