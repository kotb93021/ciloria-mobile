import json
import re
from pathlib import Path

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_restore_jul27")
out.mkdir(parents=True, exist_ok=True)

hits = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if "home_screen.dart" not in line:
        continue
    if "contents" not in line and "Write" not in line and "StrReplace" not in line:
        continue
    ts = re.search(r"timestamp>([^<]+)", line)
    t = ts.group(1) if ts else "?"
    has_orb = any(
        s in line
        for s in ("_buildScanOrb", "homeScanOrb", "ScanOrbFocus", "orbSize")
    )
    # try extract write contents size
    m = re.search(r'"path":\s*"[^"]*home_screen\.dart"', line)
    if not m:
        continue
    # Detect full Write with class HomeScreen
    if "class HomeScreen" in line:
        hits.append((i, t, len(line), has_orb, "FULL"))
    elif "StrReplace" in line and "home_screen" in line:
        hits.append((i, t, len(line), has_orb, "PATCH"))

report = out / "hits.txt"
report.write_text(
    "\n".join(f"{a}\t{b}\t{c}\torb={d}\t{e}" for a, b, c, d, e in hits),
    encoding="utf-8",
)
print(f"hits={len(hits)} written to {report}")
for h in hits[-40:]:
    print(h)
