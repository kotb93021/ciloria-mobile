import re
from pathlib import Path

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)

for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    ts = re.search(r"timestamp>([^<]+)", line)
    t = ts.group(1) if ts else ""
    if not t:
        continue
    # Jul 25–31 window
    if not any(d in t for d in ("Jul 25", "Jul 26", "Jul 27", "Jul 28", "Jul 29", "Jul 30", "Jul 31")):
        continue

    uq = re.search(r"<user_query>\s*(.{0,220})", line, re.S)
    if uq:
        q = re.sub(r"\s+", " ", uq.group(1))[:180]
        print(f"{i} {t[:28]} USER: {q}")
        continue

    if "home_screen.dart" in line and ("Write" in line or '"contents"' in line):
        has_orb = "ScanOrb" in line or "homeScanOrb" in line or "_buildScanOrb" in line
        print(f"{i} {t[:28]} WRITE home len={len(line)} orb={has_orb}")
        continue

    if ("ScanOrb" in line or "_buildScanOrb" in line or "homeScanOrb" in line) and "assistant" in line[:120]:
        print(f"{i} {t[:28]} ASSIST ScanOrb-related")
