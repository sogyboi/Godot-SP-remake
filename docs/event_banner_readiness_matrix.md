# Event Banner Readiness Matrix

Last updated: 2026-06-10

Purpose: every banner visible to players must be clickable, truthful, and useful. Recovered OG banners that still need unavailable social/backend/event tracking stay in data as reference rows, but are hidden from the live carousel and event list.

## Readiness Rules

- **Live route**: banner opens the rich popup first, then exposes only implemented CTAs.
- **Preview-only**: banner is visible only if it provides useful card info and says the original reward/source is not rebuilt yet.
- **Hidden reference**: banner remains in `data/og_event_banner_list.json` with `live_enabled: false` and `disabled_reason`.
- **No dead promises**: live copy must not imply unavailable Facebook, invite, friend-code, boss-event, lucky-key, or unrecovered loot rewards.

## OG Banner Matrix

| OG order | ID | Player status | Popup contract | CTA/card behavior | Truthfulness note | Evidence |
|---:|---|---|---|---|---|---|
| 1 | `gold_discount` | Hidden reference | Not player-facing | None | Recovered sale art contains an expired May 22 timer; hide until a neutral Shop banner replacement exists | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 2 | `reward_event` | Hidden reference | Not player-facing | None | Boss reward event tables/tracking are not rebuilt | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 3 | `wild_saturn` | Live preview-only | Card preview popup | Card tiles `476`, `477` open card detail | Copy says Wild Saturn is a preview while the OG event reward source is rebuilt | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_wild_saturn_popup.png`; `event_banner_wild_saturn_card_detail.png` |
| 4 | `neptune_dream` | Live preview-only | Card preview popup | Card tiles `478`, `479` open card detail | Copy says Neptune in Dream is a preview while the OG event reward source is rebuilt | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_neptune_dream_popup.png`; `event_banner_neptune_dream_card_detail.png` |
| 5 | `hell_boss` | Live route | Hellgate entry banner | `HELLGATE` opens Hellgate | Copy says it opens rebuilt Hellgate, not a separate unrecovered boss-event backend | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_hell_boss_popup.png`; `event_banner_hell_boss_hellgate.png` |
| 6 | `sr_evolve` | Live route | Evolution guidance shortcut | `EVOLVE` opens Evolve | Copy points to previewing/performing available card evolutions | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_sr_evolve_popup.png`; `event_banner_sr_evolve_evolve.png` |
| 7 | `facebook_page` | Hidden reference | Not player-facing | None | External Facebook like/reward flow is not available in this build | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 8 | `invite_event` | Hidden reference | Not player-facing | None | Friend-invite backend rewards are not rebuilt yet | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 9 | `event_mission_1` | Hidden reference | Not player-facing | None | Lucky-key event mission tracking/rewards are not rebuilt yet | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 10 | `daily_enchant` | Live route | Enchant shortcut | `ENCHANT` opens Enchant | Copy says to use material cards and improve the party; it does not promise a separate daily-mission reward table | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_daily_enchant_popup.png`; `event_banner_daily_enchant_enchant.png` |
| 11 | `hellgate_loot` | Live route | Hellgate reward-route shortcut | `HELLGATE` opens Hellgate | Copy explicitly avoids promising unrecovered OG loot tables | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_hellgate_loot_popup.png`; `event_banner_hellgate_loot_hellgate.png` |
| 12 | `friend_code` | Hidden reference | Not player-facing | None | Friend-code rewards are not available as a live event banner yet | `live_enabled: false`; hidden-list assertions in `EVENT_BANNER_READINESS_SMOKE_OK` |
| 13 | `daily_event` | Live route | Attendance shortcut | `DAILY` opens the attendance calendar | Copy points to the implemented OG-style 10-day calendar | `EVENT_BANNER_READINESS_SMOKE_OK`; `event_banner_daily_event_popup.png`; `event_banner_daily_event_attendance.png` |

## Seasonal Proof Cases

| ID | Player status | Popup contract | CTA/card behavior | Truthfulness note | Evidence |
|---|---|---|---|---|---|
| `christmas_cards_december` | Live only during December | Christmas ANXO source popup | `SUMMON` opens the first Christmas card offer; `DAILY` opens December attendance; card tiles `703` and `704` open card detail | `703` is obtainable from December attendance/summon offers; `704` is shown as evolution preview, not as a direct reward | `EVENT_BANNER_READINESS_SMOKE_OK`; `SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK`; `artifacts/banner_cleanup_rich_popup/event_banner_christmas_popup.png`; `event_banner_christmas_summon_offer.png`; `event_banner_christmas_attendance.png`; `event_banner_christmas_card_detail_703.png` |
| `valentines_sr_cards` | Preview fixture only when preview mode/date allows it | Card preview fixture | Card ids `419`, `420`, `421`, `422` are retained for seasonal regression coverage | Kept as a data/test fixture, not a normal live June banner | `SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK` checks the fixture and banner asset |

## Implementation Surface

- Data source: `data/og_event_banner_list.json` keeps all recovered OG rows, with live/hidden metadata.
- Seasonal source: `data/event_banner_definitions.json` keeps Christmas and preview seasonal rows.
- UI path: `scripts/main_menu_ida_reconstruction.gd` normalizes OG and seasonal rows into the same rich popup and route model.
- Smoke coverage: `tools/event_banner_readiness_smoke.gd` loops every live OG banner and the Christmas proof case; `tools/seasonal_event_banner_contract_smoke.gd` checks the data contract, filtering, popup-first routing, and card-tile actions.
- Visual proof: `tools/event_banner_carousel_capture.gd` captures the live carousel, filtered event list, every live OG popup, route destinations, and Christmas source screens.

## Current Open Questions

- `reward_event`: rebuild only when boss-event reward tables and tracking exist locally.
- `invite_event` and `friend_code`: decide whether the future local substitute should use the rebuilt social/friends systems or stay hidden until backend parity exists.
- `event_mission_1`: needs a separate event-mission tracker before it can be truthful.
- `facebook_page`: should probably remain hidden permanently unless replaced with an offline community/info popup that does not promise rewards.
