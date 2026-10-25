"""Re-verify WCAG pairs that failed in the UX audit after theme updates."""
from __future__ import annotations

import sys

# Ensure UTF-8 console output on Windows.
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")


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
    "textBody": "3A3336",
    "textSecondary": "706669",
    "blushPinkDeep": "815F68",
    "primaryPink": "E8B4BC",  # soft fill only — not for text/buttons
    "sageGreen": "6A7763",
    "sageGreenDeep": "677A5C",
    "safeGreen": "597651",
    "warningAmberText": "9B6631",
    "warningRedText": "9E5A5A",
    "vipGold": "877153",
    "vipGoldDeep": "8B6E4B",
    "warmOrange": "8C6D66",
    "darkSage": "677A5C",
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
    # Chat surfaces
    "userBubble": "F3E0E5",
    "aiBubble": "F2F4F0",
    "offWhite": "FDFCFB",
}

# Exact failing pairs from ux-ui-audit.canvas.tsx (semantic roles)
FAILING_AUDIT_PAIRS = [
    ("textSecondary", "cream", "textSecondary on cream"),
    ("textSecondary", "creamDark", "textSecondary on creamDark"),
    ("textSecondary", "lightPink", "textSecondary on lightPink"),
    ("textSecondary", "surfaceWhite", "textSecondary on surfaceWhite"),
    ("blushPinkDeep", "cream", "primary/blushPinkDeep on cream"),
    ("blushPinkDeep", "lightPink", "blushPinkDeep on lightPink"),
    ("sageGreenDeep", "cream", "sageGreenDeep on cream"),
    ("sageGreen", "cream", "sageGreen on cream"),
    ("white", "blushPinkDeep", "onPrimary on blushPinkDeep (FilledButton)"),
    ("white", "sageGreen", "onPrimary on sageGreen (onSecondary)"),
    ("safeGreen", "safeGreenBg", "safeGreen on safeGreenBg"),
    ("warningAmberText", "warningAmberBg", "warningAmberText on amberBg"),
    ("vipGoldDeep", "vipGoldSoft", "vipGoldDeep on vipGoldSoft"),
    ("vipGold", "cream", "vipGold on cream"),
    ("warmOrange", "cream", "warmOrange on cream"),
]

# Extra high-traffic pairs
EXTRA = [
    ("textSecondary", "morning", "textSecondary on morningAccent"),
    ("textSecondary", "night", "textSecondary on nightAccent"),
    ("textSecondary", "sageLight", "textSecondary on sageGreenLight"),
    ("white", "sageGreenDeep", "onPrimary on sageGreenDeep (FAB/buttons)"),
]

# Points UI pairs (chip / badge / progress)
POINTS_PAIRS = [
    ("blushPinkDeep", "surfaceWhite", "points chip text on white chip bg"),
    ("darkSage", "surfaceWhite", "streak flame text on white chip bg"),
    ("blushPinkDeep", "creamDark", "قريبًا badge text on creamDark"),
    ("blushPinkDeep", "creamDark", "progress fill vs track (approx)"),
    ("sageGreen", "surfaceWhite", "week progress fill on white track"),
    ("textBody", "lightPink", "balance card text on lightPink"),
    ("textBody", "sageLight", "streak card text on sageLight"),
]

# Chat v2 colour pairs
CHAT_PAIRS = [
    ("textBody", "userBubble", "chat user bubble text on userBubble"),
    ("textBody", "aiBubble", "chat assistant bubble text on aiBubble"),
    ("textSecondary", "surfaceWhite", "composer hint on surfaceWhite"),
    ("textBody", "surfaceWhite", "composer typed text on surfaceWhite"),
    ("textSecondary", "offWhite", "counter text on offWhite/scaffold"),
    ("blushPinkDeep", "offWhite", "locked/exhausted title on offWhite"),
    ("textSecondary", "offWhite", "locked/exhausted body on offWhite"),
    ("textBody", "lightPink", "suggested chip label on lightPink"),
    ("white", "blushPinkDeep", "send button icon on blushPinkDeep"),
    ("vipGold", "offWhite", "lock icon on chat entry (on offWhite)"),
    ("vipGold", "cream", "lock icon on cream"),
    ("warningRedText", "offWhite", "error banner on offWhite"),
]


def status(r: float) -> str:
    if r >= 4.5:
        return "PASS"
    if r >= 3.0:
        return "LARGE_ONLY"
    return "FAIL"


def resolve(fg_k: str, bg_k: str) -> tuple[tuple[int, int, int], tuple[int, int, int]]:
    fg = hex2(TOKENS[fg_k] if fg_k in TOKENS else BGS[fg_k])
    bg = hex2(BGS[bg_k] if bg_k in BGS else TOKENS[bg_k])
    return fg, bg


def run_section(title: str, pairs: list[tuple[str, str, str]]) -> int:
    print(f"=== {title} ===")
    fails = 0
    for fg_k, bg_k, label in pairs:
        fg, bg = resolve(fg_k, bg_k)
        r = ratio(fg, bg)
        st = status(r)
        if st != "PASS":
            fails += 1
        print(f"{st:10} {r:5.2f}  {label}")
    print()
    return fails


def main() -> int:
    fails = 0
    fails += run_section("Audit failing pairs — after fix", FAILING_AUDIT_PAIRS + EXTRA)
    fails += run_section("Chat v2 pairs", CHAT_PAIRS)
    fails += run_section("Points UI pairs", POINTS_PAIRS)
    print("primaryPink kept as soft fill #E8B4BC (splash/tints).")
    print("Text/buttons that used primaryPink now use blushPinkDeep #815F68.")
    print(f"\nResult: {fails} remaining FAIL/LARGE_ONLY under 4.5")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
