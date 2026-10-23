import re
from pathlib import Path

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_restore_jul27")


def unescape_json_string(line: str, start: int) -> str:
    chars = []
    i = start
    while i < len(line):
        c = line[i]
        if c == "\\" and i + 1 < len(line):
            n = line[i + 1]
            if n == "u" and i + 5 < len(line):
                hexpart = line[i + 2 : i + 6]
                try:
                    chars.append(chr(int(hexpart, 16)))
                    i += 6
                    continue
                except ValueError:
                    pass
            escapes = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "\\": "\\", "/": "/"}
            chars.append(escapes.get(n, n))
            i += 2
            continue
        if c == '"':
            return "".join(chars)
        chars.append(c)
        i += 1
    return "".join(chars)


# Extract Write at 1759
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i != 1759:
        continue
    # contents after path home_screen
    m = re.search(r'"contents"\s*:\s*"', line)
    if not m:
        print("no contents")
        break
    text = unescape_json_string(line, m.end())
    (out / "home_1759_with_orb.dart").write_text(text, encoding="utf-8")
    print("1759 extracted", len(text), "orb", "_buildScanOrb" in text)
    # show method names
    for mm in re.finditer(r"Widget (_build\w+)", text):
        print(" ", mm.group(1))
    break

# Search for pre-orb method names in earlier lines
patterns = [
    "_buildPrimaryActions",
    "_buildScanCard",
    "_buildHeroScan",
    "_buildQuickActions",
    "_buildActionGrid",
    "homeScanCard",
    "_PrimaryScan",
    "document_scanner_outlined",
    "_buildShortcuts",
    "_buildFeatureGrid",
]
print("\n--- pattern hits before 1759 ---")
for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
    if i >= 1759:
        break
    if "home_screen" not in line and "HomeScreen" not in line:
        # still check if reading home file content in tool result
        pass
    for pat in patterns:
        if pat in line:
            print(i, pat, "len", len(line))
            break
