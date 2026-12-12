#!/usr/bin/env python3
"""把 tools/gen_app_icon.gd 渲染出的 PNG 合成 Windows 多尺寸 .ico。

用法:
    python tools/make_ico.py build/icon_256.png icon.ico
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

SIZES = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print("usage: make_ico.py <src.png> [dst.ico]", file=sys.stderr)
        return 2
    src = Path(argv[0])
    dst = Path(argv[1]) if len(argv) > 1 else src.with_suffix(".ico")
    if not src.is_file():
        print(f"[make_ico] 找不到源图: {src}", file=sys.stderr)
        return 1

    img = Image.open(src).convert("RGBA")
    if max(img.size) < 256:
        img = img.resize((256, 256), Image.LANCZOS)
    dst.parent.mkdir(parents=True, exist_ok=True)
    # Godot 的 .ico 解析器只认传统 BMP/DIB 条目，不认 PNG 压缩条目，必须指定 bmp。
    img.save(dst, format="ICO", sizes=SIZES, bitmap_format="bmp")
    print(f"[make_ico] OK {dst} ({dst.stat().st_size} bytes) sizes={len(SIZES)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
