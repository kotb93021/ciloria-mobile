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


def extract_fields(line, field):
    res = []
    for m in re.finditer(rf'"{field}"\s*:\s*"', line):
        res.append(unescape_json_string(line, m.end()))
    return res


for target in (145, 146, 1744, 1746, 1748, 1749, 1573, 1592):
    for i, line in enumerate(p.open(encoding="utf-8", errors="ignore"), 1):
        if i != target:
            continue
        tools = re.findall(r'"name"\s*:\s*"([^"]+)"', line)
        print(f"\n=== {i} tools={tools[:8]} len={len(line)} ===")
        for field in ("contents", "new_string", "old_string"):
            items = extract_fields(line, field)
            for j, s in enumerate(items):
                if len(s) < 200:
                    continue
                name = f"{field}_{i}_{j}.txt"
                (out / name).write_text(s, encoding="utf-8")
                methods = re.findall(r"Widget (_build\w+)", s)
                print(
                    f"  {name} len={len(s)} methods={methods[:12]} "
                    f"orb={'_buildScanOrb' in s} class={'class HomeScreen' in s}"
                )
        break
