# Codex Maintenance

`tools/codex_maintenance.py` is a Windows-focused housekeeping script for the local Codex app state in `C:\Users\<you>\.codex`.

It implements the checklist in two modes:

- `inspect`
  - Read-only inventory.
  - Safe while Codex is open.
  - Reports what is taking space, which active chats are old and large, path mismatches, stale config projects, heavy processes, and log/worktree candidates.
- `apply`
  - Refuses to run while Codex is open.
  - Backs up first, then archives old non-pinned threads, rewrites the active session index, normalizes Windows path variants, prunes dead config projects, moves stale worktrees if any are found, rotates oversized log bundles, and re-verifies the state.

## Files It Uses

- `C:\Users\<you>\.codex\config.toml`
- `C:\Users\<you>\.codex\.codex-global-state.json`
- `C:\Users\<you>\.codex\session_index.jsonl`
- `C:\Users\<you>\.codex\state_5.sqlite`
- `C:\Users\<you>\.codex\logs_2.sqlite`
- `C:\Users\<you>\.codex\sessions`
- `C:\Users\<you>\.codex\archived_sessions`
- `C:\Users\<you>\.codex\plugins`
- `C:\Users\<you>\.codex\skills`
- `C:\Users\<you>\.codex\memories`
- `C:\Users\<you>\.codex\automations` if present
- `C:\Users\<you>\.agents\harnesses` and related worktree roots if present

## How To Run

From this repo:

```powershell
py -3 .\tools\codex_maintenance.py inspect
```

Windows launcher that stays open:

```powershell
.\tools\codex_maintenance.bat inspect
```

Apply cleanup after closing Codex:

```powershell
py -3 .\tools\codex_maintenance.py apply
```

Useful flags:

```powershell
py -3 .\tools\codex_maintenance.py inspect --archive-older-than-days 7 --log-rotate-mb 150
py -3 .\tools\codex_maintenance.py apply --archive-older-than-days 10 --stale-worktree-days 14
```

## What `apply` Does

1. Confirms Codex is not running.
2. Creates a timestamped backup under `C:\Users\<you>\.codex\maintenance\backups\...`.
3. Archives non-pinned active threads older than the configured age threshold by:
   - moving the rollout file from `sessions` to `archived_sessions`
   - updating the `threads` table in `state_5.sqlite`
4. Rebuilds `session_index.jsonl` from the remaining active threads.
5. Normalizes `\\?\C:\...` style paths in config/global state and prunes dead project entries.
6. Normalizes mixed thread `cwd` paths inside `state_5.sqlite`.
7. Moves stale worktrees into `C:\Users\<you>\.codex\maintenance\worktree_archive\...` if any are found.
8. Rotates oversized log bundles into `C:\Users\<you>\.codex\maintenance\log_archive\...`.
9. Re-parses the config, re-opens the DB, and generates an after-report.

## Reports

Each run writes both:

- JSON: `C:\Users\<you>\.codex\maintenance\reports\codex-maintenance-<timestamp>.json`
- Markdown: `C:\Users\<you>\.codex\maintenance\reports\codex-maintenance-<timestamp>.md`

These reports are meant to answer:

- what is taking space now
- which active chats are still bloating current history
- whether pinned threads were protected
- whether any dead project paths or weird `\\?\` paths remain
- whether active session weight dropped after cleanup

## Notes

- Pinned thread protection comes from `.codex-global-state.json` and its `pinned-thread-ids` list.
- The script treats giant old active threads as handoff candidates in the report, but it does not auto-summarize them.
- `apply` is intentionally conservative. If Codex is open, it will stop before changing the DB or session files.
