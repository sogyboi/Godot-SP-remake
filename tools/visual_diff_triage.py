#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
import zlib
from collections import deque
from datetime import datetime
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT = REPO_ROOT / "artifacts" / "visual_diff_triage"


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Rank screenshot diffs and write a static triage dashboard.")
    parser.add_argument("--baseline", type=Path, required=True, help="Baseline PNG or directory.")
    parser.add_argument("--current", type=Path, required=True, help="Current PNG or directory.")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--threshold", type=int, default=12)
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    out = args.out.expanduser()
    if not out.is_absolute():
        out = REPO_ROOT / out
    out.mkdir(parents=True, exist_ok=True)
    pairs = resolve_pairs(args.baseline, args.current)
    entries = []
    for baseline, current in pairs:
        try:
            entry = compare_pair(baseline, current, out, args.threshold)
        except Exception as exc:  # noqa: BLE001 - this is a diagnostic tool
            entry = {
                "target_id": current.stem,
                "baseline": str(baseline),
                "current": str(current),
                "status": "error",
                "error": str(exc),
            }
        entries.append(entry)
    entries.sort(key=lambda item: float(item.get("changed_ratio", 0.0)), reverse=True)
    payload = {
        "version": 1,
        "created_at": datetime.now().isoformat(timespec="seconds"),
        "baseline": str(args.baseline),
        "current": str(args.current),
        "threshold": args.threshold,
        "entries": entries,
        "summary": {
            "pairs": len(entries),
            "changed": sum(1 for item in entries if float(item.get("changed_ratio", 0.0)) > 0.0),
            "max_changed_ratio": max((float(item.get("changed_ratio", 0.0)) for item in entries), default=0.0),
        },
    }
    json_path = out / "visual_diff_triage.json"
    md_path = out / "visual_diff_triage.md"
    html_path = out / "visual_diff_triage.html"
    json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    md_path.write_text(render_markdown(payload), encoding="utf-8")
    html_path.write_text(render_html(payload, out), encoding="utf-8")
    print(f"VISUAL_DIFF_TRIAGE_OK pairs={len(entries)} changed={payload['summary']['changed']}")
    print(f"report={json_path}")
    print(f"dashboard={html_path}")
    return 0


def resolve_pairs(baseline: Path, current: Path) -> list[tuple[Path, Path]]:
    baseline = baseline.expanduser()
    current = current.expanduser()
    if baseline.is_file() and current.is_file():
        return [(baseline, current)]
    pairs: list[tuple[Path, Path]] = []
    current_files = {path.name: path for path in current.rglob("*.png")} if current.is_dir() else {}
    if baseline.is_dir():
        for base_file in baseline.rglob("*.png"):
            match = current_files.get(base_file.name)
            if match is not None:
                pairs.append((base_file, match))
    return pairs


def compare_pair(baseline: Path, current: Path, out: Path, threshold: int) -> dict[str, Any]:
    base_image = read_png_rgba(baseline)
    current_image = read_png_rgba(current)
    if base_image["width"] != current_image["width"] or base_image["height"] != current_image["height"]:
        raise ValueError("image sizes differ")
    width = int(base_image["width"])
    height = int(base_image["height"])
    base_pixels = base_image["pixels"]
    current_pixels = current_image["pixels"]
    diff_pixels = bytearray(width * height * 4)
    changed_mask = [False] * (width * height)
    changed = 0
    min_x = width
    min_y = height
    max_x = -1
    max_y = -1
    for index in range(width * height):
        offset = index * 4
        delta = max(abs(base_pixels[offset + channel] - current_pixels[offset + channel]) for channel in range(3))
        if delta > threshold:
            changed_mask[index] = True
            changed += 1
            x = index % width
            y = index // width
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)
            diff_pixels[offset:offset + 4] = bytes((255, 110, 0, 255))
        else:
            gray = int(sum(current_pixels[offset:offset + 3]) / 3)
            diff_pixels[offset:offset + 4] = bytes((gray, gray, gray, 255))
    components = connected_components(changed_mask, width, height)
    diff_name = f"{current.stem}__diff.png"
    diff_path = out / "diffs" / diff_name
    diff_path.parent.mkdir(parents=True, exist_ok=True)
    write_png_rgba(diff_path, width, height, bytes(diff_pixels))
    metadata = read_capture_metadata(current)
    return {
        "target_id": current.stem,
        "status": "ok",
        "baseline": str(baseline),
        "current": str(current),
        "diff": str(diff_path),
        "changed_pixels": changed,
        "changed_ratio": changed / float(width * height) if width and height else 0.0,
        "severity": severity_for_ratio(changed / float(width * height) if width and height else 0.0),
        "bounds": {} if changed == 0 else {"x": min_x, "y": min_y, "w": max_x - min_x + 1, "h": max_y - min_y + 1},
        "regions": components[:20],
        "likely_owner": metadata.get("target_id", current.stem),
        "profile": metadata.get("profile", ""),
        "warnings": metadata.get("warnings", []),
    }


def connected_components(mask: list[bool], width: int, height: int) -> list[dict[str, Any]]:
    seen = [False] * len(mask)
    regions: list[dict[str, Any]] = []
    for index, value in enumerate(mask):
        if not value or seen[index]:
            continue
        queue: deque[int] = deque([index])
        seen[index] = True
        count = 0
        min_x = width
        min_y = height
        max_x = -1
        max_y = -1
        while queue:
            current = queue.popleft()
            count += 1
            x = current % width
            y = current // width
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if nx < 0 or ny < 0 or nx >= width or ny >= height:
                    continue
                ni = ny * width + nx
                if mask[ni] and not seen[ni]:
                    seen[ni] = True
                    queue.append(ni)
        if count >= 8:
            regions.append({"changed_pixels": count, "bounds": {"x": min_x, "y": min_y, "w": max_x - min_x + 1, "h": max_y - min_y + 1}})
    regions.sort(key=lambda item: int(item["changed_pixels"]), reverse=True)
    return regions


def read_capture_metadata(image_path: Path) -> dict[str, Any]:
    metadata_path = image_path.with_suffix(".json")
    if not metadata_path.exists():
        return {}
    try:
        parsed = json.loads(metadata_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return parsed if isinstance(parsed, dict) else {}


def read_png_rgba(path: Path) -> dict[str, Any]:
    data = path.read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("not a PNG")
    offset = 8
    width = height = color_type = bit_depth = interlace = None
    idat = bytearray()
    while offset < len(data):
        length = struct.unpack(">I", data[offset:offset + 4])[0]
        chunk_type = data[offset + 4:offset + 8]
        chunk = data[offset + 8:offset + 8 + length]
        offset += 12 + length
        if chunk_type == b"IHDR":
            width, height, bit_depth, color_type, _compression, _filter, interlace = struct.unpack(">IIBBBBB", chunk)
        elif chunk_type == b"IDAT":
            idat.extend(chunk)
        elif chunk_type == b"IEND":
            break
    if bit_depth != 8 or interlace != 0 or color_type not in (2, 6):
        raise ValueError("only non-interlaced 8-bit RGB/RGBA PNGs are supported")
    channels = 4 if color_type == 6 else 3
    raw = zlib.decompress(bytes(idat))
    stride = width * channels
    pixels = bytearray(width * height * 4)
    prev = bytearray(stride)
    pos = 0
    out_pos = 0
    for _y in range(height):
        filter_type = raw[pos]
        pos += 1
        row = bytearray(raw[pos:pos + stride])
        pos += stride
        unfilter_row(row, prev, channels, filter_type)
        for x in range(width):
            source = x * channels
            pixels[out_pos:out_pos + 3] = row[source:source + 3]
            pixels[out_pos + 3] = row[source + 3] if channels == 4 else 255
            out_pos += 4
        prev = row
    return {"width": width, "height": height, "pixels": bytes(pixels)}


def unfilter_row(row: bytearray, prev: bytearray, channels: int, filter_type: int) -> None:
    for i in range(len(row)):
        left = row[i - channels] if i >= channels else 0
        up = prev[i]
        up_left = prev[i - channels] if i >= channels else 0
        if filter_type == 1:
            row[i] = (row[i] + left) & 0xFF
        elif filter_type == 2:
            row[i] = (row[i] + up) & 0xFF
        elif filter_type == 3:
            row[i] = (row[i] + math.floor((left + up) / 2)) & 0xFF
        elif filter_type == 4:
            row[i] = (row[i] + paeth(left, up, up_left)) & 0xFF
        elif filter_type != 0:
            raise ValueError(f"unsupported PNG filter {filter_type}")


def paeth(a: int, b: int, c: int) -> int:
    p = a + b - c
    pa = abs(p - a)
    pb = abs(p - b)
    pc = abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def write_png_rgba(path: Path, width: int, height: int, pixels: bytes) -> None:
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(pixels[start:start + stride])
    chunks = [
        png_chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)),
        png_chunk(b"IDAT", zlib.compress(bytes(raw), 6)),
        png_chunk(b"IEND", b""),
    ]
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + b"".join(chunks))


def png_chunk(chunk_type: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", zlib.crc32(chunk_type + data) & 0xFFFFFFFF)


def severity_for_ratio(ratio: float) -> str:
    if ratio <= 0:
        return "none"
    if ratio >= 0.01:
        return "high"
    if ratio >= 0.001:
        return "medium"
    return "low"


def render_markdown(payload: dict[str, Any]) -> str:
    lines = ["# Visual Diff Triage", "", f"- Pairs: `{payload['summary']['pairs']}`", f"- Changed: `{payload['summary']['changed']}`", ""]
    for entry in payload["entries"]:
        lines.append(f"- `{entry.get('target_id')}` {entry.get('severity')} ratio `{entry.get('changed_ratio', 0):.6f}` pixels `{entry.get('changed_pixels', 0)}` diff `{entry.get('diff', '')}`")
    return "\n".join(lines) + "\n"


def render_html(payload: dict[str, Any], out: Path) -> str:
    rows = []
    for entry in payload["entries"]:
        diff = Path(entry.get("diff", ""))
        diff_rel = diff.relative_to(out).as_posix() if diff.exists() and diff.is_relative_to(out) else str(diff)
        rows.append(
            "<tr>"
            f"<td>{entry.get('target_id')}</td><td>{entry.get('severity')}</td>"
            f"<td>{float(entry.get('changed_ratio', 0.0)):.6f}</td><td>{entry.get('changed_pixels', 0)}</td>"
            f"<td><img src=\"{diff_rel}\" width=\"160\"></td>"
            f"<td><code>{entry.get('likely_owner', '')}</code></td>"
            "</tr>"
        )
    return """<!doctype html>
<meta charset="utf-8">
<title>Visual Diff Triage</title>
<style>body{font-family:Arial,sans-serif;margin:24px;background:#111;color:#eee}table{border-collapse:collapse;width:100%}td,th{border:1px solid #444;padding:8px;vertical-align:top}img{image-rendering:auto;background:#222}code{color:#ffd27a}</style>
<h1>Visual Diff Triage</h1>
<table><thead><tr><th>Target</th><th>Severity</th><th>Ratio</th><th>Pixels</th><th>Diff</th><th>Likely Owner</th></tr></thead><tbody>
""" + "\n".join(rows) + "\n</tbody></table>\n"


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
