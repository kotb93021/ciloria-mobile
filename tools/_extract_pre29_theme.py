from pathlib import Path
import re
import json

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_restore_pre29")
out.mkdir(parents=True, exist_ok=True)

# Extract theme write around Jul 20 (line ~142)
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i not in (142, 143) and not (140 <= i <= 150):
        if "lib/ui/theme.dart" not in line and "lib\\\\ui\\\\theme.dart" not in line:
            continue
        if i > 200:
            break
    if "E8B4BC" in line and "contents" in line and "theme.dart" in line:
        m = re.search(r'"contents":\s*"(.*)"\s*,\s*"path"', line)
        if not m:
            # alternate order path then contents
            m = re.search(
                r'"path":\s*"[^"]*theme\.dart"\s*,\s*"contents":\s*"(.*?)"\s*\}\s*\}',
                line,
            )
        if m:
            raw = m.group(1)
            try:
                text = json.loads('"' + raw + '"')
            except Exception:
                text = bytes(raw, "utf-8").decode("unicode_escape", errors="ignore")
            (out / f"theme_{i}.dart").write_text(text, encoding="utf-8")
            print("theme", i, len(text), "E8B4BC", "E8B4BC" in text)

print("done themes")

# Find last home_screen substantial write before line 1636 (Jul 30)
home_lines = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i >= 1636:
        break
    if "home_screen.dart" in line and "contents" in line and len(line) > 8000:
        home_lines.append((i, len(line)))
print("home writes before Jul30:", home_lines[-10:])
