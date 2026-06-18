# OG Video Knowledge System Goal

Last verified: 2026-06-13

This document defines what the Spirit Stones OG video knowledge system should
become. The operational command notes live in
`docs/video_knowledge_mining.md`; this file is the north-star and engineer
handoff spec.

The goal is not to collect a pile of interesting screenshots. The goal is to
turn OG videos into evidence-backed, searchable game knowledge that can guide
the remake.

## North Star

Build a local "ask the OG videos" system.

The system should take saved MP4s, frames, storyboards, crops, OCR hits, Hermes
vision runs, and QA passes, then produce durable facts that answer concrete
rebuild questions:

- What card did this reward or pull produce?
- What rank, level, stars, type, or faction was visible?
- What pack or source was opened?
- What did it cost, in which currency, and how many pulls happened?
- Was this a real completed pull, an offer-only screen, or a reward claim?
- What battle mechanics, UI screens, economy offers, timings, art, and text are
  visible in the original game?

Every useful fact should trace back to:

- source video id
- segment id
- timestamp or timestamp range
- evidence image, crop, storyboard, or clip path
- extractor agent or script
- raw response path when Hermes was used
- normalized fields
- QA status
- QA reason
- confidence

The system should make it easy to ask questions later without rerunning vision
models unless new evidence is needed.

## Current State

Warehouse:

```text
A:\SpiritStonesVideoKnowledge
```

Main repo-side tooling:

```text
tools\video_knowledge_miner.py
docs\video_knowledge_mining.md
```

Current warehouse status from `video_knowledge_miner.py status`:

```text
videos: 162
segments: 174
runs: 95
observations: 71
claims: 4
card_reward_events: 28
card_reward_rejections: 29
pull_attempt_events: 107
```

Current segment statuses:

```text
model_output_ready: 2
packet_ready: 27
queued: 79
reviewed_by_model: 66
```

Current pull reward join summary:

```text
4 attempts / 3 completed / 3 cards | Silberpaket unknown x1
3 attempts / 3 completed / 1 cards | Goldticket ticket x1
1 attempts / 1 completed / 0 cards | Goldticket ticket x13
```

The useful current data is real, but it is not yet enough for stable percentage
math. The next scaling work should keep separating numerator facts
(`card_reward_events`) from denominator facts (`pull_attempt_events`).

## Questions It Must Answer

### Card Rewards And Pulls

The system must answer:

- Which exact card appeared?
- What rank, level, stars, type, element, family, or faction were visible?
- Which source produced it: Goldpaket, Silberpaket, Platinpaket, Goldticket,
  daily/free pull, battle reward, chest, mission reward, event, or unknown?
- Was the result a completed pull/result screen, a claimed reward, a shop offer,
  a preview table, or a probability list?
- How many pulls happened: 1, 5, 10, 11, 13, or another visible count?
- What was the sample size for each source/currency/count bucket?
- Which cards and ranks came from each bucket?
- Which rows are accepted, needs-review, rejected, or quarantined?

### Economy

The system must answer:

- What packs, tickets, bundles, and shop offers existed?
- What did each offer cost?
- Which currencies were used: gold, hearts, gems, ticket, free, or unknown?
- Which screens are real purchases versus inventory/reward claims?
- Which offers had timers, limits, daily resets, event restrictions, or unlock
  conditions?
- Which economy facts are visible enough to use in balance work?

### Battles

The system must answer:

- What battle mode or mission is shown?
- Which enemy team, boss, monster, or stage is visible?
- What board state is visible?
- What block types, special blocks, locks, chains, hazards, or gimmicks appear?
- What skills, damage, healing, status effects, counters, or combo rules are
  visible?
- What reward payoff appears after the battle?
- Which clips are best for reconstructing combat timing and UI feedback?

### UI, Art, Text, And Timing

The system must answer:

- Which screens, dialogs, overlays, menus, and popups existed?
- What labels, German text, icons, buttons, numbers, tabs, and badges are
  readable?
- Which assets or layouts are strong references for the remake?
- What animations, transitions, reveal timing, or sound-synced beats are visible?
- Which references are high-confidence enough to drive implementation?

## Data Products

The system should keep raw evidence, extracted facts, normalized ledgers, and
reports separate.

### Source Registry

Tracks the original videos:

- video id
- path
- duration
- source collection
- tags
- known OCR terms or search hits
- ingestion date

### Segments

Tracks useful time ranges inside videos:

- segment id
- video id
- timestamp range
- lane or route classification
- packet path
- storyboard path
- clip path
- crop sheet paths
- status

### Evidence Assets

Evidence assets should stay in the warehouse, not the repo:

- extracted frames
- storyboards
- focused card crops
- board/window crops
- short clips
- OCR snapshots
- packet prompts
- raw Hermes outputs

### Current Ledgers

Current durable ledgers:

- `card_reward_events`
- `card_reward_rejections`
- `pull_attempt_events`
- `observations`
- `claims`
- `pull_reward_join`

Stable user-facing exports and reports:

```text
A:\SpiritStonesVideoKnowledge\exports\pull_attempts.csv
A:\SpiritStonesVideoKnowledge\exports\card_rewards.csv
A:\SpiritStonesVideoKnowledge\exports\pull_reward_join.csv
A:\SpiritStonesVideoKnowledge\review\pull_attempt_qa.md
A:\SpiritStonesVideoKnowledge\review\pull_reward_summary.md
```

### Future Ledgers

Future ledgers should follow the same evidence-first pattern:

- `battle_events`
- `battle_reward_events`
- `economy_offer_events`
- `shop_inventory_snapshots`
- `mission_reward_events`
- `ui_screen_refs`
- `block_mechanic_events`
- `animation_timing_refs`
- `audio_timing_refs`

Every future ledger row should include enough evidence fields to let another
person inspect the original proof without trusting the extractor blindly.

## Agent Workflow

Hermes should work as a structured research assistant, not as a free-form
summarizer.

Pipeline:

```text
Scout -> Route -> Packet -> Extract -> QA -> Normalize -> Link -> Report
```

### Scout

Scout agents or scripts find likely clips from OCR terms, filenames, existing
segments, prior observations, or targeted searches.

Example seed lanes:

- card pulls: `Goldpaket`, `Silberpaket`, `Platinpaket`, `Goldticket`,
  `Karte wird beschworen`, `GRATIS`
- economy: `Kaufen`, `Herzen`, `Edelstein`, `Ticket`, `%`, `Chance`
- battle: `Schlacht`, `BOSS STAGE`, `COMBO`, `Schwach`, victory/defeat text
- UI: menu labels, popup titles, tab names, event names

### Route

The router classifies each segment into a lane before Hermes extraction:

- card_pull
- card_reward
- reward_claim
- shop_economy
- battle
- ui_reference
- text_reference
- unknown

Routing should also decide whether to prepare full storyboards, focused card
crops, board crops, shop-window crops, or short clips.

### Extract

Extractor agents must produce structured JSON only. They should report
observable facts, not guesses.

For card and pull work, extractor output must preserve:

- source type exactly as visible
- normalized source type when obvious
- cost amount and currency
- pull count
- completed versus offer-only state
- visible result cards
- card rank and stars
- confidence
- evidence frame/crop references

### QA

QA agents mark each row:

- `accepted`
- `needs_review`
- `rejected`
- `quarantined`

QA must explain the reason. A row should be quarantined when it would poison
denominator math or rate reporting.

Common quarantine cases:

- reward claims being mistaken for pulls
- shop offers being counted as completed pulls
- probability tables being mistaken for result cards
- inventory screens being mistaken for newly received rewards
- OCR-only claims with no visible result evidence

### Normalize

Normalization converts messy visible or agent-written labels into stable fields.

Examples:

- `Karte` is not a source; normalize to a real pack only when evidence supports
  it.
- `Ziehen` is an action, not a source type.
- `WEIN` is likely reward leakage unless the evidence proves otherwise.
- `5 Karten`, `10 Karten`, `11 Karten`, and similar labels become numeric
  pull counts.
- `Goldticket + gems` needs review unless the evidence clearly shows both.

### Link

The linker joins completed pull attempts to accepted card reward rows.

Rules:

- Only completed pulls can join to result cards for rate math.
- Offer-only screens do not count as denominator rows.
- Reward claims do not count as pull attempts.
- Same-segment cards should not be blindly linked if they are from a table,
  preview, inventory, or unrelated reward.
- Strong `result_card_refs` can seed card extraction, but should not be promoted
  without QA.

### Report

Reports must always show:

- sample size
- accepted row count
- needs-review count
- rejected or quarantined count
- linked card count
- rank distribution
- top visible cards
- evidence paths
- known gaps

## Commands And Interfaces

Current command family:

```powershell
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge status
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge search "Goldpaket"
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge show-video 2CD2BfIOQH0
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge route-segments --top 24 --prepare-cards
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge card-rewards
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge pull-attempts
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge qa-pull-attempts --apply
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge pull-rate-summary --link
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge export-card-rewards
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge export-pull-attempts
```

Target future commands. These are goals, not current promises:

```powershell
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge ask "What cards came from Goldticket pulls?"
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge rate-report --source Goldticket
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge completed-pull-candidates --top 30
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge agent-batch --lane card_pull --agents 3
python tools\video_knowledge_miner.py --warehouse A:\SpiritStonesVideoKnowledge promote-card-refs --qa accepted
```

The future `ask` command should return answer text plus citations to segment
ids, timestamps, exports, report rows, and evidence files. It should prefer
accepted ledger facts, disclose needs-review facts separately, and never mix
offer-only rows into completed-pull percentages.

## Roadmap

### Phase 1: Stabilize Card And Pull Math

Primary goal: turn the current card/pull work into trustworthy percentage
inputs.

Work:

- keep `pull_attempt_events` QA fields current
- quarantine bad denominator rows
- normalize source, currency, cost, and pull count fields
- run card extraction on completed-pull candidates
- QA card result rows
- link completed pulls to accepted card reward events
- export pull/card/join reports after every batch

Done when:

- Goldticket, Goldpaket, Silberpaket, and Platinpaket reports separate offers,
  claims, completed pulls, and cards
- reports show sample size and uncertainty
- every accepted card result has visible evidence

### Phase 2: Scale Targeted Hermes Batches

Primary goal: increase volume without letting noisy rows contaminate the data.

Work:

- use scout/router commands to choose the top 20-30 candidates per batch
- run two extractor Hermes agents and one QA Hermes agent by default
- track model usage before and after large batches
- retry non-JSON clips with more patient settings
- review QA reports before promoting facts

Done when:

- batches can run repeatedly with predictable outputs
- non-JSON failures are rare and repairable
- QA catches false positives before exports are trusted

### Phase 3: Add Battle Knowledge

Primary goal: make battle videos searchable by mechanics and outcomes.

Work:

- add battle segment routing
- prepare board crops and short combat clips
- define `battle_events`
- extract enemies, board state, blocks, skills, damage, healing, statuses,
  victory/defeat, and rewards
- summarize mechanics with evidence links

Done when:

- a battle question can be answered with segment evidence
- special blocks and combat events can be searched across videos

### Phase 4: Add Economy And UI Knowledge

Primary goal: turn shop, menu, offer, event, and UI footage into structured
reference data.

Work:

- add economy offer and shop inventory ledgers
- add UI screen reference ledgers
- extract readable text, buttons, badges, timers, limits, and costs
- connect UI references to remake implementation tasks

Done when:

- economy and UI facts can be cited from videos
- visual reference searches return useful storyboards/crops instead of only raw
  filenames

### Phase 5: Ask Interface And Review Dashboard

Primary goal: make the warehouse comfortable to query.

Work:

- implement the future `ask` command
- add rate reports with denominator/numerator safeguards
- add candidate and QA dashboards or Markdown reports
- keep raw evidence one click or one path away from every answer

Done when:

- a person can ask a natural project question and get a cited answer
- unanswered questions produce candidate clips to inspect next

## Acceptance Scenarios

The system is succeeding when it can answer these questions clearly:

- How many completed Goldticket pulls do we have, and what cards/ranks came out?
- Which rows are offer-only and must not count in denominator math?
- What evidence proves this card reward result?
- Which clips should Hermes inspect next for card, economy, and battle data?
- What data is trusted, what is quarantined, and what still needs review?
- How do we scale from card pulls into battle, economy, and UI knowledge?
- Which OG video references should drive a specific remake task?

Each answer should include:

- direct result
- sample size
- caveats
- QA status
- evidence paths
- next best action if the answer is incomplete

## Operating Rules

- Keep the large warehouse on `A:\SpiritStonesVideoKnowledge`.
- Keep repo docs and tools small enough to commit and review.
- Do not store API keys, tokens, webhook URLs, or other secrets in docs, logs,
  prompts, exports, or Signet memories.
- Preserve raw Hermes outputs even when rows are rejected.
- Never let offer-only, claim-only, preview-table, or probability-table rows
  count as completed pulls.
- Prefer evidence crops and structured ledgers over chat-only conclusions.
- Write useful batch outcomes into durable docs or reports so future work can
  resume without reconstructing context from memory.
