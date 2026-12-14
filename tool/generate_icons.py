#!/usr/bin/env python3
"""Generate every Raff launcher icon from the bookshelf mark.

Pure Python standard library only (no Pillow), so it runs anywhere CI does:
shapes are rasterised with supersampling and written as PNGs by hand
(zlib + struct). The art matches assets/images/Logo.svg and the Android
adaptive-icon foreground: coral/amber/cream spines, one leaning book and a
wooden shelf plank on navy #100B20, kept inside the maskable safe zone.

Outputs (relative to --out-root, default: the repository root):
  * iOS     ios/Runner/Assets.xcassets/AppIcon.appiconset/<Contents.json>
  * macOS   macos/Runner/Assets.xcassets/AppIcon.appiconset/<Contents.json>
  * Android android/app/src/main/res/mipmap-*/ic_launcher{,_round}.png
  * Web     web/icons/Icon-{192,512}.png, Icon-maskable-{192,512}.png,
            web/favicon.png (32x32)

Usage: python3 tool/generate_icons.py [--out-root DIR]
"""

import argparse
import json
import math
import struct
import sys
import zlib
from pathlib import Path

NAVY = (0x10, 0x0B, 0x20)
CORAL = (0xEF, 0x82, 0x62)
AMBER = (0xE8, 0xA3, 0x3D)
CREAM = (0xF3, 0xE5, 0xD0)
CORAL_DARK = (0xC9, 0x5F, 0x42)
WOOD = (0x8A, 0x5A, 0x33)
WOOD_LIGHT = (0xA9, 0x74, 0x3F)


def blend(fg, bg, alpha):
    """Colour of fg at `alpha` opacity painted over bg."""
    return tuple(round(f * alpha + b * (1 - alpha)) for f, b in zip(fg, bg))


# Shapes in the 96x96 design space of Logo.svg:
# (x, y, width, height, corner_radius, colour, rotation_degrees, pivot)
# Bands are the navy spine stripes, pre-blended over their spine colour.
SHAPES = [
    (17, 27, 13, 51, 2, CORAL, 0, None),
    (17, 35, 13, 3, 0, blend(NAVY, CORAL, 0.25), 0, None),
    (17, 66, 13, 3, 0, blend(NAVY, CORAL, 0.25), 0, None),
    (33, 19, 13, 59, 2, AMBER, 0, None),
    (33, 28, 13, 3, 0, blend(NAVY, AMBER, 0.25), 0, None),
    (33, 66, 13, 3, 0, blend(NAVY, AMBER, 0.25), 0, None),
    (49, 31, 12, 47, 2, CREAM, 0, None),
    (49, 39, 12, 3, 0, blend(NAVY, CREAM, 0.20), 0, None),
    (49, 66, 12, 3, 0, blend(NAVY, CREAM, 0.20), 0, None),
    # Leaning book, rotated about its bottom centre on the shelf.
    (64, 29, 12, 49, 2, CORAL_DARK, 14, (70, 78)),
    (64, 37, 12, 3, 0, blend(NAVY, CORAL_DARK, 0.25), 14, (70, 78)),
    (64, 66, 12, 3, 0, blend(NAVY, CORAL_DARK, 0.25), 14, (70, 78)),
    # Shelf plank with a lighter top edge.
    (8, 78, 80, 7, 2, WOOD, 0, None),
    (8, 78, 80, 2, 1, WOOD_LIGHT, 0, None),
]


def rounded_rect_points(x, y, w, h, r):
    """Polygon approximating a rounded rectangle (design-space coords)."""
    if r <= 0:
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    points = []
    corners = [
        (x + w - r, y + r, -90),
        (x + w - r, y + h - r, 0),
        (x + r, y + h - r, 90),
        (x + r, y + r, 180),
    ]
    for cx, cy, start in corners:
        for step in range(5):
            angle = math.radians(start + step * 22.5)
            points.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    return points


def transform(points, rotation, pivot, scale, offset):
    if rotation:
        angle = math.radians(rotation)
        cos_a, sin_a = math.cos(angle), math.sin(angle)
        px, py = pivot
        points = [
            (
                px + (x - px) * cos_a - (y - py) * sin_a,
                py + (x - px) * sin_a + (y - py) * cos_a,
            )
            for x, y in points
        ]
    return [(offset + x * scale, offset + y * scale) for x, y in points]


def fill_polygon(rows, width, points, colour):
    """Scanline-fill a convex polygon into RGB bytearray rows."""
    ys = [p[1] for p in points]
    y_start = max(0, math.floor(min(ys)))
    y_end = min(len(rows) - 1, math.ceil(max(ys)) - 1)
    pixel = bytes(colour)
    edges = list(zip(points, points[1:] + points[:1]))
    for y in range(y_start, y_end + 1):
        centre = y + 0.5
        crossings = []
        for (x1, y1), (x2, y2) in edges:
            if (y1 <= centre < y2) or (y2 <= centre < y1):
                crossings.append(x1 + (centre - y1) * (x2 - x1) / (y2 - y1))
        if len(crossings) < 2:
            continue
        x_start = max(0, math.floor(min(crossings)))
        x_end = min(width - 1, math.ceil(max(crossings)) - 1)
        if x_end >= x_start:
            rows[y][x_start * 3 : (x_end + 1) * 3] = pixel * (x_end - x_start + 1)


def render(size):
    """Render the icon at `size`x`size`, returning RGB rows (list of bytes)."""
    ss = 4 if size <= 64 else 2  # supersampling factor for anti-aliasing
    canvas = size * ss
    # Art occupies the central 72% so circular/maskable crops keep the shelf.
    scale = canvas * 0.72 / 96
    offset = canvas * 0.14
    rows = [bytearray(bytes(NAVY) * canvas) for _ in range(canvas)]
    for x, y, w, h, r, colour, rotation, pivot in SHAPES:
        points = transform(
            rounded_rect_points(x, y, w, h, r), rotation, pivot, scale, offset
        )
        fill_polygon(rows, canvas, points, colour)
    if ss == 1:
        return [bytes(row) for row in rows]
    # Box-downsample by ss x ss.
    out = []
    area = ss * ss
    for y in range(size):
        src_rows = rows[y * ss : (y + 1) * ss]
        row = bytearray(size * 3)
        for x in range(size):
            base = x * ss * 3
            for channel in range(3):
                total = 0
                for src in src_rows:
                    for dx in range(ss):
                        total += src[base + dx * 3 + channel]
                row[x * 3 + channel] = total // area
        out.append(bytes(row))
    return out


def png_bytes(size, rows):
    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)  # 8-bit RGB
    raw = b"".join(b"\x00" + row for row in rows)  # filter type 0 per row
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def appiconset_targets(contents_path):
    """filename -> pixel size for an Xcode AppIcon.appiconset Contents.json."""
    data = json.loads(contents_path.read_text(encoding="utf-8"))
    targets = {}
    for image in data["images"]:
        filename = image["filename"]
        if "expected-size" in image:
            pixels = int(image["expected-size"])
        else:
            points = float(image["size"].split("x")[0])
            scale = float(image.get("scale", "1x").rstrip("x"))
            pixels = round(points * scale)
        if filename in targets and targets[filename] != pixels:
            raise ValueError(
                f"{contents_path}: {filename} maps to both "
                f"{targets[filename]}px and {pixels}px"
            )
        targets[filename] = pixels
    return targets


def collect_targets(source_root):
    """Relative output path -> pixel size for every icon."""
    targets = {}
    for appiconset in (
        "ios/Runner/Assets.xcassets/AppIcon.appiconset",
        "macos/Runner/Assets.xcassets/AppIcon.appiconset",
    ):
        for filename, pixels in appiconset_targets(
            source_root / appiconset / "Contents.json"
        ).items():
            targets[f"{appiconset}/{filename}"] = pixels
    for density, pixels in (
        ("mdpi", 48),
        ("hdpi", 72),
        ("xhdpi", 96),
        ("xxhdpi", 144),
        ("xxxhdpi", 192),
    ):
        base = f"android/app/src/main/res/mipmap-{density}"
        targets[f"{base}/ic_launcher.png"] = pixels
        targets[f"{base}/ic_launcher_round.png"] = pixels
    targets["web/icons/Icon-192.png"] = 192
    targets["web/icons/Icon-512.png"] = 512
    targets["web/icons/Icon-maskable-192.png"] = 192
    targets["web/icons/Icon-maskable-512.png"] = 512
    targets["web/favicon.png"] = 32
    launch = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    targets[f"{launch}/LaunchImage.png"] = 168
    targets[f"{launch}/LaunchImage@2x.png"] = 336
    targets[f"{launch}/LaunchImage@3x.png"] = 504
    return targets


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--out-root",
        type=Path,
        default=None,
        help="write icons under this directory (default: repository root)",
    )
    args = parser.parse_args(argv)

    source_root = Path(__file__).resolve().parent.parent
    out_root = (args.out_root or source_root).resolve()
    targets = collect_targets(source_root)

    cache = {}  # pixel size -> PNG bytes; many entries share a size
    for relative, pixels in sorted(targets.items()):
        if pixels not in cache:
            cache[pixels] = png_bytes(pixels, render(pixels))
        destination = out_root / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(cache[pixels])
        print(f"{relative} ({pixels}x{pixels})")
    print(f"Wrote {len(targets)} icons ({len(cache)} unique sizes) to {out_root}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
