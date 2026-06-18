#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import time
import tomllib
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


WINDOWS_EXTENDED_PREFIX = "\\\\?\\"
UNC_EXTENDED_PREFIX = "\\\\?\\UNC\\"
LOG_SQLITE_PATTERN = re.compile(r"^logs.*\.sqlite$", re.IGNORECASE)
THREAD_INDEX_FILENAME = "session_index.jsonl"
STATE_DB_BASENAME = "state_5.sqlite"
GLOBAL_STATE_BASENAME = ".codex-global-state.json"
CONFIG_BASENAME = "config.toml"
SESSIONS_DIRNAME = "sessions"
ARCHIVED_SESSIONS_DIRNAME = "archived_sessions"
DEFAULT_REPORT_TOP = 20


@dataclass
class ThreadInfo:
    thread_id: str
    title: str
    cwd: str
    updated_at: int
    archived: bool
    archived_at: int | None
    rollout_path: Path
    size_bytes: int | None
    pinned: bool
    exists: bool

    @property
    def updated_at_iso(self) -> str:
        return epoch_to_iso(self.updated_at)

    @property
    def age_days(self) -> float:
        return round((time.time() - self.updated_at) / 86400, 1)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Inspect and maintain local Codex state on Windows."
    )
    parser.add_argument(
        "mode",
        nargs="?",
        default="inspect",
        choices=("inspect", "apply"),
        help="Inspect only or apply cleanup.",
    )
    parser.add_argument(
        "--codex-home",
        type=Path,
        default=Path(os.environ.get("CODEX_HOME", Path.home() / ".codex")),
        help="Path to the Codex home directory.",
    )
    parser.add_argument(
        "--agents-home",
        type=Path,
        default=Path.home() / ".agents",
        help="Path to the .agents directory used for harness/worktree discovery.",
    )
    parser.add_argument(
        "--archive-older-than-days",
        type=int,
        default=10,
        help="Archive non-pinned active threads older than this many days.",
    )
    parser.add_argument(
        "--stale-worktree-days",
        type=int,
        default=14,
        help="Move worktrees older than this many days into the archive area.",
    )
    parser.add_argument(
        "--log-rotate-mb",
        type=int,
        default=100,
        help="Rotate log bundles larger than this many megabytes.",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=DEFAULT_REPORT_TOP,
        help="How many top sessions/processes to include in the report.",
    )
    parser.add_argument(
        "--report-dir",
        type=Path,
        default=None,
        help="Optional report output directory. Defaults to <codex-home>/maintenance/reports.",
    )
    parser.add_argument(
        "--backup-root",
        type=Path,
        default=None,
        help="Optional backup root directory. Defaults to <codex-home>/maintenance/backups.",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    codex_home = args.codex_home.expanduser().resolve()
    agents_home = args.agents_home.expanduser().resolve()
    report_root = (
        args.report_dir.expanduser().resolve()
        if args.report_dir
        else codex_home / "maintenance" / "reports"
    )
    backup_root = (
        args.backup_root.expanduser().resolve()
        if args.backup_root
        else codex_home / "maintenance" / "backups"
    )

    timestamp = utc_timestamp_slug()
    report_root.mkdir(parents=True, exist_ok=True)
    report_prefix = report_root / f"codex-maintenance-{timestamp}"

    pre = inspect_state(
        codex_home=codex_home,
        agents_home=agents_home,
        archive_older_than_days=args.archive_older_than_days,
        stale_worktree_days=args.stale_worktree_days,
        log_rotate_mb=args.log_rotate_mb,
        top=args.top,
    )

    result: dict[str, Any] = {
        "mode": args.mode,
        "generated_at": epoch_to_iso(int(time.time())),
        "codex_home": str(codex_home),
        "agents_home": str(agents_home),
        "settings": {
            "archive_older_than_days": args.archive_older_than_days,
            "stale_worktree_days": args.stale_worktree_days,
            "log_rotate_mb": args.log_rotate_mb,
            "top": args.top,
        },
        "before": pre,
        "actions": [],
        "warnings": [],
        "errors": [],
        "after": None,
        "report_files": {},
    }

    if args.mode == "apply":
        if pre["codex_running"]:
            result["errors"].append(
                "Codex appears to be running. Apply mode only inspects until Codex is closed."
            )
        else:
            try:
                actions = apply_cleanup(
                    codex_home=codex_home,
                    agents_home=agents_home,
                    backup_root=backup_root,
                    archive_older_than_days=args.archive_older_than_days,
                    stale_worktree_days=args.stale_worktree_days,
                    log_rotate_mb=args.log_rotate_mb,
                    top=args.top,
                )
                result["actions"] = actions
                result["after"] = inspect_state(
                    codex_home=codex_home,
                    agents_home=agents_home,
                    archive_older_than_days=args.archive_older_than_days,
                    stale_worktree_days=args.stale_worktree_days,
                    log_rotate_mb=args.log_rotate_mb,
                    top=args.top,
                )
            except Exception as exc:  # noqa: BLE001
                result["errors"].append(f"{type(exc).__name__}: {exc}")

    report_json = report_prefix.with_suffix(".json")
    report_md = report_prefix.with_suffix(".md")
    write_json(report_json, result)
    report_md.write_text(render_report_markdown(result), encoding="utf-8")

    result["report_files"] = {
        "json": str(report_json),
        "markdown": str(report_md),
    }
    write_json(report_json, result)

    print_console_summary(result, report_json, report_md)
    return 0 if not result["errors"] else 1


def inspect_state(
    *,
    codex_home: Path,
    agents_home: Path,
    archive_older_than_days: int,
    stale_worktree_days: int,
    log_rotate_mb: int,
    top: int,
) -> dict[str, Any]:
    global_state_path = codex_home / GLOBAL_STATE_BASENAME
    config_path = codex_home / CONFIG_BASENAME
    state_db_path = codex_home / STATE_DB_BASENAME
    session_index_path = codex_home / THREAD_INDEX_FILENAME

    global_state = load_json_file(global_state_path) if global_state_path.exists() else {}
    config_data = load_toml_file(config_path) if config_path.exists() else {}
    pinned_ids = set(global_state.get("pinned-thread-ids", []))

    threads = load_threads(state_db_path, pinned_ids)
    active_threads = [thread for thread in threads if not thread.archived]
    archived_threads = [thread for thread in threads if thread.archived]

    active_total_bytes = sum(thread.size_bytes or 0 for thread in active_threads)
    archived_total_bytes = sum(thread.size_bytes or 0 for thread in archived_threads)

    active_candidates = [
        thread_to_report(thread)
        for thread in sorted(
            (
                thread
                for thread in active_threads
                if not thread.pinned and thread.age_days >= archive_older_than_days
            ),
            key=lambda item: (item.age_days, item.size_bytes or -1),
            reverse=True,
        )[:top]
    ]

    biggest_active = [
        thread_to_report(thread)
        for thread in sorted(
            active_threads,
            key=lambda item: (item.size_bytes or -1, item.updated_at),
            reverse=True,
        )[:top]
    ]

    directory_summary = build_directory_summary(codex_home, agents_home)
    log_summary = build_log_summary(codex_home, log_rotate_mb)
    config_report = inspect_config_paths(codex_home, config_data)
    global_state_report = inspect_global_state_paths(global_state)
    worktree_report = inspect_worktrees(
        codex_home=codex_home,
        agents_home=agents_home,
        stale_worktree_days=stale_worktree_days,
        active_workspace_paths={
            normalize_windows_path(path)
            for path in global_state.get("active-workspace-roots", [])
            if isinstance(path, str)
        },
    )
    path_mismatch_report = inspect_thread_path_mismatches(active_threads)
    process_report = inspect_processes(top=top)

    session_index_lines = count_lines(session_index_path)

    return {
        "codex_running": process_report["codex_running"],
        "paths": {
            "config": str(config_path),
            "global_state": str(global_state_path),
            "state_db": str(state_db_path),
            "session_index": str(session_index_path),
            "sessions": str(codex_home / SESSIONS_DIRNAME),
            "archived_sessions": str(codex_home / ARCHIVED_SESSIONS_DIRNAME),
        },
        "directory_summary": directory_summary,
        "state_files": {
            "config_bytes": file_size(config_path),
            "global_state_bytes": file_size(global_state_path),
            "state_db_bytes": file_size(state_db_path),
            "state_db_wal_bytes": file_size(codex_home / f"{STATE_DB_BASENAME}-wal"),
            "state_db_shm_bytes": file_size(codex_home / f"{STATE_DB_BASENAME}-shm"),
            "logs_db_bytes": file_size(codex_home / "logs_2.sqlite"),
            "logs_db_wal_bytes": file_size(codex_home / "logs_2.sqlite-wal"),
            "logs_db_shm_bytes": file_size(codex_home / "logs_2.sqlite-shm"),
            "session_index_bytes": file_size(session_index_path),
            "session_index_lines": session_index_lines,
        },
        "threads": {
            "total": len(threads),
            "active_count": len(active_threads),
            "archived_count": len(archived_threads),
            "pinned_count": len(pinned_ids),
            "active_total_bytes": active_total_bytes,
            "archived_total_bytes": archived_total_bytes,
            "archive_candidates": active_candidates,
            "largest_active_threads": biggest_active,
        },
        "config_projects": config_report,
        "global_state_paths": global_state_report,
        "path_mismatches": path_mismatch_report,
        "worktrees": worktree_report,
        "logs": log_summary,
        "processes": process_report,
        "handoff_candidates": [
            item
            for item in biggest_active
            if item["age_days"] >= archive_older_than_days and item["size_bytes"] >= 25 * 1024 * 1024
        ],
    }


def apply_cleanup(
    *,
    codex_home: Path,
    agents_home: Path,
    backup_root: Path,
    archive_older_than_days: int,
    stale_worktree_days: int,
    log_rotate_mb: int,
    top: int,
) -> list[dict[str, Any]]:
    actions: list[dict[str, Any]] = []
    timestamp = utc_timestamp_slug()
    backup_dir = backup_root / timestamp
    backup_dir.mkdir(parents=True, exist_ok=True)

    backup_targets = [
        codex_home / CONFIG_BASENAME,
        codex_home / GLOBAL_STATE_BASENAME,
        codex_home / THREAD_INDEX_FILENAME,
        codex_home / STATE_DB_BASENAME,
        codex_home / f"{STATE_DB_BASENAME}-wal",
        codex_home / f"{STATE_DB_BASENAME}-shm",
        codex_home / "logs_2.sqlite",
        codex_home / "logs_2.sqlite-wal",
        codex_home / "logs_2.sqlite-shm",
        codex_home / "memories",
        codex_home / "skills",
        codex_home / "plugins",
        codex_home / "automations",
    ]
    actions.append(
        {
            "type": "backup",
            "backup_dir": str(backup_dir),
            "copied": backup_paths(backup_targets, backup_dir),
        }
    )

    global_state_path = codex_home / GLOBAL_STATE_BASENAME
    config_path = codex_home / CONFIG_BASENAME
    state_db_path = codex_home / STATE_DB_BASENAME
    session_index_path = codex_home / THREAD_INDEX_FILENAME

    global_state = load_json_file(global_state_path) if global_state_path.exists() else {}
    config_data = load_toml_file(config_path) if config_path.exists() else {}
    pinned_ids = set(global_state.get("pinned-thread-ids", []))

    archived_actions = archive_old_threads(
        codex_home=codex_home,
        state_db_path=state_db_path,
        pinned_ids=pinned_ids,
        older_than_days=archive_older_than_days,
    )
    actions.append({"type": "archive_threads", **archived_actions})

    index_action = rewrite_session_index(state_db_path=state_db_path, session_index_path=session_index_path)
    actions.append({"type": "rewrite_session_index", **index_action})

    config_action = normalize_and_prune_config(codex_home=codex_home, config_path=config_path, config_data=config_data)
    actions.append({"type": "normalize_config", **config_action})

    global_state_action = normalize_global_state(global_state_path=global_state_path, global_state=global_state)
    actions.append({"type": "normalize_global_state", **global_state_action})

    db_path_action = normalize_thread_cwds(state_db_path=state_db_path)
    actions.append({"type": "normalize_thread_cwds", **db_path_action})

    worktree_action = move_stale_worktrees(
        codex_home=codex_home,
        agents_home=agents_home,
        stale_worktree_days=stale_worktree_days,
        active_workspace_paths={
            normalize_windows_path(path)
            for path in global_state.get("active-workspace-roots", [])
            if isinstance(path, str)
        },
    )
    actions.append({"type": "move_stale_worktrees", **worktree_action})

    log_action = rotate_logs(codex_home=codex_home, log_rotate_mb=log_rotate_mb)
    actions.append({"type": "rotate_logs", **log_action})

    verify_db_readable(state_db_path)
    verify_config_parses(config_path)
    inspect_state(
        codex_home=codex_home,
        agents_home=agents_home,
        archive_older_than_days=archive_older_than_days,
        stale_worktree_days=stale_worktree_days,
        log_rotate_mb=log_rotate_mb,
        top=top,
    )
    actions.append({"type": "verify", "status": "ok"})
    return actions


def backup_paths(paths: list[Path], backup_dir: Path) -> list[str]:
    copied: list[str] = []
    for source in paths:
        if not source.exists():
            continue
        destination = backup_dir / source.name
        if source.is_dir():
            if destination.exists():
                shutil.rmtree(destination)
            shutil.copytree(source, destination)
        else:
            shutil.copy2(source, destination)
        copied.append(str(source))
    return copied


def archive_old_threads(
    *,
    codex_home: Path,
    state_db_path: Path,
    pinned_ids: set[str],
    older_than_days: int,
) -> dict[str, Any]:
    threads = load_threads(state_db_path, pinned_ids)
    candidates = [
        thread
        for thread in threads
        if not thread.archived and not thread.pinned and thread.age_days >= older_than_days
    ]
    archived_dir = codex_home / ARCHIVED_SESSIONS_DIRNAME
    archived_dir.mkdir(parents=True, exist_ok=True)
    archived_at = int(time.time())
    moved: list[dict[str, Any]] = []

    with sqlite3.connect(state_db_path) as connection:
        cursor = connection.cursor()
        for thread in candidates:
            if not thread.exists:
                continue
            destination = unique_path(archived_dir / thread.rollout_path.name)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(thread.rollout_path), str(destination))
            cursor.execute(
                """
                update threads
                set archived = 1, archived_at = ?, rollout_path = ?
                where id = ?
                """,
                (archived_at, str(destination), thread.thread_id),
            )
            moved.append(
                {
                    "thread_id": thread.thread_id,
                    "title": thread.title,
                    "from": str(thread.rollout_path),
                    "to": str(destination),
                    "age_days": thread.age_days,
                    "size_bytes": thread.size_bytes,
                }
            )
        connection.commit()

    return {
        "candidate_count": len(candidates),
        "archived_count": len(moved),
        "archived_threads": moved,
    }


def rewrite_session_index(*, state_db_path: Path, session_index_path: Path) -> dict[str, Any]:
    with sqlite3.connect(state_db_path) as connection:
        connection.row_factory = sqlite3.Row
        cursor = connection.cursor()
        cursor.execute(
            """
            select id, title, updated_at
            from threads
            where archived = 0
            order by updated_at asc
            """
        )
        rows = cursor.fetchall()

    lines = []
    for row in rows:
        payload = {
            "id": row["id"],
            "thread_name": row["title"],
            "updated_at": epoch_to_iso(row["updated_at"]),
        }
        lines.append(json.dumps(payload, ensure_ascii=False))
    session_index_path.write_text("\n".join(lines) + ("\n" if lines else ""), encoding="utf-8")
    return {
        "active_thread_count": len(rows),
        "output_path": str(session_index_path),
    }


def normalize_and_prune_config(*, codex_home: Path, config_path: Path, config_data: dict[str, Any]) -> dict[str, Any]:
    changes: list[dict[str, Any]] = []

    projects = config_data.get("projects")
    if isinstance(projects, dict):
        normalized_projects: dict[str, Any] = {}
        removed: list[str] = []
        for raw_path, value in projects.items():
            if not isinstance(raw_path, str):
                continue
            normalized_path = normalize_windows_path(raw_path)
            if not normalized_path:
                removed.append(raw_path)
                continue
            if not path_exists(normalized_path) or is_temp_like_path(normalized_path, codex_home):
                removed.append(raw_path)
                continue
            normalized_projects[normalized_path] = value
            if normalized_path != raw_path:
                changes.append({"kind": "project_path_normalized", "from": raw_path, "to": normalized_path})
        for raw_path in removed:
            changes.append({"kind": "project_path_removed", "path": raw_path})
        config_data["projects"] = normalized_projects

    marketplaces = config_data.get("marketplaces")
    if isinstance(marketplaces, dict):
        for market_name, market_value in marketplaces.items():
            if not isinstance(market_value, dict):
                continue
            source = market_value.get("source")
            if isinstance(source, str):
                normalized_source = normalize_windows_path(source)
                if normalized_source != source:
                    market_value["source"] = normalized_source
                    changes.append(
                        {
                            "kind": "marketplace_source_normalized",
                            "marketplace": market_name,
                            "from": source,
                            "to": normalized_source,
                        }
                    )

    config_path.write_text(serialize_toml(config_data), encoding="utf-8")
    return {
        "changed": bool(changes),
        "changes": changes,
        "output_path": str(config_path),
    }


def normalize_global_state(*, global_state_path: Path, global_state: dict[str, Any]) -> dict[str, Any]:
    changes: list[dict[str, Any]] = []
    for key in ("electron-saved-workspace-roots", "active-workspace-roots", "project-order"):
        value = global_state.get(key)
        if not isinstance(value, list):
            continue
        normalized = dedupe_preserve_order(
            [
                normalize_windows_path(item)
                for item in value
                if isinstance(item, str) and path_exists(normalize_windows_path(item))
            ]
        )
        if normalized != value:
            changes.append({"kind": "global_state_paths_normalized", "key": key, "count": len(normalized)})
            global_state[key] = normalized

    pinned_ids = global_state.get("pinned-thread-ids")
    if isinstance(pinned_ids, list):
        deduped_ids = dedupe_preserve_order([item for item in pinned_ids if isinstance(item, str)])
        if deduped_ids != pinned_ids:
            global_state["pinned-thread-ids"] = deduped_ids
            changes.append({"kind": "pinned_thread_ids_deduped", "count": len(deduped_ids)})

    write_json(global_state_path, global_state)
    return {
        "changed": bool(changes),
        "changes": changes,
        "output_path": str(global_state_path),
    }


def normalize_thread_cwds(*, state_db_path: Path) -> dict[str, Any]:
    with sqlite3.connect(state_db_path) as connection:
        cursor = connection.cursor()
        cursor.execute("select id, cwd from threads")
        rows = cursor.fetchall()
        updates = []
        for thread_id, cwd in rows:
            if not isinstance(cwd, str):
                continue
            normalized = normalize_windows_path(cwd)
            if normalized != cwd:
                updates.append((normalized, thread_id, cwd))
        for normalized, thread_id, _old in updates:
            cursor.execute("update threads set cwd = ? where id = ?", (normalized, thread_id))
        connection.commit()
    return {
        "changed": bool(updates),
        "updated_count": len(updates),
        "sample": [
            {"thread_id": thread_id, "from": old, "to": normalized}
            for normalized, thread_id, old in updates[:20]
        ],
    }


def move_stale_worktrees(
    *,
    codex_home: Path,
    agents_home: Path,
    stale_worktree_days: int,
    active_workspace_paths: set[str],
) -> dict[str, Any]:
    archive_root = codex_home / "maintenance" / "worktree_archive" / utc_timestamp_slug()
    candidates = discover_worktree_directories(codex_home, agents_home)
    moved: list[dict[str, Any]] = []
    for directory in candidates:
        normalized = normalize_windows_path(str(directory))
        age_days = age_in_days(directory)
        if normalized in active_workspace_paths:
            continue
        if age_days < stale_worktree_days:
            continue
        destination = archive_root / directory.name
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination = unique_path(destination)
        shutil.move(str(directory), str(destination))
        moved.append(
            {
                "from": str(directory),
                "to": str(destination),
                "age_days": round(age_days, 1),
            }
        )
    return {
        "candidate_count": len(candidates),
        "moved_count": len(moved),
        "moved": moved,
        "archive_root": str(archive_root.parent if moved else archive_root),
    }


def rotate_logs(*, codex_home: Path, log_rotate_mb: int) -> dict[str, Any]:
    threshold_bytes = log_rotate_mb * 1024 * 1024
    archive_root = codex_home / "maintenance" / "log_archive" / utc_timestamp_slug()
    moved_bundles: list[dict[str, Any]] = []

    log_files = [path for path in codex_home.iterdir() if path.is_file()]
    for base in log_files:
        if not LOG_SQLITE_PATTERN.match(base.name):
            continue
        bundle = [base]
        for suffix in ("-wal", "-shm"):
            companion = codex_home / f"{base.name}{suffix}"
            if companion.exists():
                bundle.append(companion)
        bundle_size = sum(file_size(path) or 0 for path in bundle)
        if bundle_size < threshold_bytes:
            continue
        archive_root.mkdir(parents=True, exist_ok=True)
        moved_paths = []
        for source in bundle:
            destination = archive_root / source.name
            destination = unique_path(destination)
            shutil.move(str(source), str(destination))
            moved_paths.append(str(destination))
        moved_bundles.append(
            {
                "bundle_name": base.name,
                "total_bytes": bundle_size,
                "archived_paths": moved_paths,
            }
        )

    for text_log in codex_home.glob("*.log"):
        size = file_size(text_log) or 0
        if size < threshold_bytes:
            continue
        archive_root.mkdir(parents=True, exist_ok=True)
        destination = unique_path(archive_root / text_log.name)
        shutil.move(str(text_log), str(destination))
        moved_bundles.append(
            {
                "bundle_name": text_log.name,
                "total_bytes": size,
                "archived_paths": [str(destination)],
            }
        )

    return {
        "rotated_count": len(moved_bundles),
        "archive_root": str(archive_root.parent if moved_bundles else archive_root),
        "rotated": moved_bundles,
    }


def verify_db_readable(state_db_path: Path) -> None:
    with sqlite3.connect(state_db_path) as connection:
        cursor = connection.cursor()
        cursor.execute("select count(*) from threads")
        cursor.fetchone()


def verify_config_parses(config_path: Path) -> None:
    load_toml_file(config_path)


def inspect_config_paths(codex_home: Path, config_data: dict[str, Any]) -> dict[str, Any]:
    projects = config_data.get("projects", {})
    report = {"existing": [], "missing": [], "temp_like": [], "normalized_duplicates": []}
    normalized_seen: dict[str, str] = {}
    if isinstance(projects, dict):
        for raw_path in projects:
            if not isinstance(raw_path, str):
                continue
            normalized = normalize_windows_path(raw_path)
            entry = {"raw": raw_path, "normalized": normalized}
            if not path_exists(normalized):
                report["missing"].append(entry)
            elif is_temp_like_path(normalized, codex_home):
                report["temp_like"].append(entry)
            else:
                report["existing"].append(entry)
            prior = normalized_seen.get(normalized)
            if prior and prior != raw_path:
                report["normalized_duplicates"].append({"first": prior, "second": raw_path, "normalized": normalized})
            else:
                normalized_seen[normalized] = raw_path
    return report


def inspect_global_state_paths(global_state: dict[str, Any]) -> dict[str, Any]:
    report: dict[str, Any] = {}
    for key in ("electron-saved-workspace-roots", "active-workspace-roots", "project-order"):
        value = global_state.get(key, [])
        entries = []
        if isinstance(value, list):
            for item in value:
                if not isinstance(item, str):
                    continue
                normalized = normalize_windows_path(item)
                entries.append({"raw": item, "normalized": normalized, "exists": path_exists(normalized)})
        report[key] = entries
    report["pinned_thread_ids"] = global_state.get("pinned-thread-ids", [])
    return report


def inspect_thread_path_mismatches(active_threads: list[ThreadInfo]) -> dict[str, Any]:
    extended_prefix_threads = []
    normalized_groups: dict[str, list[str]] = {}
    for thread in active_threads:
        if thread.cwd.startswith(WINDOWS_EXTENDED_PREFIX):
            extended_prefix_threads.append(thread_to_report(thread))
        normalized_groups.setdefault(normalize_windows_path(thread.cwd), []).append(thread.cwd)

    duplicate_groups = []
    for normalized, raw_values in normalized_groups.items():
        unique_raw_values = sorted(set(raw_values))
        if len(unique_raw_values) > 1:
            duplicate_groups.append({"normalized": normalized, "raw_values": unique_raw_values})

    return {
        "extended_prefix_count": len(extended_prefix_threads),
        "extended_prefix_threads": extended_prefix_threads[:20],
        "normalized_duplicates": duplicate_groups[:20],
    }


def inspect_worktrees(
    *,
    codex_home: Path,
    agents_home: Path,
    stale_worktree_days: int,
    active_workspace_paths: set[str],
) -> dict[str, Any]:
    candidates = discover_worktree_directories(codex_home, agents_home)
    entries = []
    for directory in candidates:
        normalized = normalize_windows_path(str(directory))
        entries.append(
            {
                "path": str(directory),
                "normalized": normalized,
                "age_days": round(age_in_days(directory), 1),
                "size_bytes": directory_size(directory),
                "is_active_workspace": normalized in active_workspace_paths,
                "is_stale_candidate": age_in_days(directory) >= stale_worktree_days and normalized not in active_workspace_paths,
            }
        )
    return {
        "roots_checked": discover_worktree_roots(codex_home, agents_home),
        "count": len(entries),
        "entries": sorted(entries, key=lambda item: item["size_bytes"], reverse=True),
    }


def build_log_summary(codex_home: Path, log_rotate_mb: int) -> dict[str, Any]:
    threshold_bytes = log_rotate_mb * 1024 * 1024
    bundles = []
    for path in codex_home.iterdir():
        if not path.is_file():
            continue
        if LOG_SQLITE_PATTERN.match(path.name):
            bundle = [path]
            for suffix in ("-wal", "-shm"):
                companion = codex_home / f"{path.name}{suffix}"
                if companion.exists():
                    bundle.append(companion)
            total = sum(file_size(item) or 0 for item in bundle)
            bundles.append(
                {
                    "name": path.name,
                    "files": [str(item) for item in bundle],
                    "total_bytes": total,
                    "rotate_candidate": total >= threshold_bytes,
                }
            )
        elif path.suffix.lower() == ".log":
            size = file_size(path) or 0
            bundles.append(
                {
                    "name": path.name,
                    "files": [str(path)],
                    "total_bytes": size,
                    "rotate_candidate": size >= threshold_bytes,
                }
            )
    bundles.sort(key=lambda item: item["total_bytes"], reverse=True)
    return {"threshold_bytes": threshold_bytes, "bundles": bundles}


def build_directory_summary(codex_home: Path, agents_home: Path) -> dict[str, Any]:
    directories = {
        "sessions": codex_home / SESSIONS_DIRNAME,
        "archived_sessions": codex_home / ARCHIVED_SESSIONS_DIRNAME,
        "plugins": codex_home / "plugins",
        "skills": codex_home / "skills",
        "memories": codex_home / "memories",
        "automations": codex_home / "automations",
        "codex_harnesses": codex_home / "harnesses",
        "agents_harnesses": agents_home / "harnesses",
        "maintenance": codex_home / "maintenance",
    }
    summary: dict[str, Any] = {}
    for name, path in directories.items():
        summary[name] = {
            "path": str(path),
            "exists": path.exists(),
            "bytes": directory_size(path) if path.exists() else None,
            "file_count": count_files(path) if path.exists() else None,
        }
    return summary


def inspect_processes(*, top: int) -> dict[str, Any]:
    powershell = shutil.which("powershell") or shutil.which("pwsh")
    if not powershell:
        return {"codex_running": False, "rows": [], "warning": "PowerShell not found."}

    command = (
        "Get-Process | "
        "Where-Object { $_.ProcessName -match 'Codex|node|bun|npm|pnpm|yarn|vite|next|python' } | "
        "Select-Object ProcessName,Id,CPU,WS,StartTime | "
        "Sort-Object WS -Descending | ConvertTo-Json -Depth 3"
    )
    completed = subprocess.run(
        [powershell, "-NoProfile", "-Command", command],
        check=False,
        capture_output=True,
        text=True,
    )
    rows: list[dict[str, Any]] = []
    payload_rows: list[dict[str, Any]] = []
    if completed.returncode == 0 and completed.stdout.strip():
        payload = json.loads(completed.stdout)
        if isinstance(payload, dict):
            payload = [payload]
        if isinstance(payload, list):
            payload_rows = [item for item in payload if isinstance(item, dict)]
            rows.extend(payload_rows[:top])
    codex_running = any(str(item.get("ProcessName", "")).lower() == "codex" for item in payload_rows)
    return {"codex_running": codex_running, "rows": rows}


def load_threads(state_db_path: Path, pinned_ids: set[str]) -> list[ThreadInfo]:
    if not state_db_path.exists():
        return []
    with sqlite3.connect(state_db_path) as connection:
        connection.row_factory = sqlite3.Row
        cursor = connection.cursor()
        cursor.execute(
            """
            select id, title, cwd, updated_at, archived, archived_at, rollout_path
            from threads
            """
        )
        rows = cursor.fetchall()
    threads = []
    for row in rows:
        rollout_path = Path(row["rollout_path"])
        exists = rollout_path.exists()
        threads.append(
            ThreadInfo(
                thread_id=row["id"],
                title=row["title"],
                cwd=row["cwd"],
                updated_at=row["updated_at"],
                archived=bool(row["archived"]),
                archived_at=row["archived_at"],
                rollout_path=rollout_path,
                size_bytes=file_size(rollout_path),
                pinned=row["id"] in pinned_ids,
                exists=exists,
            )
        )
    return threads


def thread_to_report(thread: ThreadInfo) -> dict[str, Any]:
    return {
        "thread_id": thread.thread_id,
        "title": thread.title,
        "cwd": thread.cwd,
        "updated_at": thread.updated_at_iso,
        "age_days": thread.age_days,
        "archived": thread.archived,
        "pinned": thread.pinned,
        "size_bytes": thread.size_bytes,
        "rollout_path": str(thread.rollout_path),
        "exists": thread.exists,
    }


def load_json_file(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def load_toml_file(path: Path) -> dict[str, Any]:
    with path.open("rb") as handle:
        return tomllib.load(handle)


def serialize_toml(data: dict[str, Any]) -> str:
    lines = _serialize_toml_table(data, [])
    return "\n".join(lines).rstrip() + "\n"


def _serialize_toml_table(table: dict[str, Any], prefix: list[str]) -> list[str]:
    lines: list[str] = []
    scalar_items: list[tuple[str, Any]] = []
    table_items: list[tuple[str, dict[str, Any]]] = []

    for key, value in table.items():
        if isinstance(value, dict):
            table_items.append((key, value))
        else:
            scalar_items.append((key, value))

    if prefix:
        lines.append(f"[{'.'.join(quote_toml_key(part) for part in prefix)}]")

    for key, value in scalar_items:
        lines.append(f"{quote_toml_key(key)} = {format_toml_value(value)}")

    if scalar_items and table_items:
        lines.append("")

    for index, (key, value) in enumerate(table_items):
        lines.extend(_serialize_toml_table(value, [*prefix, key]))
        if index != len(table_items) - 1:
            lines.append("")

    return lines


def quote_toml_key(key: str) -> str:
    if re.fullmatch(r"[A-Za-z0-9_-]+", key):
        return key
    return json.dumps(key)


def format_toml_value(value: Any) -> str:
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return repr(value)
    if isinstance(value, str):
        return json.dumps(value)
    if isinstance(value, list):
        return "[" + ", ".join(format_toml_value(item) for item in value) + "]"
    if value is None:
        raise TypeError("TOML serializer does not support null values.")
    raise TypeError(f"Unsupported TOML value: {type(value)!r}")


def write_json(path: Path, payload: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(payload, ensure_ascii=False, separators=(",", ":"), indent=None) + "\n",
        encoding="utf-8",
    )


def normalize_windows_path(value: str) -> str:
    if not value:
        return value
    normalized = value.strip()
    if normalized.startswith(UNC_EXTENDED_PREFIX):
        normalized = "\\" + normalized[len(UNC_EXTENDED_PREFIX) :]
    elif normalized.startswith(WINDOWS_EXTENDED_PREFIX):
        normalized = normalized[len(WINDOWS_EXTENDED_PREFIX) :]
    normalized = normalized.replace("/", "\\")
    if re.match(r"^[A-Za-z]:\\", normalized):
        normalized = os.path.normpath(normalized)
    return normalized


def path_exists(path_value: str) -> bool:
    if not path_value:
        return False
    try:
        return Path(path_value).exists()
    except OSError:
        return False


def is_temp_like_path(path_value: str, codex_home: Path) -> bool:
    lowered = normalize_windows_path(path_value).lower()
    temp_root = normalize_windows_path(tempfile.gettempdir()).lower()
    codex_tmp = normalize_windows_path(str(codex_home / ".tmp")).lower()
    agents_harnesses = normalize_windows_path(str(Path.home() / ".agents" / "harnesses")).lower()
    prefix_patterns = [temp_root, codex_tmp, agents_harnesses]
    contains_patterns = ["\\appdata\\local\\temp\\", "\\temp\\"]
    return any(pattern and lowered.startswith(pattern) for pattern in prefix_patterns if pattern) or any(
        pattern in lowered for pattern in contains_patterns
    )


def discover_worktree_roots(codex_home: Path, agents_home: Path) -> list[str]:
    roots = [
        codex_home / "harnesses",
        codex_home / "worktrees",
        agents_home / "harnesses",
        agents_home / "worktrees",
    ]
    return [str(root) for root in roots]


def discover_worktree_directories(codex_home: Path, agents_home: Path) -> list[Path]:
    directories: list[Path] = []
    seen: set[str] = set()
    for root_value in discover_worktree_roots(codex_home, agents_home):
        root = Path(root_value)
        if not root.exists() or not root.is_dir():
            continue
        for child in root.iterdir():
            if not child.is_dir():
                continue
            normalized = normalize_windows_path(str(child))
            if normalized in seen:
                continue
            seen.add(normalized)
            directories.append(child)
    return directories


def utc_timestamp_slug() -> str:
    return datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")


def epoch_to_iso(value: int | None) -> str:
    if value is None:
        return ""
    return datetime.fromtimestamp(value, timezone.utc).isoformat().replace("+00:00", "Z")


def directory_size(path: Path) -> int:
    total = 0
    for root, _dirs, files in os.walk(path):
        for name in files:
            file_path = Path(root) / name
            try:
                total += file_path.stat().st_size
            except OSError:
                continue
    return total


def count_files(path: Path) -> int:
    total = 0
    for _root, _dirs, files in os.walk(path):
        total += len(files)
    return total


def file_size(path: Path) -> int | None:
    try:
        return path.stat().st_size
    except OSError:
        return None


def count_lines(path: Path) -> int | None:
    if not path.exists():
        return None
    with path.open("r", encoding="utf-8", errors="replace") as handle:
        return sum(1 for _ in handle)


def age_in_days(path: Path) -> float:
    return (time.time() - path.stat().st_mtime) / 86400


def unique_path(path: Path) -> Path:
    if not path.exists():
        return path
    stem = path.stem
    suffix = path.suffix
    counter = 1
    while True:
        candidate = path.with_name(f"{stem}-{counter}{suffix}")
        if not candidate.exists():
            return candidate
        counter += 1


def dedupe_preserve_order(values: list[str]) -> list[str]:
    result: list[str] = []
    seen: set[str] = set()
    for value in values:
        if value in seen:
            continue
        seen.add(value)
        result.append(value)
    return result


def render_report_markdown(payload: dict[str, Any]) -> str:
    before = payload["before"]
    after = payload.get("after")
    lines = [
        "# Codex Maintenance Report",
        "",
        f"- Mode: `{payload['mode']}`",
        f"- Generated: `{payload['generated_at']}`",
        f"- Codex home: `{payload['codex_home']}`",
        f"- Codex running during inspect: `{before['codex_running']}`",
        "",
        "## Space Summary",
        "",
        f"- Active threads: `{before['threads']['active_count']}` totaling `{format_bytes(before['threads']['active_total_bytes'])}`",
        f"- Archived threads: `{before['threads']['archived_count']}` totaling `{format_bytes(before['threads']['archived_total_bytes'])}`",
        f"- Logs DB bundle: `{format_bytes((before['state_files']['logs_db_bytes'] or 0) + (before['state_files']['logs_db_wal_bytes'] or 0) + (before['state_files']['logs_db_shm_bytes'] or 0))}`",
        f"- State DB bundle: `{format_bytes((before['state_files']['state_db_bytes'] or 0) + (before['state_files']['state_db_wal_bytes'] or 0) + (before['state_files']['state_db_shm_bytes'] or 0))}`",
        "",
        "## Archive Candidates",
        "",
    ]

    candidates = before["threads"]["archive_candidates"]
    if candidates:
        for item in candidates[:10]:
            lines.append(
                f"- `{item['age_days']}` days | `{format_bytes(item['size_bytes'] or 0)}` | `{item['thread_id']}` | {item['title']}"
            )
    else:
        lines.append("- None")

    lines.extend(["", "## Largest Active Threads", ""])
    for item in before["threads"]["largest_active_threads"][:10]:
        lines.append(
            f"- `{format_bytes(item['size_bytes'] or 0)}` | `{item['age_days']}` days | `{item['thread_id']}` | {item['title']}"
        )

    lines.extend(["", "## Path Issues", ""])
    lines.append(
        f"- Active thread cwd values with `\\\\?\\` prefix: `{before['path_mismatches']['extended_prefix_count']}`"
    )
    lines.append(f"- Missing config projects: `{len(before['config_projects']['missing'])}`")
    lines.append(f"- Temp-like config projects: `{len(before['config_projects']['temp_like'])}`")

    lines.extend(["", "## Heavy Processes", ""])
    for row in before["processes"]["rows"][:10]:
        lines.append(
            f"- `{row.get('ProcessName')}` pid `{row.get('Id')}` working set `{format_bytes(int(row.get('WS', 0) or 0))}`"
        )

    if payload["actions"]:
        lines.extend(["", "## Actions", ""])
        for action in payload["actions"]:
            lines.append(f"- `{action['type']}`")

    if after:
        lines.extend(["", "## After Apply", ""])
        lines.append(
            f"- Active threads: `{after['threads']['active_count']}` totaling `{format_bytes(after['threads']['active_total_bytes'])}`"
        )
        lines.append(
            f"- Archived threads: `{after['threads']['archived_count']}` totaling `{format_bytes(after['threads']['archived_total_bytes'])}`"
        )
        lines.append(
            f"- Remaining `\\\\?\\` cwd values: `{after['path_mismatches']['extended_prefix_count']}`"
        )

    if payload["errors"]:
        lines.extend(["", "## Errors", ""])
        for error in payload["errors"]:
            lines.append(f"- {error}")

    return "\n".join(lines) + "\n"


def print_console_summary(payload: dict[str, Any], report_json: Path, report_md: Path) -> None:
    before = payload["before"]
    print("Codex maintenance summary")
    print(f"Mode: {payload['mode']}")
    print(f"Codex running: {before['codex_running']}")
    print(
        "Active threads: "
        f"{before['threads']['active_count']} "
        f"({format_bytes(before['threads']['active_total_bytes'])})"
    )
    print(
        "Archived threads: "
        f"{before['threads']['archived_count']} "
        f"({format_bytes(before['threads']['archived_total_bytes'])})"
    )
    print(f"Archive candidates: {len(before['threads']['archive_candidates'])}")
    print(f"Path prefix mismatches: {before['path_mismatches']['extended_prefix_count']}")
    if payload.get("after"):
        after = payload["after"]
        print(
            "After apply active threads: "
            f"{after['threads']['active_count']} "
            f"({format_bytes(after['threads']['active_total_bytes'])})"
        )
    if payload["errors"]:
        print("Errors:")
        for error in payload["errors"]:
            print(f"  - {error}")
    print(f"Report JSON: {report_json}")
    print(f"Report Markdown: {report_md}")


def format_bytes(value: int) -> str:
    units = ["B", "KB", "MB", "GB", "TB"]
    size = float(value)
    for unit in units:
        if size < 1024 or unit == units[-1]:
            if unit == "B":
                return f"{int(size)} {unit}"
            return f"{size:.1f} {unit}"
        size /= 1024
    return f"{size:.1f} TB"


if __name__ == "__main__":
    raise SystemExit(main())
