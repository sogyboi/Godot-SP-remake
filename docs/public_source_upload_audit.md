# Public Source Upload Audit

Local audit date: 2026-06-17

## Scope

This note prepares the Godot source checkout for a future public GitHub repository. It does not stage, commit, push, create a remote repository, or publish release artifacts.

## Include By Default

- Godot project entry points: `project.godot`, `export_presets.cfg`, root scenes, and `.import` metadata for committed source assets.
- Runtime source and resources: `scenes/`, `scripts/`, `data/`, `addons/`, `audio/`, `Spritebrokenup/`, `shaders/`, and selected `ref/` assets.
- Source-side tooling that is portable and useful for validation, such as `tools/task_verifier.ps1`, `tools/run_godot_tool.ps1`, and Godot smoke scripts.
- Platform source code under `platform/`, including Android notification bridge source files.

## Exclude By Default

- Godot/editor caches and generated projects: `.godot/`, `.mono/`, `android/`.
- Build and release output: `build/`, APK/AAB/EXE/ZIP/7Z/PCK files, logs, captures, and temporary files.
- Local agent/editor/workflow scratch: `.codex_tmp/`, `.ida-mcp/`, `.wrangler/`, `artifacts/`, `outputs/`, `node_modules/`, `cloudflare/`, and `SDTs/`.
- Secrets and signing material: `.env*`, keystores, PEM/key files, and local-only signing values.
- Local AI, VLM, recovered-video, and IDA extraction notes/tools that contain workstation paths or are not required for Discord users to view the Godot source/assets.

## Audit Findings

- Godot MCP identified the project as Godot 4.6.2 and launched/stopped the project successfully.
- The MCP launch emitted one existing warning: `scripts/game_state.gd` has a variable named `seed` that shadows a built-in function.
- The initial `tools/task_verifier.ps1 --changed-only --fast --max-runs 6 --timeout 180` pass found a `seasonal_event_banner` failure for event card detail tiles 703 and 704.
- The final verifier pass after cleanup passed `system_integrity`, `mobile_touch`, `seasonal_event_banner`, and `control_overlay_main`.
- Strict scans over the public candidate set found no Discord webhook URL, GitHub token, OpenAI-style key, Slack token, or private-key block.
- `export_presets.cfg` had local Android debug signing fields; those fields were cleared.
- Tracked quest override provenance JSON had local Downloads paths; those provenance values were converted to portable `source_file:` labels.

## Remaining Decisions

- Confirm the public repository owner/name and public visibility before any remote is created.
- Do a final licensing and asset-origin review for recovered/reference art and audio before public upload.
- Decide whether `TODO.md` belongs in the public source repository or should stay local/internal.
- Decide whether the initial seasonal event banner blip needs any follow-up, despite the final focused verifier pass being green.
