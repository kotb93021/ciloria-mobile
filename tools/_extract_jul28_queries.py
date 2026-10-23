from pathlib import Path
import re

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_queries_jul28.txt")
rows = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if '"role":"user"' not in line:
        continue
    m = re.search(r"timestamp>([^<]+)", line)
    ts = m.group(1) if m else ""
    if not any(x in ts for x in ("Jul 2", "Jul 28", "Jul 29", "Jul 27", "Jul 26", "Jul 25", "Jul 24", "Jul 23", "Jul 22", "Jul 21")):
        continue
    qm = re.search(r"<user_query>\s*(.{0,350})", line, re.S)
    if not qm:
        continue
    q = qm.group(1).replace("\n", " ")[:300]
    rows.append(f"L{i}|{ts}|{q}")
out.write_text("\n---\n".join(rows), encoding="utf-8")
print("wrote", len(rows))
