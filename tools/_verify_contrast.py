"""Re-verify WCAG pairs that failed in the UX audit after theme updates."""
from __future__ import annotations


def lin(c: float) -> float:
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rel(rgb: tuple[int, int, int]) -> float:
    r, g, b = rgb
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def ratio(fg: tuple[int, int, int], bg: tuple[int, int, int]) -> float:
    L1, L2 = rel(fg), rel(bg)
    lighter, darker = max(L1, L2), min(L1, L2)
    return (lighter + 0.05) / (darker + 0.05)


def hex2(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))  # type: ignore


# Updated tokens (theme.dart)
TOKENS = {
    "textSecondary": "706669",
    "blushPinkDeep": "815F68",
    "primaryPink": "E8B4BC",  # soft fill only — not for text/buttons
    "sageGreen": "6A7763",
    "sageGreenDeep": "677A5C",
    "safeGreen": "597651",
    "warningAmberText": "9B6631",
    "vipGold": "877153",
    "vipGoldDeep": "8B6E4B",
    "warmOrange": "8C6D66",
    "white": "FFFFFF",
}

BGS = {
    "cream": "FDFCFB",
    "creamDark": "F7F3F1",
    "lightPink": "F5E4E8",
    "surfaceWhite": "FFFFFF",
    "morning": "F5EDD8",
    "night": "E3EBE0",
    "sageLight": "E8EFE3",
    "safeGreenBg": "EEF4EA",
    "warningAmberBg": "FFF6EB",
    "vipGoldSoft": "FFF8F2",
    "blushPinkDeep": "815F68",
    "sageGreen": "6A7763",
    "sageGreenDeep": "677A5C",
}

# Exact failing pairs from ux-ui-audit.canvas.tsx (semantic roles)
FAILING_AUDIT_PAIRS = [
    ("textSecondary", "cream", "textSecondary على cream"),
    ("textSecondary", "creamDark", "textSecondary على creamDark"),
    ("textSecondary", "lightPink", "textSecondary على lightPink"),
    ("textSecondary", "surfaceWhite", "textSecondary على surfaceWhite"),
    ("blushPinkDeep", "cream", "primary/blushPinkDeep على cream"),
    ("blushPinkDeep", "lightPink", "blushPinkDeep على lightPink"),
    ("sageGreenDeep", "cream", "sageGreenDeep على cream"),
    ("sageGreen", "cream", "sageGreen على cream"),
    ("white", "blushPinkDeep", "onPrimary على blushPinkDeep (FilledButton)"),
    ("white", "sageGreen", "onPrimary على sageGreen (onSecondary)"),
    ("safeGreen", "safeGreenBg", "safeGreen على safeGreenBg"),
    ("warningAmberText", "warningAmberBg", "warningAmberText على amberBg"),
    ("vipGoldDeep", "vipGoldSoft", "vipGoldDeep على vipGoldSoft"),
    ("vipGold", "cream", "vipGold على cream"),
    ("warmOrange", "cream", "warmOrange على cream"),
]

# Extra high-traffic pairs
EXTRA = [
    ("textSecondary", "morning", "textSecondary على morningAccent"),
    ("textSecondary", "night", "textSecondary على nightAccent"),
    ("textSecondary", "sageLight", "textSecondary على sageGreenLight"),
    ("white", "sageGreenDeep", "onPrimary على sageGreenDeep (FAB/buttons)"),
]


def status(r: float) -> str:
    if r >= 4.5:
        return "PASS"
    if r >= 3.0:
        return "LARGE_ONLY"
    return "FAIL"


print("=== Audit failing pairs — after fix ===")
fails = 0
for fg_k, bg_k, label in FAILING_AUDIT_PAIRS + EXTRA:
    fg = hex2(TOKENS[fg_k] if fg_k in TOKENS else BGS[fg_k])
    bg = hex2(BGS[bg_k] if bg_k in BGS else TOKENS[bg_k])
    r = ratio(fg, bg)
    st = status(r)
    if st != "PASS":
        fails += 1
    print(f"{st:10} {r:5.2f}  {label}")

# Note: primaryPink soft fill is no longer used as text/button fill
print()
print("primaryPink kept as soft fill #E8B4BC (splash/tints).")
print("Text/buttons that used primaryPink now use blushPinkDeep #815F68.")
print(f"\nResult: {fails} remaining FAIL/LARGE_ONLY under 4.5")
