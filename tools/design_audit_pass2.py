"""Pass 2: precise touch / RTL / font / a11y numbers."""

from __future__ import annotations

import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "lib"
OUT = Path(__file__).resolve().parents[1] / "_design_audit.json"

ui_files = list((ROOT / "ui").rglob("*.dart"))
l10n = ROOT / "l10n" / "app_localizations.dart"
files = ui_files + ([l10n] if l10n.exists() else [])
contents = {f: f.read_text(encoding="utf-8") for f in files}
all_ui = "\n".join(contents[f] for f in ui_files)


def loc(path: Path, idx: int) -> str:
    return f"{path.relative_to(ROOT).as_posix()}:{contents[path][:idx].count(chr(10)) + 1}"


# ---- Touch: hard evidence only ----
touch: list[dict] = []

# 1) MaterialTapTargetSize.shrinkWrap
for path, text in contents.items():
    if path == l10n:
        continue
    for m in re.finditer(r"MaterialTapTargetSize\.shrinkWrap", text):
        # context: Checkbox / IconButton / etc.
        start = max(0, m.start() - 200)
        ctx = text[start : m.start() + 40]
        widget = "unknown"
        for w in ("Checkbox", "Radio", "Switch", "IconButton", "TextButton", "InkWell"):
            if w in ctx:
                widget = w
                break
        touch.append(
            {
                "kind": "shrinkWrap",
                "loc": loc(path, m.start()),
                "detail": f"{widget} MaterialTapTargetSize.shrinkWrap (<48)",
                "severity": "hard",
            }
        )

# 2) VisualDensity.compact on interactive
for path, text in contents.items():
    if path == l10n:
        continue
    for m in re.finditer(r"visualDensity:\s*VisualDensity\.compact", text):
        touch.append(
            {
                "kind": "visualDensity.compact",
                "loc": loc(path, m.start()),
                "detail": "VisualDensity.compact reduces min touch ~8px",
                "severity": "hard",
            }
        )

# 3) Explicit min size < 48
for path, text in contents.items():
    if path == l10n:
        continue
    for m in re.finditer(
        r"minimumSize:\s*(?:const\s+)?Size\(\s*([\d.]+)\s*,\s*([\d.]+)", text
    ):
        w, h = float(m.group(1)), float(m.group(2))
        if (0 < w < 48) or (0 < h < 48):
            touch.append(
                {
                    "kind": "minimumSize",
                    "loc": loc(path, m.start()),
                    "detail": f"{w}x{h}",
                    "severity": "hard",
                }
            )

# 4) Checkbox/Icon in SizedBox < 48 with shrink already counted; also
#    IconButton constraints
for path, text in contents.items():
    if path == l10n:
        continue
    for m in re.finditer(
        r"SizedBox\(\s*width:\s*([\d.]+)\s*,\s*height:\s*([\d.]+)[\s\S]{0,120}?Checkbox\(",
        text,
    ):
        w, h = float(m.group(1)), float(m.group(2))
        if w < 48 or h < 48:
            touch.append(
                {
                    "kind": "Checkbox-in-SizedBox",
                    "loc": loc(path, m.start()),
                    "detail": f"{w}x{h}",
                    "severity": "hard",
                }
            )

# IconButton defaults = 48 OK — count them
icon_buttons = list(re.finditer(r"IconButton\s*\(", all_ui))
elevated_min = re.findall(r"minimumSize:\s*const Size\.fromHeight\(([\d.]+)\)", all_ui)

# Deduplicate touch by loc+kind
seen = set()
touch_u = []
for t in touch:
    k = (t["kind"], t["loc"])
    if k in seen:
        continue
    seen.add(k)
    touch_u.append(t)

# ---- Spacing (reuse pass1 numbers from file if present, else recompute) ----
token_defs = {"spacingSm": 12, "spacingMd": 20, "spacingLg": 28, "spacingXl": 36}
raw = Counter()
for text in (contents[f] for f in ui_files):
    for pat in [
        r"EdgeInsets\.all\(\s*([\d.]+)\s*\)",
        r"EdgeInsets\.symmetric\([^)]*?horizontal:\s*([\d.]+)",
        r"EdgeInsets\.symmetric\([^)]*?vertical:\s*([\d.]+)",
        r"EdgeInsets\.only\([^)]*?(?:left|right|top|bottom|start|end):\s*([\d.]+)",
        r"EdgeInsets\.fromLTRB\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)",
        r"SizedBox\(\s*height:\s*([\d.]+)\s*\)",
        r"SizedBox\(\s*width:\s*([\d.]+)\s*\)",
    ]:
        for m in re.finditer(pat, text):
            for g in m.groups():
                if g is None:
                    continue
                v = float(g)
                if 0 < v <= 80:
                    raw[v] += 1

vals = sorted(raw)
not4 = [v for v in vals if abs(v / 4 - round(v / 4)) >= 1e-9]
mult8 = [v for v in vals if abs(v / 8 - round(v / 8)) < 1e-9]

token_only = literal_only = mixed = 0
for text in (contents[f] for f in ui_files):
    for m in re.finditer(
        r"EdgeInsets\.(?:all|symmetric|only|fromLTRB)\([^;]{0,220}?\)", text, re.S
    ):
        b = m.group(0)
        has_tok = "SeraColors.spacing" in b or "cardPadding" in b
        stripped = b
        for tok in token_defs:
            stripped = stripped.replace(f"SeraColors.{tok}", "")
        has_lit = bool(re.search(r"(?<![A-Za-z_.])\d", stripped))
        if has_tok and not has_lit:
            token_only += 1
        elif has_tok and has_lit:
            mixed += 1
        elif has_lit:
            literal_only += 1

token_usage = {
    n: len(re.findall(rf"SeraColors\.{n}\b", all_ui)) for n in token_defs
}

# ---- Fonts ----
font_explicit = Counter(float(x) for x in re.findall(r"fontSize:\s*([\d.]+)", all_ui))
# theme.dart TextTheme without sizes → M3 defaults
m3 = {
    "headlineSmall": 24,
    "titleLarge": 22,
    "titleMedium": 16,
    "bodyMedium": 14,
    "bodySmall": 12,
}
theme = contents[ROOT / "ui" / "theme.dart"]
effective = set(font_explicit)
for style, default in m3.items():
    m = re.search(rf"{style}:\s*TextStyle\(([^)]*)\)", theme)
    if m and "fontSize:" not in m.group(1):
        effective.add(float(default))
# appBar 18, buttons 16 already in explicit
# labelSmall used in daily_tip — M3 default 11
if "labelSmall" in all_ui:
    effective.add(11.0)

# ---- RTL hard truncate sites ----
hard_truncate: list[dict] = []
for path in ui_files:
    text = contents[path]
    # Find Text( ... overflow: ellipsis ) blocks
    for m in re.finditer(r"Text\s*\(", text):
        block = text[m.start() : m.start() + 500]
        # stop at likely end — crude
        if "TextOverflow.ellipsis" not in block and "TextOverflow.clip" not in block:
            continue
        if "maxLines:" not in block and "TextOverflow" not in block:
            continue
        ml = re.search(r"maxLines:\s*(\d+)", block)
        ov = re.search(r"TextOverflow\.(ellipsis|clip|fade)", block)
        if not ov:
            continue
        # extract first string arg if literal
        hard_truncate.append(
            {
                "loc": loc(path, m.start()),
                "maxLines": int(ml.group(1)) if ml else None,
                "overflow": ov.group(1),
                "snippet": re.sub(r"\s+", " ", block)[:140],
            }
        )

# Arabic button/title strings that cannot fit ONE line at 320
# Button content width: 320 - 56 (Lg pad) = 264; Title: 320 - 40 = 280
l10n_text = contents[l10n]
button_keys = []
title_keys = []
for m in re.finditer(
    r"String get (\w+)\s*(?:=>|{)[\s\S]*?isArabic\s*\?\s*'((?:\\'|[^'])*)'",
    l10n_text,
):
    name, ar = m.group(1), m.group(2).replace("\\'", "'")
    if not re.search(r"[\u0600-\u06FF]", ar):
        continue
    low = name.lower()
    w16 = len(ar) * 16 * 0.62
    w18 = len(ar) * 18 * 0.62
    is_btn = any(
        k in low
        for k in (
            "cta",
            "choose",
            "activate",
            "submit",
            "login",
            "register",
            "continue",
            "next",
            "start",
            "pay",
            "retry",
            "confirm",
            "send",
            "resend",
            "upgrade",
            "save",
            "button",
        )
    )
    is_title = any(k in low for k in ("title", "headline"))
    if is_btn and w16 > 264:
        button_keys.append(
            {
                "key": name,
                "ar": ar,
                "chars": len(ar),
                "est_px_at_16": round(w16, 1),
                "avail_button_px": 264,
                "lines_if_wrap": int(w16 // 264) + (0 if w16 % 264 == 0 else 1),
                "hard_clip_unless_wrap": True,
            }
        )
    if is_title and w18 > 280:
        title_keys.append(
            {
                "key": name,
                "ar": ar,
                "chars": len(ar),
                "est_px_at_18": round(w18, 1),
                "avail_title_px": 280,
                "lines_if_wrap": int(w18 // 280) + (0 if w18 % 280 == 0 else 1),
            }
        )

# Soft: buttons that need wrap (2 lines) — still OK if ElevatedButton wraps
btn_needs_wrap = [b for b in button_keys]
# Also single-line pressure: 200-264
btn_tight = []
for m in re.finditer(
    r"String get (\w+)\s*(?:=>|{)[\s\S]*?isArabic\s*\?\s*'((?:\\'|[^'])*)'",
    l10n_text,
):
    name, ar = m.group(1), m.group(2).replace("\\'", "'")
    if not re.search(r"[\u0600-\u06FF]", ar):
        continue
    low = name.lower()
    if not any(
        k in low
        for k in (
            "cta",
            "choose",
            "activate",
            "login",
            "register",
            "continue",
            "next",
            "pay",
            "upgrade",
            "save",
            "button",
            "confirm",
            "send",
            "resend",
            "retry",
            "start",
            "submit",
        )
    ):
        continue
    w16 = len(ar) * 16 * 0.62
    if 200 <= w16 <= 264:
        btn_tight.append(
            {"key": name, "ar": ar, "chars": len(ar), "est_px_at_16": round(w16, 1)}
        )

# ---- A11y ----
ib_missing = []
for path in ui_files:
    text = contents[path]
    for m in re.finditer(r"IconButton\s*\(", text):
        block = text[m.start() : m.start() + 650]
        before = text[max(0, m.start() - 250) : m.start()]
        ok = bool(
            re.search(r"tooltip:\s*(?!null\b)", block[:500])
            or "semanticsLabel:" in block[:500]
            or "Semantics(" in before
        )
        if not ok:
            ib_missing.append(loc(path, m.start()))

# Checkbox without semantic label is usually OK (paired with Text in Row)
# Icon-only GestureDetector that's NOT wrapping a large child:
# look for GestureDetector with child: Icon(
gd_missing = []
for path in ui_files:
    text = contents[path]
    for m in re.finditer(r"GestureDetector\s*\(", text):
        block = text[m.start() : m.start() + 400]
        if "onTap:" not in block:
            continue
        # child: Icon( immediately
        if not re.search(r"child:\s*(?:const\s+)?Icon\s*\(", block):
            continue
        before = text[max(0, m.start() - 200) : m.start()]
        if "Semantics(" in before or "tooltip:" in block:
            continue
        gd_missing.append(loc(path, m.start()))

ink_missing = []
for path in ui_files:
    text = contents[path]
    for m in re.finditer(r"InkWell\s*\(", text):
        block = text[m.start() : m.start() + 400]
        if "onTap:" not in block:
            continue
        if not re.search(r"child:\s*(?:const\s+)?Icon\s*\(", block):
            continue
        before = text[max(0, m.start() - 200) : m.start()]
        if "Semantics(" in before:
            continue
        ink_missing.append(loc(path, m.start()))

out = {
    "files_ui": len(ui_files),
    "touch": {
        "standard_px": 48,
        "icon_buttons_default_48_count": len(icon_buttons),
        "theme_button_min_height": elevated_min or ["52"],
        "hard_violations_count": len(touch_u),
        "hard_violations": touch_u,
        "false_positive_excluded": [
            "InkWell+InputDecorator full-width date fields (onboarding)",
            "FeatureGate GestureDetector wrapping entire card (large hit area); lock Icon is decorative IgnorePointer",
        ],
    },
    "spacing": {
        "canonical_tokens_px": token_defs,
        "token_usage": token_usage,
        "edgeinsets_token_only": token_only,
        "edgeinsets_literal_only": literal_only,
        "edgeinsets_mixed_token_plus_literal": mixed,
        "distinct_raw_numeric_values": vals,
        "distinct_raw_count": len(vals),
        "multiples_of_8_count": len(mult8),
        "not_multiple_of_4": not4,
        "top_literal_freqs": {str(k): v for k, v in raw.most_common(12)},
        "on_4pt_grid_pct": round(100 * (len(vals) - len(not4)) / max(len(vals), 1), 1),
        "on_8pt_grid_pct": round(100 * len(mult8) / max(len(vals), 1), 1),
    },
    "rtl": {
        "viewport_px": 320,
        "method": "len(ar) * fontSize * 0.62 vs avail width",
        "hard_truncate_Text_sites": len(hard_truncate),
        "hard_truncate_sites": hard_truncate,
        "arabic_buttons_exceed_single_line_264px": len(button_keys),
        "arabic_buttons_exceed_list": sorted(
            button_keys, key=lambda x: -x["est_px_at_16"]
        ),
        "arabic_titles_exceed_single_line_280px": len(title_keys),
        "arabic_titles_exceed_list": sorted(
            title_keys, key=lambda x: -x["est_px_at_18"]
        ),
        "arabic_buttons_tight_200_to_264": len(btn_tight),
        "arabic_buttons_tight_list": sorted(
            btn_tight, key=lambda x: -x["est_px_at_16"]
        )[:20],
        "note": (
            "ElevatedButton/Text wrap by default → exceed-single-line is wrap pressure, "
            "not necessarily clipping. Hard clip = TextOverflow.ellipsis/clip sites."
        ),
    },
    "fonts": {
        "explicit_distinct_count": len(font_explicit),
        "explicit_sizes_px": sorted(font_explicit.keys()),
        "explicit_freqs": {str(k): v for k, v in sorted(font_explicit.items())},
        "effective_with_theme_m3_defaults_count": len(effective),
        "effective_sizes_px": sorted(effective),
        "consistency_threshold": "6-7",
        "over_threshold": len(effective) > 7,
    },
    "a11y": {
        "icon_buttons_total": len(icon_buttons),
        "icon_buttons_missing_tooltip_or_semantics": len(ib_missing),
        "icon_buttons_missing_locs": ib_missing,
        "icon_only_gesture_missing": len(gd_missing),
        "icon_only_gesture_locs": gd_missing,
        "icon_only_inkwell_missing": len(ink_missing),
        "icon_only_inkwell_locs": ink_missing,
        "interactive_missing_label_total": len(ib_missing)
        + len(gd_missing)
        + len(ink_missing),
    },
}

OUT.write_text(json.dumps(out, indent=2, ensure_ascii=False), encoding="utf-8")
print(
    json.dumps(
        {
            "touch_hard": out["touch"]["hard_violations_count"],
            "touch_detail": out["touch"]["hard_violations"],
            "spacing_distinct": out["spacing"]["distinct_raw_count"],
            "spacing_not4": out["spacing"]["not_multiple_of_4"],
            "pct4": out["spacing"]["on_4pt_grid_pct"],
            "pct8": out["spacing"]["on_8pt_grid_pct"],
            "literal_edge": literal_only,
            "token_edge": token_only,
            "hard_truncate": out["rtl"]["hard_truncate_Text_sites"],
            "btn_overflow_line": out["rtl"]["arabic_buttons_exceed_single_line_264px"],
            "title_overflow_line": out["rtl"]["arabic_titles_exceed_single_line_280px"],
            "fonts_explicit": out["fonts"]["explicit_distinct_count"],
            "fonts_effective": out["fonts"]["effective_with_theme_m3_defaults_count"],
            "fonts_list": out["fonts"]["effective_sizes_px"],
            "a11y_missing": out["a11y"]["interactive_missing_label_total"],
            "a11y_ib": out["a11y"]["icon_buttons_missing_tooltip_or_semantics"],
        },
        indent=2,
        ensure_ascii=False,
    )
)
