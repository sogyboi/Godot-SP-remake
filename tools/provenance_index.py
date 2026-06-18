#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT = REPO_ROOT / "data" / "provenance" / "asset_data_provenance_index.json"
DEFAULT_REPORT = REPO_ROOT / "artifacts" / "provenance" / "asset_data_provenance_report.md"
RES_PATH_RE = re.compile(r"res://[A-Za-z0-9_./ -]+")


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build an asset/data provenance index for cards, monsters, banners, crops, and quest truth.")
    parser.add_argument("--project-root", type=Path, default=REPO_ROOT)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--report", type=Path, default=DEFAULT_REPORT)
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    project_root = args.project_root.expanduser().resolve()
    entities: list[dict[str, Any]] = []
    findings: list[dict[str, Any]] = []
    sources: list[dict[str, Any]] = []

    entities.extend(index_cards(project_root, sources, findings))
    entities.extend(index_monsters(project_root, sources, findings))
    entities.extend(index_face_crops(project_root, sources, findings))
    entities.extend(index_event_banners(project_root, sources, findings))
    entities.extend(index_quest_overrides(project_root, sources, findings))

    payload = {
        "schema_version": 1,
        "generated_at": datetime.now().isoformat(timespec="seconds"),
        "repo_root": str(project_root),
        "sources": sources,
        "entities": entities,
        "findings": findings,
        "summary": summarize(entities, findings),
    }
    out = args.out if args.out.is_absolute() else project_root / args.out
    report = args.report if args.report.is_absolute() else project_root / args.report
    out.parent.mkdir(parents=True, exist_ok=True)
    report.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    report.write_text(render_report(payload, out), encoding="utf-8")
    print(f"PROVENANCE_INDEX_OK entities={len(entities)} findings={len(findings)}")
    print(f"index={out}")
    print(f"report={report}")
    return 0


def index_cards(project_root: Path, sources: list[dict[str, Any]], findings: list[dict[str, Any]]) -> list[dict[str, Any]]:
    path = project_root / "data" / "card_database.json"
    data = load_json(path)
    if not data:
        return []
    add_source(sources, path, "card_runtime_database")
    cards = as_rows(data.get("cards", data.get("data", data)))
    source_csv = str(data.get("source_csv", "") or data.get("source", ""))
    if source_csv:
        source_path = res_to_path(project_root, source_csv)
        if source_path is None or not source_path.exists():
            findings.append(finding("stale_card_source_csv", "card", f"card database source_csv is missing: {source_csv}", "high"))
    entities = []
    for index, card in enumerate(cards):
        if not isinstance(card, dict):
            continue
        card_id = value_first(card, ("id", "card_id", "catalog_id", "unit_id"), str(index))
        name = str(value_first(card, ("name", "title", "display_name"), f"card {card_id}"))
        paths = extract_paths(card)
        missing_asset = any(not path_exists(project_root, path) for path in paths) or bool(card.get("missing_sprite", False))
        entities.append(entity(
            "card",
            f"card:{card_id}",
            name,
            paths,
            [{"kind": "json", "path": "data/card_database.json", "field": f"cards[{index}]", "evidence": "runtime_reference"}],
            missing={"asset_file": missing_asset, "source_csv": bool(source_csv) and not path_exists(project_root, source_csv)},
            guessed={"asset_id": bool(card.get("asset_guess", False)), "crop_rect": False},
            confidence=confidence(0.95 if paths and not missing_asset else 0.35, "confirmed" if paths and not missing_asset else "missing", "card runtime path exists" if paths and not missing_asset else "card art path missing or flagged"),
            notes=["missing_sprite=true"] if bool(card.get("missing_sprite", False)) else [],
        ))
    return entities


def index_monsters(project_root: Path, sources: list[dict[str, Any]], findings: list[dict[str, Any]]) -> list[dict[str, Any]]:
    path = project_root / "data" / "monster_database.json"
    data = load_json(path)
    if not data:
        return []
    add_source(sources, path, "monster_runtime_database")
    rows = as_rows(data.get("monsters", data.get("data", data)))
    source_csv = str(data.get("source_csv", ""))
    if source_csv and not path_exists(project_root, source_csv):
        findings.append(finding("stale_monster_source_csv", "monster", f"monster database source_csv is missing: {source_csv}", "medium"))
    entities = []
    for index, row in enumerate(rows):
        if not isinstance(row, dict):
            continue
        monster_id = value_first(row, ("id", "monster_id"), str(index))
        name = str(value_first(row, ("name", "display_name"), f"monster {monster_id}"))
        paths = extract_paths(row)
        missing = bool(row.get("missing_sprite", False)) or any(not path_exists(project_root, path) for path in paths)
        entities.append(entity(
            "monster",
            f"monster:{monster_id}",
            name,
            paths,
            [{"kind": "json", "path": "data/monster_database.json", "field": f"monsters[{index}]", "evidence": "runtime_reference"}],
            missing={"asset_file": missing, "source_csv": bool(source_csv) and not path_exists(project_root, source_csv)},
            guessed={"monster_id": False},
            confidence=confidence(0.95 if paths and not missing else 0.35, "confirmed" if paths and not missing else "missing", "monster texture path exists" if paths and not missing else "monster texture missing or flagged"),
        ))
    return entities


def index_face_crops(project_root: Path, sources: list[dict[str, Any]], findings: list[dict[str, Any]]) -> list[dict[str, Any]]:
    path = project_root / "data" / "card_face_crop_manifest.json"
    data = load_json(path)
    if not data:
        return []
    add_source(sources, path, "face_crop_manifest")
    entities = []
    sets = data.get("sets", data)
    if not isinstance(sets, dict):
        return []
    for set_name, rows_value in sets.items():
        if not isinstance(rows_value, (dict, list)):
            continue
        rows = as_rows(rows_value.get("entries", rows_value) if isinstance(rows_value, dict) else rows_value)
        for index, row in enumerate(rows):
            if not isinstance(row, dict):
                continue
            crop_id = value_first(row, ("id", "card_id", "catalog_id", "name"), f"{set_name}:{index}")
            paths = extract_paths(row)
            missing = any(not path_exists(project_root, item) for item in paths)
            entities.append(entity(
                "face_crop",
                f"face_crop:{set_name}:{crop_id}",
                str(crop_id),
                paths,
                [{"kind": "json", "path": "data/card_face_crop_manifest.json", "field": f"{set_name}[{index}]", "evidence": "crop_rect"}],
                missing={"asset_file": missing},
                guessed={"crop_rect": False},
                confidence=confidence(0.85 if not missing else 0.4, "extracted" if not missing else "missing", "face crop manifest row"),
            ))
    if not entities:
        findings.append(finding("empty_face_crop_manifest", "face_crop", "face crop manifest parsed but yielded no rows", "medium"))
    return entities


def index_event_banners(project_root: Path, sources: list[dict[str, Any]], findings: list[dict[str, Any]]) -> list[dict[str, Any]]:
    paths = [
        project_root / "data" / "og_event_banner_list.json",
        project_root / "ref" / "events" / "og_event_banners" / "manifest.json",
        project_root / "artifacts" / "og_event_banners" / "manifest.json",
    ]
    entities = []
    for path in paths:
        data = load_json(path)
        if not data:
            continue
        add_source(sources, path, "event_banner")
        rows = as_rows(data.get("banners", data.get("entries", data.get("data", data))))
        for index, row in enumerate(rows):
            if not isinstance(row, dict):
                continue
            banner_id = value_first(row, ("id", "event_id", "name"), f"banner:{index}")
            paths_found = extract_paths(row)
            missing = any(not path_exists(project_root, item) for item in paths_found)
            entities.append(entity(
                "event_banner",
                f"event_banner:{banner_id}",
                str(value_first(row, ("title", "name", "label"), banner_id)),
                paths_found,
                [{"kind": "json", "path": rel(project_root, path), "field": f"rows[{index}]", "evidence": "mp4_crop" if "artifacts" in str(path) else "runtime_reference"}],
                missing={"asset_file": missing},
                guessed={"crop_rect": False},
                confidence=confidence(0.85 if "artifacts" in str(path) else 0.95, "extracted" if "artifacts" in str(path) else "confirmed", "event banner manifest row"),
            ))
    return entities


def index_quest_overrides(project_root: Path, sources: list[dict[str, Any]], findings: list[dict[str, Any]]) -> list[dict[str, Any]]:
    path = project_root / "data" / "quest" / "wiki_stage_overrides.json"
    data = load_json(path)
    if not data:
        return []
    add_source(sources, path, "quest_wiki_stage_overrides")
    rows = as_rows(data.get("stages", data.get("overrides", data.get("data", data))))
    entities = []
    for index, row in enumerate(rows):
        if not isinstance(row, dict):
            continue
        stage_id = value_first(row, ("stage_id", "id", "quest_id"), f"stage:{index}")
        source_url = str(value_first(row, ("source_url", "url", "wiki_url"), ""))
        entities.append(entity(
            "quest_stage",
            f"quest_stage:{stage_id}",
            str(value_first(row, ("name", "title", "stage_name"), stage_id)),
            extract_paths(row),
            [{"kind": "wiki" if source_url else "json", "path": "data/quest/wiki_stage_overrides.json", "field": f"stages[{index}]", "evidence": source_url or "authoring_patch"}],
            missing={"source_url": source_url == ""},
            guessed={"reward_rows": bool(row.get("generated_rewards", False)), "encounter_waves": bool(row.get("generated_waves", False))},
            confidence=confidence(0.75 if source_url else 0.45, "wiki_recovered" if source_url else "generated_best_fit", "quest stage override"),
        ))
    return entities


def entity(entity_type: str, entity_id: str, display_name: str, runtime_paths: list[str], source_refs: list[dict[str, Any]], missing: dict[str, bool], guessed: dict[str, bool], confidence: dict[str, Any], notes: list[str] | None = None) -> dict[str, Any]:
    return {
        "entity_type": entity_type,
        "entity_id": entity_id,
        "display_name": display_name,
        "runtime_paths": runtime_paths,
        "source_refs": source_refs,
        "missing": missing,
        "guessed": guessed,
        "confidence": confidence,
        "notes": notes or [],
    }


def confidence(score: float, label: str, reason: str) -> dict[str, Any]:
    return {"score": round(score, 3), "label": label, "reason": reason}


def finding(finding_id: str, area: str, message: str, severity: str) -> dict[str, str]:
    return {"id": finding_id, "area": area, "message": message, "severity": severity}


def add_source(sources: list[dict[str, Any]], path: Path, kind: str) -> None:
    sources.append({"kind": kind, "path": rel(REPO_ROOT, path), "exists": path.exists()})


def summarize(entities: list[dict[str, Any]], findings: list[dict[str, Any]]) -> dict[str, Any]:
    by_type: dict[str, int] = {}
    missing = 0
    guessed = 0
    for item in entities:
        by_type[item["entity_type"]] = by_type.get(item["entity_type"], 0) + 1
        if any(bool(value) for value in item.get("missing", {}).values()):
            missing += 1
        if any(bool(value) for value in item.get("guessed", {}).values()):
            guessed += 1
    return {"entity_count": len(entities), "by_type": by_type, "missing_count": missing, "guessed_count": guessed, "finding_count": len(findings)}


def render_report(payload: dict[str, Any], out: Path) -> str:
    summary = payload["summary"]
    lines = [
        "# Asset/Data Provenance Index",
        "",
        f"- Index: `{out}`",
        f"- Entities: `{summary['entity_count']}`",
        f"- Missing: `{summary['missing_count']}`",
        f"- Guessed: `{summary['guessed_count']}`",
        "",
        "## Findings",
        "",
    ]
    for item in payload["findings"]:
        lines.append(f"- `{item['severity']}` `{item['id']}`: {item['message']}")
    if not payload["findings"]:
        lines.append("- `<none>`")
    lines.extend(["", "## Counts", ""])
    for key, count in sorted(summary["by_type"].items()):
        lines.append(f"- `{key}`: `{count}`")
    return "\n".join(lines) + "\n"


def load_json(path: Path) -> Any:
    if not path.exists():
        return {}
    try:
        return json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, json.JSONDecodeError):
        return {}


def as_rows(value: Any) -> list[Any]:
    if isinstance(value, list):
        return value
    if isinstance(value, dict):
        if all(isinstance(item, dict) for item in value.values()):
            return list(value.values())
        return [value]
    return []


def extract_paths(value: Any) -> list[str]:
    paths: list[str] = []
    if isinstance(value, dict):
        for key, child in value.items():
            lowered = str(key).lower()
            if isinstance(child, str):
                if child.startswith("res://") or "/" in child or "\\" in child:
                    if any(word in lowered for word in ("path", "sprite", "texture", "image", "art", "file", "crop")):
                        paths.append(child)
                paths.extend(RES_PATH_RE.findall(child))
            elif isinstance(child, (dict, list)):
                paths.extend(extract_paths(child))
    elif isinstance(value, list):
        for child in value:
            paths.extend(extract_paths(child))
    return sorted(set(paths))


def value_first(row: dict[str, Any], keys: tuple[str, ...], fallback: Any) -> Any:
    for key in keys:
        if key in row and row[key] not in ("", None):
            return row[key]
    return fallback


def path_exists(project_root: Path, raw: str) -> bool:
    path = res_to_path(project_root, raw)
    return bool(path and path.exists())


def res_to_path(project_root: Path, raw: str) -> Path | None:
    if not raw:
        return None
    value = raw.replace("\\", "/")
    if value.startswith("res://"):
        return project_root / value.removeprefix("res://")
    path = Path(value)
    if path.is_absolute():
        return path
    return project_root / path


def rel(root: Path, path: Path) -> str:
    try:
        return str(path.resolve().relative_to(root.resolve())).replace("\\", "/")
    except ValueError:
        return str(path)


if __name__ == "__main__":
    import sys

    raise SystemExit(main(sys.argv[1:]))
