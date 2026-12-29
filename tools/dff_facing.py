"""Finds faces of a DFF that look inwards: the game draws a face from its front only, so they are holes in game.

    python -m tools.dff_facing [DIR_OR_FILE ...] [--all]

Blender draws both sides of a face unless every material has backface culling on, so such a model looks whole in every
render (the Weapon Rack, 2026-12-29: 44 of 208 faces). This looks at the model from all round and from above the way
the game does and measures how much of what it sees first is the back of a face. From below is left out: a model may
leave out the faces it stands on. Exits 1 when a model shows more than LIMIT of its picture as backs; --all prints
every model's share. A sheet that is meant to be seen from both sides needs a second face the other way round.
"""
from __future__ import annotations

import argparse
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
LIMIT = 0.01
GRID = 96  # samples across the longer side of the picture
VIEWS = [(yaw, pitch) for pitch in (0, 25, 55) for yaw in range(15, 375, 45)] + [(0, 90)]


def _place(clump) -> list[tuple[np.ndarray, object]]:
    """Each geometry with its vertices moved by the frames above it."""
    frames = clump.frame_list

    def world(i: int) -> tuple[np.ndarray, np.ndarray]:
        f = frames[i]
        m = f.rotation_matrix
        rot = np.array([[r.x, r.y, r.z] for r in (m.right, m.up, m.at)], dtype=float)
        pos = np.array([f.position.x, f.position.y, f.position.z], dtype=float)
        if f.parent is None or f.parent < 0:
            return np.eye(3), np.zeros(3)  # the root frame is where the object stands
        r, p = world(f.parent)
        return rot @ r, pos @ r + p

    out = []
    for atomic in clump.atomic_list:
        g = clump.geometry_list[atomic.geometry]
        if g.vertices and g.triangles:
            rot, pos = world(atomic.frame)
            out.append((np.array([(p.x, p.y, p.z) for p in g.vertices], dtype=float) @ rot + pos, g))
    return out


def triangles(data: bytes) -> np.ndarray:
    """(n, 3, 3) corner positions of every triangle, wound as the game reads them."""
    from tools.sa_style_survey import _dragon  # noqa: PLC0415

    d = _dragon().dff()
    d.clumps, d.uvanim_dict, d.pos, d.data = [], [], 0, ""
    d.load_memory(data)
    parts = []
    for clump in d.clumps[:1]:
        for v, g in _place(clump):
            parts.append(v[np.array([(t.a, t.b, t.c) for t in g.triangles], dtype=np.int64)])
    return np.concatenate(parts) if parts else np.zeros((0, 3, 3))


def backs(tri: np.ndarray, underneath: bool = False) -> tuple[float, dict[int, int]]:
    """The share of the picture that is the back of a face, and how many samples each such triangle takes.
    `underneath` looks from below too, for a thing that does not stand on a base."""
    seen = wrong = 0
    worst: dict[int, int] = {}
    size = float((tri.max((0, 1)) - tri.min((0, 1))).max()) or 1.0
    step, tie = size / GRID, size * 1e-3
    views = VIEWS + [(yaw, -pitch) for yaw, pitch in VIEWS if pitch] if underneath else VIEWS
    for yaw, pitch in views:
        a, e = math.radians(yaw), math.radians(pitch)
        to_eye = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)])
        right = np.array([-math.sin(a), math.cos(a), 0.0])
        up = np.cross(to_eye, right)
        p = np.stack([tri @ right, tri @ up, tri @ to_eye], axis=-1)
        lo = p[..., :2].min((0, 1))
        w, h = (np.ceil((p[..., :2].max((0, 1)) - lo) / step).astype(int) + 1).tolist()
        front, back = np.full((h, w), -np.inf), np.full((h, w), -np.inf)
        who = np.full((h, w), -1)
        for i, t in enumerate(p):
            (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) = t
            area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
            if abs(area) < step * step * 1e-3:
                continue  # edge on
            i0, j0 = np.ceil((t[:, :2].min(0) - lo) / step - 0.5).astype(int)
            i1, j1 = np.floor((t[:, :2].max(0) - lo) / step - 0.5).astype(int)
            if i1 < i0 or j1 < j0:
                continue
            gx = lo[0] + (np.arange(i0, i1 + 1) + 0.5) * step
            gy = (lo[1] + (np.arange(j0, j1 + 1) + 0.5) * step)[:, None]
            b1 = ((gx - x0) * (y2 - y0) - (x2 - x0) * (gy - y0)) / area
            b2 = ((x1 - x0) * (gy - y0) - (gx - x0) * (y1 - y0)) / area
            depth = np.where((b1 >= 0) & (b2 >= 0) & (b1 + b2 <= 1), z0 + b1 * (z1 - z0) + b2 * (z2 - z0), -np.inf)
            view = (slice(j0, j1 + 1), slice(i0, i1 + 1))
            if area > 0:
                front[view] = np.maximum(front[view], depth)
            else:
                nearer = depth > back[view]
                back[view] = np.where(nearer, depth, back[view])
                who[view] = np.where(nearer, i, who[view])
        hole = back > front + tie  # a face drawn on both sides ties, and is fine
        seen += int((np.isfinite(front) | np.isfinite(back)).sum())
        wrong += int(hole.sum())
        for i, n in zip(*np.unique(who[hole], return_counts=True)):
            worst[int(i)] = worst.get(int(i), 0) + int(n)
    return (wrong / seen if seen else 0.0), worst


def close_backs(mesh) -> int:
    """In Blender: gives every face of `mesh` whose back can be seen, from below too, a reversed twin. For panels cut off
    a vanilla vehicle, which are single skins. Returns how many it added."""
    import bmesh  # noqa: PLC0415

    mesh.calc_loop_triangles()
    tris = mesh.loop_triangles
    corners = np.array([[mesh.vertices[i].co[:] for i in t.vertices] for t in tris])
    seen = sorted({tris[i].polygon_index for i in backs(corners, underneath=True)[1]})
    if not seen:
        return 0
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.faces.ensure_lookup_table()
    twins = bmesh.ops.duplicate(bm, geom=[bm.faces[i] for i in seen])
    bmesh.ops.reverse_faces(bm, faces=[f for f in twins["geom"] if isinstance(f, bmesh.types.BMFace)])
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    return len(seen)


def look(path: Path) -> tuple[float, list[str]]:
    """The share of backs, and where the largest of those faces are."""
    tri = triangles(path.read_bytes())
    if not len(tri):
        return 0.0, []
    share, worst = backs(tri)
    top = sorted(worst, key=worst.get, reverse=True)[:4]
    return share, ["(%.2f, %.2f, %.2f)" % tuple(tri[i].mean(0)) for i in top] + [f"{len(worst)} triangles in all"]


def holes(files: list[Path], tool: str) -> int:
    """For the builders: names each of the models just written that has holes, and counts them."""
    n = 0
    for path in files:
        share, where = look(path)
        if share > LIMIT:
            n += 1
            print(f"{tool}: {path.stem}: {share:.0%} of what is seen is the back of a face, a hole in game: {', '.join(where)}")
    return n


def _one(path: Path) -> tuple[Path, float, list[str], str]:
    try:
        return (path, *look(path), "")
    except Exception as exc:  # noqa: BLE001 - one unreadable file must not stop the scan
        return path, 0.0, [], f"{type(exc).__name__}: {exc}"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("targets", nargs="*", type=Path, default=[ROOT / "resources" / "[scavengesurvive]" / "prop_models"])
    ap.add_argument("--all", action="store_true", help="print every model's share, not only the bad ones")
    args = ap.parse_args()
    files = [f for t in args.targets for f in (sorted(t.rglob("*.dff")) if t.is_dir() else [t])]
    bad = unread = 0
    with ProcessPoolExecutor(max_workers=6) as pool:
        for path, share, where, error in pool.map(_one, files, chunksize=4):
            unread += bool(error)
            bad += share > LIMIT
            if error:
                print(f"{path.name}: not read ({error})")
            elif args.all or share > LIMIT:
                print(f"{path.name}: {share:.1%} of what is seen is the back of a face; at {', '.join(where)}")
    print(f"dff_facing: {len(files)} files, {bad} with faces looking inwards, {unread} not read")
    return 1 if bad or unread else 0


if __name__ == "__main__":
    sys.exit(main())
