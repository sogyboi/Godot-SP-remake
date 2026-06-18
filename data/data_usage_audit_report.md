# Data File Usage Audit Report
Generated: analysis of all JSON files in data/ directory
Methodology: For each JSON file, checked if its path is referenced as a const string in any .gd script, and checked internal field usage.

---

## 1. menu_seed_data.json
**STATUS: USED**
- Path referenced: game_state.gd line 25 (SEED_DATA_PATH)
- Fields loaded: "player_profile" (all sub-fields: level, exp, exp_to_next, gold, username, gems, daily_key, daily_key_cap, daily_key_last_reset_stamp, equipment_current, equipment_max, profile_setup_complete), "owned_cards" (all sub-fields: id, asset_id, name, name_csv, type, class, color, type_colors, cost, rarity, stars, level, max_level, upgrade, max_upgrade, atk, hp, max_atk, max_hp, price, sell_price, enhance_price, card_art_path, sprite_path, art_path, unit_path, upgrade_to_id), "starting_party" (list of card IDs)
- game_state.gd fields accessed: "active_party"/"starting_party", "owned_cards", then each card's sub-fields are iterated
- NOTE: "player_profile" fields like "equipment_current"/"equipment_max" are seed defaults; the profile is then expanded with runtime fields

---

## 2. layout_mover_overrides.json
**STATUS: USED**
- Path referenced: layout_mover_core.gd line 6 (PRIMARY_OVERRIDE_PATH)
- Fields: "scenes" (keyed by scene path), "updated_unix", "version"
- Each scene entry contains node_path-keyed dictionaries with fields: action, anchors, class, custom_minimum_size, mouse_filter, node_name, node_path, position, runtime_generated, scale, scene_owned, scene_path, size, updated_unix, z_index
- These are consumed by the layout_mover addon during runtime

---

## 3. recovered_battle_skill_keys.json
**STATUS: USED**
- Path referenced: game_state.gd line 38 (RECOVERED_BATTLE_SKILL_KEY_DATA_PATH)
- Fields: "source", "card_battle_skill_keys" (map of card_id to battle_skill_key)
- game_state.gd uses this to map card IDs to their OG battle skill keys

---

## 4. battle_skill_new_normalized.json
**STATUS: USED**
- Path referenced: game_state.gd line 43, build_battle_skill_new_normalized.gd line 3, battle_skill_normalization_smoke.gd line 4
- Fields per entry: "condition", "desc_key", "key", "name_key", "para", "para2", "popup_desc_key", "pos", "source_index", "turns"
- All 10 fields per entry are consumed by the battle skill system

---

## 5. equipment_manifest.json
**STATUS: USED**
- Path referenced: battle_end_chest_reward_reveal.gd line 6, items_catalog.gd line 4
- Top-level: "items" array. Per item: "item_id", "name", "description", "grade", "class", "stats" (atk, hp, price), "sprite" (sprite_index, texture_index, texture_name, x, y, w, h)
- All fields consumed by the equipment/items system

---

## 6. card_asset_map.json
**STATUS: USED**
- Path referenced: card_catalog.gd line 6 (ASSET_MAP_PATH)
- Top-level fields: "notes" (documentation only), "assets_by_name" (functional map of card name -> asset ID)
- "assets_by_name" is loaded via card_catalog.gd line 1065: parsed.get("assets_by_name", {})
- The "notes" field is unused by code (documentation only)

---

## 7. ui_sprite_manifest.json
**STATUS: UNUSED / ARCHIVAL ONLY**
- Path referenced: NO .gd script references this file by path or name
- Content: 61,453 lines, ~1.4MB. Contains sprite sheet atlas data with entries keyed by names like "battle_ui_01.png_0", "battle_effect_01.png_7"
- Each entry has fields: "source", "texture", "x", "y", "w", "h", "rotated"
- No .gd or .tscn file references "ui_sprite_manifest" or any of the sprite keys like "battle_ui_01.png"
- WARNING: This is raw OG game sprite atlas data that appears to be unmapped to any runtime system. Likely a reference/archival file left for documentation that no code reads.

---

## 8. battle_mode_config.json
**STATUS: USED**
- Path referenced: game_state.gd line 45 (BATTLE_MODE_CONFIG_PATH), economy_balance.gd line 116
- Top-level sections:
  - "season": fields "rival_count", "legacy_rival_limit", "recent_log_limit", "sim_tick_seconds", "max_catchup_ticks", "win_score", "loss_score", "nemesis_bonus", "base_rating", "wine_cost", "match_coin_reward", "pending_forfeit_seconds" - ALL used by game_state.gd battle mode functions
  - "names": "prefixes", "suffixes", "titles" - Used for rival name generation
  - "archetypes": "id", "title", "mood", "description", "activity", "skill", "roster_colors" - Used for rival archetype generation
- All fields appear to be consumed

---

## 9. og_card_probability_fields.json
**STATUS: USED**
- Path referenced: card_catalog.gd line 5 (OG_CARD_PROBABILITY_PATH)
- Top-level: "schema", "source_file", "source_sha256", "expected_source_sha256", "raw_count", "joined_remake_count", "missing_from_remake", "fields", "ranges", "cards_by_id"
- "schema" checked by smoke test (og_card_probability_fields_smoke.gd line 95)
- "cards_by_id" per entry: "og_grade", "og_c_proba", "og_d_proba" - ALL three consumed by card_catalog.gd (lines 761-763, 775-777) and game_state.gd (lines 14770, 14777)
- Metadata fields (source_file, source_sha256, expected_source_sha256, raw_count, joined_remake_count, missing_from_remake, ranges) are smoke-test/audit documentation only
- "fields" list is for documentation

---

## 10. card_multicolor_catalog.json
**STATUS: USED**
- Path referenced: card_multicolor_catalog.gd line 3 (DATA_PATH)
- Per card entry: "catalog_id", "class_id", "og_class_label", "type_colors", "primary_color", "secondary_color", "frame_name", "class_text_frame", "class_mark_frame", "collection_stub", "source_note"
- For collection stubs (catalog_ids 717,718,723,724): also "name", "atk", "hp", "active_skill_id", "battle_skill_key"
- All fields are consumed by card_multicolor_catalog.gd

---

## 11. summon_snapshot_data.json
**STATUS: USED**
- Path referenced: game_state.gd line 44 (SUMMON_SNAPSHOT_DATA_PATH)
- Top-level: "tabs" (keyed by tab name like "card", "equipment")
- Each tab contains: "title", "tab_label", "new_sticker", "banner" (pack_title, subtitle, body, art_frame_set, art_frame_name, sale_label, sale_end_date, top_sale_text), "offers" (array of offer objects with id, state_key, title, note, price, price_old, currency, free_daily, buy_text, draw_count, card_pool, pool_weights, featured_catalog_ids, featured_rate, rarity_weights, guaranteed_ur_plus_every, reward_text, etc.)
- game_state.gd accesses: "tabs" top-level, then per-tab/offer fields
- Also used by push_notification_scheduler_probe.gd and summon_pool_distribution_smoke.gd

---

## 12. monster_database.json
**STATUS: USED**
- Path referenced: monster_catalog.gd line 3 (JSON_DATA_PATH), combat_first_monster_discovery_popup.gd line 9 (MONSTER_DATABASE_PATH)
- Top-level: "generated_from", "monster_count", "monsters" (array)
- Per monster: "ability", "attack_animation_id", "category", "damage", "defeat_quote", "id", "intro_quote", "level", "max_health", "name", "raw_damage", "raw_health", "size", "texture_path", "timer", "timer_reset", "turns_speed", "weakness"
- All fields consumed by monster_catalog.gd and combat_first_monster_discovery_popup.gd
- "generated_from" field is documentation only

---

## 13. economy_balance.json
**STATUS: USED**
- Path referenced: economy_balance.gd line 34 (DATA_PATH)
- Top-level sections referenced by economy_balance.gd via section_data():
  - "gems" (gem_config) - fields: "daily_target", "weekly_target", "daily_reset_hour", "weekly_reset_iso_weekday", "weekly_reset_hour", "sources" (array of id/label/category/status/gems/note), "quest_rewards" (sub-dicts per land)
  - "account_progression" - fields: "stamina_caps_by_level" (source, note, level_up_fill_delta, base_level, base, growth, caps)
  - "daily_mission", "weekly_mission", "achievement", "attendance", "battle_mode", "hellgate", "daily_dungeon", "random_box", "attendance_exchange"
- The "notes" field inside "gems" section is documentation only
- Most but not all gem sources may be used by the gem_budget_snapshot() function

---

## 14. card_database.json
**STATUS: USED**
- Path referenced: card_catalog.gd line 3 (DATA_PATH), main_menu_ida_reconstruction.gd line 24 (CARD_DATABASE_PATH)
- Contains the primary runtime card database with hundreds of cards
- Heavily used throughout the codebase

---

## 15. master_card_database.json
**STATUS: USED**
- Path referenced: card_catalog.gd line 4 (MASTER_DATA_PATH), main_menu_ida_reconstruction.gd line 25 (MASTER_CARD_DATABASE_PATH)
- Master card database reference

---

## 16. card_set_catalog.json
**STATUS: USED**
- Path referenced: card_set_catalog.gd line 4 (DATA_PATH)

---

## 17. card_face_crop_manifest.json
**STATUS: USED**
- Path referenced: card_face_crop_catalog.gd line 6 (MANIFEST_PATH)
- Contains face crop rectangles for card portraits

---

## 18. world_boss_raid_catalog.json
**STATUS: USED**
- Path referenced: world_boss_raid_catalog.gd line 4 (DEFAULT_CATALOG_PATH)

---

## 19. hellgate_gate_catalog.json
**STATUS: USED**
- Path referenced: hellgate_gate_catalog.gd line 4 (DEFAULT_CATALOG_PATH)

---

## 20. event_banner_definitions.json
**STATUS: USED**
- Path referenced: main_menu_ida_reconstruction.gd line 78 (EVENT_BANNER_DEFINITIONS_PATH)
- Used for event banner display

---

## 21. og_event_banner_list.json
**STATUS: USED**
- Path referenced: main_menu_ida_reconstruction.gd line 79 (OG_EVENT_BANNER_LIST_PATH)

---

## 22. attendance_calendar_events.json
**STATUS: USED**
- Path referenced: game_state.gd line 60 (ATTENDANCE_CALENDAR_EVENTS_PATH)

---

## 23. social_friends_ui_catalog.json
**STATUS: USED**
- Path referenced: social_friends_scene.gd line 4, main_menu_ida_reconstruction.gd line 27, game_state.gd line 46

---

## 24. warning_budget_baseline.json
**STATUS: UNUSED**
- Path referenced: NO .gd script references this file
- Content: Known warning patterns for smoke test infrastructure (version, updated_at, known_patterns with id, match, severity, note)
- Not loaded by any runtime or tool script
- Likely exists for a CI/test runner that hasn't been wired yet, or is a reference artifact

---

## SUBDIRECTORY FILES

### data/quest/wiki_stage_overrides.json
**STATUS: USED**
- Path referenced: quest_campaign_catalog.gd line 32 (WIKI_STAGE_OVERRIDES_PATH)
- Consumed by: quest_campaign_catalog.gd _wiki_stage_overrides() and _wiki_stage_override_for()
- Also referenced by campaign_recovered_balance_probe.gd and vision_stage_patch_smoke.gd

### data/quest/wiki_stage_overrides.before_vision_patch_20260504T000000Z.json
**STATUS: UNUSED (BACKUP)**
- Path referenced: NO .gd script references this file
- Backup of wiki_stage_overrides before the vision patch was applied
- Archival only

### data/quest/wiki_stage_overrides.before_authoring_patch_20260503T050251Z.json
**STATUS: UNUSED (BACKUP)**
- Path referenced: NO .gd script references this file
- Backup of wiki_stage_overrides before the authoring patch was applied
- Archival only

### data/notices/notice_feed.json
**STATUS: USED**
- Path referenced: main_menu_ida_reconstruction.gd line 80 (NOTICE_FEED_PATH)
- Fields: "notices" array with entries containing id, version, date, category, title, summary, highlight, pinned, body_md

### data/update/update_config.json
**STATUS: USED**
- Path referenced: main_menu_ida_reconstruction.gd line 82 (UPDATE_CONFIG_PATH)
- Fields: "schema", "enabled", "current_version", "current_version_code", "manifest_url", "release_page_url", "manifest_url_hint", "release_page_hint"
- Consumed by main_menu_ida_reconstruction.gd _load_update_config()

### data/provenance/asset_data_provenance_index.json
**STATUS: UNUSED**
- Path referenced: NO .gd script references this file
- Content: Massive ~87K line metadata index tracking each asset's provenance (source references, confidence scores, missing/guessed flags)
- Pure documentation/tracking artifact, no code reads it

### data/mission_forge/editor_state.json
**STATUS: UNUSED IN RUNTIME (EDITOR METADATA)**
- Path referenced: NO .gd script references this file
- Contains editor bookmarks, favorites, and recent files for the Mission Forge editor UI
- Editor-only metadata/state file

### data/mission_forge/asset_state.json
**STATUS: UNUSED IN RUNTIME (EDITOR METADATA)**
- Path referenced: NO .gd script references this file
- Contains recent asset selections and favorites for the editor
- Editor-only metadata/state file

### data/mission_forge/forge_hellgate_gate_1/draft.json
**STATUS: PARTIALLY USED (PENDING FORGE SYSTEM)**
- The mission_forge system is referenced in quest_campaign_catalog.gd and battle_scene.gd, but mission_forge_store.gd does not exist yet
- These drafts are waiting for the forge load/store system to be completed
- Contains mission_overrides and stage_overrides

### data/mission_forge/forge_hellgate_gate_1/draft_backup.json
**STATUS: UNUSED (BACKUP)**
- Backup copy of draft.json

### data/mission_forge/land1_loc1_dun1/draft.json
**STATUS: PARTIALLY USED (PENDING FORGE SYSTEM)**
- Same as forge_hellgate_gate_1/draft.json - waiting for forge system completion

### data/mission_forge/land1_loc1_dun1/draft_backup.json
**STATUS: UNUSED (BACKUP)**
- Backup copy of draft.json

### data/mission_forge/land1_loc1_dun1/mission.json
**STATUS: PARTIALLY USED (PENDING FORGE SYSTEM)**
- Contains mission_overrides (background_path, battle_music_path, boss_music_path, mission_description, mission_name, recommended_party_power)
- Would be loaded by mission_forge_store once it's implemented

### data/mission_forge/land1_loc1_dun1/stage_01.json
**STATUS: PARTIALLY USED (PENDING FORGE SYSTEM)**
- Contains stage-specific overrides (background_path, beneficial_specials, blocked_cells, board_refill_pool, board_seed, wave_count, enemy_notes, etc.)
- Would be loaded by mission_forge_store once it's implemented

---

## SUMMARY OF UNUSED / AT-RISK FILES

| File | Status | Size | Risk |
|------|--------|------|------|
| ui_sprite_manifest.json | **UNUSED** | 1.4MB, 61K lines | HIGH - Largest orphan file, raw OG sprite atlas |
| warning_budget_baseline.json | **UNUSED** | 1.5KB | LOW - Small, intended for CI |
| asset_data_provenance_index.json | **UNUSED** | 2.1MB, 87K lines | MEDIUM - Documentation artifact |
| wiki_stage_overrides.before_*.json (2 files) | **UNUSED (backups)** | ~66KB + ~50KB | LOW - Intentional backups |
| mission_forge/editor_state.json | **UNUSED (editor)** | 4.4KB | LOW - Editor metadata |
| mission_forge/asset_state.json | **UNUSED (editor)** | 0.7KB | LOW - Editor metadata |
| mission_forge/*/draft_backup.json (2 files) | **UNUSED (backups)** | Small | LOW - Intentional backups |

The single most impactful finding is **ui_sprite_manifest.json** - a 1.4MB OG game sprite atlas file that no code references. It appears to be a raw dump of SDT texture atlas data that was never wired into the runtime asset loading system.
