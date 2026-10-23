"""Find darker same-family hex values that meet WCAG AA 4.5:1."""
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


def to_hex(rgb: tuple[int, int, int]) -> str:
    return "".join(f"{c:02X}" for c in rgb)


def darken(rgb: tuple[int, int, int], factor: float) -> tuple[int, int, int]:
    # Multiply toward black, keep hue family.
    return tuple(max(0, min(255, int(round(c * factor)))) for c in rgb)  # type: ignore


def find_dark_text(base: str, backgrounds: list[str], min_ratio: float = 4.5) -> str:
    rgb = hex2(base)
    bgs = [hex2(b) for b in backgrounds]
    best = rgb
    for i in range(100, 20, -1):
        cand = darken(rgb, i / 100)
        if all(ratio(cand, bg) >= min_ratio for bg in bgs):
            best = cand
            break
    return to_hex(best)


def find_dark_bg_for_white(base: str, min_ratio: float = 4.5) -> str:
    white = (255, 255, 255)
    rgb = hex2(base)
    best = rgb
    for i in range(100, 5, -1):
        cand = darken(rgb, i / 100)
        if ratio(white, cand) >= min_ratio:
            best = cand
            break
    return to_hex(best)


def find_dark_on_bg(base: str, bg: str, min_ratio: float = 4.5) -> str:
    rgb = hex2(base)
    background = hex2(bg)
    best = rgb
    for i in range(100, 5, -1):
        cand = darken(rgb, i / 100)
        if ratio(cand, background) >= min_ratio:
            best = cand
            break
    return to_hex(best)


cream = "FDFCFB"
cream_dark = "F7F3F1"
light_pink = "F5E4E8"
white = "FFFFFF"
morning = "F5EDD8"
night = "E3EBE0"
safe_bg = "EEF4EA"
amber_bg = "FFF6EB"
vip_soft = "FFF8F2"
sage_light = "E8EFE3"

print("=== proposed token updates ===")
text_sec = find_dark_text(
    "8A7E82",
    [cream, cream_dark, light_pink, white, morning, night, sage_light],
)
print(f"textSecondary {text_sec} ratios:")
for name, bg in [
    ("cream", cream),
    ("creamDark", cream_dark),
    ("lightPink", light_pink),
    ("white", white),
    ("morning", morning),
    ("night", night),
]:
    print(f"  on {name}: {ratio(hex2(text_sec), hex2(bg)):.2f}")

# Button bg: darken blushPinkDeep so white works
btn = find_dark_bg_for_white("C995A3")
print(f"blushPinkDeep(button/primary) {btn} white_ratio={ratio(hex2('FFFFFF'), hex2(btn)):.2f}")
print(f"  as text on cream: {ratio(hex2(btn), hex2(cream)):.2f}")
print(f"  as text on lightPink: {ratio(hex2(btn), hex2(light_pink)):.2f}")

# primaryPink used as soft fill — keep light for fills; for text-on-cream usage
# darken a "primaryPinkDeep" or replace primaryPink when used as text.
# Brand soft fill can stay; ColorScheme.primary should be the dark button color.
# primaryPink as decorative on cream fails — if used as text, need darker alias.
prim_text = find_dark_on_bg("E8B4BC", cream)
print(f"primaryPink darkened for text-on-cream {prim_text} r={ratio(hex2(prim_text), hex2(cream)):.2f}")

sage = find_dark_on_bg("9AAD8F", cream)
print(f"sageGreen {sage} on cream {ratio(hex2(sage), hex2(cream)):.2f}; white on it {ratio(hex2('FFFFFF'), hex2(sage)):.2f}")

sage_deep = find_dark_on_bg("6E8262", cream)
print(f"sageGreenDeep {sage_deep} on cream {ratio(hex2(sage_deep), hex2(cream)):.2f}")

safe = find_dark_on_bg("6E9264", safe_bg)
print(f"safeGreen {safe} on safeBg {ratio(hex2(safe), hex2(safe_bg)):.2f}")

amber = find_dark_on_bg("B87A3A", amber_bg)
print(f"warningAmberText {amber} on amberBg {ratio(hex2(amber), hex2(amber_bg)):.2f}")

vip_deep = find_dark_on_bg("A8845A", vip_soft)
print(f"vipGoldDeep {vip_deep} on vipSoft {ratio(hex2(vip_deep), hex2(vip_soft)):.2f}")

vip = find_dark_on_bg("C9A87C", cream)
print(f"vipGold {vip} on cream {ratio(hex2(vip), hex2(cream)):.2f}")

warm = find_dark_on_bg("D4A59A", cream)
print(f"warmOrange {warm} on cream {ratio(hex2(warm), hex2(cream)):.2f}")

# primaryPink as fill on lightPink — not text; if used as text on lightPink:
prim_on_lp = find_dark_on_bg("E8B4BC", light_pink)
print(f"primaryPink on lightPink text {prim_on_lp} r={ratio(hex2(prim_on_lp), hex2(light_pink)):.2f}")
