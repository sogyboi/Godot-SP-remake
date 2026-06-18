# Spirit Stone Remake

Godot 4.6 project for the Spirit Stones remake/reconstruction effort.

This repository is intended for source control, collaboration, build automation, and release packaging. Build outputs such as APKs, EXEs, ZIPs, and generated Android folders should be uploaded to GitHub Releases, not committed into normal git history.

## Project

- Engine: Godot 4.6.2
- Main project file: `project.godot`
- Main menu/runtime hub: `scenes/MainMenuIDAReconstruction.tscn`
- Core state/autoload: `scripts/game_state.gd`
- Visual QA capture runner: `tools/menu_capture_runner.gd`
- System probe: `tools/system_integrity_probe.gd`
- Update config: `data/update/update_config.json`

## Repository Safety

Keep this repository private unless/until we do a licensing and asset review. The workspace contains recovered/reference material and game assets that may not be safe to publish publicly.

Do not commit:

- `.godot/` import cache
- `android/` generated export project
- `build/` output artifacts
- `.env*` or signing keys
- APK/EXE/ZIP/PCK release artifacts
- large recovered analysis outputs in `outputs/`

## Local Validation

Set `GODOT4_CONSOLE` to your Godot console executable, or put Godot on your `PATH`:

```powershell
$env:GODOT4_CONSOLE = "<path-to-Godot-console-exe>"
```

Run the main integrity probe:

```powershell
& $env:GODOT4_CONSOLE --headless --path . --script tools\system_integrity_probe.gd
```

Capture a visual QA target:

```powershell
& $env:GODOT4_CONSOLE --path . --script tools\menu_capture_runner.gd -- --mode capture --target guild_explorer_active_recon
```

## Release Direction

Recommended release flow:

1. Keep source in git.
2. Tag versions such as `v0.1.0`.
3. Build Android/Windows artifacts locally or in CI.
4. Upload artifacts to GitHub Releases.
5. Ship `release_manifest.json` with version, notes, URLs, and SHA-256 hashes.
6. Let the Notice tab Update Center check the manifest and route players to the right updater flow.

Android sideloaded APK updates can be downloaded in game, but the final install must be user-approved through Android's installer. Windows updates should use a small external launcher/updater because the running game cannot safely replace itself.

### Tester Update And Online Identity Safety

Normal Android and Windows tester builds must preserve Godot `user://` data, including `player_state.json`, `online_social_auth.json`, and `online_social_cache.json`. Do not ship normal tester presets with `fresh_account_export`; keep fresh-account wiping only in clearly named QA/fresh-start builds.

Android tester APKs should use one stable signing key before online friends testing. Keep the keystore outside the repository and provide signing values through local environment variables or local-only export configuration:

- `SPIRIT_STONE_ANDROID_KEYSTORE`
- `SPIRIT_STONE_ANDROID_KEYSTORE_USER`
- `SPIRIT_STONE_ANDROID_KEYSTORE_PASSWORD`

Do not uninstall the APK if you want local save/auth data preserved. Official save export/import moves progress only; online account authority moves through the in-game transfer-code flow.
