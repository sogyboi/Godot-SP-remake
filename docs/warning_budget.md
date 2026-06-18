# Warning Budget

`tools/warning_budget.py` compares Godot stdout/stderr against `data/warning_budget_baseline.json`.

`tools/run_godot_tool.py` includes warning-budget results in every report. If a Godot tool otherwise passes but emits a new warning/error not in the baseline, the runner status becomes:

```text
fail_warning_budget
```

Disable this for a run:

```powershell
.\tools\run_godot_tool.ps1 --no-warning-budget tools\mobile_touch_readiness_smoke.gd
```

Report warnings without failing:

```powershell
.\tools\run_godot_tool.ps1 --warning-report-only tools\mobile_touch_readiness_smoke.gd
```

Only update the baseline after checking that the warning is intentional project noise:

```powershell
py -3 .\tools\warning_budget.py --text .\some-output.txt --update
```
