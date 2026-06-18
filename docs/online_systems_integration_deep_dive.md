# Online Systems Integration Deep Dive

## Summary

The project already has the right foundation for online systems: opt-in Online Friends and Hearts backed by Cloudflare Workers + D1, with auth and cache stored outside normal save exports. The best next step is to keep expanding async online features from that foundation instead of jumping into realtime multiplayer.

Most useful online features for this game do not need peer-to-peer networking or a dedicated always-on game server. Worker + D1 is enough for friend profiles, hearts, activity feeds, rankings, events, async PvP, guild membership, shared boss seasons, and live-ops configuration.

## Current Foundation

- `GameState` owns online client behavior, auth sidecar storage, online cache storage, friend actions, transfer codes, profile sync, delete, and heart claims.
- `SocialFriendsScene` already separates local `FRIENDS` from opt-in `ONLINE`.
- The Cloudflare Worker already exposes version, registration, social snapshot, invites, hearts, starter friend, transfer, delete, and maintenance endpoints.
- Online social data is intentionally not merged into local friends, local heart ledgers, or BossRaid helper rows.
- Helper snapshots are already allowlisted, which is the correct pattern for every future online feature.

## Best Integration Points

### 1. Online Profile Cards

Give every online player a public profile card with safe metadata:

- display name
- friend code
- avatar / profile picture key
- account level
- leader card
- helper card slots
- helper force bucket
- guild name if consented
- badges or tester titles
- coarse last-seen label

This should reuse the current helper snapshot allowlist pattern. Do not upload full inventory, save data, auth tokens, exact timestamps, backend IDs, or raw request data.

### 2. Friend Activity Feed

Add an async online feed inside the Online tab or Notice menu:

- friend sent a heart
- friend accepted invite
- friend changed helper
- friend reached a level milestone
- friend cleared an event
- guild member returned from explorer

This gives the game an online feel without live chat or realtime sessions.

### 3. Online Hearts V2

Expand the current online heart system:

- daily send caps
- claim history
- streak rewards
- friend point bonus windows
- limited event hearts
- "send all" cooldown display

This is a safe expansion because the backend already has heart ledger support.

### 4. Online BossRaid Helpers

Current BossRaid helper selection is local-only by design. A future online pass could add a separate `Online Helpers` list using online friends' cached helper snapshots.

Important boundary: online friends should not silently enter the existing local helper pool. The UI should make it clear when the helper came from online.

### 5. Async Battle Mode / PvP

This is one of the strongest fits for the current game. Players can upload a defense/team snapshot, then other players fight that snapshot asynchronously.

Possible features:

- real player rival list
- weekly rankings
- season rewards
- defense team setup
- friend challenges
- replay summaries
- rank brackets

This avoids realtime networking while still feeling like multiplayer.

### 6. Server-Backed WorldBoss And Raid Seasons

WorldBoss and Raid are natural server systems:

- shared boss HP
- server-owned event windows
- attempt tracking
- damage rankings
- result periods
- reward claims
- boss rotations

This is high-impact but higher risk because it touches rewards and rankings. It should come after basic online profile, activity, and async PvP systems are stable.

### 7. Real Guilds

The project already has strong local guild scaffolding. Online guilds could add:

- create guild
- join guild
- guild search
- member list
- guild notices
- attendance
- donations
- explorer dispatches
- guild war seasons
- guild rankings

This is probably the largest social feature. It should be built in phases instead of all at once.

### 8. Server-Configured Notices And Events

The Notice/update flow already exists, so Cloudflare can eventually drive:

- live notices
- event banners
- attendance calendars
- rotating rewards
- server message of the day
- maintenance messages
- tester announcements

This is useful because it lets the game change small online-facing content without shipping a new APK or EXE.

### 9. Explicit Cloud Backup And Restore

Cloud backup is useful for moving devices, but it needs separate consent from Online Friends.

Recommended rule: online friends never upload the full save automatically. Add a clearly labeled `Back Up Progress Online` flow later, with a matching `Restore Progress` flow.

### 10. Reward Codes And Campaign Gifts

Add server-issued rewards for:

- Discord events
- tester gifts
- apology gifts
- seasonal codes
- limited campaigns
- starter packs

The backend should issue one-time claim IDs so rewards cannot be claimed twice.

### 11. Shareable Friend Links And QR Codes

The Worker can render a small public friend-code page:

- player name
- avatar
- friend code
- "add this player in game"

This would be great for Discord. QR codes could be added later for mobile players.

### 12. Community Goals

Creative non-OG idea: global community events that aggregate safe counters:

- send 5,000 hearts this weekend
- defeat a community boss
- clear 1,000 quests
- collect event stones together
- unlock a global reward tier

This is a strong fit for a Discord group because everyone can participate without needing realtime play.

### 13. Daily Seeded Challenge

Creative non-OG idea: every player gets the same daily challenge seed:

- same enemy setup
- same boss modifier
- same score rules
- optional leaderboard

This creates shared conversation and competition without needing live multiplayer.

### 14. Ghost Battles Or Replay Summaries

Later creative idea: upload a small battle summary or "ghost" for friends to challenge.

This should only store a minimal replay digest, not raw personal save data.

### 15. Trading And Live Chat

These should wait.

Card trading risks dupes, economy damage, and support problems. Live chat creates moderation problems. If messaging is needed later, start with preset phrases, stickers, or system messages.

## Recommended Build Order

### Phase 1: Safe Online Extensions

- public profile cards
- richer online friend rows
- online activity feed
- server-configured notices and events
- community goal prototype

### Phase 2: Social Gameplay

- online BossRaid helpers
- async Battle Mode player snapshots
- friend challenges
- weekly rankings

### Phase 3: Larger Live Systems

- server-backed WorldBoss and Raid seasons
- real guild membership
- guild war seasons
- explicit cloud backup and restore

### Avoid For Now

- realtime co-op
- peer-to-peer multiplayer
- unrestricted card trading
- live player chat
- automatic full-save uploads
- server-authoritative full economy

## Data Model Ideas

Useful backend tables or modules:

- `public_profiles`
- `social_events`
- `leaderboard_seasons`
- `battle_snapshots`
- `battle_results`
- `worldboss_seasons`
- `worldboss_participation`
- `guilds`
- `guild_members`
- `guild_logs`
- `guild_war_seasons`
- `event_config`
- `reward_claims`
- `community_goals`

## Privacy And Consent Rules

- Keep online features opt-in.
- Split consent by feature when the feature becomes more sensitive.
- Online Friends consent should not imply Cloud Backup consent.
- Upload only allowlisted profile/helper data.
- Do not expose backend player IDs publicly.
- Use coarse last-seen labels instead of exact timestamps.
- Keep auth tokens and online cache out of normal save exports.
- Do not make backend calls on boot unless the player has explicitly enabled an online feature that needs background sync.

## Strong Recommendation

The best next online feature set is:

1. Online profile cards.
2. Friend activity feed.
3. Server-configured notices/events.
4. Community goals.
5. Online BossRaid helper opt-in.

That set builds directly on the systems already in the project, gives the Discord community something to use, and avoids the high-risk parts of realtime multiplayer.
