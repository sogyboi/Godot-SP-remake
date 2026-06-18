#!/usr/bin/env python3
"""Build a focused visual evidence pack for the block registry/gallery pass."""

from __future__ import annotations

import json
import shutil
import textwrap
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw


OUT_ROOT = Path("artifacts/video_driven_block_polish")

EVIDENCE_ROWS: list[dict[str, Any]] = [
    {
        "label": "Lock/chain overlay",
        "source": "artifacts/og_block_taxonomy_audit/evidence_crops/01_06_00894s_board_crop.jpg",
        "status": "strong positive",
        "note": "Clear chain overlays on colored tiles; use as P0 lock reference.",
    },
    {
        "label": "Skull timer + bomb",
        "source": "artifacts/og_block_taxonomy_audit/evidence_crops/02_002_2eembusldWI_470s_snapshot_special_blocks_board_crop.jpg",
        "status": "strong positive",
        "note": "Skull timer counters and bomb tile; keep separate from Bone.",
    },
    {
        "label": "Skull timer + rainbow",
        "source": "artifacts/og_block_taxonomy_audit/evidence_crops/03_03_00424s_board_crop.jpg",
        "status": "strong positive",
        "note": "Cleaner skull timer proof plus rainbow tile presence.",
    },
    {
        "label": "Player specials + rainbow",
        "source": "artifacts/og_block_taxonomy_audit/evidence_crops/05_001_fNzfsoCqBLU_439s_snapshot_special_blocks_board_crop.jpg",
        "status": "positive",
        "note": "Mixed reference for sword, potion, rainbow, arrow-like specials.",
    },
    {
        "label": "Ghost negative control",
        "source": "artifacts/og_block_taxonomy_audit/evidence_crops/04_007_a_aGtDazzuk_485s_snapshot_special_blocks_board_crop.jpg",
        "status": "rejected",
        "note": "Ghost is enemy/context evidence, not a board-cell proof.",
    },
    {
        "label": "X2 split packet",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/double_x2.png",
        "status": "reference art",
        "note": "Supports X2 as separate from X Block / Iron.",
    },
    {
        "label": "Ivy art target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/ivy.png",
        "status": "reference art",
        "note": "Static Ivy target; no clean create/remove video yet.",
    },
    {
        "label": "Ice enhanced target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/ice.png",
        "status": "reference art",
        "note": "Modifier/enhanced family; ice-area footage is not direct proof.",
    },
    {
        "label": "Shift/Moveable target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/shift_cyan.png",
        "status": "reference art",
        "note": "Use as merged Shift/Moveable family target.",
    },
    {
        "label": "Bone skull target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/bone_skull.png",
        "status": "reference art",
        "note": "Bone reference; not Skull Timer.",
    },
    {
        "label": "Bone pile target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/bone_pile.png",
        "status": "reference art",
        "note": "Bone wrapped/end-state reference.",
    },
    {
        "label": "Pipe gate target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/pipe_gate.png",
        "status": "reference art",
        "note": "Pipe as handler/gate, not ordinary tile.",
    },
    {
        "label": "Pipe barrel target",
        "source": "artifacts/og_video_deep_dive/special_blocks/reference_art/crops/pipe_barrel.png",
        "status": "reference art",
        "note": "Pipe output/active-state reference.",
    },
]


def _copy_rows(rows: list[dict[str, Any]], out_root: Path) -> list[dict[str, Any]]:
    copied: list[dict[str, Any]] = []
    image_dir = out_root / "images"
    image_dir.mkdir(parents=True, exist_ok=True)
    for index, row in enumerate(rows, start=1):
        source = Path(row["source"])
        copied_row = dict(row)
        copied_row["exists"] = source.exists()
        if source.exists():
            suffix = source.suffix.lower() or ".png"
            safe_label = "".join(ch.lower() if ch.isalnum() else "_" for ch in row["label"]).strip("_")
            target = image_dir / f"{index:02d}_{safe_label}{suffix}"
            shutil.copy2(source, target)
            copied_row["artifact"] = target.as_posix()
        else:
            copied_row["artifact"] = ""
        copied.append(copied_row)
    return copied


def _write_contact_sheet(rows: list[dict[str, Any]], out_path: Path) -> None:
    visible_rows = [row for row in rows if row.get("artifact")]
    cols = 4
    thumb_w, thumb_h, label_h = 220, 168, 104
    total_rows = (len(visible_rows) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * thumb_w, total_rows * (thumb_h + label_h) + 36), (18, 18, 18))
    draw = ImageDraw.Draw(sheet)
    draw.text((10, 10), "Video-Driven Block Polish Evidence", fill=(245, 235, 210))
    for index, row in enumerate(visible_rows):
        x = (index % cols) * thumb_w
        y = 36 + (index // cols) * (thumb_h + label_h)
        image_path = Path(row["artifact"])
        with Image.open(image_path) as image:
            image = image.convert("RGB")
            image.thumbnail((thumb_w - 10, thumb_h - 10), Image.Resampling.LANCZOS)
            sheet.paste(image, (x + (thumb_w - image.width) // 2, y + (thumb_h - image.height) // 2))
        draw.rectangle((x, y, x + thumb_w - 1, y + thumb_h + label_h - 1), outline=(76, 76, 76))
        title = textwrap.wrap(f"{index + 1}. {row['label']}", width=28)
        note = textwrap.wrap(str(row["note"]), width=30)
        label = "\n".join(title[:2] + [str(row["status"])] + note[:2])
        draw.multiline_text((x + 6, y + thumb_h + 6), label, fill=(235, 235, 235), spacing=2)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, "JPEG", quality=90)


def _write_readme(rows: list[dict[str, Any]], out_path: Path) -> None:
    lines = [
        "# Video-Driven Block Polish Evidence",
        "",
        "Focused evidence pack for the special-block registry and gallery cleanup.",
        "",
        "This artifact intentionally separates strong positive board evidence from reference art and false-positive controls.",
        "",
        "| Label | Status | Artifact | Note |",
        "|---|---|---|---|",
    ]
    for row in rows:
        artifact = row.get("artifact") or row["source"]
        lines.append(f"| {row['label']} | {row['status']} | `{artifact}` | {row['note']} |")
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    copied = _copy_rows(EVIDENCE_ROWS, OUT_ROOT)
    (OUT_ROOT / "manifest.json").write_text(json.dumps({"rows": copied}, indent=2), encoding="utf-8")
    _write_contact_sheet(copied, OUT_ROOT / "video_driven_block_polish_contact_sheet.jpg")
    _write_readme(copied, OUT_ROOT / "README.md")
    missing = [row["source"] for row in copied if not row["exists"]]
    if missing:
        print("VIDEO_DRIVEN_BLOCK_POLISH_PACKAGER_WARN missing=" + json.dumps(missing))
    print(f"VIDEO_DRIVEN_BLOCK_POLISH_PACKAGER_OK rows={len(copied)} output={OUT_ROOT.as_posix()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
