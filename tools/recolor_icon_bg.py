"""Recolor icon squircle backgrounds to sage green, keeping glyphs pixel-exact."""

from __future__ import annotations

import glob
import math
from collections import deque
from pathlib import Path

from PIL import Image

ROOT = Path(r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile\assets")
OUT = Path(r"c:\Users\omar\Desktop\nadara_mobile\assets\icons")

LIGHT = (0x8A, 0xAD, 0x6E)
SAGE = (0x7E, 0x9B, 0x63)
DARK = (0x4A, 0x5D, 0x3A)


def find(pattern: str) -> Path:
    matches = sorted(glob.glob(str(ROOT / pattern)))
    if not matches:
        raise FileNotFoundError(pattern)
    return Path(matches[-1])


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def dist(c1, c2) -> float:
    return math.sqrt(sum((a - b) ** 2 for a, b in zip(c1[:3], c2[:3])))


def luma(r: int, g: int, b: int) -> float:
    return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0


def bg_green(
    x: int,
    y: int,
    w: int,
    h: int,
    src_luma: float,
    *,
    gloss_strength: float = 0.68,
) -> tuple[int, int, int, int]:
    t = (x / max(w - 1, 1) * 0.5) + (y / max(h - 1, 1) * 0.8)
    t = max(0.0, min(1.0, t))
    base = (
        int(lerp(LIGHT[0], DARK[0], t)),
        int(lerp(LIGHT[1], DARK[1], t)),
        int(lerp(LIGHT[2], DARK[2], t)),
    )
    # Preserve plate gloss / shade from source luminance.
    factor = (src_luma - 0.62) / 0.38
    factor = max(-0.4, min(1.2, factor))
    if factor >= 0:
        r = int(lerp(base[0], 255, factor * gloss_strength))
        g = int(lerp(base[1], 255, factor * gloss_strength))
        b = int(lerp(base[2], 255, factor * gloss_strength))
    else:
        f = -factor
        r = int(lerp(base[0], int(DARK[0] * 0.7), f))
        g = int(lerp(base[1], int(DARK[1] * 0.7), f))
        b = int(lerp(base[2], int(DARK[2] * 0.7), f))
    return (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255)


def sample_plate_seed(px, w: int, h: int) -> tuple[int, int, int]:
    """Sample a stable plate color near the top edge, avoiding black margins."""
    samples = []
    for y in range(2, min(10, h)):
        for x in range(w // 4, 3 * w // 4):
            r, g, b, a = px[x, y]
            if a < 200:
                continue
            if r + g + b < 80:
                continue
            samples.append((r, g, b))
    if not samples:
        return (253, 248, 245)
    samples.sort(key=lambda c: c[0] + c[1] + c[2], reverse=True)
    # Median of the brightest third ≈ plate color
    top = samples[: max(1, len(samples) // 3)]
    n = len(top)
    return (
        sum(c[0] for c in top) // n,
        sum(c[1] for c in top) // n,
        sum(c[2] for c in top) // n,
    )


def is_exterior(r: int, g: int, b: int, a: int) -> bool:
    return a < 30 or r + g + b < 40


def is_plate_pixel(r: int, g: int, b: int, a: int, seed: tuple[int, int, int], mode: str) -> bool:
    if is_exterior(r, g, b, a):
        return False
    # Never treat saturated green glyph parts as plate
    if g > r + 15 and g > b + 15 and g < 210 and luma(r, g, b) < 0.75:
        return False

    d = dist((r, g, b), seed)
    if mode == "pink":
        # Protect white glyph fills (bubble / glass lens)
        if min(r, g, b) >= 235 and max(r, g, b) - min(r, g, b) <= 18:
            return False
        if d < 52:
            return True
        if r > g + 8 and r > b and 150 <= r <= 255 and g >= 120 and b >= 130:
            if abs(g - b) < 50:
                return True
        # Warm gloss on pink plate only (distinct pink cast)
        if luma(r, g, b) > 0.86 and r - b >= 8 and r - g >= 2:
            if d < 70:
                return True
        return False

    # cream mode — protect pure white clipboard paper only
    if min(r, g, b) >= 250 and max(r, g, b) - min(r, g, b) <= 3:
        return False
    if d < 42:
        return True
    if min(r, g, b) >= 228 and max(r, g, b) <= 255 and r - b >= 5:
        return True
    if d < 55 and min(r, g, b) >= 220:
        return True
    return False


def recolor(src: Path, dest: Path, mode: str) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    seed = sample_plate_seed(px, w, h)
    print(f"{src.name}: seed={seed} mode={mode}")

    plate_cand = [[False] * h for _ in range(w)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            plate_cand[x][y] = is_plate_pixel(r, g, b, a, seed, mode)

    visited = [[False] * h for _ in range(w)]
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, 1, h - 1, h - 2):
            if 0 <= y < h and plate_cand[x][y] and not visited[x][y]:
                visited[x][y] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, 1, w - 1, w - 2):
            if plate_cand[x][y] and not visited[x][y]:
                visited[x][y] = True
                q.append((x, y))

    # Also seed from near-edge interior where plate is visible (skip black margin)
    for y in range(2, min(12, h)):
        for x in range(w // 5, 4 * w // 5):
            if plate_cand[x][y] and not visited[x][y]:
                visited[x][y] = True
                q.append((x, y))

    plate = [[False] * h for _ in range(w)]
    while q:
        x, y = q.popleft()
        plate[x][y] = True
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[nx][ny] and plate_cand[nx][ny]:
                visited[nx][ny] = True
                q.append((nx, ny))

    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if is_exterior(r, g, b, a):
                op[x, y] = (0, 0, 0, 0)
            elif plate[x][y]:
                # Cream sources are very bright — keep sage readable.
                gloss = 0.28 if mode == "cream" else 0.62
                op[x, y] = bg_green(x, y, w, h, luma(r, g, b), gloss_strength=gloss)
            else:
                op[x, y] = (r, g, b, a)

    if max(w, h) < 256:
        out = out.resize((256, 256), Image.Resampling.LANCZOS)
    dest.parent.mkdir(parents=True, exist_ok=True)
    out.save(dest, format="PNG")
    print(f"Wrote {dest}")


def main() -> None:
    jobs = [
        (find("*image-9141ec40*.png"), OUT / "icon_scan_face.png", "pink"),
        (find("*image-a62974dd*.png"), OUT / "icon_chat.png", "pink"),
        (find("*image-15bd8403*.png"), OUT / "icon_routine.png", "cream"),
    ]
    for src, dest, mode in jobs:
        recolor(src, dest, mode)


if __name__ == "__main__":
    main()
