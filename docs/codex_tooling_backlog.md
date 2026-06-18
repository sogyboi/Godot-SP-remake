# Codex Tooling Backlog

Ideas for tools that would make Godot remake work faster, less guessy, and easier to verify.

## Highest Leverage

1. **Task-aware verifier**
   - Given a git diff or changed file list, choose the likely smoke scripts and visual captures to run.
   - Return pass markers, key logs, screenshots, and artifact paths in one report.
   - Example: a `scripts/main_menu_ida_reconstruction.gd` touch change should route to menu/touch smokes plus nearby shared-shortcut checks.
   - First repo-side version now exists as `tools/task_verifier.py` plus `tools/task_verifier.ps1`; see `docs/task_verifier.md`.

2. **Hitbox/input black-box recorder**
   - Probe a screen coordinate and record the visible controls under it, z-order, `mouse_filter`, disabled state, action metadata, scene ownership, runtime-generated status, and likely input receiver.
   - Save a raw screenshot, an overlay screenshot, and a JSON report.
   - Use this for bugs where a button looks right but does not press, scroll zones fight taps, or an invisible overlay eats input.

3. **Screenshot-with-control-overlay mode**
   - Draw button bounds, scroll regions, blockers, clipped labels, touch target failures, and probe points directly over captured screenshots.
   - This should build on `tools/menu_capture_runner.gd` and the hitbox recorder.
   - First version now exists as `tools/control_overlay_capture.gd` backed by shared overlay helpers in `scripts/input_hitbox_blackbox_recorder_core.gd`; see `docs/control_overlay_capture.md`.

4. **Godot MCP script runner**
   - Expose a direct MCP helper for running a specific Godot script with args and returning pass markers plus artifacts.
   - Useful shape: run `tools/mobile_touch_readiness_smoke.gd`, parse stdout, surface `*_OK`, and attach generated screenshots.
   - Repo-side bridge now exists as `tools/run_godot_tool.py` plus `tools/run_godot_tool.ps1`; see `docs/godot_tool_runner.md`.

5. **Bug bundle generator**
   - Freeze the current crime scene: screenshot, overlay screenshot, node tree, GameState snapshot, last inputs, Godot logs, git diff, and known warnings.
   - Save as a timestamped folder under `artifacts/debug_bundles/`.
   - First version now exists as `tools/bug_bundle.py` plus `tools/bug_bundle.ps1`; see `docs/bug_bundle.md`.

## Visual QA And Data Truth

6. **Visual diff triage dashboard**
   - Build on `menu_capture_runner.gd --mode regress`.
   - Show before/current/diff, rank targets by changed pixels, and map changed regions back to likely scene nodes.
   - First static JSON/Markdown/HTML version now exists as `tools/visual_diff_triage.py`; see `docs/visual_diff_triage.md`.

7. **State fixture forge**
   - Create named profiles for exact QA states: first login, reward ready, low currency, inventory full, midgame, boss unlocked, social cache loaded, etc.
   - Reuse these fixtures across smokes and captures instead of hand-seeding each script.
   - First reusable fixture forge now exists as `scripts/state_fixture_forge.gd` plus `tools/state_fixture_forge.gd`; see `docs/state_fixture_forge.md`.

8. **Quest/stage truth gap board**
   - Combine IDA notes, current quest data, monster database, screenshots, stage review outputs, and manual confidence.
   - Mark each area as known, approximate, guessed, missing evidence, or needs review.

9. **OG screenshot/video miner**
   - OCR stage names, HP values, reward text, and popups.
   - Image-match monster sprites and boss art from scrubbed videos/screenshots.
   - Pre-fill candidates for the stage review tool before manual review.

10. **Asset provenance index**
   - Track every card, monster, UI image, and crop back to source path, screenshot, atlas rectangle, confidence, and current remake usage.
   - Helps avoid rediscovering where art came from.
   - First audit/index tool now exists as `tools/provenance_index.py`; see `docs/provenance_index.md`.

## Quality Gates

11. **Warning budget checker**
   - Save a baseline of known Godot warnings.
   - Fail only when new warnings/errors appear, so existing known noise does not hide fresh regressions.
   - First version now exists as `tools/warning_budget.py` and is integrated into `tools/run_godot_tool.py`; see `docs/warning_budget.md`.

12. **Chat-to-smoke skeleton generator**
    - Turn a bug phrase into a starter smoke script with scene load, target open, input event, assertion placeholders, and pass marker.
    - Example: "enchant material slot is blocked on first open" becomes a focused first-open smoke scaffold.

13. **Signet-safe task summarizer**
   - After a task, store only useful durable facts: what broke, what fixed it, which smokes proved it, and what future agents should avoid.
   - Redact secrets and avoid dumping raw logs or noisy chat.
   - First version now exists as `tools/signet_task_summarizer.py`; see `docs/signet_task_summarizer.md`.

## First Tool To Build

Start with the hitbox/input black-box recorder. It directly attacks the most expensive UI bugs in this project: invisible blockers, wrong `mouse_filter`, scroll ownership, dynamic hit areas, runtime-generated buttons, and touch/click parity.
