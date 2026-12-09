"""The ruined lift shaft of the LS capitol tower (LSAppartments1, SA-MP 19595) for the prop_models resource.

The geometry lives in tools/blender/capitol_shaft.blend (its build scripts are text blocks inside it); export every
model and collision from there with DragonFF into one folder and pass it as --exports. This tool then

  * copies capitol_shaft_{a,b,car,climb,mr}.dff/.col into prop_models/files (port ids 20340-20344),
  * writes the one TXD they share, capitol_shaft.txd: the vanilla textures they use, trimmed out of gta3.img and
    gta_int.img, plus the custom ones (docs/images/capitol-shaft/textures/custom, made with Codex, named cs_*),
  * copies the tower with its roof hatch, machine-room door and open core ceiling over samp_models' lsappartments1,
  * rewrites prop_models/props.lua and meta.xml.

The placements are rows of maps/data/LS.lua and the ladder runs rows of world/data/features.lua, both edited by hand.

usage: python -m tools.build_capitol_shaft --exports <folder> [--gta <GTA:SA folder>]
"""

from __future__ import annotations

import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CUSTOM = ROOT / "docs" / "images" / "capitol-shaft" / "textures" / "custom"
SAMP_FILES = ROOT / "resources" / "[scavengesurvive]" / "samp_models" / "files"
TXD = "capitol_shaft"

# name, port id; world position = the tower's (1160.96, -1180.58, 70.4141) + the model's origin in the tower
MODELS = [("capitol_shaft_a", 20340), ("capitol_shaft_b", 20341), ("capitol_shaft_car", 20342), ("capitol_shaft_climb", 20343), ("capitol_shaft_mr", 20344)]

# img -> source TXD -> textures, all vanilla and found with gta-scout (docs/images/capitol-shaft/textures/picks.md)
VANILLA = {
    "gta3.img": {
        "vgnshambild1.txd": ["cparknumbers1a_128"],
        "dam_genroom.txd": ["dam_gencon", "dam_gencrane"],
        "ufo_bar.txd": ["Gen_Scaffold_Wood_Under"],
        "vegascourtbld.txd": ["liftdoors_kb_256"],
        "a51.txd": ["metpat64"],
        "cecuntetunnel.txd": ["mp_carter_corrwall"],
        "deadcopx.txd": ["ropes01"],
        "des_quarrybits.txd": ["steel256128"],
        "cw_junkbuildcs_t.txd": ["Was_scrpyd_rustmetal"],
        "des_boneyard.txd": ["ws_breezeblocks"],
        "carrierxr.txd": ["ws_controlpanel1"],
        "demolished1_sfse.txd": ["ws_rubble1b"],
    },
    "gta_int.img": {
        "ab_abattoir_box.txd": ["ab_bloodfloor"],
        "ab_abbatoir01.txd": ["ab_concFloor"],
        "casinovault01.txd": ["ab_sheetSteel"],
        "kickstart.txd": ["ah_bluBADWL", "yellowrust2_64"],
        "genintintbarb.txd": ["CJ_Black_metal", "CJ_GALVANISED", "Gen_Gantry_Rust"],
        "genintintcarint3.txd": ["newall3_16c128"],
        "maint3.txd": ["sign_donot"],
    },
}

# custom texture name in the DFFs -> (PNG in CUSTOM, side in pixels)
CUSTOMS = {
    "cs_shaft_concrete": ("shaft_concrete.png", 512),
    "cs_lift_door_forced": ("lift_door_forced.png", 512),
    "cs_ladder_rusty": ("ladder_rusty.png", 512),
    "cs_lift_button_panel": ("lift_button_panel.png", 256),
    "cs_hoist_motor": ("hoist_motor.png", 512),
    "cs_hoist_sheave": ("hoist_sheave.png", 512),
    "cs_barrel_side": ("barrel_side.png", 256),
    "cs_barrel_lid": ("barrel_lid.png", 128),
}

# Vertex light, exported byte to game byte: day and night colours are both far too dark as baked.
DAY_GAIN, DAY_LIFT = 3.2, 12
NIGHT_GAIN, NIGHT_LIFT = 3.6, 10
# Collision face light, day in the low nibble and night in the high one; the tower around the shaft has 0x99.
SURFACE_LIGHT = 0x77


def props_rows() -> list[dict]:
    """props.lua rows for tools/make_props.py render_props."""
    return [{"id": model, "name": name, "prop_txd": TXD, "dist": 299} for name, model in MODELS]


def custom_native(name: str, png: Path, side: int) -> bytes:
    from PIL import Image

    from tools.make_vending import native_rgba

    image = Image.open(png).convert("RGBA").resize((side, side), Image.LANCZOS)
    red, green, blue, alpha = image.split()
    return native_rgba(name, side, side, Image.merge("RGBA", (blue, green, red, alpha)).tobytes(), False)


def build_txd(gta: Path, out: Path) -> int:
    from tools.extract_samp_models import merge_txd, read_img_entry, read_img_index, trim_txd, txd_natives

    parts = []
    for img, sources in VANILLA.items():
        path = gta / "models" / img
        index = read_img_index(path)
        for source, textures in sources.items():
            trimmed = trim_txd(read_img_entry(path, index[source]), {t.lower() for t in textures})
            found = len(txd_natives(trimmed)[2])
            if found != len(textures):
                raise SystemExit(f"build_capitol_shaft: {source} has {found} of {textures}")
            parts.append(trimmed)
    merged = merge_txd(parts)
    version, device, natives = txd_natives(merged)
    natives += [custom_native(name, CUSTOM / png, side) for name, (png, side) in CUSTOMS.items()]
    out.write_bytes(rebuild(version, device, natives))
    return len(natives)


def rebuild(version: int, device: int, natives: list[bytes]) -> bytes:
    import struct

    body = struct.pack("<IIIHH", 0x01, 4, version, len(natives), device) + b"".join(natives) + struct.pack("<III", 0x03, 0, version)
    return struct.pack("<III", 0x16, len(body), version) + body


def rw_chunks(data: bytes, start: int, end: int):
    while start < end:
        kind, size, _ = struct.unpack_from("<III", data, start)
        yield kind, start + 12, start + 12 + size
        start += 12 + size


def zero_frame(dff: Path) -> None:
    """Put the model's frame at its origin: the export writes the object's place in the tower there, and the map adds it again."""
    data = bytearray(dff.read_bytes())
    clump = next(c for c in rw_chunks(data, 0, len(data)) if c[0] == 0x10)
    frames = next(c for c in rw_chunks(data, clump[1], clump[2]) if c[0] == 0x0E)
    at = next(c for c in rw_chunks(data, frames[1], frames[2]) if c[0] == 0x01)[1]
    for k in range(struct.unpack_from("<I", data, at)[0]):
        struct.pack_into("<3f", data, at + 4 + k * 56 + 36, 0.0, 0.0, 0.0)
    dff.write_bytes(data)


def fit_bounds(dff: Path, col: Path) -> None:
    """Make the DFF's sphere and the COL's box and sphere hold every vertex of the model.

    The game draws an object only while its collision bounds are in view, and Blender wrote bounds that hold the
    collision mesh alone: the 55 m climb was drawn only when its one platform was on screen.
    """
    data = bytearray(dff.read_bytes())
    clump = next(c for c in rw_chunks(data, 0, len(data)) if c[0] == 0x10)
    geoms = next(c for c in rw_chunks(data, clump[1], clump[2]) if c[0] == 0x1A)
    geom = next(c for c in rw_chunks(data, geoms[1], geoms[2]) if c[0] == 0x0F)
    at = next(c for c in rw_chunks(data, geom[1], geom[2]) if c[0] == 0x01)[1]
    flags, tris, verts, _ = struct.unpack_from("<IIII", data, at)
    sets = (flags >> 16) & 0xFF or (2 if flags & 0x80 else 1 if flags & 4 else 0)
    at += 16 + (verts * 4 if flags & 8 else 0) + verts * 8 * sets + tris * 8
    xyz = struct.unpack_from(f"<{verts * 3}f", data, at + 24)
    box = bytearray(col.read_bytes())
    old = struct.unpack_from("<6f", box, 32)
    lo = [min(min(xyz[k::3]), old[k]) for k in range(3)]
    hi = [max(max(xyz[k::3]), old[k + 3]) for k in range(3)]
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    radius = sum((b - m) ** 2 for b, m in zip(hi, mid)) ** 0.5
    struct.pack_into("<4f", data, at, *mid, radius)
    struct.pack_into("<10f", box, 32, *lo, *hi, *mid, radius)
    dff.write_bytes(data)
    col.write_bytes(box)


def relight(dff: Path) -> None:
    """Lift the baked vertex light: the bake from Blender is right in its gradient but a third of the game's level."""
    data = bytearray(dff.read_bytes())
    clump = next(c for c in rw_chunks(data, 0, len(data)) if c[0] == 0x10)
    geoms = next(c for c in rw_chunks(data, clump[1], clump[2]) if c[0] == 0x1A)
    geom = next(c for c in rw_chunks(data, geoms[1], geoms[2]) if c[0] == 0x0F)
    at = next(c for c in rw_chunks(data, geom[1], geom[2]) if c[0] == 0x01)[1]
    verts = struct.unpack_from("<I", data, at + 8)[0]
    ext = next(c for c in rw_chunks(data, geom[1], geom[2]) if c[0] == 0x03)
    night = next(c for c in rw_chunks(data, ext[1], ext[2]) if c[0] == 0x253F2F9)[1] + 4
    for start, gain, lift in ((at + 16, DAY_GAIN, DAY_LIFT), (night, NIGHT_GAIN, NIGHT_LIFT)):
        for i in range(start, start + verts * 4):
            if (i - start) % 4 != 3:
                data[i] = min(255, round(data[i] * gain + lift))
    dff.write_bytes(data)


def light_surfaces(col: Path) -> None:
    """Give every collision face a light value: Blender writes 0, and the game shades objects and peds by the
    face under them, so the car, the ladders and anyone in the shaft were drawn black."""
    data = bytearray(col.read_bytes())
    faces = struct.unpack_from("<H", data, 76)[0]
    at = struct.unpack_from("<I", data, 100)[0] + 4
    for i in range(faces):
        data[at + i * 8 + 7] = SURFACE_LIGHT
    col.write_bytes(data)


def main(argv=None) -> int:
    import argparse

    from tools.extract_samp_models import detect_gta
    from tools.make_props import FILES, PROP_MODELS, PROPS, render_props, write_meta

    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--exports", type=Path, required=True, help="folder with the DFF/COL exported from capitol_shaft.blend")
    ap.add_argument("--gta", type=Path, help="GTA:SA folder (default: from the registry)")
    args = ap.parse_args(argv)
    gta = args.gta or detect_gta()
    if not gta or not (gta / "models" / "gta3.img").is_file():
        print("build_capitol_shaft: no GTA:SA models/gta3.img (pass --gta)", file=sys.stderr)
        return 2
    for name, _model in MODELS:
        for ext in ("dff", "col"):
            shutil.copyfile(args.exports / f"{name}.{ext}", FILES / f"{name}.{ext}")
        zero_frame(FILES / f"{name}.dff")
        fit_bounds(FILES / f"{name}.dff", FILES / f"{name}.col")
        relight(FILES / f"{name}.dff")
        light_surfaces(FILES / f"{name}.col")
    for ext in ("dff", "col"):
        shutil.copyfile(args.exports / f"lsappartments1.{ext}", SAMP_FILES / f"lsappartments1.{ext}")
    count = build_txd(gta, FILES / f"{TXD}.txd")
    PROPS.write_text(render_props(), encoding="ascii", newline="\n")
    write_meta(PROP_MODELS)
    print(f"build_capitol_shaft: {len(MODELS)} models, {count} textures, {(FILES / f'{TXD}.txd').stat().st_size // 1024} KB TXD")
    return 0


if __name__ == "__main__":
    sys.exit(main())
