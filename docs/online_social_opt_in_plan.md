# Online Social Friends Opt-In Plan

## Goal

Add real online friends, invites, hearts, and helper snapshots while keeping Spirit Stone Remake offline by default.

The game must not contact the social backend unless the player explicitly enables online social features from the `ONLINE` tab.

## Current Implementation

- Backend: Cloudflare Workers + D1.
- Worker folder: `cloudflare/social-worker`.
- Worker URL: `https://spirit-stone-social-api.kylepersling.workers.dev`.
- D1 database: `spirit-stone-social`.
- D1 binding: `DB`.
- Tables: `players`, `friend_invites`, `friendships`, `heart_ledger`.
- Godot owner: `scripts/game_state.gd`.
- UI owner: `scripts/social_friends_scene.gd`.

Implemented backend capabilities:

- Register player and create online friend code.
- Fetch social snapshot.
- Update display name, level, and allowlisted helper snapshot.
- Send friend invite by typed friend code.
- Accept or deny invite.
- Remove friend.
- Send one heart or send all hearts.
- Claim received heart gifts.
- Delete/deactivate an authenticated account.
- Seed a system starter friend profile: `Sogy` / `SS-SOGY01`.
- Optionally attach Sogy during account creation and add Sogy later with `POST /v1/friends/add-starter`.

Implemented game capabilities:

- `FRIENDS` remains local/offline.
- `ONLINE` owns consent, optional Sogy starter friend, registration, link/transfer, online code, typed invite, compact request rows, online friend rows, hearts/gifts, auto-refresh, manual refresh/retry, delete, and disable.
- Online state is exposed through `get_social_online_snapshot()`.
- New opt-ins default auto-refresh on; existing saves missing the field default off.
- Online mutations use separate `GameState` methods such as `invite_social_online_friend()` and `send_social_online_heart()`.
- The scene dispatches online actions and rerenders from cached online state when `social_online_state_changed` fires.
- Account reset must confirm deletion of the linked online profile before clearing local save/auth/cache.

## Privacy Rule

Online social is opt-in only.

Default behavior:

- No backend request on boot.
- No backend request when opening Social before opt-in.
- No backend request from `get_social_friends_snapshot()`.
- No online account or online friend code is created.
- Existing offline/local social data still renders in `FRIENDS`.

Online behavior begins only after the player confirms `ENABLE ONLINE` from the `ONLINE` tab. After opt-in, opening the `ONLINE` tab can automatically call the read-only server snapshot when auto-refresh is enabled and cached data is stale.

## Player-Facing Consent Copy

Current short copy:

```text
Online Friends is optional
Create an online friend code so other players can add you.
Shared: display name, level, helper card, friend relationships, invites, and hearts.
```

Buttons:

- `ENABLE ONLINE`
- `NOT NOW`

Starter friend option:

- `Add Sogy as a starter friend` defaults on before account creation.
- If enabled, registration asks the backend to attach `SS-SOGY01` as the first online friend.
- The player can uncheck it before enabling online mode or remove Sogy later like any online friend.

Auto-refresh option:

- `Auto refresh when Online opens` defaults on for new opt-ins.
- Existing online-enabled saves that do not already have the field default off.
- Auto-refresh only calls the read-only social snapshot endpoint when cached data is older than 5 minutes.
- Auto-refresh never sends hearts, claims gifts, sends invites, accepts requests, removes friends, syncs profile, deletes accounts, or changes starter-friend state.

## In-Game Menu Shape

The Social screen has a top tab bar:

- `FRIENDS`
- `ONLINE`

Removed legacy top tabs:

- `BOARD`
- `INVITE`
- `CODE`

Pre-opt-in `ONLINE` tab:

- Summary chips: `Offline Mode`, `No account`, `No network`.
- Consent panel with the small set of online-shared fields.
- Checked auto-refresh option.
- Checked Sogy starter-friend option.
- Buttons: `ENABLE ONLINE`, `NOT NOW`.
- Inactive preview panels for online friend code, add friend, invites, online friends, and heart gifts.

Enabled `ONLINE` tab:

- Compact connection card with player-facing state, last sync, counts, Auto Refresh, and `REFRESH`/`RETRY`.
- One `ONLINE FRIEND CODE` panel with `COPY`; the small header code box is hidden on the Online tab.
- Friend-code text input with `SEND INVITE`.
- Compact request panel: incoming invite rows with `ACCEPT` and `DENY`, outgoing invite rows shown as `PENDING`.
- Online friend rows appear only when the list is non-empty, with portrait, level, force, coarse last-seen, `HEART`/`SENT`, `INFO`, and `REMOVE`.
- Heart card appears only when useful. Primary action is `SEND ALL HEARTS`; secondary action is `CLAIM GIFTS`.
- Collapsed `ADVANCED` area holds `CREATE TRANSFER CODE`, `SYNC PROFILE`, optional `ADD SOGY`, `DELETE ONLINE PROFILE`, and `DISABLE ONLINE`.

## GameState API

Online-specific API:

```gdscript
signal social_online_state_changed

func get_social_online_snapshot() -> Dictionary
func enable_social_online(add_starter_friend := true, auto_refresh_enabled := true) -> Dictionary
func create_new_social_online_profile(add_starter_friend := true, auto_refresh_enabled := true) -> Dictionary
func set_social_online_auto_refresh_enabled(enabled: bool) -> Dictionary
func maybe_refresh_social_online_on_tab_open() -> Dictionary
func add_social_online_starter_friend() -> Dictionary
func refresh_social_online_friends(force := false) -> Dictionary
func invite_social_online_friend(friend_code: String) -> Dictionary
func accept_social_online_invite(friend_code: String) -> Dictionary
func deny_social_online_invite(friend_code: String) -> Dictionary
func remove_social_online_friend(friend_code: String) -> Dictionary
func send_social_online_heart(friend_code: String) -> Dictionary
func send_all_social_online_hearts() -> Dictionary
func claim_social_online_heart_gifts() -> Dictionary
func create_social_online_transfer_code() -> Dictionary
func link_social_online_transfer_code(code: String) -> Dictionary
func delete_social_online_profile() -> Dictionary
func sync_social_online_profile(force := false) -> Dictionary
func disable_social_online(clear_cache := false) -> Dictionary
func reset_session_from_seed_and_delete_online() -> Dictionary
```

Important boundary:

- Local/offline methods keep mutating only local social state.
- Online methods mutate only online cache/profile metadata, except claimed online heart gifts grant local `friend_point`.
- Online rows are not merged into local `_state["friends"]`, `social_friends_state`, local heart ledgers, local friend counts, or BossRaid helper rows.

## Data And Storage

Safe metadata stored in `player_profile`:

```gdscript
"online_social_enabled": false,
"online_social_consent_version": 0,
"online_social_consent_at_unix": 0,
"online_social_friend_code": "",
"online_social_last_sync_unix": 0,
"online_social_last_status": "offline",
"online_social_cache_schema_version": 2,
"online_social_auto_refresh_enabled": false,
```

Local-only files:

- Auth token: `user://online_social_auth.json`.
- Cached online snapshot: `user://online_social_cache.json`.

Normal save snapshots and exports must not include:

- Auth tokens.
- Authorization headers.
- Token hashes.
- Online cache files.
- Online friend graph rows.
- Heart gift messages.
- Backend player IDs.
- Request or response bodies.

The Worker URL is public config, not a secret.

## Worker Social State Schema 2

The shipped `/v1/social/snapshot` payload is schema 2 and returns the main data as `social_state`. The earlier v1 `snapshot` shape was local-only development work and is not kept as a public response alias. Godot still tolerates `{ snapshot: ... }` locally while developing.

Required top-level shape:

```json
{
  "ok": true,
  "social_state": {
    "schema_version": 2,
    "status": {"state": "online", "code": "snapshot_refreshed", "message": "Snapshot refreshed."},
    "player": {},
    "counts": {},
    "requests": {"incoming": [], "outgoing": []},
    "friends": [],
    "hearts": {},
    "starter_friend": {"available": true, "row": {}}
  }
}
```

The server returns stable status/error codes. Godot maps them to player-facing text such as `Online`, `Syncing`, `Sync failed`, `Invalid code`, `Already friends`, and `Server unavailable`.

## Helper Snapshot Allowlist

The client and Worker use a narrow helper snapshot shape:

```gdscript
{
	"schema_version": 1,
	"leader_card_catalog_id": 123,
	"slot_catalog_ids": [123, 456],
	"helper_force_bucket": 1200,
	"helper_name": "Player",
	"guild_name": "Guild",
	"avatar_key": "",
	"updated_at_unix": 1770000000,
}
```

Rules:

- `slot_catalog_ids` is capped to 4.
- `helper_force_bucket` is coarse.
- `helper_name` and `guild_name` are optional short strings.
- `avatar_key` is a short allowlisted client avatar key used for system/profile portraits such as Sogy.
- Full party, inventory, save file, card collection, currencies, device files, email, and payment data are never uploaded.

## Backend Hardening

Implemented:

- Request body size cap before JSON parsing.
- Helper snapshot byte cap.
- Server-side helper snapshot allowlist.
- Generic friend-code lookup error for invite attempts.
- Public player responses omit backend player IDs.
- Friend rows use coarse last-seen labels.
- Authenticated delete endpoint with friend-code confirmation.

Still recommended before public testing:

- Rate limits for register, invalid auth, invite, hearts, transfer, delete, and starter-friend attempts.
- More detailed abuse logging that never stores secrets or raw auth headers.
- Optional account deletion button in-game after the endpoint has UI copy and confirmation flow.

## Save System Impact

This does not require a large save-system rewrite.

The save schema moved to the next version for online opt-in metadata. The sensitive parts are deliberately outside normal save export:

- `player_profile` stores only the opt-in metadata listed above.
- `user://online_social_auth.json` stores the auth token.
- `user://online_social_cache.json` stores the online cache.
- `social_friends_state` remains the local/offline social state.

## Test Coverage

Targeted smokes cover:

- `FRIENDS` and `ONLINE` tabs exist.
- Startup opens `FRIENDS`.
- Legacy `BOARD`, `INVITE`, and `CODE` tabs stay absent.
- Switching to `ONLINE` hides local friend rows/actions.
- Switching back preserves local friend behavior.
- Opening `ONLINE` before consent uses inactive preview panels.
- Opening `ONLINE` after opt-in can auto-refresh stale cached data without mutating the friend graph.
- Auto-refresh can be toggled locally and is visible in snapshots.
- Enabling online stores auth outside exported save data.
- Save snapshots omit auth token keys and online friend graph cache.
- Failed online mutation does not change local friend points, ledgers, or rows.
- Online cache changes emit `social_online_state_changed` and not `social_state_changed`.
- Mocked online flow covers register with Sogy starter friend, transfer create/claim, invite, accept, deny, remove, send heart, send all, claim gifts, delete, reset blocking, and disable.
- Worker live and DB smokes assert schema 2 `social_state`, grouped requests, friend rows, heart counts, and status/error codes.
- Visual capture covers Online consent, enabled/useful-hearts, outgoing request, cached error, and empty states.
- BossRaid helper rows remain local-only after online refresh.

## Follow-Up

- Keep online helper/BossRaid integration out of this milestone.
- Decide whether online friends can become BossRaid helpers in a later explicit task.
- Consider a stronger blocking warning if account reset cannot confirm backend deletion because the device is offline.
