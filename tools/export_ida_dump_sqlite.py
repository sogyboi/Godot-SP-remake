#!/usr/bin/env python3
"""Export a live IDA MCP database into a normalized SQLite file.

This keeps one pseudocode copy per function and stores the rest of the data
in normalized tables so the dump stays practical instead of ballooning with
duplicate blobs.
"""

from __future__ import annotations

import argparse
import json
import sqlite3
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterable


def utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat()


class IdaMcpClient:
    def __init__(self, host: str, port: int) -> None:
        self.url = f"http://{host}:{port}/mcp"
        self._rpc_id = 1
        self._initialized = False

    def _call(self, method: str, params: dict[str, Any] | None = None) -> dict[str, Any]:
        payload = json.dumps(
            {
                "jsonrpc": "2.0",
                "id": self._rpc_id,
                "method": method,
                "params": params or {},
            }
        ).encode("utf-8")
        self._rpc_id += 1
        request = urllib.request.Request(
            self.url,
            data=payload,
            headers={
                "Content-Type": "application/json",
                "Accept": "application/json",
            },
        )
        with urllib.request.urlopen(request, timeout=300) as response:
            result = json.load(response)
        if "error" in result:
            raise RuntimeError(f"MCP {method} error: {result['error']}")
        return result["result"]

    def initialize(self) -> None:
        if self._initialized:
            return
        self._call(
            "initialize",
            {
                "protocolVersion": "2025-06-18",
                "capabilities": {"elicitation": {"form": {}}},
                "clientInfo": {
                    "name": "codex-mcp-client",
                    "title": "Codex",
                    "version": "0.126.0-alpha.8",
                },
            },
        )
        self._initialized = True

    def tool(self, name: str, arguments: dict[str, Any]) -> Any:
        result = self._call("tools/call", {"name": name, "arguments": arguments})
        if result.get("isError"):
            raise RuntimeError(f"Tool {name} returned isError=true")
        if "structuredContent" in result:
            structured = result["structuredContent"]
            if isinstance(structured, dict) and "_download_url" in structured:
                with urllib.request.urlopen(structured["_download_url"], timeout=300) as response:
                    return json.load(response)
            return structured
        content = result.get("content") or []
        if content and isinstance(content[0], dict) and "text" in content[0]:
            text = content[0]["text"]
            try:
                return json.loads(text)
            except json.JSONDecodeError:
                return text
        return result

    def read_resource(self, uri: str) -> Any:
        result = self._call("resources/read", {"uri": uri})
        contents = result.get("contents") or []
        if not contents:
            return None
        text = contents[0].get("text", "")
        return json.loads(text) if text else None


def open_db(path: Path) -> sqlite3.Connection:
    path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(path)
    conn.execute("PRAGMA foreign_keys = ON")
    conn.execute("PRAGMA journal_mode = WAL")
    conn.execute("PRAGMA synchronous = NORMAL")
    conn.execute("PRAGMA temp_store = MEMORY")
    return conn


def bootstrap_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE TABLE IF NOT EXISTS meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS segments (
            start_addr TEXT PRIMARY KEY,
            end_addr TEXT NOT NULL,
            name TEXT NOT NULL,
            size_hex TEXT NOT NULL,
            permissions TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS entrypoints (
            addr TEXT PRIMARY KEY,
            name TEXT,
            ordinal INTEGER
        );

        CREATE TABLE IF NOT EXISTS structs (
            name TEXT PRIMARY KEY,
            size_hex TEXT NOT NULL,
            is_union INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS local_types (
            ordinal INTEGER PRIMARY KEY,
            name TEXT,
            type_text TEXT
        );

        CREATE TABLE IF NOT EXISTS strings (
            addr TEXT PRIMARY KEY,
            text TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS functions (
            addr TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            size_hex TEXT NOT NULL,
            size_int INTEGER NOT NULL,
            has_type INTEGER NOT NULL DEFAULT 0,
            decompile_status TEXT NOT NULL DEFAULT 'pending',
            decompile_error TEXT,
            decompile_len INTEGER NOT NULL DEFAULT 0,
            callees_scanned INTEGER NOT NULL DEFAULT 0,
            callees_more INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT
        );

        CREATE TABLE IF NOT EXISTS pseudocode (
            addr TEXT PRIMARY KEY REFERENCES functions(addr) ON DELETE CASCADE,
            code TEXT
        );

        CREATE TABLE IF NOT EXISTS call_edges (
            caller_addr TEXT NOT NULL,
            callee_addr TEXT NOT NULL,
            callee_name TEXT,
            callee_type TEXT,
            PRIMARY KEY (caller_addr, callee_addr, callee_name)
        );

        CREATE INDEX IF NOT EXISTS idx_functions_name ON functions(name);
        CREATE INDEX IF NOT EXISTS idx_functions_status ON functions(decompile_status);
        CREATE INDEX IF NOT EXISTS idx_functions_size ON functions(size_int);
        CREATE INDEX IF NOT EXISTS idx_strings_text ON strings(text);
        CREATE INDEX IF NOT EXISTS idx_call_edges_caller ON call_edges(caller_addr);
        CREATE INDEX IF NOT EXISTS idx_call_edges_callee ON call_edges(callee_addr);

        CREATE VIEW IF NOT EXISTS function_bundle AS
        SELECT
            f.addr,
            f.name,
            f.size_hex,
            f.size_int,
            f.has_type,
            f.decompile_status,
            f.decompile_error,
            f.decompile_len,
            f.callees_scanned,
            f.callees_more,
            p.code
        FROM functions AS f
        LEFT JOIN pseudocode AS p USING(addr);
        """
    )
    conn.commit()


def set_meta(conn: sqlite3.Connection, key: str, value: Any) -> None:
    conn.execute(
        "INSERT INTO meta(key, value) VALUES(?, ?) "
        "ON CONFLICT(key) DO UPDATE SET value=excluded.value",
        (key, json.dumps(value) if not isinstance(value, str) else value),
    )


def write_static_tables(client: IdaMcpClient, conn: sqlite3.Connection, survey: dict[str, Any]) -> None:
    metadata = client.read_resource("ida://idb/metadata") or {}
    segments = client.read_resource("ida://idb/segments") or []
    entrypoints = client.read_resource("ida://idb/entrypoints") or []
    structs = client.read_resource("ida://structs") or []
    local_types = client.read_resource("ida://types") or []

    set_meta(conn, "export_started_at", utc_now())
    set_meta(conn, "ida_mcp_url", client.url)
    set_meta(conn, "survey_binary_minimal", survey)
    set_meta(conn, "idb_metadata", metadata)

    conn.executemany(
        "INSERT OR REPLACE INTO segments(start_addr, end_addr, name, size_hex, permissions) "
        "VALUES(?, ?, ?, ?, ?)",
        [
            (
                item.get("start"),
                item.get("end"),
                item.get("name"),
                item.get("size"),
                item.get("permissions"),
            )
            for item in segments
            if isinstance(item, dict) and "start" in item
        ],
    )

    conn.executemany(
        "INSERT OR REPLACE INTO entrypoints(addr, name, ordinal) VALUES(?, ?, ?)",
        [
            (
                item.get("addr"),
                item.get("name"),
                item.get("ordinal"),
            )
            for item in entrypoints
            if isinstance(item, dict) and "addr" in item
        ],
    )

    conn.executemany(
        "INSERT OR REPLACE INTO structs(name, size_hex, is_union) VALUES(?, ?, ?)",
        [
            (
                item.get("name"),
                item.get("size"),
                1 if item.get("is_union") else 0,
            )
            for item in structs
            if isinstance(item, dict) and "name" in item
        ],
    )

    conn.executemany(
        "INSERT OR REPLACE INTO local_types(ordinal, name, type_text) VALUES(?, ?, ?)",
        [
            (
                item.get("ordinal"),
                item.get("name"),
                item.get("type"),
            )
            for item in local_types
            if isinstance(item, dict) and "ordinal" in item
        ],
    )
    conn.commit()


def iter_function_pages(
    client: IdaMcpClient,
    page_size: int,
    name_filter: str,
    max_functions: int | None,
) -> Iterable[list[dict[str, Any]]]:
    offset = 0
    emitted = 0
    while True:
        remaining = page_size if max_functions is None else min(page_size, max_functions - emitted)
        if remaining <= 0:
            return
        result = client.tool(
            "func_query",
            {
                "queries": {
                    "filter": name_filter,
                    "offset": offset,
                    "count": remaining,
                    "sort_by": "addr",
                }
            },
        )
        rows = (result.get("result") or [])[0]
        data = rows.get("data") or []
        page = [item for item in data if isinstance(item, dict) and "addr" in item]
        if not page:
            return
        yield page
        emitted += len(page)
        next_offset = rows.get("next_offset")
        if next_offset is None or next_offset <= offset:
            return
        offset = next_offset


def load_functions(
    client: IdaMcpClient,
    conn: sqlite3.Connection,
    page_size: int,
    name_filter: str,
    max_functions: int | None,
) -> int:
    total = 0
    started = time.time()
    for page_no, page in enumerate(iter_function_pages(client, page_size, name_filter, max_functions), start=1):
        rows = []
        for item in page:
            size_hex = item.get("size") or "0x0"
            try:
                size_int = int(size_hex, 16)
            except ValueError:
                size_int = int(item.get("size_int") or 0)
            rows.append(
                (
                    item["addr"],
                    item.get("name") or item["addr"],
                    size_hex,
                    size_int,
                    1 if item.get("has_type") else 0,
                    utc_now(),
                )
            )
        conn.executemany(
            """
            INSERT INTO functions(addr, name, size_hex, size_int, has_type, updated_at)
            VALUES(?, ?, ?, ?, ?, ?)
            ON CONFLICT(addr) DO UPDATE SET
                name=excluded.name,
                size_hex=excluded.size_hex,
                size_int=excluded.size_int,
                has_type=excluded.has_type,
                updated_at=excluded.updated_at
            """,
            rows,
        )
        conn.commit()
        total += len(rows)
        if page_no % 10 == 0 or len(rows) < page_size:
            elapsed = time.time() - started
            print(
                f"[functions] pages={page_no} rows={total} elapsed={elapsed:.1f}s",
                flush=True,
            )
    set_meta(conn, "functions_loaded_at", utc_now())
    conn.commit()
    return total


def load_strings(client: IdaMcpClient, conn: sqlite3.Connection, page_size: int) -> int:
    offset = 0
    total = 0
    started = time.time()
    while True:
        result = client.tool("find_regex", {"pattern": ".", "limit": page_size, "offset": offset})
        matches = result.get("matches") or []
        if not matches:
            break
        conn.executemany(
            "INSERT OR REPLACE INTO strings(addr, text) VALUES(?, ?)",
            [
                (item.get("addr"), item.get("string"))
                for item in matches
                if isinstance(item, dict) and "addr" in item
            ],
        )
        conn.commit()
        total += len(matches)
        cursor = result.get("cursor") or {}
        next_offset = cursor.get("next")
        if total % (page_size * 20) == 0:
            elapsed = time.time() - started
            print(f"[strings] rows={total} elapsed={elapsed:.1f}s", flush=True)
        if next_offset is None or next_offset <= offset:
            break
        offset = next_offset
    set_meta(conn, "strings_loaded_at", utc_now())
    conn.commit()
    return total


def batched(items: list[str], batch_size: int) -> Iterable[list[str]]:
    for index in range(0, len(items), batch_size):
        yield items[index : index + batch_size]


def load_call_edges(client: IdaMcpClient, conn: sqlite3.Connection, batch_size: int, max_functions: int | None) -> int:
    addrs = [row[0] for row in conn.execute("SELECT addr FROM functions ORDER BY addr").fetchall()]
    if max_functions is not None:
        addrs = addrs[:max_functions]
    total_edges = 0
    started = time.time()
    for batch_no, batch in enumerate(batched(addrs, batch_size), start=1):
        result = client.tool("callees", {"addrs": batch, "limit": 500})
        rows = result.get("result") or []
        edge_rows: list[tuple[str, str, str | None, str | None]] = []
        function_updates: list[tuple[int, int, str]] = []
        for item in rows:
            caller_addr = item.get("addr")
            if not caller_addr:
                continue
            callees = item.get("callees") or []
            for callee in callees:
                edge_rows.append(
                    (
                        caller_addr,
                        callee.get("addr"),
                        callee.get("name"),
                        callee.get("type"),
                    )
                )
            function_updates.append((1, 1 if item.get("more") else 0, caller_addr))
        if edge_rows:
            conn.executemany(
                """
                INSERT OR IGNORE INTO call_edges(caller_addr, callee_addr, callee_name, callee_type)
                VALUES(?, ?, ?, ?)
                """,
                edge_rows,
            )
        if function_updates:
            conn.executemany(
                "UPDATE functions SET callees_scanned=?, callees_more=? WHERE addr=?",
                function_updates,
            )
        conn.commit()
        total_edges += len(edge_rows)
        if batch_no % 20 == 0 or len(batch) < batch_size:
            elapsed = time.time() - started
            print(
                f"[call_edges] batches={batch_no} edges={total_edges} elapsed={elapsed:.1f}s",
                flush=True,
            )
    set_meta(conn, "call_edges_loaded_at", utc_now())
    conn.commit()
    return total_edges


def decompile_functions(
    client: IdaMcpClient,
    conn: sqlite3.Connection,
    commit_every: int,
    max_functions: int | None,
) -> tuple[int, int]:
    query = """
        SELECT addr
        FROM functions
        WHERE decompile_status != 'done'
        ORDER BY size_int ASC, addr ASC
    """
    pending = [row[0] for row in conn.execute(query).fetchall()]
    if max_functions is not None:
        pending = pending[:max_functions]
    done = 0
    errors = 0
    started = time.time()
    for index, addr in enumerate(pending, start=1):
        status = "done"
        error_text = None
        code = None
        code_len = 0
        for attempt in range(3):
            try:
                result = client.tool("decompile", {"addr": addr})
                code = result.get("code")
                error_text = result.get("error")
                break
            except (RuntimeError, urllib.error.URLError, TimeoutError) as exc:
                error_text = str(exc)
                if attempt == 2:
                    status = "error"
                else:
                    time.sleep(0.5 * (attempt + 1))
        if code is not None:
            code_len = len(code)
            conn.execute(
                "INSERT OR REPLACE INTO pseudocode(addr, code) VALUES(?, ?)",
                (addr, code),
            )
        else:
            status = "error"
            conn.execute("DELETE FROM pseudocode WHERE addr = ?", (addr,))
        conn.execute(
            """
            UPDATE functions
            SET decompile_status = ?, decompile_error = ?, decompile_len = ?, updated_at = ?
            WHERE addr = ?
            """,
            (status, error_text, code_len, utc_now(), addr),
        )
        done += 1
        if status != "done":
            errors += 1
        if index % commit_every == 0:
            conn.commit()
            elapsed = time.time() - started
            rate = done / elapsed if elapsed else 0.0
            print(
                f"[decompile] done={done}/{len(pending)} errors={errors} rate={rate:.1f}/s elapsed={elapsed:.1f}s",
                flush=True,
            )
    conn.commit()
    set_meta(conn, "decompile_completed_at", utc_now())
    conn.commit()
    return done, errors


def finalize(conn: sqlite3.Connection, vacuum: bool) -> None:
    set_meta(conn, "export_completed_at", utc_now())
    conn.commit()
    conn.execute("PRAGMA wal_checkpoint(FULL)")
    conn.execute("PRAGMA journal_mode = DELETE")
    conn.commit()
    if vacuum:
        print("[sqlite] vacuuming", flush=True)
        conn.execute("VACUUM")
        conn.commit()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        default="outputs/libgame_ida_dump.sqlite",
        help="Path to the output SQLite file",
    )
    parser.add_argument("--host", default="127.0.0.1", help="IDA MCP host")
    parser.add_argument("--port", type=int, default=13337, help="IDA MCP port")
    parser.add_argument("--page-size", type=int, default=500, help="Functions per page")
    parser.add_argument(
        "--string-page-size",
        type=int,
        default=500,
        help="String rows per page (find_regex max is 500)",
    )
    parser.add_argument("--call-batch-size", type=int, default=200, help="Functions per callees batch")
    parser.add_argument("--commit-every", type=int, default=100, help="Commit every N decompiles")
    parser.add_argument(
        "--function-filter",
        default="*",
        help="Glob filter for function names",
    )
    parser.add_argument(
        "--max-functions",
        type=int,
        default=None,
        help="Limit functions for a smaller test export",
    )
    parser.add_argument("--skip-strings", action="store_true", help="Skip the strings table")
    parser.add_argument("--skip-callees", action="store_true", help="Skip call edge extraction")
    parser.add_argument("--skip-decompile", action="store_true", help="Skip pseudocode extraction")
    parser.add_argument("--no-vacuum", action="store_true", help="Skip final VACUUM")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    output_path = Path(args.output).resolve()
    print(f"[setup] output={output_path}", flush=True)

    client = IdaMcpClient(args.host, args.port)
    client.initialize()
    warmup = client.tool(
        "server_warmup",
        {"wait_auto_analysis": True, "build_caches": True, "init_hexrays": True},
    )
    health = client.tool("server_health", {})
    survey = client.tool("survey_binary", {"detail_level": "minimal"})
    statistics = survey.get("statistics") or {}
    print(
        "[survey] "
        f"functions={statistics.get('total_functions')} "
        f"strings={statistics.get('total_strings')} "
        f"module={survey.get('metadata', {}).get('module')}",
        flush=True,
    )
    if health.get("status") != "ok":
        raise RuntimeError(f"IDA MCP unhealthy: {health}")
    if not health.get("hexrays_ready"):
        raise RuntimeError("Hex-Rays is not ready; cannot export pseudocode.")

    conn = open_db(output_path)
    try:
        bootstrap_schema(conn)
        set_meta(conn, "server_warmup", warmup)
        set_meta(conn, "server_health", health)
        write_static_tables(client, conn, survey)

        functions_loaded = load_functions(
            client,
            conn,
            args.page_size,
            args.function_filter,
            args.max_functions,
        )
        print(f"[functions] loaded={functions_loaded}", flush=True)

        if not args.skip_strings:
            strings_loaded = load_strings(client, conn, args.string_page_size)
            print(f"[strings] loaded={strings_loaded}", flush=True)

        if not args.skip_callees:
            edges_loaded = load_call_edges(client, conn, args.call_batch_size, args.max_functions)
            print(f"[call_edges] loaded={edges_loaded}", flush=True)

        if not args.skip_decompile:
            done, errors = decompile_functions(client, conn, args.commit_every, args.max_functions)
            print(f"[decompile] completed={done} errors={errors}", flush=True)

        finalize(conn, vacuum=not args.no_vacuum)
    finally:
        conn.close()

    file_size = output_path.stat().st_size if output_path.exists() else 0
    print(
        f"[done] sqlite={output_path} size_bytes={file_size} size_mb={file_size / (1024 * 1024):.2f}",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\n[interrupt] export stopped by user", file=sys.stderr)
        raise SystemExit(130)
