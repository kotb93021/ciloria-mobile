import json
import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(__file__).resolve().parents[1] / "lib"
d = json.loads(Path(__file__).resolve().parents[1].joinpath("_design_audit.json").read_text(encoding="utf-8"))

# Recount IconButtons with tooltip anywhere before closing of widget (up to 2000 chars, stop at next IconButton)
ui_files = list((ROOT / "ui").rglob("*.dart"))
missing = []
total = 0
for path in ui_files:
    text = path.read_text(encoding="utf-8")
    for m in re.finditer(r"IconButton\s*\(", text):
        total += 1
        end = text.find("IconButton(", m.end())
        block = text[m.start() : end if end != -1 else m.start() + 2000]
        # also truncate at pattern typical end — keep 2000
        block = block[:2000]
        before = text[max(0, m.start() - 200) : m.start()]
        ok = bool(
            re.search(r"tooltip:\s*(?!null\b)", block)
            or "semanticsLabel:" in block
            or "Semantics(" in before
        )
        if not ok:
            line = text[: m.start()].count("\n") + 1
            missing.append(f"{path.relative_to(ROOT).as_posix()}:{line}")

print("IconButton total", total)
print("Missing labels", len(missing))
for x in missing:
    print(" ", x)

print("\n=== BUTTONS >264px ===")
for x in d["rtl"]["arabic_buttons_exceed_list"]:
    print(f"{x['est_px_at_16']:.0f}px | {x['chars']}c | {x['key']} | {x['ar'][:60]}")

print("\n=== TITLES >280px (top 15) ===")
for x in d["rtl"]["arabic_titles_exceed_list"][:15]:
    print(f"{x['est_px_at_18']:.0f}px | {x['chars']}c | {x['key']} | {x['ar'][:60]}")

print("\n=== HARD TRUNCATE ===")
for x in d["rtl"]["hard_truncate_sites"]:
    print(x["loc"], x["overflow"], "maxLines=", x["maxLines"])
