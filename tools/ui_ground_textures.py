"""Export the ground textures of the web inventory from the game's own TXDs.

Run from the repository root: python -m tools.ui_ground_textures --gta D:/Games/gtasa
Writes web/src/assets/ground/<kind>.webp (256x256). The kinds are those of
items/shared/logic/ground.lua; GROUND says which texture of which TXD in models/gta3.img stands for each.
Helpers: --find <substring> lists matching textures (with their TXD), --sheet <png> writes a contact sheet of them.
"""
from __future__ import annotations

import argparse
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "web/src/assets/ground"
SIZE = 256
QUALITY = 72

# kind -> (txd, texture name)
GROUND = {
    "default": ("archybuild10", "Upt_Conc floorClean"),
    "tarmac": ("bigboxtemp1", "tarmacplain_bank"),
    "concrete": ("airoads_las", "concretenewb256"),
    "gravel": ("cuntwlandcent", "ws_traingravel"),
    "dirt": ("cathedral_sfs", "dirt64b2"),
    "mud": ("ce_ground05", "desmud"),
    "grass": ("airportgnd_sfse", "desgreengrass"),
    "sand": ("beach_las", "sandnew_law"),
    "rock": ("ce_ground01", "cw2_mountrock"),
    "wood": ("alleystuff", "planks01"),
    "metal": ("cj_dfext", "cj_metalplate2"),
    "carpet": ("cj_airprt", "dts_elevator_carpet2"),
    "tiles": ("countryclbgnd_sfs", "ws_tantiles1btm"),
    "water": ("ballyswater", "waterclear256"),
}


def read_img(path: Path):
    """Directory of a VER2 IMG: name (lower) -> (offset, size), both in bytes."""
    with open(path, "rb") as f:
        head = f.read(8)
        if head[:4] != b"VER2":
            raise ValueError("not a VER2 IMG")
        count = struct.unpack("<I", head[4:])[0]
        raw = f.read(count * 32)
    entries = {}
    for i in range(count):
        offset, streaming, size, name = struct.unpack_from("<IHH24s", raw, i * 32)
        size = max(size, streaming)
        entries[name.split(b"\0")[0].decode("latin1").lower()] = (offset * 2048, size * 2048)
    return entries


def chunks(data: bytes, pos: int, end: int):
    while pos + 12 <= end:
        kind, size, _version = struct.unpack_from("<III", data, pos)
        yield kind, pos + 12, size
        pos += 12 + size


def decode_dxt(data: bytes, width: int, height: int, dxt: int) -> np.ndarray:
    bw, bh = max(1, (width + 3) // 4), max(1, (height + 3) // 4)
    block = 8 if dxt == 1 else 16
    blocks = np.frombuffer(data, dtype=np.uint8, count=bw * bh * block).reshape(bh, bw, block)
    color = blocks[:, :, block - 8 :]
    c0 = color[:, :, 0].astype(np.uint16) | (color[:, :, 1].astype(np.uint16) << 8)
    c1 = color[:, :, 2].astype(np.uint16) | (color[:, :, 3].astype(np.uint16) << 8)

    def rgb(c):
        r = ((c >> 11) & 31) * 255 // 31
        g = ((c >> 5) & 63) * 255 // 63
        b = (c & 31) * 255 // 31
        return np.stack([r, g, b], -1).astype(np.int32)

    p0, p1 = rgb(c0), rgb(c1)
    four = (c0 > c1)[:, :, None]
    p2 = np.where(four, (2 * p0 + p1) // 3, (p0 + p1) // 2)
    p3 = np.where(four, (p0 + 2 * p1) // 3, 0)
    palette = np.stack([p0, p1, p2, p3], 2)  # bh, bw, 4, 3
    bits = (
        color[:, :, 4].astype(np.uint32)
        | (color[:, :, 5].astype(np.uint32) << 8)
        | (color[:, :, 6].astype(np.uint32) << 16)
        | (color[:, :, 7].astype(np.uint32) << 24)
    )
    shifts = (np.arange(16, dtype=np.uint32) * 2)[None, None, :]
    idx = ((bits[:, :, None] >> shifts) & 3).astype(np.int64)  # bh, bw, 16
    px = np.take_along_axis(palette, idx[:, :, :, None], 2)  # bh, bw, 16, 3
    out = px.reshape(bh, bw, 4, 4, 3).transpose(0, 2, 1, 3, 4).reshape(bh * 4, bw * 4, 3)
    return out[:height, :width].astype(np.uint8)


def parse_native(data: bytes, pos: int, size: int):
    """One texture native chunk -> (name, RGB array) or None when its format is not handled."""
    end = pos + size
    structs = [c for c in chunks(data, pos, end) if c[0] == 1]
    if not structs:
        return None
    _, p, n = structs[0]
    platform = struct.unpack_from("<I", data, p)[0] & 0xFF
    name = data[p + 8 : p + 40].split(b"\0")[0].decode("latin1")
    raster = struct.unpack_from("<I", data, p + 72)[0]
    if platform == 9:
        d3d, w, h, depth, levels, rtype, flags = struct.unpack_from("<IHHBBBB", data, p + 76)
        fourcc = d3d.to_bytes(4, "little")
        q = p + 88
    elif platform == 8:
        _alpha, w, h, depth, levels, rtype, dxtflag = struct.unpack_from("<IHHBBBB", data, p + 76)
        fourcc = {1: b"DXT1", 3: b"DXT3"}.get(dxtflag, b"")
        q = p + 88
    else:
        return None
    palette = None
    if raster & 0x2000:
        palette = np.frombuffer(data, np.uint8, 1024, q).reshape(256, 4)[:, [2, 1, 0]]
        q += 1024
    elif raster & 0x4000:
        return None
    level_size = struct.unpack_from("<I", data, q)[0]
    body = data[q + 4 : q + 4 + level_size]
    if fourcc in (b"DXT1", b"DXT3"):
        return name, decode_dxt(body, w, h, 1 if fourcc == b"DXT1" else 3)
    if palette is not None:
        idx = np.frombuffer(body, np.uint8, w * h).reshape(h, w)
        return name, palette[idx]
    fmt = (raster >> 8) & 15
    if fmt in (5, 6) or (depth == 32):
        arr = np.frombuffer(body, np.uint8, w * h * 4).reshape(h, w, 4)
        return name, arr[:, :, [2, 1, 0]]
    if fmt in (1, 2) and depth == 16:
        v = np.frombuffer(body, "<u2", w * h).reshape(h, w).astype(np.int32)
        if fmt == 2:
            r, g, b = (v >> 11) & 31, (v >> 5) & 63, v & 31
            return name, np.stack([r * 255 // 31, g * 255 // 63, b * 255 // 31], -1).astype(np.uint8)
        r, g, b = (v >> 10) & 31, (v >> 5) & 31, v & 31
        return name, np.stack([r * 255 // 31, g * 255 // 31, b * 255 // 31], -1).astype(np.uint8)
    return None


def textures(data: bytes):
    """Yield (name, width, height, native chunk offset, size) of a TXD without decoding."""
    for kind, p, size in chunks(data, 0, len(data)):
        if kind != 0x16:
            continue
        for ckind, cp, csize in chunks(data, p, p + size):
            if ckind == 0x15:
                name = None
                for k2, p2, n2 in chunks(data, cp, cp + csize):
                    if k2 == 1:
                        name = data[p2 + 8 : p2 + 40].split(b"\0")[0].decode("latin1")
                        w, h = struct.unpack_from("<HH", data, p2 + 80)
                        break
                if name:
                    yield name, w, h, cp, csize


class Gta:
    def __init__(self, root: Path):
        self.img = root / "models/gta3.img"
        self.dir = read_img(self.img)

    def txd(self, name: str) -> bytes:
        offset, size = self.dir[name.lower() + ".txd"]
        with open(self.img, "rb") as f:
            f.seek(offset)
            return f.read(size)

    def texture(self, txd: str, name: str) -> Image.Image:
        data = self.txd(txd)
        for tname, _w, _h, cp, csize in textures(data):
            if tname.lower() == name.lower():
                got = parse_native(data, cp, csize)
                if got is None:
                    raise ValueError(f"{txd}/{name}: unsupported format")
                return Image.fromarray(np.ascontiguousarray(got[1]), "RGB")
        raise KeyError(f"{txd}/{name}")

    def all_textures(self):
        for entry in sorted(self.dir):
            if entry.endswith(".txd"):
                try:
                    for t in textures(self.txd(entry[:-4])):
                        yield entry[:-4], t[0], t[1], t[2]
                except (struct.error, ValueError, IndexError):
                    continue


def export(gta: Gta, kinds=None):
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for kind, (txd, name) in GROUND.items():
        if kinds and kind not in kinds:
            continue
        image = gta.texture(txd, name).resize((SIZE, SIZE), Image.Resampling.LANCZOS)
        target = OUTPUT / f"{kind}.webp"
        image.save(target, "WEBP", quality=QUALITY, method=6)
        print(f"{kind:9} {txd}/{name} -> {target.stat().st_size} bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gta", default="D:/Games/gtasa")
    parser.add_argument("--find", help="list textures whose name contains this (comma separated alternatives)")
    parser.add_argument("--sheet", help="with --find: write a contact sheet PNG")
    parser.add_argument("--kind", action="append", help="export only this kind")
    args = parser.parse_args()
    gta = Gta(Path(args.gta))
    if args.find:
        needles = [s.lower() for s in args.find.split(",")]
        hits = [(t, n, w, h) for t, n, w, h in gta.all_textures() if any(s in n.lower() for s in needles)]
        for t, n, w, h in hits:
            print(f"{t}/{n} {w}x{h}")
        if args.sheet:
            from PIL import ImageDraw

            cols, cell = 8, 160
            rows = (len(hits) + cols - 1) // cols
            sheet = Image.new("RGB", (cols * cell, rows * (cell + 14)), (30, 30, 30))
            draw = ImageDraw.Draw(sheet)
            for i, (t, n, w, h) in enumerate(hits):
                x, y = i % cols * cell, i // cols * (cell + 14)
                try:
                    sheet.paste(gta.texture(t, n).resize((cell - 4, cell - 4)), (x + 2, y + 2))
                except Exception:
                    pass
                draw.text((x + 2, y + cell - 2), f"{t}/{n}"[:26], fill=(255, 255, 0))
            sheet.save(args.sheet)
        return
    export(gta, args.kind)


if __name__ == "__main__":
    main()
