# Bug Bundle

`tools/bug_bundle.py` collects a timestamped debug bundle under:

```text
artifacts/debug_bundles/
```

It is meant for "something is wrong on this screen" moments. It gathers git status/diff, a debug node tree, a redacted `GameState` snapshot, control overlay capture, hitbox probe, gesture trace, recent Godot logs, and runner reports.

## Common Commands

```powershell
.\tools\bug_bundle.ps1 --screen main_menu --target main --x 320 --y 960
```

```powershell
.\tools\bug_bundle.ps1 --screen main_menu --target social --fixture social_cache_loaded
```

```powershell
.\tools\bug_bundle.ps1 --skip-captures
```

Each bundle writes `bug_bundle.json` and `summary.md`.
