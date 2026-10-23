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

# Extract home at line 491
for target in (491, 314, 145):
    for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
        if i != target:
            continue
        # Try contents extraction
        patterns = [
            r'"contents":\s*"(.*)"\s*,\s*"path":\s*"[^"]*home_screen\.dart"',
            r'"path":\s*"[^"]*home_screen\.dart"\s*,\s*"contents":\s*"(.*)"\s*\}\s*\}',
            r'"path":\s*"[^"]*home_screen\.dart"\s*,\s*"contents":\s*"(.*)"\s*\}',
        ]
        text = None
        for pat in patterns:
            m = re.search(pat, line)
            if m:
                raw = m.group(1)
                try:
                    text = json.loads('"' + raw + '"')
                except Exception:
                    text = raw.encode("utf-8").decode("unicode_escape", errors="ignore")
                break
        if text:
            (out / f"home_{target}.dart").write_text(text, encoding="utf-8")
            print("home", target, len(text), "class Home", "class HomeScreen" in text)
        else:
            print("failed extract", target, "line len", len(line))
        break

# Also print first 80 lines of theme_142 for sanity
t = (out / "theme_142.dart").read_text(encoding="utf-8")
print("--- theme head ---")
print("\n".join(t.splitlines()[:40]))
