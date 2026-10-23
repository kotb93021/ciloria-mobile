from pathlib import Path
import re
import json

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out_dir = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_restore_jul30")
out_dir.mkdir(parents=True, exist_ok=True)

# Scan for Write tool calls that include theme.dart contents
hits = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if "lib\\\\ui\\\\theme.dart" not in line and "lib/ui/theme.dart" not in line:
        continue
    if "E89C8B" not in line and "primaryPink" not in line:
        continue
    # Try to extract contents from tool use JSON embedded in the line
    if '"contents"' in line and "primaryPink" in line:
        hits.append(i)
        # Save raw line snippet markers
        (out_dir / f"theme_hit_{i}.txt").write_text(
            f"line={i} len={len(line)}\n"
            f"has_E89C8B={'E89C8B' in line}\n"
            f"has_FBEFDE={'FBEFDE' in line}\n"
            f"has_E8B4BC={'E8B4BC' in line}\n",
            encoding="utf-8",
        )
        # Extract contents field roughly
        m = re.search(r'"contents":\s*"(.*)"\s*,\s*"path"', line)
        if not m:
            m = re.search(r'"path":\s*"[^"]*theme\.dart"\s*,\s*"contents":\s*"(.*)"\s*\}', line)
        if m:
            raw = m.group(1)
            try:
                text = json.loads('"' + raw + '"')
            except Exception:
                text = bytes(raw, "utf-8").decode("unicode_escape", errors="ignore")
            (out_dir / f"theme_{i}.dart").write_text(text, encoding="utf-8")
            print("extracted", i, "chars", len(text))

print("hits", hits)

# Also find home_screen writes before Jul 31
home_hits = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if "home_screen.dart" not in line:
        continue
    if '"Write"' not in line and '"contents"' not in line:
        continue
    # approximate: lines around 1655-1754 are Jul 30, Jul31 starts ~1754
    if 1600 <= i <= 1753 and "contents" in line and len(line) > 5000:
        home_hits.append(i)
print("home candidate lines", home_hits[:20], "count", len(home_hits))
