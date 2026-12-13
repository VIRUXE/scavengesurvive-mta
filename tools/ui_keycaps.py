"""Cut the web UI's keycap pictures out of the ChatGPT sheet (docs/ui-style.md "Keycap").

The sheet (textures/ui/keycaps_sheet.png, git-ignored) is three things on flat green, left to right: a round
typewriter key, an oblong one and an old mouse. The green is keyed out, each thing is cropped to its own box and
written as a WebP into web/src/assets/: key_round.webp, key_long.webp, mouse.webp.

    python -m tools.ui_keycaps [--sheet PATH]
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEET = ROOT / "textures" / "ui" / "keycaps_sheet.png"
OUT = ROOT / "web" / "src" / "assets"
NAMES = ["key_round", "key_long", "mouse"]
HEIGHT = {"key_round": 96, "key_long": 96, "mouse": 128}  # px of the written picture


def key_out(rgb: np.ndarray) -> np.ndarray:
    """RGBA with the green background transparent, edges soft and the green spill taken off them."""
    f = rgb.astype(np.float32)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    green = g - np.maximum(r, b)  # how much greener than the other two
    alpha = np.clip(1.0 - (green - 25.0) / 40.0, 0.0, 1.0)
    g2 = np.minimum(g, np.maximum(r, b) + 6.0)  # despill: no pixel stays greener than its red or blue
    out = np.dstack([r, g2, b, alpha * 255.0])
    return np.clip(out, 0, 255).astype(np.uint8)


def columns(alpha: np.ndarray) -> list[tuple[int, int]]:
    """The x ranges where something lies, left to right (the things stand apart on the sheet)."""
    filled = (alpha > 128).sum(axis=0) > 3
    spans, start = [], None
    for x, on in enumerate(filled):
        if on and start is None:
            start = x
        elif not on and start is not None:
            spans.append((start, x))
            start = None
    if start is not None:
        spans.append((start, len(filled)))
    return [s for s in spans if s[1] - s[0] > 20]


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="Cut the keycap pictures out of the ChatGPT sheet")
    ap.add_argument("--sheet", type=Path, default=SHEET)
    args = ap.parse_args(argv)
    rgba = key_out(np.asarray(Image.open(args.sheet).convert("RGB")))
    spans = columns(rgba[..., 3])
    if len(spans) != len(NAMES):
        raise SystemExit(f"expected {len(NAMES)} things on the sheet, found {len(spans)}")
    for name, (x0, x1) in zip(NAMES, spans):
        part = rgba[:, x0:x1]
        rows = np.where((part[..., 3] > 128).sum(axis=1) > 3)[0]
        part = part[max(rows[0] - 2, 0) : rows[-1] + 3]
        im = Image.fromarray(part, "RGBA")
        h = HEIGHT[name]
        im = im.resize((round(im.width * h / im.height), h), Image.Resampling.LANCZOS)
        dest = OUT / f"{name}.webp"
        im.save(dest, "WEBP", quality=82, method=6)
        print(f"{dest.relative_to(ROOT)}  {im.width}x{im.height}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
