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
}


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
    for ext in ("dff", "col"):
        shutil.copyfile(args.exports / f"lsappartments1.{ext}", SAMP_FILES / f"lsappartments1.{ext}")
    count = build_txd(gta, FILES / f"{TXD}.txd")
    PROPS.write_text(render_props(), encoding="ascii", newline="\n")
    write_meta(PROP_MODELS)
    print(f"build_capitol_shaft: {len(MODELS)} models, {count} textures, {(FILES / f'{TXD}.txd').stat().st_size // 1024} KB TXD")
    return 0


if __name__ == "__main__":
    sys.exit(main())
