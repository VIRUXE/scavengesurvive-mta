"""Measures how Rockstar built the vanilla San Andreas map models, for docs/gtasa-model-style.md.

Usage: python -m tools.sa_style_survey scan [--gta DIR] [--out FILE] [--jobs N]
       python -m tools.sa_style_survey report [--in FILE]
       python -m tools.sa_style_survey textures | texreport
       python -m tools.sa_style_survey model <name> [...]
       python -m tools.sa_style_survey check <file.dff> [...] [--txd FILE] [--kind building|prop]

`scan` reads every model the map IDEs declare from models/gta3.img (DFF through gta-scout's copy of DragonFF, TXD
headers by hand) and writes one JSON line per model: size, triangles, materials, face orientation, vertex colours
(day and night), texel density, tile size in metres, topology. `report` prints the aggregates the style guide quotes.
`textures` decodes every texture those models use and measures its pixels, `texreport` prints them by class. `model`
prints one vanilla model's line in full. `check` measures a DFF of ours the same way and marks what falls outside the
vanilla range. Read-only: nothing is written into the game folder. The two .jsonl files are scratch (git-ignored).
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import struct
import sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]


def _first(env: str, *candidates: Path) -> Path:
    """The path in `env`, else the first candidate that exists (the Windows box, then the Linux host)."""
    if os.environ.get(env):
        return Path(os.environ[env])
    return next((c for c in candidates if c.exists()), candidates[0])


SCOUT = _first("GTA_SCOUT_PATH", ROOT.parents[0] / "tools" / "gta-scout", Path("/gta/sa/gta-scout"))
DEFAULT_GTA = _first("GTA_SA_PATH", Path(r"D:\Games\gtasa"), Path("/gta/sa/gamefiles/GTA San Andreas"))
DEFAULT_OUT = ROOT / "tools" / "data" / "sa_style_survey.jsonl"
SKIP_IDE = ("veh_mods", "txdcut", "seabed")


def _dragon():
    # gtaLib alone: the add-on's own __init__ imports bpy
    sys.path.insert(0, str(SCOUT / "references" / "DragonFF"))
    from gtaLib import dff as dffmod  # noqa: PLC0415

    return dffmod


# ---------------------------------------------------------------- game files


def read_img_dir(path: Path) -> dict[str, tuple[int, int]]:
    with path.open("rb") as fh:
        magic, count = struct.unpack("<4sI", fh.read(8))
        if magic != b"VER2":
            raise SystemExit(f"{path}: not a VER2 archive")
        raw = fh.read(count * 32)
    out = {}
    for i in range(count):
        offset, size, _size2, name = struct.unpack_from("<IHH24s", raw, i * 32)
        out[name.split(b"\0", 1)[0].decode("latin1").lower()] = (offset * 2048, size * 2048)
    return out


def ide_models(gta: Path) -> list[dict]:
    """Every objs/tobj/anim row of the IDEs gta.dat loads."""
    models = []
    for line in (gta / "data" / "gta.dat").read_text("latin1").splitlines():
        parts = line.split()
        if len(parts) != 2 or parts[0].upper() != "IDE":
            continue
        rel = parts[1].replace("\\", "/")
        if any(s in rel.lower() for s in SKIP_IDE):
            continue
        ide = next((p for p in (gta / rel,) if p.is_file()), None)
        if ide is None:
            # gta.dat is upper case, the files may not be
            folder = gta / Path(rel).parent
            hit = [p for p in folder.glob("*") if p.name.lower() == Path(rel).name.lower()] if folder.is_dir() else []
            if not hit:
                continue
            ide = hit[0]
        section = None
        for raw in ide.read_text("latin1").splitlines():
            row = raw.split("#", 1)[0].strip()
            if not row:
                continue
            if row.lower() in ("objs", "tobj", "anim", "txdp", "path", "2dfx", "hier", "cars", "peds", "weap"):
                section = row.lower()
                continue
            if row.lower() == "end":
                section = None
                continue
            if section not in ("objs", "tobj", "anim"):
                continue
            f = [x.strip() for x in row.split(",")]
            try:
                if section == "anim":
                    dist, flags = float(f[4]), int(f[5])
                elif section == "tobj":
                    dist, flags = float(f[-4]), int(f[-3])
                else:
                    dist, flags = float(f[-2]), int(f[-1])
            except (ValueError, IndexError):
                continue
            entry = {
                "id": int(f[0]),
                "name": f[1].lower(),
                "txd": f[2].lower(),
                "draw": dist,
                "flags": flags,
                "section": section,
                "ide": ide.stem.lower(),
            }
            if section == "tobj":
                entry["on"], entry["off"] = int(f[-2]), int(f[-1])
            models.append(entry)
    return models


def txd_headers(data: bytes) -> dict[str, dict]:
    """name -> {w, h, alpha, mips, fmt} of each texture native in a TXD."""
    out = {}
    pos = 0
    kind, size, _ver = struct.unpack_from("<III", data, pos)
    if kind != 0x16:
        return out
    end = min(len(data), 12 + size)
    pos = 12
    while pos + 12 <= end:
        kind, size, _ver = struct.unpack_from("<III", data, pos)
        body = pos + 12
        if kind == 0x15 and size >= 100:
            s = body + 12  # the native's struct chunk
            name = data[s + 8 : s + 40].split(b"\0", 1)[0].decode("latin1").lower()
            mask = data[s + 40 : s + 72].split(b"\0", 1)[0].decode("latin1").lower()
            raster, d3d = struct.unpack_from("<II", data, s + 72)
            w, h, depth, levels, _rtype, comp = struct.unpack_from("<HHBBBB", data, s + 80)
            fourcc = struct.pack("<I", d3d)
            fmt = fourcc.decode("latin1") if fourcc[:3] == b"DXT" else f"raster{(raster >> 8) & 0xF}/{depth}"
            alpha = bool(mask) or bool(comp & 1) or d3d == 1 or fourcc in (b"DXT3", b"DXT5")
            out[name] = {"w": w, "h": h, "alpha": alpha, "mips": levels, "fmt": fmt}
        pos = body + size
    return out


# ---------------------------------------------------------------- one model


def _pct(values: np.ndarray, weights: np.ndarray | None, qs: tuple[float, ...]) -> list[float]:
    if values.size == 0:
        return [0.0 for _ in qs]
    if weights is None:
        return [round(float(x), 4) for x in np.percentile(values, [q * 100 for q in qs])]
    order = np.argsort(values)
    v, w = values[order], weights[order]
    cum = np.cumsum(w)
    if cum[-1] <= 0:
        return [0.0 for _ in qs]
    return [round(float(v[min(np.searchsorted(cum, q * cum[-1]), v.size - 1)]), 4) for q in qs]


def _lum(rgb: np.ndarray) -> np.ndarray:
    return rgb[:, 0] * 0.299 + rgb[:, 1] * 0.587 + rgb[:, 2] * 0.114


def _colour_stats(cols: np.ndarray, verts: np.ndarray, vert_class: np.ndarray) -> dict:
    """cols Nx4 uint8 as float; vert_class per vertex: 0 wall, 1 up, 2 down, 3 slope, -1 unused."""
    rgb = cols[:, :3]
    lum = _lum(rgb)
    spread = rgb.max(axis=1) - rgb.min(axis=1)
    z = verts[:, 2]
    zr = z.max() - z.min()
    out = {
        "lum": _pct(lum, None, (0.05, 0.5, 0.95)),
        "mean_rgb": [round(float(x), 1) for x in rgb.mean(axis=0)],
        "grey": round(float((spread <= 6).mean()), 3),
        "tint": round(float(np.median(spread)), 1),
        "alpha_lt": round(float((cols[:, 3] < 250).mean()), 3),
        "uniform": round(float(lum.std()), 2),
    }
    for key, cls in (("wall", 0), ("up", 1), ("down", 2)):
        m = vert_class == cls
        if m.sum() >= 3:
            out[f"lum_{key}"] = round(float(lum[m].mean()), 1)
    if zr > 2.0:
        low, high = z < z.min() + zr * 0.15, z > z.max() - zr * 0.15
        wall = vert_class == 0
        if (low & wall).sum() >= 3 and (high & wall).sum() >= 3:
            out["lum_wall_low"] = round(float(lum[low & wall].mean()), 1)
            out["lum_wall_high"] = round(float(lum[high & wall].mean()), 1)
    return out


def analyse(dffmod, data: bytes, textures: dict[str, dict]) -> dict | None:
    d = dffmod.dff()
    d.clumps, d.uvanim_dict, d.pos, d.data = [], [], 0, ""
    d.load_memory(data)
    if not d.clumps:
        return None
    clump = d.clumps[0]
    geos = [g for g in clump.geometry_list if g.vertices and g.triangles]
    if not geos:
        return None

    V, T, MATID, UV, DAY, NIGHT = [], [], [], [], [], []
    mats: list[dict] = []
    base = 0
    has_normals = has_day = has_night = False
    uv_layers = 0
    for g in geos:
        v = np.array([(p.x, p.y, p.z) for p in g.vertices], dtype=np.float64)
        t = np.array([(tr.a, tr.b, tr.c) for tr in g.triangles], dtype=np.int64)
        m = np.array([tr.material for tr in g.triangles], dtype=np.int64)
        V.append(v)
        T.append(t + base)
        MATID.append(m + len(mats))
        uv_layers = max(uv_layers, len(g.uv_layers))
        if g.uv_layers:
            UV.append(np.array([(c.u, c.v) for c in g.uv_layers[0]], dtype=np.float64))
        else:
            UV.append(np.zeros((len(v), 2)))
        if g.prelit_colors:
            has_day = True
            DAY.append(np.array([(c.r, c.g, c.b, c.a) for c in g.prelit_colors], dtype=np.float64))
        else:
            DAY.append(np.full((len(v), 4), np.nan))
        ext = g.extensions.get("extra_vert_color")
        if ext is not None and ext.colors:
            has_night = True
            NIGHT.append(np.array([(c.r, c.g, c.b, c.a) for c in ext.colors], dtype=np.float64))
        else:
            NIGHT.append(np.full((len(v), 4), np.nan))
        has_normals = has_normals or bool(g.has_normals)
        for mat in g.materials:
            tex = mat.textures[0] if mat.textures else None
            col = mat.color
            mats.append(
                {
                    "tex": tex.name.lower() if tex else "",
                    "mask": tex.mask.lower() if tex else "",
                    "rgba": [col.r, col.g, col.b, col.a] if col else None,
                }
            )
        if not g.materials:
            mats.append({"tex": "", "mask": "", "rgba": None})
        base += len(v)
    v = np.vstack(V)
    t = np.vstack(T)
    matid = np.concatenate(MATID)
    uv = np.vstack(UV)
    day = np.vstack(DAY)
    night = np.vstack(NIGHT)
    ok = (t.max(axis=1) < len(v)) & (matid < len(mats))
    t, matid = t[ok], matid[ok]
    if len(t) == 0:
        return None

    p0, p1, p2 = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    e1, e2 = p1 - p0, p2 - p0
    cross = np.cross(e1, e2)
    area = np.linalg.norm(cross, axis=1) / 2
    live = area > 1e-8
    nrm = np.zeros_like(cross)
    nrm[live] = cross[live] / (2 * area[live, None])
    total = float(area.sum())
    if total <= 0:
        return None
    nz = nrm[:, 2]
    wall, up, down = np.abs(nz) < 0.1, nz > 0.9, nz < -0.9
    slope = ~(wall | up | down)
    tri_class = np.where(wall, 0, np.where(up, 1, np.where(down, 2, 3)))

    # walls: how much of their area lines up with one pair of perpendicular directions
    ortho = 0.0
    if area[wall].sum() > 0:
        az = np.degrees(np.arctan2(nrm[wall, 1], nrm[wall, 0])) % 90.0
        hist = np.zeros(90)
        np.add.at(hist, np.floor(az).astype(int) % 90, area[wall])
        best = int(np.argmax(hist))
        ortho = float((hist[best] + hist[(best + 1) % 90] + hist[(best - 1) % 90]) / hist.sum())
    slope_deg = np.degrees(np.arccos(np.clip(np.abs(nz[slope]), 0, 1)))

    lo, hi = v[np.unique(t)].min(axis=0), v[np.unique(t)].max(axis=0)
    dims = hi - lo

    # per-vertex class from the triangles using it (largest wins)
    vert_class = np.full(len(v), -1)
    order = np.argsort(area)
    for k in range(3):
        vert_class[t[order, k]] = tri_class[order]

    edges = np.concatenate(
        [np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1), np.linalg.norm(p2 - p1, axis=1)]
    )

    # topology on welded positions (1 mm)
    key = np.round(v * 1000).astype(np.int64)
    _, weld = np.unique(key, axis=0, return_inverse=True)
    weld = weld.reshape(-1)
    wt = weld[t]
    used_positions = len(np.unique(wt))
    ed = np.sort(np.concatenate([wt[:, [0, 1]], wt[:, [1, 2]], wt[:, [2, 0]]]), axis=1)
    _, counts = np.unique(ed, axis=0, return_counts=True)
    parent = list(range(int(weld.max()) + 1))

    def find(a: int) -> int:
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in wt.tolist():
        ra, rb, rc = find(a), find(b), find(c)
        if ra != rb:
            parent[rb] = ra
        if ra != rc:
            parent[find(rc)] = ra
    parts = len({find(int(a)) for a in np.unique(wt)})

    # UVs: texels per metre, the metres one tile covers, and how far a face runs across the texture
    uv0, uv1, uv2 = uv[t[:, 0]], uv[t[:, 1]], uv[t[:, 2]]
    du1, du2 = uv1 - uv0, uv2 - uv0
    uv_area = np.abs(du1[:, 0] * du2[:, 1] - du1[:, 1] * du2[:, 0]) / 2
    det = du1[:, 0] * du2[:, 1] - du1[:, 1] * du2[:, 0]
    good = live & (np.abs(det) > 1e-9)
    dpdu = np.zeros_like(e1)
    dpdv = np.zeros_like(e1)
    dpdu[good] = (e1[good] * du2[good, 1:2] - e2[good] * du1[good, 1:2]) / det[good, None]
    dpdv[good] = (e2[good] * du1[good, 0:1] - e1[good] * du2[good, 0:1]) / det[good, None]
    m_per_u = np.linalg.norm(dpdu, axis=1)
    m_per_v = np.linalg.norm(dpdv, axis=1)
    tri_uv = np.stack([uv0, uv1, uv2], axis=1)
    span = (tri_uv.max(axis=1) - tri_uv.min(axis=1)).max(axis=1)
    outside = (tri_uv.min(axis=(1, 2)) < -0.02) | (tri_uv.max(axis=(1, 2)) > 1.02)

    mat_rows = []
    density_all, density_w = [], []
    for i, mat in enumerate(mats):
        sel = matid == i
        if not sel.any():
            continue
        a = area[sel]
        row = {
            "tex": mat["tex"],
            "tris": int(sel.sum()),
            "area": round(float(a.sum()), 2),
            "rgba": mat["rgba"],
            "wall": round(float(a[wall[sel]].sum() / max(a.sum(), 1e-9)), 2),
            "up": round(float(a[up[sel]].sum() / max(a.sum(), 1e-9)), 2),
        }
        info = textures.get(mat["tex"])
        g = sel & good
        if info:
            row["w"], row["h"], row["alpha"] = info["w"], info["h"], info["alpha"]
        if g.any():
            row["tile_u_m"] = _pct(m_per_u[g], area[g], (0.5,))[0]
            row["tile_v_m"] = _pct(m_per_v[g], area[g], (0.5,))[0]
            row["span"] = _pct(span[g], area[g], (0.5, 0.95))
            row["outside"] = round(float(area[g & outside].sum() / area[g].sum()), 2)
            if info:
                dens = np.sqrt(uv_area[g] * info["w"] * info["h"] / area[g])
                row["texel_m"] = _pct(dens, area[g], (0.5,))[0]
                density_all.append(dens)
                density_w.append(area[g])
        mat_rows.append(row)
    mat_rows.sort(key=lambda r: -r["area"])

    out = {
        "tris": int(len(t)),
        "verts": int(len(v)),
        "positions": int(used_positions),
        "atomics": len(clump.atomic_list),
        "geoms": len(geos),
        "dims": [round(float(x), 2) for x in dims],
        "area": round(total, 1),
        "frac": {
            "wall": round(float(area[wall].sum() / total), 3),
            "up": round(float(area[up].sum() / total), 3),
            "down": round(float(area[down].sum() / total), 3),
            "slope": round(float(area[slope].sum() / total), 3),
        },
        "ortho": round(ortho, 3),
        "slope_deg": _pct(slope_deg, area[slope], (0.25, 0.5, 0.75)) if slope.any() else None,
        "edge_m": _pct(edges, None, (0.1, 0.5, 0.9)),
        "tri_area": _pct(area, None, (0.1, 0.5, 0.9)),
        "normals": bool(has_normals),
        "uv_layers": uv_layers,
        "open_edges": round(float((counts == 1).mean()), 3),
        "multi_edges": round(float((counts > 2).mean()), 3),
        "parts": parts,
        "nmats": len(mat_rows),
        "mats": mat_rows[:12],
        "fx": Counter(type(e).__name__ for e in getattr(getattr(clump, "ext_2dfx", None), "entries", [])),
    }
    if density_all:
        out["texel_m"] = _pct(np.concatenate(density_all), np.concatenate(density_w), (0.1, 0.5, 0.9))
    used = np.unique(t)
    if has_day and not np.isnan(day[used]).any():
        out["day"] = _colour_stats(day[used], v[used], vert_class[used])
    if has_night and not np.isnan(night[used]).any():
        out["night"] = _colour_stats(night[used], v[used], vert_class[used])
        if "day" in out:
            dl, nl = _lum(day[used, :3]), _lum(night[used, :3])
            out["night_vs_day"] = round(float(nl.mean() / max(dl.mean(), 1e-6)), 3)
            out["night_brighter"] = round(float((nl > dl + 8).mean()), 3)
    return out


# ---------------------------------------------------------------- scan

_state: dict = {}


def _init(gta: str) -> None:
    _state["dff"] = _dragon()
    _state["img"] = {}
    for name in ("gta3.img", "gta_int.img"):
        path = Path(gta) / "models" / name
        if path.is_file():
            _state["img"][path] = read_img_dir(path)
    _state["txd"] = {}


def _blob(name: str) -> bytes | None:
    for path, table in _state["img"].items():
        hit = table.get(name)
        if hit:
            with path.open("rb") as fh:
                fh.seek(hit[0])
                return fh.read(hit[1])
    return None


def _one(entry: dict) -> dict:
    row = dict(entry)
    try:
        data = _blob(entry["name"] + ".dff")
        if data is None:
            row["error"] = "no dff"
            return row
        if entry["txd"] not in _state["txd"]:
            raw = _blob(entry["txd"] + ".txd")
            _state["txd"][entry["txd"]] = txd_headers(raw) if raw else {}
        stats = analyse(_state["dff"], data, _state["txd"][entry["txd"]])
        if stats is None:
            row["error"] = "empty"
        else:
            row.update(stats)
            row["txd_textures"] = len(_state["txd"][entry["txd"]])
    except Exception as exc:  # noqa: BLE001  a survey: one unreadable model is a counted miss
        row["error"] = f"{type(exc).__name__}: {exc}"[:160]
    return row


def scan(args: argparse.Namespace) -> int:
    gta = Path(args.gta)
    models = ide_models(gta)
    if args.limit:
        models = models[:: max(1, len(models) // args.limit)]
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    done = bad = 0
    with ProcessPoolExecutor(max_workers=args.jobs, initializer=_init, initargs=(str(gta),)) as pool, out.open(
        "w", encoding="utf-8"
    ) as fh:
        for row in pool.map(_one, models, chunksize=32):
            fh.write(json.dumps(row, separators=(",", ":")) + "\n")
            done += 1
            bad += "error" in row
            if done % 1000 == 0:
                print(f"{done}/{len(models)} ({bad} unread)", flush=True)
    print(f"sa_style_survey: {done} models, {bad} unread -> {out}")
    return 0


# ---------------------------------------------------------------- report

REGIONS = {
    "la": ("lan", "lan2", "las", "las2", "lae", "lae2", "law", "law2", "lawn", "lahills", "laxref"),
    "sf": ("sfn", "sfs", "sfse", "sfe", "sfw", "sfxref"),
    "lv": ("vegasn", "vegass", "vegase", "vegasw", "vegaxref"),
    "country": ("countryn", "countn2", "countrys", "countrye", "countryw", "counxref"),
}


def region_of(ide: str) -> str:
    for region, names in REGIONS.items():
        if ide in names:
            return region
    if ide in ("props", "props2", "propext") or ide.startswith(("int_", "gen_int", "savehous", "stadint")):
        return "interior"
    return "generic"


def kind_of(r: dict) -> str:
    """A rough sort by shape, good enough to keep roads and props out of the building numbers."""
    x, y, z = r["dims"]
    foot = max(x, y)
    name = r["name"]
    if name.startswith("lod") or "lod" in name[:8] and r["draw"] >= 299:
        return "lod"
    if r["draw"] >= 600 and r["tris"] < 150:
        return "lod"
    f = r["frac"]
    if re.search(r"road|rd_|_rd|street|junc|hiway|freeway|fway|pave|grnd|ground|land|grass|beach|cliff|hill", name):
        return "ground"
    if f["up"] + f["slope"] > 0.8 and z < foot * 0.25:
        return "ground"
    if foot < 4 and z < 6:
        return "prop"
    if z >= 3 and foot >= 5 and f["wall"] >= 0.3:
        return "building"
    return "other"


def _wq(rows: list[dict], key, qs=(0.1, 0.25, 0.5, 0.75, 0.9)) -> str:
    vals = [key(r) for r in rows]
    vals = np.array([x for x in vals if x is not None and not (isinstance(x, float) and math.isnan(x))], dtype=float)
    if vals.size == 0:
        return "-"
    return "  ".join(f"{x:8.2f}" for x in np.percentile(vals, [q * 100 for q in qs])) + f"   n={vals.size}"


def load(path: Path) -> list[dict]:
    rows = []
    with path.open(encoding="utf-8") as fh:
        for line in fh:
            r = json.loads(line)
            if "error" in r:
                continue
            r["region"] = region_of(r["ide"])
            r["kind"] = kind_of(r)
            rows.append(r)
    return rows


def report(args: argparse.Namespace) -> int:
    rows = load(Path(args.infile))
    print(f"{len(rows)} models read\n")
    print("kind x region:")
    table = Counter((r["kind"], r["region"]) for r in rows)
    regions = ["la", "sf", "lv", "country", "interior", "generic"]
    print(" " * 10 + "".join(f"{x:>10}" for x in regions))
    for kind in ("building", "ground", "prop", "lod", "other"):
        print(f"{kind:<10}" + "".join(f"{table[(kind, x)]:>10}" for x in regions))

    def block(title: str, sel: list[dict]) -> None:
        if not sel:
            return
        print(f"\n== {title} ({len(sel)}) ==        p10       p25       p50       p75       p90")
        print("triangles        ", _wq(sel, lambda r: r["tris"]))
        print("verts/positions  ", _wq(sel, lambda r: r["verts"] / max(r["positions"], 1)))
        print("materials        ", _wq(sel, lambda r: r["nmats"]))
        print("footprint m      ", _wq(sel, lambda r: max(r["dims"][0], r["dims"][1])))
        print("height m         ", _wq(sel, lambda r: r["dims"][2]))
        print("tris / 100 m2    ", _wq(sel, lambda r: r["tris"] / max(r["area"], 1e-6) * 100))
        print("edge median m    ", _wq(sel, lambda r: r["edge_m"][1]))
        print("edge p10 m       ", _wq(sel, lambda r: r["edge_m"][0]))
        print("wall area share  ", _wq(sel, lambda r: r["frac"]["wall"]))
        print("up area share    ", _wq(sel, lambda r: r["frac"]["up"]))
        print("down area share  ", _wq(sel, lambda r: r["frac"]["down"]))
        print("slope area share ", _wq(sel, lambda r: r["frac"]["slope"]))
        print("walls orthogonal ", _wq(sel, lambda r: r["ortho"]))
        print("slope angle deg  ", _wq([r for r in sel if r["frac"]["slope"] > 0.1], lambda r: r["slope_deg"][1]))
        print("open edge share  ", _wq(sel, lambda r: r["open_edges"]))
        print("loose parts      ", _wq(sel, lambda r: r["parts"]))
        print("texels / m       ", _wq(sel, lambda r: r.get("texel_m", [None, None])[1]))
        n = len(sel)
        print(f"normals stored   {sum(r['normals'] for r in sel) / n:6.1%}")
        print(f"day colours      {sum('day' in r for r in sel) / n:6.1%}")
        print(f"night colours    {sum('night' in r for r in sel) / n:6.1%}")
        print(f"2 UV layers      {sum(r['uv_layers'] > 1 for r in sel) / n:6.1%}")
        d = [r for r in sel if "day" in r]
        if d:
            print("day lum p5       ", _wq(d, lambda r: r["day"]["lum"][0]))
            print("day lum p50      ", _wq(d, lambda r: r["day"]["lum"][1]))
            print("day lum p95      ", _wq(d, lambda r: r["day"]["lum"][2]))
            print("day lum stdev    ", _wq(d, lambda r: r["day"]["uniform"]))
            print("day grey share   ", _wq(d, lambda r: r["day"]["grey"]))
            print("day tint (max-min)", _wq(d, lambda r: r["day"]["tint"]))
            print("day lum walls    ", _wq(d, lambda r: r["day"].get("lum_wall")))
            print("day lum up faces ", _wq(d, lambda r: r["day"].get("lum_up")))
            print("day lum down     ", _wq(d, lambda r: r["day"].get("lum_down")))
            print(
                "wall low/high lum",
                _wq(
                    d,
                    lambda r: r["day"]["lum_wall_low"] / max(r["day"]["lum_wall_high"], 1)
                    if "lum_wall_low" in r["day"]
                    else None,
                ),
            )
            print("day alpha<250    ", _wq(d, lambda r: r["day"]["alpha_lt"]))
        nt = [r for r in sel if "night" in r]
        if nt:
            print("night lum p50    ", _wq(nt, lambda r: r["night"]["lum"][1]))
            print("night lum p95    ", _wq(nt, lambda r: r["night"]["lum"][2]))
            print("night / day lum  ", _wq(nt, lambda r: r.get("night_vs_day")))
            print("night brighter   ", _wq(nt, lambda r: r.get("night_brighter")))
            print("night tint       ", _wq(nt, lambda r: r["night"]["tint"]))
            mean = np.array([r["night"]["mean_rgb"] for r in nt]).mean(axis=0)
            print("night mean rgb   ", [round(float(x), 1) for x in mean])
            mean = np.array([r["day"]["mean_rgb"] for r in d]).mean(axis=0)
            print("day mean rgb     ", [round(float(x), 1) for x in mean])

    for region in ("la", "sf", "lv", "country"):
        block(f"buildings {region}", [r for r in rows if r["kind"] == "building" and r["region"] == region])
    exterior = [r for r in rows if r["region"] in ("la", "sf", "lv", "country")]
    block("buildings, all exterior", [r for r in exterior if r["kind"] == "building"])
    block("ground", [r for r in exterior if r["kind"] == "ground"])
    block("props (generic + exterior)", [r for r in rows if r["kind"] == "prop" and r["region"] != "interior"])
    block("lod", [r for r in exterior if r["kind"] == "lod"])
    block("interior", [r for r in rows if r["region"] == "interior"])

    b = [r for r in exterior if r["kind"] == "building"]
    print("\n== building materials ==")
    sizes, tex_area = Counter(), Counter()
    tile_u, tile_v, tile_w, spans, outside = [], [], [], [], []
    white = tinted = 0
    alpha_area = all_area = 0.0
    for r in b:
        for m in r["mats"]:
            if m["rgba"]:
                if min(m["rgba"][:3]) >= 250:
                    white += 1
                else:
                    tinted += 1
            if "w" in m:
                sizes[(m["w"], m["h"])] += 1
                tex_area[m["tex"]] += m["area"]
                all_area += m["area"]
                alpha_area += m["area"] if m["alpha"] else 0
            if "tile_u_m" in m and m["area"] > 5 and m["wall"] > 0.8:
                tile_u.append(m["tile_u_m"])
                tile_v.append(m["tile_v_m"])
                tile_w.append(m["area"])
                spans.append(m["span"][0])
                outside.append(m["outside"])
    total = sum(sizes.values())
    print("texture sizes (share of material slots):")
    for (w, h), n in sizes.most_common(14):
        print(f"  {w:>4}x{h:<4} {n / total:6.1%}")
    print(f"material colour white {white}, tinted {tinted} ({tinted / max(white + tinted, 1):.1%})")
    print(f"alpha-textured share of building area: {alpha_area / max(all_area, 1e-9):.1%}")
    tu, tv, tw = np.array(tile_u), np.array(tile_v), np.array(tile_w)
    print("wall material tile width m  (area-weighted) ", _pct(tu, tw, (0.1, 0.25, 0.5, 0.75, 0.9)))
    print("wall material tile height m (area-weighted) ", _pct(tv, tw, (0.1, 0.25, 0.5, 0.75, 0.9)))
    print("wall face UV span, tiles (median per mat)   ", _pct(np.array(spans), tw, (0.1, 0.25, 0.5, 0.75, 0.9)))
    print("wall area with UVs outside 0..1             ", _pct(np.array(outside), tw, (0.25, 0.5, 0.75)))
    print("most used textures by building area:")
    for name, a in tex_area.most_common(40):
        print(f"  {name:<28}{a:10.0f} m2")

    print("\n== IDE ==")
    flags = Counter()
    for r in b:
        for bit in range(22):
            if r["flags"] & (1 << bit):
                flags[1 << bit] += 1
    print("building flags:", {k: v for k, v in sorted(flags.items())})
    print("building draw distance", _wq(b, lambda r: r["draw"]))
    tobj = [r for r in rows if r["section"] == "tobj"]
    print(f"timed objects {len(tobj)}: on/off", Counter((r['on'], r['off']) for r in tobj).most_common(8))
    fx = Counter()
    for r in rows:
        for k, n in r["fx"].items():
            fx[k] += n
    print("2dfx:", dict(fx))
    return 0


# ---------------------------------------------------------------- textures

TEX_CLASSES = (
    ("window", r"win|glass|skyscr|apart|hotel|office"),
    ("door", r"door|shutter|garage|gdoor"),
    ("brick", r"brick|brix|stone|block"),
    ("concrete", r"conc|cement|pave|slab|kerb|curb|carpark"),
    ("render", r"stucco|plaster|adobe|wall|peel|paint"),
    ("wood", r"wood|plank|board|timber|fence|shed"),
    ("roof", r"roof|shingle|tile|tarmac"),
    ("metal", r"metal|steel|corr|rust|iron|alum|tin|pipe"),
    ("ground", r"grass|dirt|sand|mud|rock|ground|gravel|desert"),
    ("road", r"road|tar|asph|hiway|freew|line"),
    ("sign", r"sign|logo|bill|shop|ad_|neon|poster|graf"),
)
TEX_DEFAULT_OUT = ROOT / "tools" / "data" / "sa_style_textures.jsonl"


def tex_class(name: str) -> str:
    for label, pattern in TEX_CLASSES:
        if re.search(pattern, name):
            return label
    return "other"


def _tex_stats(rgba: np.ndarray) -> dict:
    rgb = rgba[:, :, :3].astype(np.float64)
    h, w = rgb.shape[:2]
    lum = rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114
    mx, mn = rgb.max(axis=2), rgb.min(axis=2)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1), 0)
    dx = np.abs(np.diff(lum, axis=1))
    dy = np.abs(np.diff(lum, axis=0))
    grain = float((dx.mean() + dy.mean()) / 2)
    bh, bw = max(1, h // 8), max(1, w // 8)
    coarse = lum[: bh * 8, : bw * 8].reshape(8, bh, 8, bw).mean(axis=(1, 3))
    band = max(1, h // 7)
    mid = lum[band:-band].mean() if h > 2 * band else lum.mean()
    seam_x = float(np.abs(lum[:, 0] - lum[:, -1]).mean() / max(dx.mean(), 0.5))
    seam_y = float(np.abs(lum[0, :] - lum[-1, :]).mean() / max(dy.mean(), 0.5))
    mean = rgb.reshape(-1, 3).mean(axis=0)
    return {
        "lum": round(float(lum.mean()), 1),
        "contrast": round(float(lum.std()), 1),
        "lum_lo": round(float(np.percentile(lum, 2)), 1),
        "lum_hi": round(float(np.percentile(lum, 98)), 1),
        "sat": round(float(sat.mean()), 3),
        "rgb": [round(float(x), 1) for x in mean],
        "grain": round(grain, 2),
        "blotch": round(float(coarse.std() / max(lum.std(), 0.5)), 3),
        "top": round(float(lum[:band].mean() / max(mid, 1)), 3),
        "bottom": round(float(lum[-band:].mean() / max(mid, 1)), 3),
        "seam_x": round(seam_x, 2),
        "seam_y": round(seam_y, 2),
        "colours": int(len(np.unique((rgba[:, :, :3] >> 3).reshape(-1, 3), axis=0))),
    }


def _txd_pixels(raw: bytes) -> list[dict]:
    """Pixel statistics of every texture of one TXD."""
    sys.path.insert(0, str(SCOUT / "references" / "DragonFF"))
    from gtaLib import txd as txdmod  # noqa: PLC0415

    t = txdmod.txd()
    t.native_textures, t.textures, t.images, t.pos, t.data = [], [], [], 0, ""
    t.load_memory(raw)
    out = []
    for tex in t.native_textures:
        try:
            rgba = np.frombuffer(bytes(tex.to_rgba(0)), dtype=np.uint8).reshape(tex.height, tex.width, 4)
        except Exception:  # noqa: BLE001  one undecodable texture is a counted miss
            continue
        out.append({"tex": tex.name.lower(), **_tex_stats(rgba)})
    return out


def _tex_one(job: tuple[str, dict]) -> list[dict]:
    txd_name, wanted = job
    out = []
    try:
        raw = _blob(txd_name + ".txd")
        if raw is None:
            return out
        heads = txd_headers(raw)
        for stats in _txd_pixels(raw):
            name = stats["tex"]
            if name in wanted:
                out.append({"txd": txd_name, "class": tex_class(name), **heads.get(name, {}), **wanted[name], **stats})
    except Exception as exc:  # noqa: BLE001
        out.append({"txd": txd_name, "error": f"{type(exc).__name__}: {exc}"[:160]})
    return out


def textures(args: argparse.Namespace) -> int:
    """Pixel statistics of every texture the exterior map models use, weighted later by the area it covers."""
    rows = load(Path(args.infile))
    jobs: dict[str, dict] = {}
    for r in rows:
        if r["region"] not in ("la", "sf", "lv", "country") or r["kind"] == "lod":
            continue
        for m in r["mats"]:
            if not m["tex"] or "w" not in m:
                continue
            slot = jobs.setdefault(r["txd"], {}).setdefault(m["tex"], {"area": 0.0, "wall_area": 0.0, "span": 0.0})
            slot["area"] += m["area"]
            slot["wall_area"] += m["area"] * m["wall"]
            if m.get("span"):
                slot["span"] = max(slot["span"], m["span"][0])
    out = Path(args.out)
    done = 0
    with ProcessPoolExecutor(max_workers=args.jobs, initializer=_init, initargs=(str(args.gta),)) as pool, out.open(
        "w", encoding="utf-8"
    ) as fh:
        for batch in pool.map(_tex_one, jobs.items(), chunksize=4):
            for row in batch:
                fh.write(json.dumps(row, separators=(",", ":")) + "\n")
                done += 1
    print(f"sa_style_survey: {done} textures of {len(jobs)} dictionaries -> {out}")
    return 0


def texreport(args: argparse.Namespace) -> int:
    rows = [json.loads(line) for line in Path(args.infile).open(encoding="utf-8")]
    rows = [r for r in rows if "error" not in r]
    seen: dict[str, dict] = {}
    for r in rows:  # the same texture sits in many dictionaries: one row, areas added
        if r["tex"] in seen:
            seen[r["tex"]]["area"] += r["area"]
        else:
            seen[r["tex"]] = r
    rows = list(seen.values())
    print(f"{len(rows)} distinct textures\n")
    keys = ("lum", "contrast", "lum_lo", "lum_hi", "sat", "grain", "blotch", "top", "bottom", "seam_x", "colours")
    print(f"{'class':<10}{'n':>6}{'area km2':>9}  " + "".join(f"{k:>10}" for k in keys) + "   mean rgb")
    for label in [c[0] for c in TEX_CLASSES] + ["other", "ALL"]:
        sel = rows if label == "ALL" else [r for r in rows if r["class"] == label]
        if not sel:
            continue
        w = np.array([r["area"] for r in sel])
        cells = "".join(f"{_pct(np.array([r[k] for r in sel], dtype=float), w, (0.5,))[0]:>10.2f}" for k in keys)
        rgb = (np.array([r["rgb"] for r in sel]) * w[:, None]).sum(axis=0) / w.sum()
        print(f"{label:<10}{len(sel):>6}{w.sum() / 1e6:>9.2f}  {cells}   {[round(float(x)) for x in rgb]}")
    print("\nall textures, by count:        p10       p25       p50       p75       p90")
    for k in keys:
        print(f"{k:<22}", _wq(rows, lambda r, k=k: r[k]))
    fmt = Counter(r.get("fmt", "?") for r in rows)
    print("\nformats:", {k: f"{v / len(rows):.1%}" for k, v in fmt.most_common(6)})
    print("mip levels:", Counter(r.get("mips", 0) for r in rows).most_common(6))
    print(f"with alpha: {sum(bool(r.get('alpha')) for r in rows) / len(rows):.1%}")
    hues = Counter()
    for r in rows:
        red, green, blue = r["rgb"]
        if max(r["rgb"]) - min(r["rgb"]) < 8:
            hues["neutral grey"] += r["area"]
        elif red >= green >= blue:
            hues["warm (r>g>b)"] += r["area"]
        elif green >= red and green >= blue:
            hues["green"] += r["area"]
        elif blue >= green:
            hues["cool (b highest)"] += r["area"]
        else:
            hues["other"] += r["area"]
    total = sum(hues.values())
    print("mean colour by covered area:", {k: f"{v / total:.1%}" for k, v in hues.most_common()})
    return 0


# ---------------------------------------------------------------- check a new model

# p10, p50, p90 of the vanilla exterior map (scan of 2026-12-18, 13 762 models); docs/gtasa-model-style.md quotes them
VANILLA = {
    "building": {
        "tris": (46, 384, 1320),
        "materials": (1, 6, 15),
        "edge median m": (1.13, 3.11, 9.34),
        "tris / 100 m2": (4.1, 19.8, 116.6),
        "texels / m": (12, 33, 85),
        "day lum median": (19, 52, 117),
        "day lum p95": (87, 176, 212),
        "day lum stdev": (20, 53, 67),
        "night / day": (0.12, 0.41, 1.18),
    },
    "prop": {
        "tris": (12, 86, 320),
        "materials": (1, 1, 4),
        "edge median m": (0.06, 0.33, 1.51),
        "tris / 100 m2": (141, 1714, 48000),
        "texels / m": (46, 103, 297),
        "day lum median": (6, 62, 155),
        "day lum p95": (63, 150, 255),
        "day lum stdev": (11, 42, 76),
        "night / day": (0.08, 0.44, 0.98),
    },
}


def check(args: argparse.Namespace) -> int:
    """Holds a DFF outside the game against the vanilla ranges. Exit 1 when something is far off."""
    dffmod = _dragon()
    bad = 0
    for name in args.files:
        path = Path(name)
        textures: dict[str, dict] = {}
        for txd in [Path(t) for t in args.txd] or sorted(path.parent.glob("*.txd")):
            textures.update(txd_headers(txd.read_bytes()))
        r = analyse(dffmod, path.read_bytes(), textures)
        if r is None:
            print(f"{path.name}: no geometry")
            bad += 1
            continue
        r.update(name=path.stem.lower(), draw=0, flags=0)
        kind = args.kind or ("prop" if max(r["dims"][:2]) < 4 and r["dims"][2] < 6 else "building")
        ref = VANILLA[kind]
        day, night = r.get("day"), r.get("night")
        values = {
            "tris": r["tris"],
            "materials": r["nmats"],
            "edge median m": r["edge_m"][1],
            "tris / 100 m2": r["tris"] / max(r["area"], 1e-6) * 100,
            "texels / m": r.get("texel_m", [None, None])[1],
            "day lum median": day["lum"][1] if day else None,
            "day lum p95": day["lum"][2] if day else None,
            "day lum stdev": day["uniform"] if day else None,
            "night / day": r.get("night_vs_day"),
        }
        print(f"{path.name}  ({kind}, {r['dims'][0]:.1f} x {r['dims'][1]:.1f} x {r['dims'][2]:.1f} m)")
        print(f"  {'':<16}{'model':>9}   vanilla p10 / p50 / p90")
        notes = []
        for key, (lo, mid, hi) in ref.items():
            val = values[key]
            if val is None:
                print(f"  {key:<16}{'-':>9}   {lo} / {mid} / {hi}")
                continue
            mark = ""
            if key == "texels / m":
                pass  # sharper textures than vanilla are wanted (decision 2026-12-18): shown for reference only
            elif val > hi * 1.25:
                mark = "  HIGH"
            elif val < lo * 0.8:
                mark = "  LOW"
            print(f"  {key:<16}{val:>9.2f}   {lo} / {mid} / {hi}{mark}")
            if mark:
                notes.append((key, mark.strip()))
        hints = {
            ("day lum median", "HIGH"): "prelight too bright: vanilla walls sit near 70/255, roofs near 85, undersides near 35",
            ("day lum stdev", "LOW"): "prelight flat: vanilla shades every face (side, height, corners) by vertex",
            ("edge median m", "LOW"): "polygons too small: vanilla spends triangles on the outline, never on a flat face",
            ("tris", "HIGH"): "more triangles than nine in ten vanilla models of this kind",
            ("tris / 100 m2", "HIGH"): "denser mesh than vanilla for its surface",
            ("materials", "HIGH"): "more materials than vanilla uses on one model",
            ("night / day", "LOW"): "night colours almost black everywhere: add the warm pools round doors and lamps",
            ("night / day", "HIGH"): "night colours brighter than day over the whole model",
        }
        for note in notes:
            if note in hints:
                print(f"  ! {hints[note]}")
        if not day:
            print("  ! no day vertex colours: the model will not light like the map")
        elif not night:
            print("  ! no night vertex colours (99% of vanilla buildings carry them)")
        if r["normals"]:
            share = "1%" if kind == "building" else "9%"
            print(f"  ! normals stored: only {share} of vanilla {kind}s have them (vanilla shades with the vertex colours instead)")
        tinted = [m["tex"] for m in r["mats"] if m["rgba"] and min(m["rgba"][:3]) < 250]
        if tinted:
            print(f"  ! tinted material colour on {tinted[:4]}: 99% of vanilla materials are white, colour comes from the texture")
        told: set[str] = set()
        for txd in [Path(t) for t in args.txd] or sorted(path.parent.glob("*.txd")):
            used = {m["tex"] for m in r["mats"]}
            for row in _txd_pixels(txd.read_bytes()):
                if row["tex"] not in used or row["tex"] in told:
                    continue
                told.add(row["tex"])
                flaws = []
                if row["sat"] > 0.5:
                    flaws.append(f"saturation {row['sat']:.2f} (vanilla median 0.16, p90 0.47)")
                if row["lum_lo"] < 5 and row["lum_hi"] > 243:
                    flaws.append("runs from pure black to pure white (vanilla median range 53 to 185)")
                if row["lum"] > 180:
                    flaws.append(f"mean brightness {row['lum']:.0f} (vanilla median 126, p90 179)")
                if flaws:
                    print(f"  ! texture {row['tex']}: " + "; ".join(flaws))
        from tools.dff_facing import LIMIT, look  # noqa: PLC0415

        share, where = look(path)
        if share > LIMIT:
            print(f"  ! {share:.0%} of what is seen is the back of a face, a hole in game: {', '.join(where)} (tools/dff_facing.py)")
        serious = {"day lum median", "edge median m"}
        bad += bool(not day or share > LIMIT or any(k in serious for k, _ in notes))
    return 1 if bad else 0


def model(args: argparse.Namespace) -> int:
    want = {n.lower() for n in args.names}
    with Path(args.infile).open(encoding="utf-8") as fh:
        for line in fh:
            r = json.loads(line)
            if r["name"] in want:
                print(json.dumps(r, indent=1))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(prog="sa_style_survey", description=(__doc__ or "").splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("scan")
    s.add_argument("--gta", default=str(DEFAULT_GTA))
    s.add_argument("--out", default=str(DEFAULT_OUT))
    s.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 4) - 2))
    s.add_argument("--limit", type=int, default=0, help="scan about this many models, evenly spread")
    s.set_defaults(fn=scan)
    r = sub.add_parser("report")
    r.add_argument("--in", dest="infile", default=str(DEFAULT_OUT))
    r.set_defaults(fn=report)
    t = sub.add_parser("textures")
    t.add_argument("--gta", default=str(DEFAULT_GTA))
    t.add_argument("--in", dest="infile", default=str(DEFAULT_OUT))
    t.add_argument("--out", default=str(TEX_DEFAULT_OUT))
    t.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 4) - 2))
    t.set_defaults(fn=textures)
    tr = sub.add_parser("texreport")
    tr.add_argument("--in", dest="infile", default=str(TEX_DEFAULT_OUT))
    tr.set_defaults(fn=texreport)
    c = sub.add_parser("check")
    c.add_argument("files", nargs="+", help="DFF files outside the game")
    c.add_argument("--txd", action="append", default=[], help="its TXD (default: every .txd beside the DFF)")
    c.add_argument("--kind", choices=("building", "prop"))
    c.set_defaults(fn=check)
    m = sub.add_parser("model")
    m.add_argument("names", nargs="+")
    m.add_argument("--in", dest="infile", default=str(DEFAULT_OUT))
    m.set_defaults(fn=model)
    args = ap.parse_args()
    return args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
