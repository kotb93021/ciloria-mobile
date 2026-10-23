import re
from pathlib import Path

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_queries_aug.txt")
lines_out = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if '"role":"user"' not in line:
        continue
    m = re.search(r"timestamp>([^<]+)", line)
    ts = m.group(1) if m else ""
    if not any(x in ts for x in ("Jul 30", "Jul 31", "Aug ", "August")):
        continue
    qm = re.search(r"<user_query>\s*(.{0,500})", line, re.S)
    if not qm:
        continue
    q = qm.group(1).replace("\n", " ")[:400]
    lines_out.append(f"L{i}|{ts}|{q}")
out.write_text("\n---\n".join(lines_out), encoding="utf-8")
print("wrote", len(lines_out))
