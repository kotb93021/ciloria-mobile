import re
from pathlib import Path

p = Path(
    r"C:\Users\omar\.cursor\projects\c-Users-omar-Desktop-nadara-mobile"
    r"\agent-transcripts\41f72749-e2c3-4c3d-82b3-cd3f53610812"
    r"\41f72749-e2c3-4c3d-82b3-cd3f53610812.jsonl"
)
out = Path(r"c:\Users\omar\Desktop\nadara_mobile\tools\_restore_jul27")
out.mkdir(parents=True, exist_ok=True)


def unescape_json_string(line: str, start: int) -> tuple[str, int]:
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
            return "".join(chars), i + 1
        chars.append(c)
        i += 1
    return "".join(chars), i


def extract_field_strings(line: str, field: str) -> list[str]:
    results = []
    for m in re.finditer(rf'"{field}"\s*:\s*"', line):
        text, _ = unescape_json_string(line, m.end())
        results.append(text)
    return results


# Focus on the Jul 31 redesign write — old_string should have rectangular scan card
for target in range(1755, 1770):
    for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
        if i != target:
            continue
        print(f"=== line {i} len={len(line)} ===")
        # list tool names
        for tm in re.finditer(r'"name"\s*:\s*"([^"]+)"', line):
            print(" tool:", tm.group(1))
        olds = extract_field_strings(line, "old_string")
        news = extract_field_strings(line, "new_string")
        print(f" olds={len(olds)} news={len(news)}")
        for j, s in enumerate(olds):
            if "home" in s.lower() or "Scan" in s or "Greeting" in s or len(s) > 500:
                path = out / f"old_{i}_{j}.dart.txt"
                path.write_text(s, encoding="utf-8")
                print(f"  saved old_{i}_{j} len={len(s)} orb={'_buildScanOrb' in s} card={'document_scanner' in s}")
        for j, s in enumerate(news):
            if len(s) > 400:
                path = out / f"new_{i}_{j}.dart.txt"
                path.write_text(s, encoding="utf-8")
                print(f"  saved new_{i}_{j} len={len(s)} orb={'_buildScanOrb' in s}")
        break
