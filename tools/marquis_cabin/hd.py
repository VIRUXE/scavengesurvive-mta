"""Build the Marquis TXD from the registered repaints with python -m tools.marquis_cabin.hd."""
import argparse
import json
import struct
from pathlib import Path

from PIL import Image

from tools.extract_samp_models import merge_txd, txd_natives
from tools.make_vending import chunk
from tools.ped_hd import native_name
from tools.vehicle_wheel_hd import dds_bytes

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "tools/data/marquis_hd"
TXD = ROOT / "resources/[scavengesurvive]/marquis_cabin/files/marquis.txd"


def native(entry):
    name = entry["native"]
    with Image.open(ART / (name.lower() + ".png")) as source:
        image = source.convert("RGBA")
    if image.size != tuple(4 * n for n in entry["original_size"]):
        raise ValueError(f"{name}: expected four times the native width and height")
    alpha = image.getchannel("A").getextrema() != (255, 255)
    if alpha != entry["alpha"]:
        raise ValueError(f"{name}: unexpected alpha")
    fmt = "DXT5" if alpha else "DXT1"
    dds = dds_bytes(image if alpha else image.convert("RGB"), fmt)
    levels = struct.unpack_from("<I", dds, 28)[0]
    width, height = image.size
    # D3D9, trilinear filtering, wrap U/V, 4444 or 565 raster with mipmaps.
    head = struct.pack("<II32s32sI4sHHBBBB", 9, 0x1106, name.encode("ascii"), b"",
                       0x8300 if alpha else 0x8200, fmt.encode("ascii"),
                       width, height, 16, levels, 4, 0x09 if alpha else 0x08)
    body = bytearray(head)
    offset = 128
    for _ in range(levels):
        size = ((width + 3) // 4) * ((height + 3) // 4) * (16 if alpha else 8)
        body.extend(struct.pack("<I", size))
        body.extend(dds[offset:offset + size])
        offset += size
        width, height = max(1, width // 2), max(1, height // 2)
    if offset != len(dds) or levels != max(image.size).bit_length():
        raise ValueError(f"{name}: invalid DDS mip chain")
    return chunk(0x15, chunk(1, body) + chunk(3, b""))


def build(from_prep=False):
    entries = json.loads((ART / "provenance.json").read_text(encoding="utf-8"))["textures"]
    replacements = {entry["native"]: native(entry) for entry in entries}
    # textures the cabin draws that no game dictionary holds (paint.py): appended after the originals
    added = [replacements.pop(entry["native"]) for entry in entries if entry.get("new")]
    device = 2  # D3D9 device ID of the original merged dictionary
    if from_prep:
        vanilla = Path(__file__).resolve().parent / "build/vanilla"
        base = merge_txd([(vanilla / name).read_bytes() for name in ("marquis.txd", "cabin.txd")])
        _, device, originals = txd_natives(base)
        textures = [replacements.pop(native_name(n), n) for n in originals] + added
        if replacements:
            raise ValueError(f"Repaints missing from the source TXD: {', '.join(replacements)}")
    else:
        textures = list(replacements.values()) + added
    data = chunk(0x16, chunk(1, struct.pack("<HH", len(textures), device)) + b"".join(textures) + chunk(3, b""))
    TXD.write_bytes(data)
    print(f"{TXD.name}: {len(textures)} textures, {len(data):,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--from-prep", action="store_true", help="swap into the original merged dictionaries")
    build(parser.parse_args().from_prep)
