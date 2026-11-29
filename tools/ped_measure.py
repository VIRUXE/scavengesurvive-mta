"""Measure every GTA:SA ped body in the bone frames worn gear attaches to.

A ped DFF carries its skin: per-vertex bone indices and weights and, per bone, the inverse bind matrix. A vertex
times its bone's inverse bind matrix lands in that bone's own frame, the frame `getElementBoneMatrix` hands MTA. So
the torso is measured in Spine1 (GTA bone 3, SA-MP bone 1: armour, bags) and the head in Head (GTA bone 5, SA-MP
bone 2: hats, masks), with no Blender and no axis conversion.

    python -m tools.ped_measure                 # every ped -> items/shared/logic/bodies.lua
    python -m tools.ped_measure 60 93 --print   # these only, printed

bodies.lua holds the numbers shared/logic/apparel.lua fits worn gear with: per ped
{ torso, head }, each { top, front-back lo, hi, side lo, hi } (x = up the bone, y = forward, z = to the side).

Per ped and region: lo/hi = 2nd and 98th percentile of the region's vertices on x, y, z of the bone frame (metres),
plus n (vertex count). Regions are the vertices whose heaviest weight is on one of the region's bones.
"""
import argparse
import json
import struct
import sys
from pathlib import Path

from tools.extract_samp_models import read_img_entry, read_img_index

ROOT = Path(__file__).resolve().parents[1]
LUA_OUT = ROOT / "resources" / "[scavengesurvive]" / "items" / "shared" / "logic" / "bodies.lua"
GTA_DEFAULT = Path(r"D:\Games\gtasa")

# region -> (frame bone id, bones whose vertices belong to it)
REGIONS = {
    "torso": (3, {2, 3}),  # Spine + Spine1: chest, belly and back, what a vest or a bag sits on
    "chest": (3, {3}),
    "head": (5, {5, 6, 7, 8}),  # head, its brows and jaw
}


def chunks(data: bytes, start: int, end: int):
    while start + 12 <= end:
        ctype, size, ver = struct.unpack_from("<III", data, start)
        yield ctype, start + 12, size, ver
        start += 12 + size


def child(data, start, size, ctype):
    for t, s, n, v in chunks(data, start, start + size):
        if t == ctype:
            return s, n, v
    return None


def parse_dff(data: bytes):
    """-> (hierarchy node ids in skin order, vertices, bone indices, weights, inverse bind matrices)"""
    clump = child(data, 0, len(data), 0x10) if struct.unpack_from("<I", data, 0)[0] != 0x10 else (12, len(data) - 12, 0)
    cs, cn, _ = clump
    # frame list: the HAnim hierarchy on one frame lists node ids in skin bone order
    fs, fn, _ = child(data, cs, cn, 0x0E)
    hier = None
    for t, s, n, v in chunks(data, fs, fs + fn):
        if t != 0x03:
            continue
        for t2, s2, n2, v2 in chunks(data, s, s + n):
            if t2 == 0x11E:
                _ver, _node, count = struct.unpack_from("<IiI", data, s2)
                if count:
                    p = s2 + 12 + 8
                    hier = [struct.unpack_from("<iiI", data, p + 12 * i)[0] for i in range(count)]
    gs, gn, _ = child(data, cs, cn, 0x1A)
    geo = child(data, gs, gn, 0x0F)
    s, n, ver = geo
    st, sn, _ = child(data, s, n, 0x01)
    flags, ntri, nv, _nmorph = struct.unpack_from("<IIII", data, st)
    native = (flags >> 24) & 0xFF
    numuv = (flags >> 16) & 0xFF or (2 if flags & 0x80 else 1 if flags & 0x04 else 0)
    p = st + 16
    if not native:
        if flags & 0x08:
            p += 4 * nv
        p += 8 * nv * numuv + 8 * ntri
    p += 16  # bounding sphere
    _hasv, _hasn = struct.unpack_from("<II", data, p)
    p += 8
    verts = [struct.unpack_from("<fff", data, p + 12 * i) for i in range(nv)]
    ext = child(data, s, n, 0x03)
    sk = child(data, ext[0], ext[1], 0x116)
    if not sk:
        return None
    ss, sn2, _ = sk
    nb, nused, _maxw, _pad = struct.unpack_from("<BBBB", data, ss)
    q = ss + 4 + nused
    idx = [struct.unpack_from("<BBBB", data, q + 4 * i) for i in range(nv)]
    q += 4 * nv
    wts = [struct.unpack_from("<ffff", data, q + 16 * i) for i in range(nv)]
    q += 16 * nv
    stride = (ss + sn2 - q) // nb if nb else 64
    stride = 68 if stride >= 68 else 64
    mats = []
    for b in range(nb):
        m = struct.unpack_from("<16f", data, q + b * stride + (4 if stride == 68 else 0))
        mats.append(m)
    return hier, verts, idx, wts, mats


def to_bone(m, v):
    x, y, z = v
    return (
        x * m[0] + y * m[4] + z * m[8] + m[12],
        x * m[1] + y * m[5] + z * m[9] + m[13],
        x * m[2] + y * m[6] + z * m[10] + m[14],
    )


def pct(vals, f):
    s = sorted(vals)
    return s[min(len(s) - 1, max(0, int(round(f * (len(s) - 1)))))]


def measure(data: bytes):
    parsed = parse_dff(data)
    if not parsed:
        return None
    hier, verts, idx, wts, mats = parsed
    if not hier:
        return None
    pos = {node: i for i, node in enumerate(hier)}
    out = {}
    for name, (frame, bones) in REGIONS.items():
        if frame not in pos:
            continue
        m = mats[pos[frame]]
        pts = []
        for v, ix, w in zip(verts, idx, wts):
            k = max(range(4), key=lambda j: w[j])
            node = hier[ix[k]] if ix[k] < len(hier) else None
            if node in bones:
                pts.append(to_bone(m, v))
        if len(pts) < 8:
            continue
        lo = [round(pct([p[a] for p in pts], 0.02), 4) for a in range(3)]
        hi = [round(pct([p[a] for p in pts], 0.98), 4) for a in range(3)]
        out[name] = {"lo": lo, "hi": hi, "n": len(pts)}
    return out


# Slots MTA fills itself (mtasa-blue Client/game_sa/CGameSA.cpp SetupSpecialCharacters); peds.ide leaves them out
# or names them special01-10.
MTA_SPECIAL = {
    1: "truth", 2: "maccer", 3: "cdeput", 4: "sfpdm1", 5: "bb", 6: "wfycrp", 8: "wmycd2", 42: "suzie",
    65: "vwmyap", 86: "vhfyst", 119: "lvpdm1", 265: "tenpen", 266: "pulaski", 267: "hern", 268: "dwayne",
    269: "smoke", 270: "sweet", 271: "ryder", 272: "forelli", 273: "mediatr", 289: "somyap", 290: "rose",
    291: "paul", 292: "cesar", 293: "ogloc", 294: "wuzimu", 295: "torino", 296: "jizzy", 297: "maddogg",
    298: "cat", 299: "claude", 300: "ryder2", 301: "ryder3", 302: "emmet", 303: "andre", 304: "kendl",
    305: "jethro", 306: "zero", 307: "tbone", 308: "sindaco", 309: "janitor", 310: "bbthin", 311: "smokev",
    312: "psycho",
}  # fmt: skip


def ped_names(gta: Path) -> dict[int, str]:
    names = {}
    for line in (gta / "data" / "peds.ide").read_text("latin1").splitlines():
        parts = [p.strip() for p in line.split(",")]
        if len(parts) > 2 and parts[0].isdigit():
            names[int(parts[0])] = parts[1].lower()
    names.update(MTA_SPECIAL)
    names.pop(0, None)  # CJ is built from player.img clothes, measured apart (measure_cj)
    return names


def measure_cj(gta: Path):
    """CJ (model 0) is dressed from player.img parts on the shared skeleton: his torso is the default vest's mesh,
    his head the bald head's (the hair is a separate part)."""
    img = gta / "models" / "player.img"
    index = read_img_index(img)
    torso = measure(read_img_entry(img, index["vest.dff"])) or {}
    head = measure(read_img_entry(img, index["head.dff"])) or {}
    if "torso" in torso and "head" in head:
        return {"dff": "player (vest, head)", "torso": torso["torso"], "head": head["head"]}
    return None


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("ids", nargs="*", type=int)
    ap.add_argument("--gta", type=Path, default=GTA_DEFAULT)
    ap.add_argument("--print", action="store_true")
    a = ap.parse_args(argv)
    img = a.gta / "models" / "gta3.img"
    index = read_img_index(img)
    names = ped_names(a.gta)
    ids = a.ids or sorted(names)
    result = {}
    if not a.ids or 0 in a.ids:
        cj = measure_cj(a.gta)
        if cj:
            result["0"] = cj
    for pid in ids:
        if pid == 0:
            continue
        name = names.get(pid)
        entry = name and index.get(name + ".dff")
        if not entry:
            print(f"{pid} {name}: no dff", file=sys.stderr)
            continue
        m = measure(read_img_entry(img, entry))
        if not m:
            print(f"{pid} {name}: no skin", file=sys.stderr)
            continue
        result[str(pid)] = {"dff": name, **m}
        if a.print:
            print(pid, name, json.dumps(m))
    if not a.ids:
        write_lua(result)
        print(f"{len(result)} peds -> {LUA_OUT.relative_to(ROOT)}")


def write_lua(result):
    def part(r):
        vals = (r["hi"][0], r["lo"][1], r["hi"][1], r["lo"][2], r["hi"][2])
        return "{ " + ", ".join(f"{v:.3f}" for v in vals) + " }"

    lines = [
        "-- Generated by python -m tools.ped_measure from the game's ped DFFs: do not edit by hand.",
        "-- luacheck: no max line length",
        "-- Per ped model, in the frames gear attaches to (torso: Spine1, head: Head; metres):",
        "-- { top (98th percentile up the bone), front-back lo, hi, side lo, hi }. apparel.lua fits worn items with it.",
        "return {",
    ]
    for pid in sorted(result, key=int):
        r = result[pid]
        if "torso" in r and "head" in r:
            lines.append(f"    [{pid}] = {{ torso = {part(r['torso'])}, head = {part(r['head'])} }}, -- {r['dff']}")
    lines.append("}")
    LUA_OUT.write_text("\n".join(lines) + "\n", newline="\n")


if __name__ == "__main__":
    main()
