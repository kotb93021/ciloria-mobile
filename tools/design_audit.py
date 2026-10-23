"""Quantitative Material/Apple design-standards audit for Ciloria Flutter UI."""

from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "lib"
OUT = Path(__file__).resolve().parents[1] / "_design_audit.json"

files: list[Path] = []
for d in (ROOT / "ui", ROOT / "l10n"):
    files.extend(d.rglob("*.dart"))
files.append(ROOT / "main.dart")
files = sorted(set(files))

contents = {
    f: f.read_text(encoding="utf-8", errors="replace") for f in files if f.exists()
}
all_text = "\n".join(contents.values())


def loc(path: Path, idx: int) -> str:
    text = contents[path]
    line = text[:idx].count("\n") + 1
    return f"{path.relative_to(ROOT).as_posix()}:{line}"


# ---------------------------------------------------------------------------
# 1. Touch targets < 48×48
# ---------------------------------------------------------------------------
touch_findings: list[dict] = []

icon_button_count = sum(len(re.findall(r"IconButton\s*\(", t)) for t in contents.values())
inkwell_tap = sum(
    len(re.findall(r"InkWell\s*\([\s\S]*?onTap:", t)) for t in contents.values()
)
gesture_tap = sum(
    len(re.findall(r"GestureDetector\s*\([\s\S]*?onTap:", t)) for t in contents.values()
)

for path, text in contents.items():
    for m in re.finditer(r"IconButton\s*\(", text):
        block = text[m.start() : m.start() + 900]
        detail: list[str] = []
        mw = re.search(r"minWidth:\s*([\d.]+)", block)
        mh = re.search(r"minHeight:\s*([\d.]+)", block)
        if mw and float(mw.group(1)) < 48:
            detail.append(f"minWidth={mw.group(1)}")
        if mh and float(mh.group(1)) < 48:
            detail.append(f"minHeight={mh.group(1)}")
        ms = re.search(
            r"minimumSize:\s*(?:const\s+)?Size\(\s*([\d.]+)\s*,\s*([\d.]+)", block
        )
        if ms and (float(ms.group(1)) < 48 or float(ms.group(2)) < 48):
            detail.append(f"minimumSize={ms.group(1)}x{ms.group(2)}")
        if "VisualDensity.compact" in block:
            detail.append("VisualDensity.compact")
        # padding: EdgeInsets.zero / all(0) shrinks hit area with small icon
        if re.search(r"padding:\s*EdgeInsets\.zero", block) or re.search(
            r"padding:\s*(?:const\s+)?EdgeInsets\.all\(\s*0\s*\)", block
        ):
            detail.append("padding=0")
        if detail:
            touch_findings.append(
                {
                    "kind": "IconButton",
                    "loc": loc(path, m.start()),
                    "detail": ", ".join(detail),
                }
            )

    for m in re.finditer(r"minimumSize:\s*(?:const\s+)?Size\(\s*([\d.]+)\s*,\s*([\d.]+)", text):
        w, h = float(m.group(1)), float(m.group(2))
        if (0 < w < 48) or (0 < h < 48):
            touch_findings.append(
                {
                    "kind": "minimumSize",
                    "loc": loc(path, m.start()),
                    "detail": f"{w}x{h}",
                }
            )

    # GestureDetector / InkWell + Icon(size: N) — hit area ≈ icon unless padded
    for kind in ("GestureDetector", "InkWell"):
        for m in re.finditer(rf"{kind}\s*\(", text):
            block = text[m.start() : m.start() + 900]
            if "onTap:" not in block and "onLongPress:" not in block:
                continue
            icon_m = re.search(r"Icon\s*\([\s\S]{0,160}?size:\s*([\d.]+)", block)
            if not icon_m and "Icon(" not in block:
                continue
            size = float(icon_m.group(1)) if icon_m else 24.0  # Flutter Icon default
            # Skip if clearly a large card (many Text widgets / Column with lots of content)
            if block.count("Text(") >= 3 and "Column(" in block:
                continue
            pad = re.search(
                r"padding:\s*(?:const\s+)?EdgeInsets\.all\(\s*([\d.]+|SeraColors\.\w+)\s*\)",
                block,
            )
            est = size
            if pad:
                pv = pad.group(1)
                if re.fullmatch(r"[\d.]+", pv):
                    est = size + 2 * float(pv)
                elif "spacingSm" in pv:
                    est = size + 24
                elif "spacingMd" in pv:
                    est = size + 40
                elif "spacingLg" in pv:
                    est = size + 56
                else:
                    est = size + 16
            # symmetric padding
            pad_s = re.search(
                r"padding:\s*(?:const\s+)?EdgeInsets\.symmetric\([^)]*?\)",
                block,
            )
            if pad_s and est == size:
                nums = [float(x) for x in re.findall(r"([\d.]+)", pad_s.group(0))]
                if nums:
                    est = size + 2 * max(nums)
            # explicit width/height on wrapper
            wh = re.findall(r"(?:width|height):\s*([\d.]+)", block[:400])
            if wh:
                nums = [float(x) for x in wh if float(x) <= 64]
                if nums and max(nums) < 48:
                    est = min(est, max(nums))
            if est < 48:
                touch_findings.append(
                    {
                        "kind": f"{kind}+Icon",
                        "loc": loc(path, m.start()),
                        "detail": f"icon≈{size} estHit≈{est:.0f}",
                    }
                )

    # CircleAvatar / Container small tappable
    for m in re.finditer(
        r"(?:InkWell|GestureDetector)\s*\([\s\S]{0,500}?(?:width|height):\s*([\d.]+)[\s\S]{0,200}?(?:width|height):\s*([\d.]+)",
        text,
    ):
        a, b = float(m.group(1)), float(m.group(2))
        if a < 48 and b < 48 and a > 0:
            block = m.group(0)
            if "onTap:" in block:
                touch_findings.append(
                    {
                        "kind": "tap+fixedBox",
                        "loc": loc(path, m.start()),
                        "detail": f"{a}x{b}",
                    }
                )

# Close button patterns: Icon(size: 18-22) without IconButton
for path, text in contents.items():
    for m in re.finditer(
        r"Icon\s*\(\s*Icons\.\w+[^)]*?size:\s*([\d.]+)[^)]*\)",
        text,
    ):
        size = float(m.group(1))
        if size >= 48:
            continue
        # look back for IconButton (OK default 48) vs GestureDetector
        before = text[max(0, m.start() - 300) : m.start()]
        if "IconButton(" in before.split("\n")[-8:]:
            # IconButton defaults to 48×48 minimum — NOT a violation
            continue
        if re.search(r"IconButton\s*\(\s*$", before, re.M) or (
            "IconButton(" in before[-120:]
        ):
            continue
        if "GestureDetector(" in before[-250:] or "InkWell(" in before[-250:]:
            # already captured above
            continue

seen: set[str] = set()
uniq_touch: list[dict] = []
for t in touch_findings:
    key = f"{t['kind']}|{t['loc']}|{t['detail']}"
    if key in seen:
        continue
    seen.add(key)
    uniq_touch.append(t)
touch_findings = uniq_touch

# Also list IconButtons that rely on default (OK) vs those with styleFrom small
# Count back chevrons that are IconButton - default OK

# ---------------------------------------------------------------------------
# 2. Spacing consistency
# ---------------------------------------------------------------------------
token_defs = {"spacingSm": 12.0, "spacingMd": 20.0, "spacingLg": 28.0, "spacingXl": 36.0}
spacing_const_usage = {
    name: len(re.findall(rf"SeraColors\.{name}\b", all_text)) for name in token_defs
}
spacing_const_usage["cardPadding"] = len(re.findall(r"SeraColors\.cardPadding\b", all_text))

raw_insets: Counter = Counter()
patterns = [
    r"EdgeInsets\.all\(\s*([\d.]+)\s*\)",
    r"EdgeInsets\.symmetric\([^)]*?horizontal:\s*([\d.]+)",
    r"EdgeInsets\.symmetric\([^)]*?vertical:\s*([\d.]+)",
    r"EdgeInsets\.only\([^)]*?(?:left|right|top|bottom|start|end):\s*([\d.]+)",
    r"EdgeInsets\.fromLTRB\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*\)",
    r"SizedBox\(\s*height:\s*([\d.]+)\s*\)",
    r"SizedBox\(\s*width:\s*([\d.]+)\s*\)",
]
for text in contents.values():
    for pat in patterns:
        for m in re.finditer(pat, text):
            for g in m.groups():
                if g is None:
                    continue
                v = float(g)
                if v == 0 or v > 80:
                    continue
                raw_insets[v] += 1

# Resolve token numeric occurrences as well (count as token scale usage)
for name, val in token_defs.items():
    raw_insets[val] += 0  # ensure listed if used via token only — separate

vals = sorted(raw_insets.keys())
mult4 = [v for v in vals if abs(v / 4 - round(v / 4)) < 1e-9]
mult8 = [v for v in vals if abs(v / 8 - round(v / 8)) < 1e-9]
not4 = [v for v in vals if abs(v / 4 - round(v / 4)) >= 1e-9]

token_only = literal_only = mixed = 0
for text in contents.values():
    for m in re.finditer(
        r"EdgeInsets\.(?:all|symmetric|only|fromLTRB)\([^;]{0,220}?\)", text, re.DOTALL
    ):
        b = m.group(0)
        has_tok = "SeraColors.spacing" in b or "cardPadding" in b
        # digits not part of identifier
        stripped = b
        for tok in (
            "SeraColors.spacingSm",
            "SeraColors.spacingMd",
            "SeraColors.spacingLg",
            "SeraColors.spacingXl",
        ):
            stripped = stripped.replace(tok, "")
        has_lit = bool(re.search(r"(?<![A-Za-z_.])\d", stripped))
        if has_tok and not has_lit:
            token_only += 1
        elif has_tok and has_lit:
            mixed += 1
        elif has_lit:
            literal_only += 1

# ---------------------------------------------------------------------------
# 3. RTL overflow risk at 320px
# ---------------------------------------------------------------------------
# Estimate Arabic text width ≈ char_count * font_size * 0.55 (approx for Arabic)
# Button available width at 320: 320 - horizontal padding*2
# Theme buttons: horizontal spacingLg=28 → 320-56=264 content; or page padding 20 → 280

ARABIC_RE = re.compile(r"[\u0600-\u06FF]")


def approx_ar_width(text: str, font_size: float) -> float:
    # Arabic glyphs ~0.6–0.7em; use 0.62 as conservative
    return len(text) * font_size * 0.62


overflow_risks: list[dict] = []

# From app_localizations Arabic string getters used in buttons/titles
l10n_path = ROOT / "l10n" / "app_localizations.dart"
l10n = contents.get(l10n_path, "")

# Parse getters: String get foo => isArabic ? 'AR' : 'EN';
for m in re.finditer(
    r"String get (\w+)[^{]*?isArabic\s*\?\s*'((?:\\'|[^'])*)'",
    l10n,
    re.DOTALL,
):
    name, ar = m.group(1), m.group(2).replace("\\'", "'")
    if not ARABIC_RE.search(ar):
        continue
    # Classify by name heuristics
    is_buttonish = any(
        k in name.lower()
        for k in (
            "button",
            "cta",
            "action",
            "choose",
            "activate",
            "submit",
            "save",
            "login",
            "register",
            "continue",
            "next",
            "start",
            "pay",
            "scan",
            "retry",
            "confirm",
            "send",
            "resend",
            "upgrade",
            "buy",
            "subscribe",
        )
    )
    is_title = any(
        k in name.lower()
        for k in ("title", "headline", "heading", "appbar", "nav")
    )
    if not (is_buttonish or is_title):
        # still check very long single-line strings for titles in UI
        if len(ar) < 28:
            continue
        role = "body_long"
    else:
        role = "button" if is_buttonish else "title"

    # Available widths at 320 logical px
    if role == "button":
        avail = 320 - 2 * 28  # spacingLg button padding theme
        font = 16.0
        # softWrap default true on ElevatedButton — overflow rare unless maxLines:1 / FittedBox missing
        # Flag if single-line constrained: estimate needs wrap
        width = approx_ar_width(ar, font)
        # Buttons wrap by default in Flutter — risk is overflow if maxLines:1 or ellipsis forced
        # Measure: if width > avail, needs 2+ lines — not hard overflow unless height fixed
        lines_needed = max(1, int(width // avail) + (1 if width % avail else 0))
        if width > avail * 1.05:
            overflow_risks.append(
                {
                    "key": name,
                    "role": role,
                    "ar": ar,
                    "chars": len(ar),
                    "est_px": round(width, 1),
                    "avail_px": avail,
                    "lines_needed": lines_needed,
                    "severity": "soft" if lines_needed <= 2 else "high",
                }
            )
    elif role == "title":
        avail = 320 - 2 * 20  # page md padding
        font = 18.0  # appBar title
        width = approx_ar_width(ar, font)
        if width > avail:
            overflow_risks.append(
                {
                    "key": name,
                    "role": role,
                    "ar": ar,
                    "chars": len(ar),
                    "est_px": round(width, 1),
                    "avail_px": avail,
                    "lines_needed": int(width // avail) + 1,
                    "severity": "high" if width > avail * 1.2 else "soft",
                }
            )
    else:
        avail = 320 - 2 * 20
        font = 14.0
        width = approx_ar_width(ar, font)
        if width > avail * 2.5:  # would be 3+ lines — flag extreme
            overflow_risks.append(
                {
                    "key": name,
                    "role": role,
                    "ar": ar[:80] + ("…" if len(ar) > 80 else ""),
                    "chars": len(ar),
                    "est_px": round(width, 1),
                    "avail_px": avail,
                    "lines_needed": int(width // avail) + 1,
                    "severity": "info",
                }
            )

# Code-level: Text( ... maxLines: 1) with overflow ellipsis near Arabic or long
maxlines_one = []
for path, text in contents.items():
    if "l10n" in path.as_posix():
        continue
    for m in re.finditer(
        r"Text\s*\([\s\S]{0,200}?maxLines:\s*1[\s\S]{0,120}?\)",
        text,
    ):
        block = m.group(0)
        has_ellipsis = "TextOverflow.ellipsis" in block or "overflow:" in block
        maxlines_one.append(
            {
                "loc": loc(path, m.start()),
                "ellipsis": has_ellipsis,
                "snippet": re.sub(r"\s+", " ", block)[:120],
            }
        )

# FittedBox / overflow visible
overflow_clip = []
for path, text in contents.items():
    for m in re.finditer(r"overflow:\s*TextOverflow\.(ellipsis|clip|fade)", text):
        overflow_clip.append({"loc": loc(path, m.start()), "mode": m.group(1)})

# ---------------------------------------------------------------------------
# 4. Font sizes
# ---------------------------------------------------------------------------
font_sizes: Counter = Counter()
for m in re.finditer(r"fontSize:\s*([\d.]+)", all_text):
    font_sizes[float(m.group(1))] += 1

# Material 3 defaults used when TextTheme entries omit fontSize
# From Flutter M3 defaults (approximate):
m3_defaults = {
    "headlineSmall": 24.0,
    "titleLarge": 22.0,
    "titleMedium": 16.0,
    "bodyMedium": 14.0,
    "bodySmall": 12.0,
    "labelLarge": 14.0,
}
theme_refs = Counter(re.findall(r"textTheme\.(\w+)", all_text))
# Effective sizes = explicit + M3 defaults for theme styles that omit size
effective_sizes = set(font_sizes.keys())
theme_file = contents.get(ROOT / "ui" / "theme.dart", "")
for style, default in m3_defaults.items():
    # if defined in theme without fontSize, uses default
    m = re.search(rf"{style}:\s*TextStyle\(([^)]*)\)", theme_file)
    if m:
        if "fontSize:" not in m.group(1):
            effective_sizes.add(default)
        else:
            fs = re.search(r"fontSize:\s*([\d.]+)", m.group(1))
            if fs:
                effective_sizes.add(float(fs.group(1)))

# Also style: Theme.of(context).textTheme.X — counts as using that size
for name, count in theme_refs.items():
    if name in m3_defaults:
        effective_sizes.add(m3_defaults[name])

# ---------------------------------------------------------------------------
# 5. Accessibility labels
# ---------------------------------------------------------------------------
icon_buttons: list[dict] = []
for path, text in contents.items():
    for m in re.finditer(r"IconButton\s*\(", text):
        block = text[m.start() : m.start() + 700]
        before = text[max(0, m.start() - 280) : m.start()]
        has_tooltip = bool(re.search(r"tooltip:\s*(?!null\b)", block[:550]))
        has_sem_label = "semanticsLabel:" in block[:550]
        wrapped = "Semantics(" in before
        # Exclude if tooltip: null explicitly
        if re.search(r"tooltip:\s*null", block[:550]):
            has_tooltip = False
        icon_buttons.append(
            {
                "loc": loc(path, m.start()),
                "ok": has_tooltip or has_sem_label or wrapped,
            }
        )

tap_icons: list[dict] = []
for path, text in contents.items():
    for kind in ("InkWell", "GestureDetector"):
        for m in re.finditer(rf"{kind}\s*\(", text):
            block = text[m.start() : m.start() + 900]
            if "onTap:" not in block and "onLongPress:" not in block:
                continue
            if "Icon(" not in block:
                continue
            # Skip large content cards
            if block.count("Text(") >= 3:
                continue
            before = text[max(0, m.start() - 280) : m.start()]
            ok = (
                "Semantics(" in before
                or "semanticsLabel:" in block
                or "tooltip:" in block
            )
            tap_icons.append({"kind": kind, "loc": loc(path, m.start()), "ok": ok})

# Exclude back buttons that have tooltip via Material defaults? IconButton without tooltip
# uses "null" and screen readers get no label for icon-only.

no_label_ib = [x for x in icon_buttons if not x["ok"]]
no_label_tap = [x for x in tap_icons if not x["ok"]]

# ---------------------------------------------------------------------------
# Extra: IconButton default IS 48 — count how many IconButtons are fine
# Soft-flag: Icon size visual < 24 inside IconButton is OK for touch

out = {
    "files_scanned": len(contents),
    "touch": {
        "standard": "48×48 (Material / Apple HIG)",
        "icon_button_widgets": icon_button_count,
        "inkwell_ontap_approx": inkwell_tap,
        "gesture_ontap_approx": gesture_tap,
        "violations_count": len(touch_findings),
        "violations": touch_findings,
        "note": (
            "IconButton without explicit constraints defaults to 48×48 and is NOT counted. "
            "Violations = explicit shrink or GestureDetector/InkWell+Icon with est hit < 48."
        ),
    },
    "spacing": {
        "token_defs_px": token_defs,
        "token_usage_counts": spacing_const_usage,
        "edgeinsets_token_only": token_only,
        "edgeinsets_literal_only": literal_only,
        "edgeinsets_mixed": mixed,
        "distinct_raw_numeric_values": vals,
        "distinct_count": len(vals),
        "multiples_of_4_count": len(mult4),
        "multiples_of_8_count": len(mult8),
        "not_multiple_of_4": not4,
        "raw_value_frequencies": {str(k): v for k, v in raw_insets.most_common()},
        "note": (
            "Canonical tokens are 12/20/28/36 (×4 but NOT ×8 grid). "
            "spacingSm+2 (=14) appears in theme button/input padding."
        ),
    },
    "rtl_overflow": {
        "viewport_width_px": 320,
        "method": "Arabic char_count × fontSize × 0.62 vs content width",
        "button_title_risks": len(
            [r for r in overflow_risks if r["role"] in ("button", "title")]
        ),
        "risks": sorted(
            overflow_risks, key=lambda r: (-r["est_px"], r["key"])
        )[:40],
        "maxLines_1_sites": len(maxlines_one),
        "maxLines_1_samples": maxlines_one[:25],
        "textOverflow_ellipsis_or_clip_sites": len(overflow_clip),
        "textOverflow_samples": overflow_clip[:25],
    },
    "fonts": {
        "explicit_fontSize_distinct": sorted(font_sizes.keys()),
        "explicit_fontSize_count": len(font_sizes),
        "explicit_frequencies": {str(k): v for k, v in sorted(font_sizes.items())},
        "effective_with_m3_theme_defaults": sorted(effective_sizes),
        "effective_count": len(effective_sizes),
        "textTheme_refs": dict(theme_refs),
        "threshold_note": ">6–7 sizes indicates inconsistency risk",
    },
    "a11y": {
        "icon_buttons_total": len(icon_buttons),
        "icon_buttons_without_semantics_or_tooltip": len(no_label_ib),
        "icon_buttons_missing_locs": [x["loc"] for x in no_label_ib],
        "icon_only_inkwell_gesture_total": len(tap_icons),
        "icon_only_without_semantics": len(no_label_tap),
        "icon_only_missing_locs": [
            f"{x['kind']}:{x['loc']}" for x in no_label_tap
        ],
        "interactive_missing_label_total": len(no_label_ib) + len(no_label_tap),
    },
}

OUT.write_text(json.dumps(out, indent=2, ensure_ascii=False), encoding="utf-8")
print(json.dumps({
    "files": out["files_scanned"],
    "touch_violations": out["touch"]["violations_count"],
    "spacing_distinct": out["spacing"]["distinct_count"],
    "spacing_not4": out["spacing"]["not_multiple_of_4"],
    "edge_literal": out["spacing"]["edgeinsets_literal_only"],
    "edge_token": out["spacing"]["edgeinsets_token_only"],
    "rtl_button_title_risks": out["rtl_overflow"]["button_title_risks"],
    "maxLines1": out["rtl_overflow"]["maxLines_1_sites"],
    "fonts_explicit": out["fonts"]["explicit_fontSize_count"],
    "fonts_effective": out["fonts"]["effective_count"],
    "a11y_missing": out["a11y"]["interactive_missing_label_total"],
    "a11y_ib_missing": out["a11y"]["icon_buttons_without_semantics_or_tooltip"],
}, indent=2))
print("Wrote", OUT)
