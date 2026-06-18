# Gesture Input Recorder

`tools/gesture_input_recorder.gd` answers a different question than the hitbox recorder:

- hitbox recorder: what owns this exact point?
- gesture recorder: what happened during this tap or drag?

It writes:

```text
artifacts/gesture_input/<timestamp>_<screen>_<target>/gesture_report.json
```

The report includes before/after hitbox summaries, input events, focus/hover snapshots, and button signals fired during the gesture.

## Commands

```powershell
.\tools\run_godot_tool.ps1 --no-headless --expect-marker GESTURE_INPUT_RECORDER_OK tools\gesture_input_recorder.gd -- --screen main_menu --target main --x 320 --y 960
```

```powershell
.\tools\run_godot_tool.ps1 --no-headless --expect-marker GESTURE_INPUT_RECORDER_OK tools\gesture_input_recorder.gd -- --screen main_menu --target main --gesture drag --x 320 --y 900 --x2 320 --y2 500
```
