"""The Hunter's repainted textures (ChatGPT image generation from registered sheets).

    python -m tools.hunter_hd prep [--gta DIR]   # vanilla hunter.txd -> build/tex/*.png, reference sheets
    python -m tools.hunter_hd register           # textures/hunter_<sheet>_chatgpt.png -> tools/data/hunter_hd/<native>.png
    python -m tools.hunter_hd build              # -> vehicles/files/body_hd/*.dds + shared/data/body_hd.lua

Each sheet is one native texture, scaled to 992x992 inside a 16 px magenta border on 1024x1024; the repaint keeps
the border, so `register` crops inside it, scales to four times the native size, matches each channel's mean and
spread to the original and, for the canopy frame, puts back the original alpha (its glass holes).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from tools.extract_samp_models import read_img_entry, read_img_index
from tools.vehicle_wheel_hd import GTA, RESOURCE, dds_bytes

ROOT = Path(__file__).resolve().parents[2]
BUILD = Path(__file__).resolve().parent / "build"
ART = ROOT / "tools/data/hunter_hd"
SCRATCH = ROOT / "textures"
SCOUT = Path(os.environ.get("GTA_SCOUT", str(ROOT.parent / "tools/gta-scout")))
MODEL = 425
# sheet -> (native texture, flat fill behind its transparent pixels on the reference sheet)
SHEETS = {
    "body": ("hunterbody8bit256a", None),
    "detail": ("hunter8bit128a", None),
    "frame": ("hunteralpha8bit64a", (110, 112, 112)),
}
# cargobobrotorblack128 (the rotor blur) stays vanilla: a soft gradient with nothing to sharpen.
BORDER, SIDE = 16, 1024


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def original(native):
    return Image.open(BUILD / "tex" / f"{native}.png").convert("RGBA")


def prep(gta):
    img = gta / "models/gta3.img"
    index = read_img_index(img)
    (BUILD / "vanilla").mkdir(parents=True, exist_ok=True)
    txd = BUILD / "vanilla/hunter.txd"
    txd.write_bytes(read_img_entry(img, index["hunter.txd"]))
    env = {**os.environ, "GTA_SCOUT": str(SCOUT)}
    subprocess.run(["node", str(ROOT / "tools/trailer_shells/txd_png.mjs"), str(txd), str(BUILD / "tex")],
                   check=True, env=env)
    (ART / "reference").mkdir(parents=True, exist_ok=True)
    for sheet, (native, fill) in SHEETS.items():
        im = original(native)
        if fill:
            back = Image.new("RGBA", im.size, fill + (255,))
            back.alpha_composite(im)
            im = back
        out = Image.new("RGB", (SIDE, SIDE), (255, 0, 255))
        out.paste(im.convert("RGB").resize((SIDE - 2 * BORDER,) * 2, Image.Resampling.BICUBIC), (BORDER, BORDER))
        out.save(ART / "reference" / f"{sheet}.png")


def inner_rect(image):
    """The painted area inside the magenta border: rows and columns that are mostly not magenta."""
    a = np.asarray(image.convert("RGB")).astype(int)
    magenta = (a[..., 0] > 200) & (a[..., 1] < 80) & (a[..., 2] > 200)
    rows = np.where(magenta.mean(1) < 0.5)[0]
    cols = np.where(magenta.mean(0) < 0.5)[0]
    # one pixel in, past the border's anti-aliased edge
    return int(cols[0]) + 1, int(rows[0]) + 1, int(cols[-1]), int(rows[-1])


def match(paint, source, mask):
    """Each channel's mean and spread of the repaint set to the original's (over the opaque pixels)."""
    p, s = np.asarray(paint).astype(float), np.asarray(source).astype(float)
    for c in range(3):
        pc, sc = p[..., c][mask], s[..., c][mask]
        p[..., c] = (p[..., c] - pc.mean()) * (sc.std() / max(pc.std(), 1e-6)) + sc.mean()
    return Image.fromarray(np.clip(p, 0, 255).round().astype(np.uint8))


def register():
    provenance = json.loads((ART / "provenance.json").read_text(encoding="utf-8"))
    for entry in provenance["textures"]:
        sheet, native = entry["sheet"], entry["native"]
        generated = SCRATCH / f"hunter_{sheet}_chatgpt.png"
        paint = Image.open(generated).convert("RGB")
        rect = inner_rect(paint)
        src = original(native)
        size = (src.width * 4, src.height * 4)
        paint = paint.crop(rect).resize(size, Image.Resampling.LANCZOS)
        alpha = src.getchannel("A").resize(size, Image.Resampling.BICUBIC)
        source = src.convert("RGB").resize(size, Image.Resampling.BICUBIC)
        mask = np.asarray(alpha) > 127
        out = match(paint, source, mask).convert("RGBA")
        if entry["alpha"]:
            out.putalpha(alpha)
        out.save(ART / f"{native}.png")
        entry.update(generated_size=list(Image.open(generated).size), generated_sha256=sha(generated),
                     painted_rect=list(rect), png_sha256=sha(ART / f"{native}.png"))
        print(f"{native}: {size[0]}x{size[1]} from {rect}")
    (ART / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n", encoding="utf-8", newline="\n")


def build():
    provenance = json.loads((ART / "provenance.json").read_text(encoding="utf-8"))
    out_dir = RESOURCE / "files/body_hd"
    out_dir.mkdir(parents=True, exist_ok=True)
    assets, names = [], []
    for entry in provenance["textures"]:
        native = entry["native"]
        image = Image.open(ART / f"{native}.png").convert("RGBA")
        fmt = "DXT5" if entry["alpha"] else "DXT1"
        key = f"{MODEL}_{native}"
        (out_dir / f"{key}.dds").write_bytes(dds_bytes(image if entry["alpha"] else image.convert("RGB"), fmt))
        assets.append(f'        ["{key}"] = {{ file = "files/body_hd/{key}.dds", format = "{fmt.lower()}" }},')
        names.append(f'            ["{native}"] = "{key}",')
    lua = ["-- Generated by python -m tools.hunter_hd build.", "return {", "    assets = {", *assets, "    },",
           "    models = {", f"        [{MODEL}] = {{", *names, "        },", "    },", "}", ""]
    (RESOURCE / "shared/data/body_hd.lua").write_text("\n".join(lua), encoding="utf-8", newline="\n")
    print(f"body_hd: {len(assets)} textures for model {MODEL}")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("command", choices=("prep", "register", "build"))
    ap.add_argument("--gta", type=Path, default=GTA)
    args = ap.parse_args(argv)
    if args.command == "prep":
        prep(args.gta)
    elif args.command == "register":
        register()
    else:
        build()
    return 0


if __name__ == "__main__":
    sys.exit(main())
