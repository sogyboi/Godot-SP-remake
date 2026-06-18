
from PIL import Image
import json, os

base = os.path.dirname(os.path.abspath(__file__))

def find_sprite_regions(img_path, min_size=30):
    """Find bounding boxes of non-transparent regions in an atlas."""
    img = Image.open(img_path).convert("RGBA")
    w, h = img.size
    pixels = img.load()

    # Create a visited bitmap
    visited = [[False]*w for _ in range(h)]

    regions = []

    # Simple scanline approach: find connected components of non-transparent pixels
    # But for atlases, we can use a simpler approach: flood fill from non-transparent pixels

    for y in range(0, h, 4):  # Scan every 4th row for speed
        for x in range(0, w, 4):
            if not visited[y][x] and pixels[x, y][3] > 10:  # Alpha > 10
                # Flood fill to find bounding box
                min_x, min_y, max_x, max_y = w, h, 0, 0
                stack = [(x, y)]
                while stack:
                    cx, cy = stack.pop()
                    if cx < 0 or cx >= w or cy < 0 or cy >= h:
                        continue
                    if visited[cy][cx]:
                        continue
                    if pixels[cx, cy][3] <= 10:
                        continue
                    visited[cy][cx] = True
                    min_x = min(min_x, cx)
                    min_y = min(min_y, cy)
                    max_x = max(max_x, cx)
                    max_y = max(max_y, cy)
                    stack.extend([(cx+1, cy), (cx-1, cy), (cx, cy+1), (cx, cy-1)])

                rw = max_x - min_x + 1
                rh = max_y - min_y + 1
                if rw >= min_size and rh >= min_size:
                    regions.append({
                        "x": min_x, "y": min_y,
                        "w": rw, "h": rh,
                        "cx": (min_x + max_x) // 2,
                        "cy": (min_y + max_y) // 2
                    })

    # Deduplicate overlapping regions
    regions.sort(key=lambda r: (r["y"], r["x"]))
    merged = []
    for r in regions:
        found = False
        for m in merged:
            # Check overlap
            if (r["x"] < m["x"] + m["w"] and r["x"] + r["w"] > m["x"] and
                r["y"] < m["y"] + m["h"] and r["y"] + r["h"] > m["y"]):
                # Expand existing
                nx = min(m["x"], r["x"])
                ny = min(m["y"], r["y"])
                m["x"] = nx
                m["y"] = ny
                m["w"] = max(m["x"] + m["w"], r["x"] + r["w"]) - nx
                m["h"] = max(m["y"] + m["h"], r["y"] + r["h"]) - ny
                found = True
                break
        if not found:
            merged.append(r.copy())

    return merged, img

for atlas in ["ref/sprites/block.png", "ref/sprites/block2.png", "ref/sprites/block3.png"]:
    fp = os.path.join(base, atlas.replace("/", os.sep))
    print(f"\n=== {atlas} ===")
    regions, img = find_sprite_regions(fp, min_size=20)
    # Sort by position
    regions.sort(key=lambda r: (r["y"] // 80, r["x"]))
    for i, r in enumerate(regions):
        print(f"  [{i:2d}] x={r['x']:4d} y={r['y']:4d} w={r['w']:3d} h={r['h']:3d}")
    print(f"  Total regions: {len(regions)}")
