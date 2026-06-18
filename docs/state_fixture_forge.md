# State Fixture Forge

`scripts/state_fixture_forge.gd` provides reusable named QA states for smoke scripts and captures.

Fixtures:

- `first_login`
- `reward_ready`
- `low_currency`
- `full_inventory`
- `social_cache_loaded`
- `boss_unlocked`
- `midgame`

The forge sets `codex_disable_persistence` and does not enable online persistence. It redacts auth/token/secret fields in snapshots.

## Commands

```powershell
.\tools\run_godot_tool.ps1 --expect-marker STATE_FIXTURE_FORGE_OK tools\state_fixture_forge.gd -- --list
```

```powershell
.\tools\run_godot_tool.ps1 --expect-marker STATE_FIXTURE_FORGE_OK tools\state_fixture_forge.gd -- --fixture social_cache_loaded
```

```powershell
.\tools\run_godot_tool.ps1 --expect-marker STATE_FIXTURE_FORGE_SMOKE_OK tools\state_fixture_forge_smoke.gd
```
