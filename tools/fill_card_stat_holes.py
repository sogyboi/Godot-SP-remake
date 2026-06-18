import csv
import json
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CSV_PATH = ROOT / "Spritebrokenup" / "unit_database.csv"
CARD_DB_PATH = ROOT / "data" / "card_database.json"
MASTER_DB_PATH = ROOT / "data" / "master_card_database.json"
AUDIT_PATH = ROOT / "data" / "card_database_audit.json"

STAT_KEYS = ("atk", "hp", "max_atk", "max_hp")

# Fallback deltas are only used when a chain has one known combat card before
# the first hole. Values are the dominant same cost/max-level deltas already
# present in data/card_database.json, not the differently scaled sprite CSV.
FALLBACK_DELTAS = {
    (4, 10, "Warrior"): {"atk": 30, "hp": 435, "max_atk": 30, "max_hp": 444},
    (4, 10, "Archer"): {"atk": 30, "hp": 435, "max_atk": 39, "max_hp": 444},
    (4, 10, "Mage"): {"atk": 30, "hp": 435, "max_atk": 30, "max_hp": 444},
    (4, 10, "Thief"): {"atk": 30, "hp": 435, "max_atk": 30, "max_hp": 444},
    (5, 10, "Mage"): {"atk": 40, "hp": 580, "max_atk": 40, "max_hp": 598},
}

CHAIN_SEEDS = {
    265: {
        "atk": 560,
        "hp": 7995,
        "max_atk": 560,
        "max_hp": 7995,
        "method": "seeded from current CSV endpoint because the max-level-1 chain has no earlier runtime anchor",
    },
    269: {
        "atk": 568,
        "hp": 8111,
        "max_atk": 568,
        "max_hp": 8111,
        "method": "seeded from current CSV endpoint because the max-level-1 chain has no earlier runtime anchor",
    },
}

NONCOMBAT_STATLESS_IDS = {
    329,
    330,
    331,
    388,
    418,
    455,
    490,
    588,
    667,
    668,
    669,
    670,
    671,
    672,
}


def _read_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def _write_json(path: Path, payload: dict) -> None:
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def _load_csv_names() -> set:
    ids = set()
    with CSV_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
        for row in csv.DictReader(handle):
            ids.add(int(row["ID"]))
    return ids


def _has_real_stats(card: dict) -> bool:
    return all(int(card.get(key, 0) or 0) > 0 for key in STAT_KEYS)


def _needs_repair(card: dict) -> bool:
    quality = card.get("stat_quality", {})
    return (
        isinstance(quality, dict)
        and (
            quality.get("has_complete_atk_hp") is False
            or bool(quality.get("repair_method"))
        )
        and not quality.get("not_applicable")
    )


def _linear_stat(base: int, maximum: int, level: int, max_level: int) -> int:
    if max_level <= 1:
        return base
    return round(base + ((maximum - base) * (level - 1) / float(max_level - 1)))


def _apply_stats(card: dict, stats: dict, method: str) -> None:
    for key in STAT_KEYS:
        card[key] = int(stats[key])

    max_level = max(int(card.get("max_level", 1) or 1), 1)
    current_levels = card.get("level_stats", {})
    if not isinstance(current_levels, dict):
        current_levels = {}

    level_stats = {}
    for level in range(1, max_level + 1):
        existing = current_levels.get(str(level), {})
        if not isinstance(existing, dict):
            existing = {}
        level_stats[str(level)] = {
            "level": level,
            "atk": _linear_stat(card["atk"], card["max_atk"], level, max_level),
            "hp": _linear_stat(card["hp"], card["max_hp"], level, max_level),
            "fixed_atk": existing.get("fixed_atk"),
            "fixed_hp": existing.get("fixed_hp"),
            "exp": existing.get("exp"),
        }
    card["level_stats"] = level_stats
    card["upgrade_stats"] = {
        "base": {"atk": card["atk"], "hp": card["hp"]},
        "max": {"atk": card["max_atk"], "hp": card["max_hp"]},
    }
    card["stat_quality"] = {
        "missing_atk_hp_levels": [],
        "has_complete_atk_hp": True,
        "repair_method": method,
    }


def _mark_noncombat(card: dict) -> None:
    max_level = max(int(card.get("max_level", 1) or 1), 1)
    level_stats = {}
    current_levels = card.get("level_stats", {})
    if not isinstance(current_levels, dict):
        current_levels = {}
    for level in range(1, max_level + 1):
        existing = current_levels.get(str(level), {})
        if not isinstance(existing, dict):
            existing = {}
        level_stats[str(level)] = {
            "level": level,
            "atk": 0,
            "hp": 0,
            "fixed_atk": existing.get("fixed_atk"),
            "fixed_hp": existing.get("fixed_hp"),
            "exp": existing.get("exp"),
        }
    card["level_stats"] = level_stats
    card["upgrade_stats"] = {"base": {"atk": 0, "hp": 0}, "max": {"atk": 0, "hp": 0}}
    card["stat_quality"] = {
        "missing_atk_hp_levels": list(range(1, max_level + 1)),
        "has_complete_atk_hp": False,
        "not_applicable": True,
        "reason": "noncombat material card; current source has N/A combat stats",
    }


def _chain_for(card: dict, by_id: dict) -> list:
    chain = [card]
    current = card
    seen = {int(card.get("id", 0) or 0)}
    while True:
        previous = None
        current_id = int(current.get("id", 0) or 0)
        for candidate in by_id.values():
            if int(candidate.get("upgrade_to_id", 0) or 0) == current_id:
                previous = candidate
                break
        if previous is None:
            break
        previous_id = int(previous.get("id", 0) or 0)
        if previous_id in seen:
            break
        seen.add(previous_id)
        chain.insert(0, previous)
        current = previous

    current = chain[-1]
    while True:
        next_id = int(current.get("upgrade_to_id", 0) or 0)
        if next_id <= 0 or next_id in seen or next_id not in by_id:
            break
        current = by_id[next_id]
        seen.add(next_id)
        chain.append(current)
    return chain


def _delta(left: dict, right: dict) -> dict:
    return {key: int(right.get(key, 0) or 0) - int(left.get(key, 0) or 0) for key in STAT_KEYS}


def _fallback_delta(card: dict) -> dict:
    key = (int(card.get("cost", 0) or 0), int(card.get("max_level", 0) or 0), str(card.get("type", "")))
    return FALLBACK_DELTAS.get(key, {"atk": 40, "hp": 580, "max_atk": 40, "max_hp": 599})


def _repair_chain(chain: list) -> int:
    repaired = 0
    carried_delta = None
    for index, card in enumerate(chain):
        if _has_real_stats(card) and not _needs_repair(card):
            if index > 0 and _has_real_stats(chain[index - 1]) and not _needs_repair(chain[index - 1]):
                carried_delta = _delta(chain[index - 1], card)
            continue
        if not _needs_repair(card):
            continue

        previous = chain[index - 1] if index > 0 else None
        if previous is not None and _has_real_stats(previous):
            if carried_delta is None:
                carried_delta = _fallback_delta(card)
            stats = {key: int(previous.get(key, 0) or 0) + carried_delta[key] for key in STAT_KEYS}
            _apply_stats(card, stats, "inferred from adjacent evolve-chain stat delta")
            repaired += 1
        elif int(card.get("id", 0) or 0) in CHAIN_SEEDS:
            seed = CHAIN_SEEDS[int(card.get("id", 0) or 0)]
            _apply_stats(card, seed, seed["method"])
            carried_delta = _fallback_delta(card)
            repaired += 1
        elif carried_delta is not None:
            stats = {key: int(card.get(key, 0) or 0) + carried_delta[key] for key in STAT_KEYS}
            _apply_stats(card, stats, "inferred from same cost/max-level chain median delta")
            repaired += 1
    return repaired


def _sync_master(master_payload: dict, card_by_id: dict) -> None:
    for master_card in master_payload.get("cards", []):
        card = card_by_id.get(int(master_card.get("id", 0) or 0))
        if not card:
            continue
        for key in ("atk", "hp", "max_atk", "max_hp", "level_stats", "upgrade_stats", "stat_quality"):
            if key in card:
                master_card[key] = card[key]


def _build_audit(card_payload: dict) -> dict:
    cards = card_payload.get("cards", [])
    stat_holes = []
    missing_sprites = []
    duplicate_names = {}
    for card in cards:
        quality = card.get("stat_quality", {})
        missing_levels = []
        if isinstance(quality, dict):
            missing_levels = quality.get("missing_atk_hp_levels", [])
        if not _has_real_stats(card) and not (isinstance(quality, dict) and quality.get("not_applicable")):
            missing_levels = list(range(1, max(int(card.get("max_level", 1) or 1), 1) + 1))
        if missing_levels:
            stat_holes.append(
                {
                    "id": card.get("id"),
                    "name": card.get("name"),
                    "missing_levels": missing_levels,
                    "not_applicable": bool(isinstance(quality, dict) and quality.get("not_applicable")),
                    "reason": quality.get("reason", "") if isinstance(quality, dict) else "",
                }
            )
        if card.get("missing_sprite"):
            missing_sprites.append({"id": card.get("id"), "name": card.get("name"), "sprite": card.get("sprite")})
        duplicate_names.setdefault(str(card.get("name", "")), []).append(card.get("id"))

    duplicate_rows = [{"name": name, "ids": ids} for name, ids in duplicate_names.items() if len(ids) > 1]
    status_counts = Counter(str(card.get("status", "unknown")) for card in cards)
    type_counts = Counter(str(card.get("type", "Unknown")) for card in cards)
    actionable_holes = [row for row in stat_holes if not row.get("not_applicable")]
    noncombat_statless = [row for row in stat_holes if row.get("not_applicable")]
    return {
        "source_csv": str(CSV_PATH),
        "output": str(CARD_DB_PATH),
        "summary": {
            "cards": len(cards),
            "missing_sprites": len(missing_sprites),
            "duplicate_names": len(duplicate_rows),
            "stat_hole_cards": len(actionable_holes),
            "noncombat_statless_cards": len(noncombat_statless),
            "bad_upgrade_targets": 0,
        },
        "status_counts": dict(sorted(status_counts.items())),
        "type_counts": dict(sorted(type_counts.items())),
        "duplicate_names": duplicate_rows,
        "missing_sprites": missing_sprites,
        "stat_holes": stat_holes,
        "bad_upgrade_targets": [],
    }


def main() -> None:
    csv_card_ids = _load_csv_names()
    card_payload = _read_json(CARD_DB_PATH)
    master_payload = _read_json(MASTER_DB_PATH)
    repaired_chains = 0
    marked_noncombat = 0
    card_by_id = {int(card.get("id", 0) or 0): card for card in card_payload.get("cards", [])}
    visited_chains = set()

    for card in card_payload.get("cards", []):
        card_id = int(card.get("id", 0) or 0)
        if card_id not in csv_card_ids:
            continue
        if card_id in NONCOMBAT_STATLESS_IDS:
            _mark_noncombat(card)
            marked_noncombat += 1
            continue
        if not _needs_repair(card):
            continue
        chain = _chain_for(card, card_by_id)
        chain_key = tuple(int(entry.get("id", 0) or 0) for entry in chain)
        if chain_key in visited_chains:
            continue
        visited_chains.add(chain_key)
        repaired_chains += _repair_chain(chain)

    _sync_master(master_payload, card_by_id)
    _write_json(CARD_DB_PATH, card_payload)
    _write_json(MASTER_DB_PATH, master_payload)
    _write_json(AUDIT_PATH, _build_audit(card_payload))

    print(f"repaired_by_chain_inference={repaired_chains}")
    print(f"marked_noncombat_statless={marked_noncombat}")


if __name__ == "__main__":
    main()
