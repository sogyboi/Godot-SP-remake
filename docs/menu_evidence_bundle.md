# Menu Evidence Bundle

`tools/menu_evidence_bundle.gd` captures a full menu debugging bundle for UI bugs where a screenshot alone is not enough.

It combines the existing screenshot, hitbox, gesture, state, and asset-provenance ideas into one folder under:

```text
artifacts/menu_capture/
```

## Run

Main menu example:

```powershell
.\tools\run_godot_tool.ps1 --no-headless --expect-marker MENU_EVIDENCE_BUNDLE_OK tools\menu_evidence_bundle.gd -- --screen main_menu --target main --x 320 --y 960
```

Equipment menu example:

```powershell
.\tools\run_godot_tool.ps1 --no-headless --expect-marker MENU_EVIDENCE_BUNDLE_OK tools\menu_evidence_bundle.gd -- --screen main_menu --target equipment --fixture full_inventory --x 512 --y 872 --name gear_sell
```

Synthetic smoke target:

```powershell
.\tools\run_godot_tool.ps1 --no-headless --expect-marker MENU_EVIDENCE_BUNDLE_OK tools\menu_evidence_bundle.gd -- --synthetic --out res://artifacts/menu_capture/smoke
```

## Output

Each bundle writes:

```text
artifacts/menu_capture/<timestamp>_<name>_<screen>_<target>/
  screenshot.png
  screenshot_hitboxes.png
  crops/
    before/
    after_tap/
    after_reopen/
  phases/
    before/
      screenshot.png
      screenshot_hitboxes.png
      nodes.json
      node_tree.json
      hitbox_report.json
      control_overlay_report.json
      game_state_snapshot.json
      asset_provenance.json
    after_tap/
    after_reopen/
  nodes.json
  node_tree.json
  input_trace.json
  game_state_snapshot.json
  asset_provenance.json
  bundle.json
  notes.md
```

## What It Records

- Full `640x1136` screenshot.
- Hitbox overlay screenshot with labels for visible buttons, scroll regions, input surfaces, actions, and likely receiver.
- 2x and 3x crops for the active menu area, tap point, likely receiver, and important controls.
- Visible control metadata: node path, global rect, z-index, CanvasLayer, visible state, disabled state, mouse filter, action metadata, and text label.
- Tap/drag trace: coordinate, nodes under the tap before/after, likely receivers, action fired, button signals, and handler guess.
- Before, after-tap, and after-reopen phases.
- Redacted `GameState` snapshot plus menu-local state such as current screen, selected ids, selected slots, pages, and active popups.
- Asset provenance for visible `TextureRect`, `TextureButton`, `Button.icon`, and `Sprite2D` textures, including resource path and atlas region when available.

## Notes

- Image artifacts require `--no-headless`.
- The tool uses `debug_open_visual_target` when available, so common targets include `main`, `equipment`, `cards_owned`, `card_popup`, `summon_reveal`, `worldboss`, and map targets.
- For very specific interaction bugs, pair this with `tools/gesture_input_recorder.gd` or `tools/input_hitbox_blackbox_recorder.gd` if you need a smaller focused report.
