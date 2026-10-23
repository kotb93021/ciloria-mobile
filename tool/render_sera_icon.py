"""Render Sera sparkle SVG to PNG using pure Python (no cairo)."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = SIZE / 100

BG = "#FDFCFB"
PINK = "#E8B4BC"
GREEN = "#9AAD8C"

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "images" / "logo.png"


def qbezier(p0: tuple[float, float], p1: tuple[float, float], p2: tuple[float, float], steps: int = 40) -> list[tuple[float, float]]:
    points: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        x = u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0]
        y = u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]
        points.append((x, y))
    return points


def sparkle_polygon() -> list[tuple[float, float]]:
    segments = [
        ((50, 10), (50, 45), (10, 50)),
        ((10, 50), (50, 55), (50, 90)),
        ((50, 90), (50, 55), (90, 50)),
        ((90, 50), (50, 45), (50, 10)),
    ]
    points: list[tuple[float, float]] = []
    for p0, p1, p2 in segments:
        segment = qbezier(p0, p1, p2)
        if points:
            segment = segment[1:]
        points.extend(segment)
    return points


def to_px(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
    return [(x * SCALE, y * SCALE) for x, y in points]


def main() -> None:
    img = Image.new("RGB", (SIZE, SIZE), BG)
    draw = ImageDraw.Draw(img)

    draw.polygon(to_px(sparkle_polygon()), fill=PINK)

    cx, cy = 50 * SCALE, 50 * SCALE
    draw.ellipse(
        [cx - 15 * SCALE, cy - 15 * SCALE, cx + 15 * SCALE, cy + 15 * SCALE],
        fill=GREEN,
    )
    draw.ellipse(
        [cx - 6 * SCALE, cy - 6 * SCALE, cx + 6 * SCALE, cy + 6 * SCALE],
        fill=BG,
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "PNG")
    print(f"saved {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
