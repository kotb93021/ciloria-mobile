"""Sync logo from lib path or render brand SVG fallback, then print result path."""
from __future__ import annotations

import shutil
from pathlib import Path

import cairosvg

ROOT = Path(__file__).resolve().parents[1]
LIB_LOGO = ROOT / "lib" / "assets" / "images" / "logo.png"
ASSETS_LOGO = ROOT / "assets" / "images" / "logo.png"

SPARKLE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100">
  <rect width="100" height="100" fill="#FDFCFB"/>
  <path d="M50 10 Q50 45 10 50 Q50 55 50 90 Q50 55 90 50 Q50 45 50 10 Z" fill="#E8B4BC"/>
  <circle cx="50" cy="50" r="15" fill="#9AAD8C"/>
  <circle cx="50" cy="50" r="6" fill="#FDFCFB"/>
</svg>"""


def main() -> None:
    ASSETS_LOGO.parent.mkdir(parents=True, exist_ok=True)

    if LIB_LOGO.exists() and LIB_LOGO.stat().st_size > 1000:
        shutil.copy2(LIB_LOGO, ASSETS_LOGO)
        source = "lib/assets/images/logo.png"
    else:
        cairosvg.svg2png(
            bytestring=SPARKLE_SVG.encode(),
            write_to=str(ASSETS_LOGO),
            output_width=1024,
            output_height=1024,
        )
        source = "sera sparkle svg fallback"

    print(f"source={source}")
    print(f"path={ASSETS_LOGO}")
    print(f"bytes={ASSETS_LOGO.stat().st_size}")


if __name__ == "__main__":
    main()
