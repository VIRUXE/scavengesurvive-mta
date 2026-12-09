"""Builds the Bobcat Camper's mesh: the game's own Bobcat with a slide-in camper in its bed.

    python -m tools.build_bobcat_camper [--gta DIR] [--dragonff DIR]

Writes resources/[scavengesurvive]/bobcat_camper/files/bobcat_camper.dff and .txd. The truck is Rockstar's bobcat.dff
(gta3.img) untouched; the camper is added to its chassis mesh: a box on the bed rails with a bunk over the cab, a
wedge nose, curtained windows, a rear entry door and step bumper, a vent each side, chrome trim and clearance lamps,
a roof hatch, and the part that drops into the bed between the wheel arches. Its shape follows a 1980s slide-in
camper (Alfa Modding Studio's Chevrolet S-10 Camper screenshots were the reference); nothing is taken from that mod.

Everything is dressed the way GTA dresses its own vehicles, in the game's textures: the body is the truck's paint
material in cream on vehiclegrunge256, the stripe and the curtains are the Journey's (journey92stripe32,
journey92wall32) behind the truck's own tinted glass, and the trim, bumper, underside and lamps are pieces of
vehiclegeneric256 and vehiclelights128 (GAME_TEXTURES). The TXD is bobcat.txd plus the two Journey textures, taken
from journey.txd. The *_dam panels are left out: the mesh goes on a model id
from engineRequestModel (see tools/dff_qa.py). Collision gets two boxes for the camper; the far LOD (chassis_vlo)
gets the camper's outline.
"""
from __future__ import annotations

import argparse
import copy
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ROOT / "resources" / "[scavengesurvive]" / "bobcat_camper" / "files"

# The camper in the Bobcat's frame (+y the bonnet, +z up; the wheel hubs are at z -0.55, the road about -0.9).
# The cab: roof at z 0.773 from y -0.37 to 0.50, back wall at y -0.42. The bed: floor -0.30, rails 0.21,
# 0.90 wide inside a side, the tailgate's top edge at y -2.46.
W = 1.10  # half the camper's width, over the bed sides (1.03)
WALL = 0.05  # the walls' thickness: the room inside is lined
FLOOR = 0.23  # the camper's floor over the rails: the ledges each side of the room
IN_FLOOR = -0.22  # the room's floor, just over the bed's (-0.23 in the truck's collision)
BUNK = 0.86  # the bunk's underside, over the cab roof
ROOF = 2.05  # tall enough to stand in: 2.0 from the room's floor to its ceiling (ROOF - WALL)
BACK = -2.92  # the rear wall, well past the bumper
TAIL = -2.48  # where the bed ends: behind it the camper comes down to LOW (the tailgate is gone)
LOW = -0.30  # the lower rear's bottom edge, behind the truck's bumper
CAB = -0.46  # the front wall below the bunk, behind the cab
NOSE = ((0.90, 1.12), (1.00, 1.92))  # the bunk's front face, leaning a little forward over the windscreen
# side view (y, z), round the outline from the rear bottom corner: the bunk's underside rises in a wedge to the nose
OUTLINE = [
    (BACK, LOW), (TAIL, LOW), (TAIL, FLOOR), (CAB, FLOOR), (CAB, BUNK), (0.30, BUNK), NOSE[0], NOSE[1],
    (0.95, ROOF - 0.04), (0.84, ROOF), (BACK + 0.06, ROOF), (BACK, ROOF - 0.06),
]
STRIPE = (1.66, 1.92)  # the Journey's three-band stripe, round the body under the roof
STRIPE_TILE = 0.6  # metres of stripe per repeat of journey92stripe32
CURTAIN_TILE = 0.6  # metres per repeat of the curtains and the wallpaper (journey92wall32)
FLOOR_TILE = 0.5  # metres per repeat of the room's floor (journey92floor32)
WELL = (0.82, -0.29)  # the room's half-width in the bed (inside the bed sides, 0.84) and the bottom of the part there
# The room is the bed's width between the arches (WELL[0]) up to the ledges at FLOOR, the camper's above them and
# behind the bed. The rear door: its doorway in the rear wall (x0, x1, z0, z1), the leaf hinged on its outer edge
# (x1) as the truck's rear-right door (door_rr: GTA swings it out about z), so it opens out to the right. Its hinge is
# vehicles' WALK_INS.BobcatCamper.hinge and the blocker's place in bobcat_camper/client.lua.
DOOR = (0.02, 0.80, IN_FLOOR, 1.75)
DOOR_WINDOW = (0.18, 0.58, 1.20, 1.50)  # the door's window, x and z in the truck's frame
SIDE_WINDOW = (-2.25, -1.43, 1.05, 1.50)  # each side's window: y0, y1, z0, z1
REAR_WINDOW = (-0.86, -0.42, 1.20, 1.50)  # the rear wall's, left of the door: x0, x1, z0, z1
STEP = (BACK - 0.30, BACK - 0.02, -0.64)  # the step hung under the bumper at the door: y0, y1, its top (road -0.95)
GLASS_ALPHA = 96  # the camper's windows are the truck's glass, a little clearer: the room shows through
# The Journey's textures the camper borrows; they go into its TXD from journey.txd
JOURNEY_TEXTURES = ("journey92stripe32", "journey92wall32", "journey92floor32", "journey92upholstery32")
DRAPE_TILE = 0.35  # metres per repeat of the room's curtains (journey92upholstery32, the Journey's plaid)
CREAM, TRIM, UNDER, ROOFC = (226, 218, 196), (215, 217, 220), (170, 170, 170), (226, 218, 196)
CURTAIN, CEILING, PANEL = (255, 230, 200), (235, 230, 215), (236, 226, 200)
# the room's materials take the full ambient light: GTA lights a vehicle as if from outside, so its inside stays dark
ROOM_AMBIENT = 1.0
AMBER, RED = (255, 150, 20), (200, 16, 12)  # not the colours GTA swaps for the truck's own lights
# The trim, the bumper, the underside and the lamps wear the game's own vehicle textures, each face stretched over a
# rectangle (left, top, right, bottom in UV) of it: the rectangles tools/build_school_bus.py uses.
GAME_TEXTURES = {
    "trim": ("vehiclegeneric256", (.02, .592, .23, .655)),  # brushed chrome
    "bumper": ("vehiclegeneric256", (.27, .525, .48, .73)),  # black plastic
    "under": ("vehiclegeneric256", (.52, .525, .985, .73)),  # underbody
    "amber": ("vehiclelights128", (.775, .515, .975, .735)),  # a lamp lens
    "red": ("vehiclelights128", (.775, .515, .975, .735)),
}


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def cross(u, v):
    return (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])


def dot(u, v):
    return sum(x * y for x, y in zip(u, v))


class Mesh:
    """Triangles to append to a DragonFF geometry; faces given with the way out, normals per group."""

    def __init__(self):
        self.verts, self.uvs, self.tris, self.groups = [], [], [], []
        self.faces = []  # (vertex ids, material) of every face
        self.serial = 0

    def face(self, points, uvs, material, out, group=None):
        """A convex polygon (3+ points) facing `out`; flat-shaded unless a group is named."""
        if group is None:
            self.serial += 1
            group = f"f{self.serial}"
        ids = []
        for p, uv in zip(points, uvs):
            self.verts.append(tuple(p))
            self.uvs.append(tuple(uv))
            self.groups.append(group)
            ids.append(len(self.verts) - 1)
        self.faces.append((list(ids), material))
        n = cross(sub(points[1], points[0]), sub(points[2], points[0]))
        if dot(n, out) < 0:
            ids.reverse()
        for k in range(1, len(ids) - 1):
            self.tris.append((ids[0], ids[k], ids[k + 1], material))

    def box(self, lo, hi, material, skip=()):
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        sides = {
            "-x": ([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (-1, 0, 0)),
            "+x": ([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0)),
            "-y": ([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0)),
            "+y": ([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], (0, 1, 0)),
            "-z": ([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1)),
            "+z": ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1)),
        }
        for key, (pts, out) in sides.items():
            if key not in skip:
                self.face(pts, [(0, 0)] * 4, material, out)

    def normals(self):
        sums = {}
        for a, b, c, _ in self.tris:
            n = cross(sub(self.verts[b], self.verts[a]), sub(self.verts[c], self.verts[a]))
            for i in (a, b, c):
                key = (self.groups[i], tuple(round(x, 4) for x in self.verts[i]))
                acc = sums.setdefault(key, [0.0, 0.0, 0.0])
                for k in range(3):
                    acc[k] += n[k]
        out = []
        for i, p in enumerate(self.verts):
            n = sums.get((self.groups[i], tuple(round(x, 4) for x in p)), [0, 0, 1])
            length = math.sqrt(sum(x * x for x in n)) or 1.0
            out.append(tuple(x / length for x in n))
        return out

    def mirrored(self):
        m = Mesh()
        m.verts = [(-x, y, z) for x, y, z in self.verts]
        m.uvs, m.groups = list(self.uvs), list(self.groups)
        m.tris = [(a, c, b, mat) for a, b, c, mat in self.tris]
        m.faces = [(list(ids), mat) for ids, mat in self.faces]
        return m

    def extend(self, other):
        base = len(self.verts)
        self.verts += other.verts
        self.uvs += other.uvs
        self.groups += [f"{g}'" for g in other.groups]
        self.tris += [(a + base, b + base, c + base, m) for a, b, c, m in other.tris]
        self.faces += [([i + base for i in ids], m) for ids, m in other.faces]

    def shifted(self, dz):
        m = copy.deepcopy(self)
        m.verts = [(x, y, z + dz) for x, y, z in m.verts]
        return m


# ------------------------------------------------------------------------------------------------- the outline


def inside(y, z):
    """Whether (y, z) is inside the side outline (even-odd)."""
    hit = False
    for (ya, za), (yb, zb) in zip(OUTLINE, OUTLINE[1:] + OUTLINE[:1]):
        if (za > z) != (zb > z) and y < ya + (z - za) * (yb - ya) / (zb - za):
            hit = not hit
    return hit


def edges():
    """The outline's edges, cut where they cross the stripe's edges, each with its outward normal (y, z)."""
    for a, b in zip(OUTLINE, OUTLINE[1:] + OUTLINE[:1]):
        cuts = [a]
        for z in sorted(STRIPE, reverse=b[1] < a[1]):
            if min(a[1], b[1]) < z < max(a[1], b[1]):
                t = (z - a[1]) / (b[1] - a[1])
                cuts.append((a[0] + t * (b[0] - a[0]), z))
        cuts.append(b)
        for p, q in zip(cuts, cuts[1:]):
            dy, dz = q[0] - p[0], q[1] - p[1]
            length = math.hypot(dy, dz)
            n = (dz / length, -dy / length)
            mid = ((p[0] + q[0]) / 2 + n[0] * 0.01, (p[1] + q[1]) / 2 + n[1] * 0.01)
            if inside(*mid):
                n = (-n[0], -n[1])
            yield p, q, n


def span(z):
    """The side wall's extent in y at height z (above the bunk's underside it runs to the nose)."""
    ys = []
    for (ya, za), (yb, zb) in zip(OUTLINE, OUTLINE[1:] + OUTLINE[:1]):
        if za != zb and min(za, zb) <= z <= max(za, zb):
            ys.append(ya + (z - za) * (yb - ya) / (zb - za))
    return min(ys), max(ys)


def paint_uv(u, z):
    """vehiclegrunge256 along the wall at the Bobcat's own scale (u: metres along it), and down it over the texture's
    band from clean (v 0.25, under the rain streaks at its top) to the grime line at 0.42, roof to bottom edge."""
    return (0.4704 - 0.1816 * u, 0.25 + 0.175 * (ROOF - z) / (ROOF - LOW))


def stripe_uv(u, z):
    return (u / STRIPE_TILE, (STRIPE[1] - z) / (STRIPE[1] - STRIPE[0]))


def skin(z0, z1):
    """The wall material between two heights and its mapping: the stripe or the painted body."""
    if STRIPE[0] <= (z0 + z1) / 2 <= STRIPE[1]:
        return "stripe", stripe_uv
    return "paint", paint_uv


def holed(mesh, origin, u_axis, v_axis, out, w, h, holes, pick, cuts=((), ())):
    """The rectangle origin + [0, w] along u_axis + [0, h] along v_axis, facing out, less the rectangles in `holes`
    ((u0, v0, u1, v1) in its own metres), as a grid of quads. pick(u, v) gives the material and the uv function (of a
    point) at a cell's middle; `cuts` adds grid lines (u values, v values) where the material changes."""
    def lines(size, k, extra):
        return sorted({0.0, size} | {c for hole in holes for c in (hole[k], hole[k + 2]) if 0 < c < size}
                      | {c for c in extra if 0 < c < size})

    def at(u, v):
        return tuple(origin[i] + u_axis[i] * u + v_axis[i] * v for i in range(3))

    us, vs = lines(w, 0, cuts[0]), lines(h, 1, cuts[1])
    for ua, ub in zip(us, us[1:]):
        for va, vb in zip(vs, vs[1:]):
            mu, mv = (ua + ub) / 2, (va + vb) / 2
            if any(h0 < mu < h2 and h1 < mv < h3 for h0, h1, h2, h3 in holes):
                continue
            material, uv = pick(mu, mv)
            pts = [at(ua, va), at(ub, va), at(ub, vb), at(ua, vb)]
            mesh.face(pts, [uv(p) for p in pts], material, out)


def reveal(mesh, origin, u_axis, v_axis, out, hole, depth, material, uv=lambda p: (0, 0), bottom=None):
    """The four faces round a hole in a wall (at origin, facing out) from its face `depth` in, each facing into the
    hole; `bottom` gives the sill its own material."""
    u0, v0, u1, v1 = hole

    def at(u, v, d):
        return tuple(origin[i] + u_axis[i] * u + v_axis[i] * v - out[i] * d for i in range(3))

    for (ua, va), (ub, vb), facing, mat in (
            ((u0, v0), (u1, v0), v_axis, bottom if bottom is not None else material),
            ((u0, v1), (u1, v1), tuple(-c for c in v_axis), material),
            ((u0, v0), (u0, v1), u_axis, material),
            ((u1, v0), (u1, v1), tuple(-c for c in u_axis), material)):
        pts = [at(ua, va, 0), at(ub, vb, 0), at(ub, vb, depth), at(ua, va, depth)]
        mesh.face(pts, [uv(p) for p in pts], mat, facing)


def pane(mesh, origin, u_axis, v_axis, out, hole, depth, mat, frame=True):
    """A glazed hole: the truck's glass halfway through the wall, seen from both sides, and a chrome frame outside."""
    u0, v0, u1, v1 = hole

    def at(u, v, d):
        return tuple(origin[i] + u_axis[i] * u + v_axis[i] * v - out[i] * d for i in range(3))

    pts = [at(u0, v0, depth / 2), at(u1, v0, depth / 2), at(u1, v1, depth / 2), at(u0, v1, depth / 2)]
    mesh.face(pts, [(0, 0)] * 4, mat["glass"], out)
    mesh.face(pts, [(0, 0)] * 4, mat["glass"], tuple(-c for c in out))
    reveal(mesh, origin, u_axis, v_axis, out, hole, depth, mat["trim"])
    if frame:
        corner = at(u0, v0, 0)
        framed(mesh, corner, u_axis, v_axis, out, u1 - u0, v1 - v0, [], mat["trim"], border=0.03)


def drapes(mesh, origin, u_axis, v_axis, room, hole, mat):
    """Curtains inside a glazed hole, hung off the wall at origin (room: the way into the room): a panel drawn back to
    each side and a pelmet across the top, each seen from both sides (from the room and through the glass)."""
    u0, v0, u1, v1 = hole
    w = u1 - u0
    off = 0.025

    def at(u, v, d):
        return tuple(origin[i] + u_axis[i] * u + v_axis[i] * v + room[i] * d for i in range(3))

    back = tuple(-c for c in room)
    for a, b, c, d, lift in ((u0 - 0.05, v0 - 0.04, u0 + 0.28 * w, v1 + 0.02, off),
                             (u1 - 0.28 * w, v0 - 0.04, u1 + 0.05, v1 + 0.02, off),
                             (u0 - 0.06, v1 - 0.03, u1 + 0.06, v1 + 0.07, off + 0.01)):
        pts = [at(a, b, lift), at(c, b, lift), at(c, d, lift), at(a, d, lift)]
        uvs = [((u - u0) / DRAPE_TILE, -v / DRAPE_TILE) for u, v in ((a, b), (c, b), (c, d), (a, d))]
        mesh.face(pts, uvs, mat["drape"], room)
        mesh.face(pts, uvs, mat["drape"], back)


def wall_uv(p, a, b):
    """The room's cream panelling on a wall, a and b the indices of the two axes it runs along: vehiclegrunge256's clean
    band, as on the outside, barely dirtier towards the floor."""
    return (0.4704 - 0.1816 * p[a], 0.26 + 0.05 * (ROOF - p[b]) / (ROOF - IN_FLOOR))


def side_wall(mesh, mat, glazed=True):
    """The right wall (x = W) in horizontal strips round its window (none for the far LOD); the stripe's strip takes
    the stripe texture."""
    y0, y1, z0, z1 = SIDE_WINDOW
    levels = sorted({z for _, z in OUTLINE} | set(STRIPE) | ({z0, z1} if glazed else set()))
    for za, zb in zip(levels, levels[1:]):
        (r0, f0), (r1, f1) = span(za + 1e-6), span(zb - 1e-6)
        name, uv = skin(za, zb)
        bounds: list = [None, None]  # the strip's ends follow the outline; the window's sides are straight cuts
        if glazed and z0 <= za and zb <= z1:
            bounds[1:1] = [y0, y1]
        for left, right in zip(bounds[::2], bounds[1::2]):
            a0, a1 = (r0, r1) if left is None else (left, left)
            b0, b1 = (f0, f1) if right is None else (right, right)
            pts = [(W, a0, za), (W, b0, za), (W, b1, zb), (W, a1, zb)]
            mesh.face(pts, [uv(p[1], p[2]) for p in pts], mat[name], (1, 0, 0), "side")
    if glazed:
        pane(mesh, (W, 0.0, 0.0), (0, 1, 0), (0, 0, 1), (1, 0, 0), (y0, z0, y1, z1), WALL, mat)


def shell(mat, glazed=True):
    """The right half (x from 0 to W) of the shell: the side wall and the faces round the outline but the rear wall's,
    which has the door in it (rear_wall). Over the room the bed-side underside only runs over the ledge."""
    mesh = Mesh()
    side_wall(mesh, mat, glazed)
    for p, q, n in edges():
        if p[0] == q[0] == BACK:
            continue  # the rear wall
        x0 = 0.0
        if p[0] == q[0] == TAIL:
            x0 = WELL[0]  # the lower rear's front, beside the room
        elif p[1] == q[1] == FLOOR and n[1] < 0:
            x0 = WELL[0]  # the underside over the bed sides: the room is under the rest
        pts = [(x0, p[0], p[1]), (x0, q[0], q[1]), (W, q[0], q[1]), (W, p[0], p[1])]
        out = (0, n[0], n[1])
        mid = (p[1] + q[1]) / 2
        if abs(n[1]) > 0.8:  # roof or underside
            name = "roof" if n[1] > 0 else "under"
            if name == "under" and p[1] > FLOOR + 0.01:
                name = "paint"  # the bunk's underside, seen over the bonnet
            uvs = [(0.4704 - 0.1816 * x, 0.30 + 0.02 * y) for x, y, _ in pts]  # roof and underside: the clean band
        else:
            name, uv = skin(mid - 1e-4, mid + 1e-4)
            uvs = [uv(x, z) for x, _, z in pts]
        mesh.face(pts, uvs, mat[name], out, f"edge{name}")
    return mesh


def liner(mat):
    """The right half of the room's lining: the inner side wall round the window, the ledge over the bed side, the
    front wall, the floor and the ceiling."""
    mesh = Mesh()
    inner, top, front, back = W - WALL, ROOF - WALL, CAB - WALL, BACK + WALL
    ledge = WELL[0]
    wall, floor, ceiling = mat["wall"], mat["floor"], mat["ceiling"]
    y0, y1, z0, z1 = SIDE_WINDOW
    # the inner side wall, less its window and the ledge's corner
    holed(mesh, (inner, back, IN_FLOOR), (0, 1, 0), (0, 0, 1), (-1, 0, 0), front - back, top - IN_FLOOR,
          [(y0 - back, z0 - IN_FLOOR, y1 - back, z1 - IN_FLOOR), (TAIL - back, 0, front - back + 1, FLOOR - IN_FLOOR)],
          lambda u, v: (wall, lambda p: wall_uv(p, 1, 2)))
    # the ledge: its top, the face down into the room and its end facing the door
    holed(mesh, (ledge, TAIL, FLOOR), (1, 0, 0), (0, 1, 0), (0, 0, 1), inner - ledge, front - TAIL, [],
          lambda u, v: (floor, lambda p: (p[0] / FLOOR_TILE, p[1] / FLOOR_TILE)))
    holed(mesh, (ledge, TAIL, IN_FLOOR), (0, 1, 0), (0, 0, 1), (-1, 0, 0), front - TAIL, FLOOR - IN_FLOOR, [],
          lambda u, v: (wall, lambda p: wall_uv(p, 1, 2)))
    holed(mesh, (ledge, TAIL, IN_FLOOR), (1, 0, 0), (0, 0, 1), (0, -1, 0), inner - ledge, FLOOR - IN_FLOOR, [],
          lambda u, v: (wall, lambda p: wall_uv(p, 0, 2)))
    # the front wall, the floor (less the ledge) and the ceiling
    holed(mesh, (0, front, IN_FLOOR), (1, 0, 0), (0, 0, 1), (0, -1, 0), inner, top - IN_FLOOR,
          [(ledge, 0, inner + 1, FLOOR - IN_FLOOR)], lambda u, v: (wall, lambda p: wall_uv(p, 0, 2)))
    holed(mesh, (0, back, IN_FLOOR), (1, 0, 0), (0, 1, 0), (0, 0, 1), inner, front - back,
          [(ledge, TAIL - back, inner + 1, front - back + 1)],
          lambda u, v: (floor, lambda p: (p[0] / FLOOR_TILE, p[1] / FLOOR_TILE)))
    holed(mesh, (0, back, top), (1, 0, 0), (0, 1, 0), (0, 0, -1), inner, front - back, [],
          lambda u, v: (ceiling, lambda p: (0, 0)))
    drapes(mesh, (inner, 0, 0), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (y0, z0, y1, z1), mat)
    return mesh


def rear_wall(mat):
    """The whole rear wall, outside and in, with the doorway and the window cut in it."""
    mesh = Mesh()
    x0, x1, dz0, dz1 = DOOR
    wx0, wx1, wz0, wz1 = REAR_WINDOW
    top = ROOF - 0.06

    def outer(u, v):
        name, uv = skin(LOW + v - 1e-4, LOW + v + 1e-4)
        return mat[name], lambda p: uv(p[0], p[2])

    holed(mesh, (-W, BACK, LOW), (1, 0, 0), (0, 0, 1), (0, -1, 0), 2 * W, top - LOW,
          [(x0 + W, dz0 - LOW, x1 + W, dz1 - LOW), (wx0 + W, wz0 - LOW, wx1 + W, wz1 - LOW)], outer,
          cuts=((), [z - LOW for z in STRIPE]))
    inner = W - WALL
    holed(mesh, (-inner, BACK + WALL, IN_FLOOR), (1, 0, 0), (0, 0, 1), (0, 1, 0), 2 * inner, ROOF - WALL - IN_FLOOR,
          [(x0 + inner, 0, x1 + inner, dz1 - IN_FLOOR), (wx0 + inner, wz0 - IN_FLOOR, wx1 + inner, wz1 - IN_FLOOR)],
          lambda u, v: (mat["wall"], lambda p: wall_uv(p, 0, 2)))
    rear = ((1, 0, 0), (0, 0, 1), (0, -1, 0))
    reveal(mesh, (0, BACK, 0), *rear, (x0, dz0, x1, dz1), WALL, mat["trim"], bottom=mat["floor"])
    framed(mesh, (x0, BACK, dz0), *rear, x1 - x0, dz1 - dz0, [], mat["trim"], border=0.035, depth=0.015)
    pane(mesh, (0, BACK, 0), *rear, (wx0, wz0, wx1, wz1), WALL, mat)
    drapes(mesh, (0, BACK + WALL, 0), (1, 0, 0), (0, 0, 1), (0, 1, 0), (wx0, wz0, wx1, wz1), mat)
    return mesh


def door_leaf(mat):
    """The rear door's leaf in its frame: the hinge at the doorway's outer edge and floor, the leaf running to -x;
    painted outside, papered inside, its window glazed, a chrome handle on each face by the free edge."""
    mesh = Mesh()
    x0, x1, dz0, dz1 = DOOR
    w, h = x1 - x0 - 0.01, dz1 - dz0 - 0.01
    out_y, in_y = -0.012, WALL - 0.008
    wx0, wx1, wz0, wz1 = DOOR_WINDOW
    hole = (wx0 - x0, wz0 - dz0, wx1 - x0, wz1 - dz0)  # in the leaf's own metres from its free bottom corner
    origin = (-w - 0.005, out_y, 0.005)
    across, up = (1, 0, 0), (0, 0, 1)

    def painted(u, v):
        return mat["paint"], lambda p: paint_uv(p[0] + x1, p[2] + dz0)

    holed(mesh, origin, across, up, (0, -1, 0), w, h, [hole], painted)
    holed(mesh, (origin[0], in_y, origin[2]), across, up, (0, 1, 0), w, h, [hole],
          lambda u, v: (mat["wall"], lambda p: wall_uv(p, 0, 2)))
    leaf_edges(mesh, origin, w, h, in_y - out_y, mat["trim"])
    pane(mesh, origin, across, up, (0, -1, 0), hole, in_y - out_y, mat)
    hx = origin[0] + 0.07
    mesh.box((hx - 0.03, out_y - 0.04, 0.95), (hx + 0.03, out_y, 0.99), mat["trim"])
    mesh.box((hx - 0.03, in_y, 0.95), (hx + 0.03, in_y + 0.04, 0.99), mat["trim"])
    return mesh


def leaf_edges(mesh, origin, w, h, depth, material):
    """The four edges of the door leaf, facing out of it."""
    x0, y0, z0 = origin
    x1, y1, z1 = x0 + w, y0 + depth, z0 + h
    for pts, out in (([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], (0, 0, -1)),
                     ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1)),
                     ([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], (-1, 0, 0)),
                     ([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0))):
        mesh.face(pts, [(0, 0)] * 4, material, out)


def well(mat):
    """The part that sits in the bed between the arches, right half."""
    mesh = Mesh()
    x, bottom = WELL
    mesh.box((0.0, TAIL, bottom), (x, CAB - 0.02, FLOOR), mat["under"], skip=("-x", "+z", "-y"))
    return mesh


# ------------------------------------------------------------------------------------------------- the details


def panel(mesh, origin, u_axis, v_axis, out, w, h, material, uv=((0, 0), (1, 1))):
    """A rectangle from origin, w along u_axis and h along v_axis (unit vectors), textured top-left to bottom-right."""
    (u0, v0), (u1, v1) = uv
    o = origin
    pts = [
        o,
        tuple(o[i] + u_axis[i] * w for i in range(3)),
        tuple(o[i] + u_axis[i] * w + v_axis[i] * h for i in range(3)),
        tuple(o[i] + v_axis[i] * h for i in range(3)),
    ]
    mesh.face(pts, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], material, out)


def framed(mesh, origin, u_axis, v_axis, out, w, h, layers, trim, border=0.03, depth=0.012):
    """Rectangles a hair proud of a wall, layers of (material, uv rectangle, lift) from the wall out, inside a
    chrome frame standing `depth` off it."""
    def at(u, v, d):
        return tuple(origin[i] + u_axis[i] * u + v_axis[i] * v + out[i] * d for i in range(3))

    for material, uv, lift in layers:
        panel(mesh, at(0, 0, lift), u_axis, v_axis, out, w, h, material, uv)
    # the frame: four bars, each with its face and its two edges
    bars = [(-border, -border, w + border, 0), (-border, h, w + border, h + border),
            (-border, 0, 0, h), (w, 0, w + border, h)]
    for u0, v0, u1, v1 in bars:
        face = [at(u0, v0, depth), at(u1, v0, depth), at(u1, v1, depth), at(u0, v1, depth)]
        mesh.face(face, [(0, 0)] * 4, trim, out)
        for (ua, va), (ub, vb), side in (((u0, v0), (u1, v0), tuple(-c for c in v_axis)),
                                          ((u0, v1), (u1, v1), v_axis),
                                          ((u0, v0), (u0, v1), tuple(-c for c in u_axis)),
                                          ((u1, v0), (u1, v1), u_axis)):
            mesh.face([at(ua, va, 0), at(ub, vb, 0), at(ub, vb, depth), at(ua, va, depth)], [(0, 0)] * 4, trim, side)


def window(mesh, origin, u_axis, v_axis, out, w, h, mat, border=0.03):
    """A bunk window, where the room does not reach: its curtains drawn, in a chrome frame."""
    curtain = ((0, 0), (w / CURTAIN_TILE, h / CURTAIN_TILE))
    framed(mesh, origin, u_axis, v_axis, out, w, h, [(mat["curtain"], curtain, 0.004)], mat["trim"], border=border)


def vent(mesh, origin, u_axis, v_axis, out, w, h, mat):
    """A louvred vent: a black plate with painted slats across it."""
    framed(mesh, origin, u_axis, v_axis, out, w, h, [(mat["bumper"], ((0, 0), (1, 1)), 0.004)], mat["trim"],
           border=0.012, depth=0.008)
    for k in range(5):
        v = h * (k + 0.5) / 5
        lo = tuple(origin[i] + v_axis[i] * (v - 0.012) for i in range(3))
        hi = tuple(origin[i] + u_axis[i] * w + v_axis[i] * (v + 0.012) + out[i] * 0.012 for i in range(3))
        mesh.box(tuple(min(a, b) for a, b in zip(lo, hi)), tuple(max(a, b) for a, b in zip(lo, hi)), mat["paint"])


def side_details(mat):
    """Right side: the windows, the vent, the trim along the outline and the corner lamps (mirrored to the left)."""
    mesh = Mesh()
    out, along, up = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    window(mesh, (W, 0.12, 1.32), along, up, out, 0.42, 0.30, mat)  # the bunk's
    vent(mesh, (W, -0.80, 0.42), along, up, out, 0.17, 0.30, mat)
    mesh.box((W, -2.62, -0.12), (W + 0.025, -2.50, 0.00), mat["trim"])  # the water filler
    # J-trim round the side's outline, on the wall's edge
    for p, q, n in edges():
        a, b = (W - 0.03, p[0], p[1]), (W - 0.03, q[0], q[1])
        lift = (0, n[0] * 0.012, n[1] * 0.012)
        outer = [tuple(a[i] + lift[i] for i in range(3)), tuple(b[i] + lift[i] for i in range(3))]
        corner = [(W + 0.012, outer[0][1], outer[0][2]), (W + 0.012, outer[1][1], outer[1][2])]
        mesh.face([outer[0], outer[1], corner[1], corner[0]], [(0, 0)] * 4, mat["trim"], (0, n[0], n[1]))
        inner_a, inner_b = (W + 0.012, p[0] - n[0] * 0.035, p[1] - n[1] * 0.035), (W + 0.012, q[0] - n[0] * 0.035,
                                                                                    q[1] - n[1] * 0.035)
        mesh.face([corner[0], corner[1], inner_b, inner_a], [(0, 0)] * 4, mat["trim"], out)
        mesh.face([inner_a, inner_b, (W, inner_b[1], inner_b[2]), (W, inner_a[1], inner_a[2])], [(0, 0)] * 4,
                  mat["trim"], (0, -n[0], -n[1]))
    # clearance lamps: amber at the nose's top corner, red at the rear's
    mesh.box((W - 0.02, 0.80, ROOF - 0.07), (W + 0.025, 0.86, ROOF - 0.03), mat["amber"])
    mesh.box((W - 0.02, BACK + 0.04, ROOF - 0.07), (W + 0.025, BACK + 0.10, ROOF - 0.03), mat["red"])
    mesh.box((W - 0.07, BACK - 0.035, ROOF - 0.07), (W - 0.02, BACK - 0.005, ROOF - 0.03), mat["red"])
    return mesh


def front_and_back(mat):
    """The parts that are not mirror images: the nose window and lamps, the rear door and window, the roof hatch."""
    mesh = Mesh()
    # the nose window, high on the front face, under a visor
    (ya, za), (yb, zb) = NOSE
    length = math.hypot(yb - ya, zb - za)
    up = (0, (yb - ya) / length, (zb - za) / length)
    out = (0, up[2], -up[1])
    lo, hi = 0.40, 0.66
    window(mesh, (-0.42, ya + up[1] * lo, za + up[2] * lo), (1, 0, 0), up, out, 0.84, hi - lo, mat, border=0.035)
    top = (ya + up[1] * (hi + 0.045), za + up[2] * (hi + 0.045))
    a, b = (-0.47, top[0], top[1]), (0.47, top[0], top[1])
    c, d = (0.47, top[0] + 0.10, top[1] - 0.04), (-0.47, top[0] + 0.10, top[1] - 0.04)
    mesh.face([a, b, c, d], [(0, 0)] * 4, mat["trim"], (0, 0.4, 1))
    mesh.face([a, b, c, d], [(0, 0)] * 4, mat["under"], (0, -0.4, -1))
    for x in (-0.44, -0.22, 0.0, 0.22, 0.44):  # amber lamps along the nose's brow
        mesh.box((x - 0.03, 0.935, ROOF - 0.065), (x + 0.03, 0.975, ROOF - 0.035), mat["amber"])
    # the rear (rear_wall has the doorway and the window): red lamps along the top
    for x in (-0.14, 0.0, 0.14):
        mesh.box((x - 0.025, BACK - 0.03, ROOF - 0.075), (x + 0.025, BACK - 0.005, ROOF - 0.035), mat["red"])
    # the step bumper under the rear wall, its tail lamps at the ends (tail_l / tail_r: the truck's own lamp materials),
    # and a step hung under it at the door
    mesh.box((-1.00, BACK - 0.14, LOW - 0.13), (1.00, BACK + 0.10, LOW - 0.02), mat["bumper"])
    mesh.box((-1.00, BACK - 0.16, LOW - 0.12), (-0.84, BACK - 0.13, LOW - 0.03), mat["tail_l"])
    mesh.box((0.84, BACK - 0.16, LOW - 0.12), (1.00, BACK - 0.13, LOW - 0.03), mat["tail_r"])
    sx0, sx1 = DOOR[0] + 0.05, DOOR[1] - 0.05
    mesh.box((sx0, STEP[0], STEP[2] - 0.03), (sx1, STEP[1], STEP[2]), mat["trim"])  # the tread
    for x in (sx0, sx1 - 0.025):  # its hangers, plates from the tread's back half up to the bumper's underside
        mesh.box((x, BACK - 0.13, STEP[2] - 0.03), (x + 0.025, STEP[1], LOW - 0.13), mat["bumper"])
    # a roof hatch, a vent stack and the bunk's roof vent
    mesh.box((-0.25, -1.95, ROOF), (0.25, -1.45, ROOF + 0.025), mat["trim"])
    mesh.box((-0.22, -1.92, ROOF + 0.025), (0.22, -1.48, ROOF + 0.09), mat["roof"])
    mesh.box((0.55, -2.55, ROOF), (0.62, -2.48, ROOF + 0.07), mat["trim"])
    mesh.box((-0.16, 0.20, ROOF), (0.16, 0.48, ROOF + 0.05), mat["roof"])
    return mesh


def camper(mat):
    half = shell(mat)
    half.extend(well(mat))
    half.extend(liner(mat))
    half.extend(side_details(mat))
    whole = Mesh()
    whole.extend(half)
    whole.extend(half.mirrored())
    whole.extend(rear_wall(mat))
    whole.extend(front_and_back(mat))
    return whole


def outline_lod(mat):
    """The camper for the far LOD: the shell only, its walls whole."""
    half = shell(mat, glazed=False)
    whole = Mesh()
    whole.extend(half)
    whole.extend(half.mirrored())
    pts = [(-W, BACK, LOW), (W, BACK, LOW), (W, BACK, ROOF - 0.06), (-W, BACK, ROOF - 0.06)]
    whole.face(pts, [(0, 0)] * 4, mat["paint"], (0, -1, 0))
    return whole


def collision_boxes():
    """The camper's collision, (min, max) boxes: hollow, the room open to the doorway (the door leaf has none: the
    client hangs a blocker in the doorway while it is shut), the bunk solid, the ledges and what is under the floor
    solid to the bottom of the truck's own sides."""
    x0, x1, _, dz1 = DOOR
    inner, ledge = W - WALL, WELL[0]
    return [
        ((-W, CAB - WALL, BUNK), (W, 0.98, ROOF)),  # the bunk
        ((-W, BACK, ROOF - WALL), (W, CAB, ROOF)),  # the roof
        ((inner, BACK, LOW), (W, CAB, ROOF)), ((-W, BACK, LOW), (-inner, CAB, ROOF)),  # the sides
        ((ledge, TAIL, -0.60), (inner, CAB, FLOOR)), ((-inner, TAIL, -0.60), (-ledge, CAB, FLOOR)),  # the ledges
        ((-W, CAB - WALL, -0.60), (W, CAB, BUNK)),  # the front wall, behind the cab
        ((-ledge, TAIL, -0.60), (ledge, CAB, IN_FLOOR)),  # under the floor, in the bed
        ((-inner, BACK, LOW), (inner, TAIL, IN_FLOOR)),  # under the floor, behind the bed
        ((-W, BACK, LOW), (x0, BACK + WALL, ROOF)), ((x1, BACK, LOW), (W, BACK + WALL, ROOF)),  # the rear wall
        ((x0, BACK, dz1), (x1, BACK + WALL, ROOF)),  # over the doorway
        ((-1.00, BACK - 0.14, LOW - 0.13), (1.00, BACK + 0.10, LOW - 0.02)),  # the step bumper
        ((DOOR[0] + 0.05, STEP[0], STEP[2] - 0.03), (DOOR[1] - 0.05, STEP[1], STEP[2])),  # the step under it
    ]


# ------------------------------------------------------------------------------------------------- DFF and TXD


def append(dff, geo, mesh, flip):
    base = len(geo.vertices)
    for p, uv, n in zip(mesh.verts, mesh.uvs, mesh.normals()):
        geo.vertices.append(dff.Vector(*p))
        geo.normals.append(dff.Vector(*((-n[0], -n[1], -n[2]) if flip else n)))
        for layer in geo.uv_layers:
            layer.append(dff.TexCoords(*uv))
    for a, b, c, material in mesh.tris:
        if flip:
            b, c = c, b
        geo.triangles.append(dff.Triangle(base + b, base + a, material, base + c))


def winding_flipped(geo):
    """Whether this file's triangles run the other way round from Mesh's (a, b, c with the normal by the right hand)."""
    score = 0.0
    for t in geo.triangles[:400]:
        pa, pb, pc = geo.vertices[t.a], geo.vertices[t.b], geo.vertices[t.c]
        n = cross((pb.x - pa.x, pb.y - pa.y, pb.z - pa.z), (pc.x - pa.x, pc.y - pa.y, pc.z - pa.z))
        vn = geo.normals[t.a]
        score += n[0] * vn.x + n[1] * vn.y + n[2] * vn.z
    return score < 0


def materials(dff, geo, matte, shiny, paint, glass):
    """Adds the camper's materials to a geometry; returns name -> index. `paint` and `glass` are the truck's own body
    paint and window materials: the camper is painted and glazed the way the truck is."""
    out = {}

    def add(name, like, rgb, texture=None, alpha=255, ambient=None):
        m = copy.deepcopy(like)
        m.color = dff.RGBA(*rgb, alpha)
        if ambient is not None:
            m.surface_properties = m.surface_properties._replace(ambient=ambient)
        if texture:
            tex = copy.deepcopy(like.textures[0])
            tex.name = texture
            m.textures, m.is_textured = [tex], 1
        else:
            m.textures, m.is_textured = [], 0
        out[name] = len(geo.materials)
        geo.materials.append(m)

    add("paint", paint, CREAM, "vehiclegrunge256")
    add("stripe", paint, (255, 255, 255), "journey92stripe32")
    add("curtain", matte, CURTAIN, "journey92wall32")
    add("wall", matte, PANEL, "vehiclegrunge256", ambient=ROOM_AMBIENT)
    add("floor", matte, (255, 255, 255), "journey92floor32", ambient=ROOM_AMBIENT)
    add("ceiling", matte, CEILING, ambient=ROOM_AMBIENT)
    add("drape", matte, (255, 255, 255), "journey92upholstery32", ambient=ROOM_AMBIENT)
    add("trim", shiny, TRIM, GAME_TEXTURES["trim"][0])
    add("bumper", shiny, (255, 255, 255), GAME_TEXTURES["bumper"][0])
    add("roof", paint, ROOFC, "vehiclegrunge256")
    add("under", matte, UNDER, GAME_TEXTURES["under"][0])
    add("amber", shiny, AMBER, GAME_TEXTURES["amber"][0])
    add("red", shiny, RED, GAME_TEXTURES["red"][0])
    add("glass", glass, (255, 255, 255), glass.textures[0].name, GLASS_ALPHA)
    return out


def tail_lamps(geo):
    """The chassis's two rear lamp materials (the colours GTA lights with the brakes), as tail_l and tail_r."""
    out = {}
    for i, m in enumerate(geo.materials):
        if (m.color.r, m.color.g, m.color.b) in ((185, 255, 0), (255, 60, 0)):
            xs = [geo.vertices[k].x for t in geo.triangles if t.material == i for k in (t.a, t.b, t.c)]
            out["tail_l" if sum(xs) < 0 else "tail_r"] = i
    assert set(out) == {"tail_l", "tail_r"}, out
    return out


def borrowed_uvs(geo, mesh, pairs):
    """Gives the faces of each camper material the UV of the middle of what the truck draws with its own material:
    (camper material, truck material) pairs, the tail lamps on vehiclelights128 and the glass on vehiclegeneric256."""
    for i, source in pairs:
        uvs = [geo.uv_layers[0][k] for t in geo.triangles if t.material == source for k in (t.a, t.b, t.c)]
        centre = (sum(uv.u for uv in uvs) / len(uvs), sum(uv.v for uv in uvs) / len(uvs))
        for a, b, c, m in mesh.tris:
            if m == i:
                for k in (a, b, c):
                    mesh.uvs[k] = centre


def map_game_textures(mesh, mat):
    """Stretches every face of a game-textured material over its rectangle: across the face along its widest
    horizontal axis, top to bottom along z (or along the other axis on a flat face)."""
    rects = {mat[name]: rect for name, (_, rect) in GAME_TEXTURES.items()}
    for ids, m in mesh.faces:
        rect = rects.get(m)
        if not rect:
            continue
        pts = [mesh.verts[i] for i in ids]
        n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
        axes = sorted(range(3), key=lambda k: abs(n[k]))[:2]  # the two axes the face spreads along
        across = next((k for k in axes if k != 2), axes[0])
        down = next(k for k in axes if k != across)
        lo = [min(p[k] for p in pts) for k in range(3)]
        hi = [max(p[k] for p in pts) for k in range(3)]
        left, top, right, bottom = rect
        for i, p in zip(ids, pts):
            a = (p[across] - lo[across]) / ((hi[across] - lo[across]) or 1)
            b = (p[down] - lo[down]) / ((hi[down] - lo[down]) or 1)
            mesh.uvs[i] = (left + a * (right - left), bottom + b * (top - bottom))


def drop_frames(clump, doomed):
    keep = [i for i, f in enumerate(clump.frame_list) if f.name not in doomed]
    frame_at = {old: new for new, old in enumerate(keep)}
    atomics = [a for a in clump.atomic_list if a.frame in frame_at]
    geos = sorted({a.geometry for a in atomics})
    geo_at = {old: new for new, old in enumerate(geos)}
    clump.frame_list = [clump.frame_list[i] for i in keep]
    for f in clump.frame_list:
        f.parent = frame_at.get(f.parent, -1)
    clump.geometry_list = [clump.geometry_list[i] for i in geos]
    for a in atomics:
        a.frame, a.geometry = frame_at[a.frame], geo_at[a.geometry]
    clump.atomic_list = atomics


def build_txd(img_path, index, read_img_entry):
    from tools.extract_samp_models import merge_txd, trim_txd, txd_natives

    journey = trim_txd(read_img_entry(img_path, index["journey.txd"]), set(JOURNEY_TEXTURES))
    assert len(txd_natives(journey)[2]) == len(JOURNEY_TEXTURES)
    return merge_txd([journey, read_img_entry(img_path, index["bobcat.txd"])])


def write_blocker(dff, col, camper_dff, template, surface):
    """The door leaf as an object of its own, files/bobcat_camper_door.dff and .col: a vehicle's door has no collision,
    so the client hangs this one, unseen, in the doorway while the door is shut. Its origin is the hinge."""
    model = dff.dff()
    model.load_file(str(camper_dff))
    clump = model.clumps[0]
    drop_frames(clump, {f.name for f in clump.frame_list if f.name != "door_rr_ok"})
    clump.frame_list[0].position = dff.Vector(0, 0, 0)
    clump.collisions = []
    for geo in clump.geometry_list:
        geo.extensions.pop("mat_split", None)
    model.write_file(str(FILES / "bobcat_camper_door.dff"), model.rw_version)
    x0, x1, z0, z1 = DOOR
    lo, hi = (-(x1 - x0), -0.012, 0.0), (0.0, WALL, z1 - z0)
    shape = copy.deepcopy(template)
    shape.model_name, shape.model_id = "bobcat_camper_door", 0
    shape.spheres, shape.mesh_verts, shape.mesh_faces, shape.face_groups, shape.lines = [], [], [], [], []
    shape.shadow_verts, shape.shadow_faces = [], []
    shape.boxes = [col.TBox(lo, hi, surface)]
    centre = tuple((a + b) / 2 for a, b in zip(lo, hi))
    reach = math.sqrt(sum((b - a) ** 2 for a, b in zip(lo, hi))) / 2
    shape.bounds = col.TBounds(reach, centre, lo, hi) if shape.bounds._fields[0] == "radius" else col.TBounds(
        lo, hi, centre, reach)
    (FILES / "bobcat_camper_door.col").write_bytes(col.coll(shape).write_memory())


def build(gta: Path, dragonff: Path) -> None:
    sys.path[:0] = [str(dragonff)]
    from gtaLib import col, dff

    from tools.extract_samp_models import read_img_entry, read_img_index

    img = gta / "models" / "gta3.img"
    index = read_img_index(img)
    model = dff.dff()
    model.load_memory(read_img_entry(img, index["bobcat.dff"]))
    clump = model.clumps[0]
    # no damaged panels, no tailgate (the camper's lower rear stands where it was) and no extras (the bed's: in the room)
    drop_frames(clump, {f.name for f in clump.frame_list
                        if f.name and (f.name.endswith("_dam") or f.name in ("boot_ok", "extra1", "extra2"))})
    for geo in clump.geometry_list:
        geo.extensions.pop("mat_split", None)
    frames = {f.name: i for i, f in enumerate(clump.frame_list)}

    def geometry_of(name):
        return clump.geometry_list[next(a.geometry for a in clump.atomic_list if a.frame == frames[name])]

    chassis = geometry_of("chassis")
    glass = next(i for i, m in enumerate(chassis.materials)
                 if m.textures and m.textures[0].name == "vehiclegeneric256" and m.color.a < 255)
    paint = next(i for i, m in enumerate(chassis.materials) if (m.color.r, m.color.g, m.color.b) == (60, 255, 0))
    mat = materials(dff, chassis, chassis.materials[3], chassis.materials[12], chassis.materials[paint],
                    chassis.materials[glass])
    mat.update(tail_lamps(chassis))
    flip = winding_flipped(chassis)
    body = camper(mat)
    map_game_textures(body, mat)
    borrowed_uvs(chassis, body, [(mat["tail_l"], mat["tail_l"]), (mat["tail_r"], mat["tail_r"]), (mat["glass"], glass)])
    append(dff, chassis, body, flip)
    # the tail lights' dummy (where GTA draws their glow) moves to the step bumper's lamps
    lights = clump.frame_list[frames["taillights"]]
    lights.position = dff.Vector(0.92, BACK - 0.16, LOW - 0.075)
    radius = max(math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) for v in chassis.vertices)
    chassis.bounding_sphere = dff.Sphere(0, 0, 0, radius)

    # the far LOD sits 0.2 below the chassis (its frame's offset)
    vlo = geometry_of("chassis_vlo")
    plain = vlo.materials[1]
    lod = {}
    for name, rgb in (("paint", CREAM), ("stripe", (150, 100, 60)), ("roof", ROOFC), ("under", (40, 40, 42))):
        m = copy.deepcopy(plain)
        m.color = dff.RGBA(*rgb, 255)
        lod[name] = len(vlo.materials)
        vlo.materials.append(m)
    offset = -clump.frame_list[frames["chassis_vlo"]].position.z
    append(dff, vlo, outline_lod(lod).shifted(offset), winding_flipped(vlo))
    radius = max(math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) for v in vlo.vertices)
    vlo.bounding_sphere = dff.Sphere(0, 0, 0, radius)

    # the rear door: the truck's rear-right door (door_rr_dummy, its leaf door_rr_ok), hinged at the doorway's outer
    # edge; the leaf is its own geometry with the chassis's materials
    hinge = dff.Vector(DOOR[1], BACK, DOOR[2])
    dummy = copy.deepcopy(clump.frame_list[frames["door_rf_dummy"]])
    dummy.name, dummy.position, dummy.parent = "door_rr_dummy", hinge, frames["chassis_dummy"]
    leaf_frame = copy.deepcopy(clump.frame_list[frames["door_rf_ok"]])
    leaf_frame.name, leaf_frame.parent = "door_rr_ok", len(clump.frame_list)
    clump.frame_list += [dummy, leaf_frame]
    leaf_geo = copy.deepcopy(geometry_of("door_rf_ok"))
    leaf_geo.extensions = {}
    leaf_geo.vertices, leaf_geo.normals, leaf_geo.triangles, leaf_geo.prelit_colors = [], [], [], []
    leaf_geo.uv_layers = [[] for _ in leaf_geo.uv_layers]
    leaf_geo.materials = copy.deepcopy(chassis.materials)
    leaf = door_leaf(mat)
    map_game_textures(leaf, mat)
    borrowed_uvs(chassis, leaf, [(mat["glass"], glass)])
    append(dff, leaf_geo, leaf, flip)
    radius = max(math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) for v in leaf_geo.vertices)
    leaf_geo.bounding_sphere = dff.Sphere(0, 0, 0, radius)
    atomic = copy.deepcopy(next(a for a in clump.atomic_list if a.frame == frames["door_rf_ok"]))
    atomic.frame, atomic.geometry = len(clump.frame_list) - 1, len(clump.geometry_list)
    clump.geometry_list.append(leaf_geo)
    clump.atomic_list.append(atomic)

    # collision: the stock model less the bed's spheres (the room is there now) plus the camper's hollow shell
    shapes = col.coll()
    shapes.load_memory(clump.collisions[0].data)
    body = shapes.models[0]
    body.spheres = [sp for sp in body.spheres if sp.center[1] > CAB]
    surface = body.spheres[0].surface
    for lo, hi in collision_boxes():
        body.boxes.append(col.TBox(lo, hi, surface))
    lo, hi = body.bounds.min, body.bounds.max
    lo = (min(lo[0], -W), min(lo[1], STEP[0]), lo[2])
    hi = (max(hi[0], W), hi[1], max(hi[2], ROOF + 0.09))
    centre = tuple((a + b) / 2 for a, b in zip(lo, hi))
    reach = math.sqrt(sum((b - a) ** 2 for a, b in zip(lo, hi))) / 2
    body.bounds = col.TBounds(reach, centre, lo, hi) if body.bounds._fields[0] == "radius" else col.TBounds(
        lo, hi, centre, reach)
    col.Sections.init_sections(body.version)
    clump.collisions = [dff.ExtensionColl(clump.collisions[0].ext_type, col.coll(body).write_memory())]

    FILES.mkdir(parents=True, exist_ok=True)
    out = FILES / "bobcat_camper.dff"
    model.write_file(str(out), model.rw_version)
    txd = build_txd(img, index, read_img_entry)
    (FILES / "bobcat_camper.txd").write_bytes(txd)
    write_blocker(dff, col, out, body, surface)

    check = dff.dff()
    check.load_file(str(out))
    names = [f.name for f in check.clumps[0].frame_list]
    assert not [n for n in names if n and (n.endswith("_dam") or len(n) > 23)], names
    assert "door_rr_dummy" in names and "door_rr_ok" in names, names
    print(f"{out.relative_to(ROOT)}: {out.stat().st_size} bytes, chassis {len(chassis.vertices)} vertices / "
          f"{len(chassis.triangles)} triangles; bobcat_camper.txd {len(txd)} bytes")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    ap.add_argument("--gta", type=Path, default=Path("D:/Games/gtasa"), help="GTA:SA folder")
    ap.add_argument("--dragonff", type=Path, default=Path("C:/dev/gta/sa/tools/gta-scout/references/DragonFF"),
                    help="a DragonFF checkout (its gtaLib reads and writes the DFF)")
    args = ap.parse_args()
    if not (args.gta / "models" / "gta3.img").is_file():
        sys.exit("build_bobcat_camper: no GTA:SA models/gta3.img (pass --gta)")
    build(args.gta, args.dragonff)


if __name__ == "__main__":
    main()
