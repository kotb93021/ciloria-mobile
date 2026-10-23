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

# Extract largest full home_screen contents before Jul 31 orb redesign.
# Orb first appears around line 1754 user request / 1773 write.

def try_extract_write(line: str, path_substr: str):
    """Extract Write tool contents for a path from a JSONL assistant message."""
    # Pattern inside tool_use JSON
    # Look for "path":"...home_screen.dart" then "contents":"...."
    idx = line.find(path_substr)
    if idx < 0:
        return None
    # Find contents nearby — either before or after path in the Write args
    # Common order: path then contents OR contents then path
    # Use a more robust approach: find "contents": " and parse JSON string
    # Search for tool_use Write blocks with regex
    for m in re.finditer(
        r'"path"\s*:\s*"([^"]*' + re.escape("home_screen.dart") + r')"[^}]*?"contents"\s*:\s*"',
        line,
    ):
        start = m.end()
        # unescape JSON string
        chars = []
        i = start
        while i < len(line):
            c = line[i]
            if c == "\\" and i + 1 < len(line):
                n = line[i + 1]
                escapes = {
                    "n": "\n",
                    "t": "\t",
                    "r": "\r",
                    '"': '"',
                    "\\": "\\",
                    "/": "/",
                }
                if n == "u" and i + 5 < len(line):
                    hexpart = line[i + 2 : i + 6]
                    try:
                        chars.append(chr(int(hexpart, 16)))
                        i += 6
                        continue
                    except ValueError:
                        pass
                chars.append(escapes.get(n, n))
                i += 2
                continue
            if c == '"':
                break
            chars.append(c)
            i += 1
        text = "".join(chars)
        if "class HomeScreen" in text:
            return text

    # Alternate: contents before path
    for m in re.finditer(r'"contents"\s*:\s*"', line):
        start = m.end()
        chars = []
        i = start
        while i < len(line):
            c = line[i]
            if c == "\\" and i + 1 < len(line):
                n = line[i + 1]
                escapes = {
                    "n": "\n",
                    "t": "\t",
                    "r": "\r",
                    '"': '"',
                    "\\": "\\",
                    "/": "/",
                }
                if n == "u" and i + 5 < len(line):
                    hexpart = line[i + 2 : i + 6]
                    try:
                        chars.append(chr(int(hexpart, 16)))
                        i += 6
                        continue
                    except ValueError:
                        pass
                chars.append(escapes.get(n, n))
                i += 2
                continue
            if c == '"':
                break
            chars.append(c)
            i += 1
        text = "".join(chars)
        window = line[max(0, m.start() - 500) : m.end() + 200]
        if "home_screen.dart" in window and "class HomeScreen" in text:
            return text
    return None


candidates = []
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i > 1760:
        break
    if "home_screen.dart" not in line or "class HomeScreen" not in line:
        continue
    text = try_extract_write(line, "home_screen.dart")
    if text:
        has_orb = any(
            s in text
            for s in ("_buildScanOrb", "homeScanOrb", "ScanOrbFocus", "orbSize = ")
        )
        candidates.append((i, len(text), has_orb))
        (out / f"home_{i}.dart").write_text(text, encoding="utf-8")

print("candidates:", candidates)
# Also dump line 1744 area - last major home before Jul 31
# Check what's in home before 1754 by reading current structure markers from patches
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i in (1573, 1592, 1688, 1744, 1746):
        print(f"line {i} len={len(line)} orb_in_raw={('_buildScanOrb' in line)} HomeScreen={('class HomeScreen' in line)}")
        # extract StrReplace new_string if large
        if '"new_string"' in line and "home_screen" in line:
            print(f"  has StrReplace for home")
