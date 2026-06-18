# Load Time Scout - 2026-06-15

Scope: read-only scout of Android APK and Windows EXE/PCK load-time opportunities. No runtime code or export preset changes were made in this pass.

## Health And Baselines

- Godot MCP project check passed: Godot 4.6.2, 55 scenes, 292 scripts, 6807 assets.
- Repo verifier passed: `TASK_VERIFIER_OK` in `artifacts/task_verifier/20260615-165037-task_verifier.json`.
- Load-time probe passed: `LOAD_TIME_PERFORMANCE_PROBE_OK` in `artifacts/godot_tool_runs/20260615-165151-load_time_performance_probe.json`.

Key fresh probe timings:

- `boot.enter_to_loading_hidden`: 6091 ms, warn over 5000 ms.
- `menu.instantiate_ready`: 5271 ms, warn over 2500 ms.
- `menu.boot_critical_warm`: 96 ms, pass.
- `menu.post_boot_warm`: 50 ms, pass.
- Screen opens after boot were generally fast: 6-215 ms.
- `battle.instantiate_ready`: 328 ms, pass.

Conclusion: the scout points at main-menu instantiation and package/import footprint, not battle entry or post-boot screen transitions.

## Highest Value Findings

1. Main menu instantiation is the dominant startup wall.
   - `project.godot` starts at `res://scenes/BootFlow.tscn`.
   - `scripts/boot_flow.gd` already uses `ResourceLoader.load_threaded_request()` for the main menu scene.
   - The fresh probe shows the threaded scene resource is ready around 772 ms, but main menu instantiation finishes around 5984 ms.
   - `scripts/main_menu_ida_reconstruction.gd` has a large `_ready()` path: load card state, frame sets, art, backdrop, timers, dynamic UI, layout sync, button connections, quest map host, BGM, idle animations, and the initial screen.

2. The main menu script eagerly preloads a lot of resources.
   - `scripts/main_menu_ida_reconstruction.gd` has a large preload cluster for popup scenes, sub-scenes, audio, and atlas textures.
   - The biggest preloaded source assets in the opening slice include `Spritebrokenup/spirit_stones_menu_revival.mp3` at 4.17 MB and many `ref/assets/medium/*.png` atlases.
   - Likely fix direction: lazy-load secondary menu scenes, card popup surfaces, Guild/Hellgate/Evolve/MyInfo support, and rarely used audio after the first visible hub is interactive.

3. Both Android and Windows export presets use `export_filter="all_resources"`.
   - Android preset: `export_presets.cfg`, preset 0.
   - Windows preset: `export_presets.cfg`, preset 1.
   - The exclude list removes many generated folders, but broad all-resource export keeps package size fragile as reference art grows.
   - Latest observed Android APKs are roughly 460-490 MB. Latest Windows PCK is roughly 419 MB.

4. Texture imports are not tuned for release/mobile.
   - Scans found large texture imports using `compress/mode=0`, `mipmaps/generate=false`, and sampled metadata with `vram_texture=false`.
   - `project.godot` enables `textures/vram_compression/import_etc2_astc=true`, but the individual import files still look CPU/lossless oriented.
   - Large candidates include `Spritebrokenup/mainBG*.png`, `Spritebrokenup/craiyon_010706_image.png`, `Spritebrokenup/Guildemlemsheet.png`, `ref/assets/medium/guild.png`, and large `ref/sprites/*` art.

5. Editor/import churn is also significant.
   - Source media likely included in export is roughly 252 MB, with imported cache around 386 MB.
   - Local `.godot/imported` is much larger because generated artifacts and old build-related assets inside the project have been imported by the editor.
   - Moving generated outputs outside `res://` or adding `.gdignore` sentinels to generated-only folders should reduce editor import churn, even when export filters already exclude them.

6. RuntimeLayoutMover is a release correctness and startup-risk item.
   - `project.godot` autoloads `RuntimeLayoutMover`.
   - `scripts/runtime_layout_mover.gd` preloads `res://addons/layout_mover/layout_mover_core.gd`.
   - Export presets exclude `addons/*`.
   - Scout recommendation: decide whether layout mover is dev-only. If yes, gate it out of release. If it is required at runtime, exports need to include the required addon files.

7. There are exact duplicate resources worth cleaning after reference checks.
   - Several `scenes/ig_*.png` files duplicate `Spritebrokenup/mainBGmorning.png`, `Spritebrokenup/Mainbgnight.png`, and `Spritebrokenup/mainBGevening.png`.
   - `audio/ui_bgm.mp3` duplicates `ref/assets/ui_bgm.mp3`.
   - Multiple card/unit sprite duplicates likely exist under `ref/sprites/`.

## Platform Notes

### Android

- Best package-size lever: stop relying on `all_resources` for release, or generate a production export preset that explicitly includes runtime scenes/scripts/data/art.
- Best runtime-memory lever: reimport large backgrounds/atlases with Android-appropriate VRAM compression and size limits.
- Best measurement gap: add an `adb logcat` wrapper around existing `[BootFlow]` and `[MenuPerf]` markers to measure real APK cold start on device.

### Windows EXE/PCK

- Best startup lever: split first-frame hub from the full main-menu scene and lazy-instantiate secondary surfaces.
- Best package-size lever: selected-resource release preset or tighter excludes for reference/contact-sheet/test assets.
- Best measurement gap: measure exported `build/windows/portable/SpiritStoneRemake.exe` cold and warm launches with timestamped logs, not only headless editor probes.

## Suggested Next Pass

1. Add platform startup measurement wrappers:
   - Windows EXE cold/warm launch log capture.
   - Android APK `adb logcat` capture keyed on `[BootFlow]`, `[MenuPerf]`, and `LOAD_TIME`.

2. Prototype a main-menu startup split:
   - Keep BootFlow, splash, loading, top bar, main hub, main shortcuts, and minimal profile state in the first interactive scene.
   - Lazy-instantiate secondary menu trees after loading hides or on first navigation.

3. Prototype release import/export tuning:
   - Create a safe test export preset before changing the production preset.
   - Reimport a small set of large backgrounds/atlases with release/mobile compression.
   - Compare APK/PCK size, boot timings, and visual quality.

4. Clean generated output import churn:
   - Move generated build/artifact folders outside the Godot project where practical, or add `.gdignore` to generated-only folders that do not need editor imports.

5. Resolve `RuntimeLayoutMover` release behavior:
   - Gate dev-only behavior, or include its runtime dependency in exports.

## Commands Used

```powershell
powershell -ExecutionPolicy Bypass -File tools\task_verifier.ps1 --changed-only --fast --ui --battle --max-runs 12 --timeout 180
powershell -ExecutionPolicy Bypass -File tools\run_godot_tool.ps1 tools\load_time_performance_probe.gd LOAD_TIME_PERFORMANCE_PROBE_OK --timeout 300
```

Additional scout commands inspected `project.godot`, `export_presets.cfg`, startup scripts, preload clusters, source media sizes, import settings, and release build sizes.
