"""Precise Arabic single-line fit at 320px for buttons & titles."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

l10n = Path(__file__).resolve().parents[1] / "lib/l10n/app_localizations.dart"
text = l10n.read_text(encoding="utf-8")

# Split by top-level String get
parts = re.split(r"(?=String get \w+)", text)
entries: list[tuple[str, str]] = []
for part in parts:
    m = re.match(r"String get (\w+)", part)
    if not m:
        continue
    name = m.group(1)
    # Only direct Arabic ternary in THIS getter (before next is irrelevant — already split)
    am = re.search(r"isArabic\s*\?\s*'((?:\\'|[^'])*)'", part)
    if not am:
        continue
    ar = am.group(1).replace("\\'", "'")
    if not re.search(r"[\u0600-\u06FF]", ar):
        continue
    entries.append((name, ar))

BTN_EXACT = re.compile(
    r"(Cta|Button|Choose|Activate|Login|Register|Continue|Next|Start|Pay|"
    r"Retry|Confirm|Send|Resend|Upgrade|Save|Submit)$"
    r"|(^login$|^register$)",
    re.I,
)
# name ends with Button / Cta / or known action suffixes
btn_names = []
for name, ar in entries:
    low = name.lower()
    if low.endswith(
        (
            "cta",
            "button",
            "confirm",
        )
    ) or any(
        low.endswith(s)
        for s in (
            "choosestandard",
            "choosevip",
            "chooseluxury",
            "activate",
            "login",
            "register",
            "continuelabel",
            "next",
            "paytitle",  # not button
        )
    ):
        pass
    # Better: suffixes
    if re.search(
        r"(Cta|Button|ChooseStandard|ChooseVip|ChooseLuxury|Activate|Login|Register|"
        r"Continue|Next|Retry|Confirm|Send|Resend|Upgrade|Save|Submit|Pay)\s*$",
        name,
        re.I,
    ) or name in {"login", "register"}:
        # exclude *Title / *Subtitle / *Error message snacks that end with Failed etc.
        if name.lower().endswith(("title", "subtitle", "headline", "tooltip")):
            continue
        btn_names.append((name, ar))

# Also ElevatedButton child: Text(l10n.X) — approximate via name patterns used as labels
# Include *Failed / snack messages separately as "snack" not buttons

title_names = [
    (n, a)
    for n, a in entries
    if (n.endswith("Title") or n.endswith("Headline")) and not n.endswith("Subtitle")
]

print(f"Parsed Arabic getters: {len(entries)}")
print(f"Button-like: {len(btn_names)}")
print(f"Title/Headline (not Subtitle): {len(title_names)}")


def width(ar: str, fs: float) -> float:
    return len(ar) * fs * 0.62


print("\n--- Buttons needing >1 line at 264px content (16sp) ---")
btn_over = []
for n, ar in btn_names:
    w = width(ar, 16)
    if w > 264:
        btn_over.append((w, n, ar))
btn_over.sort(reverse=True)
print("count", len(btn_over))
for w, n, ar in btn_over:
    print(f"  {w:.0f}px {len(ar)}c {n}: {ar}")

print("\n--- Titles needing >1 line at 280px (18sp) ---")
title_over = []
for n, ar in title_names:
    w = width(ar, 18)
    if w > 280:
        title_over.append((w, n, ar))
title_over.sort(reverse=True)
print("count", len(title_over))
for w, n, ar in title_over:
    print(f"  {w:.0f}px {len(ar)}c {n}: {ar}")

print("\n--- Subtitles (info): how many exceed 280 at 14sp body ---")
subs = [(n, a) for n, a in entries if n.endswith("Subtitle")]
sub_over = [(width(a, 14), n, a) for n, a in subs if width(a, 14) > 280]
print("subtitles total", len(subs), "exceed 1 line @14sp/280", len(sub_over))
