# Online Social Backend Maintenance

This backend uses normal request-time repair plus one Cloudflare Cron Trigger. Queues are intentionally not part of this pass; the current scale only needs small periodic cleanup and self-healing when players touch the API.

## Scheduled Maintenance

The Worker has a `scheduled()` handler and `wrangler.toml` runs it hourly at minute 17 UTC:

```toml
[triggers]
crons = ["17 * * * *"]
```

Each run:

- Ensures the Sogy starter account exists as `SS-SOGY01`.
- Repairs Sogy display name, level, max friend count, and helper/avatar metadata if they drift.
- Expires transfer codes whose 15-minute window passed.
- Deletes expired rate-limit rows.
- Deletes old deleted-token tombstones.
- Cancels pending invites older than 30 days.
- Deletes maintenance run records older than 60 days.
- Inserts one `maintenance_runs` row with a compact JSON summary.

Cloudflare Cron Triggers run in UTC and are managed from Wrangler config for this Worker. Reference: <https://developers.cloudflare.com/workers/configuration/cron-triggers/>

## Request-Time Repair

The Worker also self-heals the starter account during normal player traffic:

- Registering with starter-friend enabled recreates/repairs Sogy before linking.
- Calling `POST /v1/friends/add-starter` recreates/repairs Sogy.
- Opening authenticated `/v1/social/snapshot` recreates/repairs Sogy before returning starter preview data.
- Any friend-code request for `SS-SOGY01` recreates/repairs Sogy before lookup.

That means a missing Sogy row should not require manual D1 edits.

## Social State Contract

Authenticated snapshot and mutation responses return schema 2 as `social_state`. The Worker does not return a legacy top-level `snapshot` alias because the earlier shape was not shipped publicly.

The stable top-level contract includes:

- `schema_version: 2`
- `status` with server/action code metadata
- `player`
- `counts`
- `requests.incoming` and `requests.outgoing`
- `friends`
- `hearts`
- `starter_friend`

Godot maps those status/error codes to player-facing UI states and keeps cached content visible when a refresh fails.

## Deploy Command

Run the one-command deploy from the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\deploy_social_backend.ps1
```

The script performs:

1. Worker dry-run.
2. Remote D1 migrations.
3. Worker deploy.
4. Live API smoke.
5. DB safety smoke.
6. Version/schema printout.

Use `-SkipSmoke` only for emergency redeploys where the API or database is already known to be healthy.

## Safety Checks

From `cloudflare/social-worker`:

```powershell
npm run smoke:db
```

The DB safety smoke checks:

- Required tables exist: `players`, `friendships`, `friend_invites`, `heart_ledger`, `account_transfer_codes`, `rate_limit_buckets`, `deleted_auth_tokens`, and `maintenance_runs`.
- Sogy exists and has `avatar_key = "sogy"` in the helper snapshot.
- `/v1/version` reports the expected DB schema and social snapshot schema 2.
- Live register, add-starter, and invite flows still work.

Override inputs when needed:

```powershell
$env:SOCIAL_WORKER_URL = "https://your-worker.example"
$env:SOCIAL_DB_NAME = "spirit-stone-social"
$env:EXPECTED_DB_SCHEMA_VERSION = "4"
npm run smoke:db
```

## D1 Recovery Procedure

D1 Time Travel is the "oh no" path. Cloudflare documents point-in-time recovery using `wrangler d1 time-travel info` and `wrangler d1 time-travel restore`; production storage supports restore windows based on the plan. Reference: <https://developers.cloudflare.com/d1/reference/time-travel/>

Before restoring:

1. Stop deploys and avoid running ad-hoc write queries.
2. Record the current Worker version:

```powershell
Invoke-RestMethod https://spirit-stone-social-api.kylepersling.workers.dev/v1/version
```

3. Record current D1 info and a current bookmark:

```powershell
cd .\cloudflare\social-worker
npx wrangler d1 info spirit-stone-social --json
npx wrangler d1 time-travel info spirit-stone-social
```

4. Pick a restore target before the bad migration/delete/update. You can use a timestamp or a bookmark:

```powershell
npx wrangler d1 time-travel info spirit-stone-social --timestamp "2026-05-22T20:00:00Z"
npx wrangler d1 time-travel restore spirit-stone-social --bookmark "<bookmark>"
```

5. Save the restore output. Cloudflare returns a bookmark that can be used to undo the restore.
6. Run:

```powershell
npm run smoke:db
npm run smoke:live
```

7. If the restore target was wrong, use the bookmark from step 5 to restore back.

Wrangler D1 command reference: <https://developers.cloudflare.com/workers/wrangler/commands/d1/>
