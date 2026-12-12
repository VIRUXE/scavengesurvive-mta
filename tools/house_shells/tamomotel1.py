"""tamomotel1 (model 7596): the Redsands East motel, Las Venturas. Three blocks of rooms round a paved courtyard in a
U open to the east: the west block along y, the south and north blocks along x. Each block is 4.2 m deep with
painted doors and windows on both faces (vgnacmotel2_256: a two-light window and a door, mirrored bay by bay so the
doors stand in pairs); the courtyard faces have an open gallery on every upper floor, the street faces a gallery
over a blind plinth. Floors 2.77 m apart: the ground at -4.45, the first floor at -1.68 (the west and north blocks
and all of the south one), the second at 1.10 over the west block's southern half and the south block's western
two thirds.

    blender -b --python tools/house_shells/tamomotel1.py [-- --no-render] [view ...]

Run tools/house_shells/prep_tamomotel.py first. Every door painted on either face of a block becomes a doorway with
a room behind it: each block is cut into rooms running its whole depth, the partitions at the courtyard's bays (where
its paired doors meet) moved clear of the street side's doors and windows, which keep a rhythm of their own; a room
of a street-side bay is reached from both galleries. The west block owns the corner squares. The doors and windows
are found from the skin's UVs (where the painted door and window of the texture land), not listed by hand. Every
window is glazed; the courtyard's are curtained, the street side's left bare (with them too the model passes the
65535 vertices a geometry can index: RpTriangle's indices are 16-bit). Every leaf hangs on its left, seen from
outside (Shell's hinge="right" puts it there), its painted knob at the free edge on both faces: the painted pairs
are mirrored, the leaf (one model for all) is not. Every doorway is cut to one size, the leaf's.

Vanilla had no way up but climbing. Two concrete stairs stand in the courtyard against the west and south galleries,
ground to a landing in a gap of the first floor's rail, on to a landing in the second floor's: the first floor's
galleries join round the north block's east end and the second floor's across the roof of the two-storey half, so
every room is reached on foot. The COL's solid blocks are replaced by the rooms' slabs and walls and solid fill
where no room is; the galleries, rails (split at the landings), roofs and parapets keep their vanilla boxes. Writes
house_shell/files/tamomotel1.dff/.col and tamomotel1_door.dff/.col, build/tamomotel1.json and
build/tamomotel1_doors.json (every leaf's hinge and heading).
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import barycentric_transform, intersect_point_tri_2d

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "trailer_shells"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
from bighus import BED_FLOOR, BED_WALL, CEILING, LIVING_WALL, drop_cols, stretch_walls  # noqa: E402

common.CURTAINS["tamomotel1"] = "ah_curtains1"
PLASTER = "residence03_128"  # the reveals, sills and the leaf's edges: the motel's white render
common.TRIM = PLASTER
common.SCALE[PLASTER] = 2.0
from common import BUILD, args  # noqa: E402

SKIN = "vgnacmotel2_256"
WALL = 0.2
BAY = 4.0
# per floor: the floor line, the room's floor and ceiling (under the slab of the floor above or the roof)
FLOORS = ((-4.45, -4.42, -1.87), (-1.68, -1.65, 0.90), (1.10, 1.13, 3.67))
SLAB_TOP = (-1.68, 1.10, 3.87)  # top of what lies over each floor's rooms
# the painted door and window in the texture: u across, v down from the top (image rows)
DOOR_UV = (0.705, 0.941, 0.152, 0.967)
WINDOW_UV = (0.098, 0.525, 0.172, 0.637)
MULLION = [("v", 0.5, 0.05)]
DOOR_W, DOOR_H = 0.95, 2.23  # every doorway: width, and height over the room's floor (most painted doors' own)

# the blocks: courtyard face (axis, side, depth), street face depth, the stretch of the block along its faces (the
# west block owns both corner squares), the partitions the bays would have (where the courtyard's paired doors meet),
# and which floors each stretch has: [(a0, a1, floors)]
BLOCKS = {
    "west": ("x", 1, -18.84, -23.03, (-22.48, 22.49), [-20.0 + 4 * i for i in range(11)], [(-22.48, 0.0, (0, 1, 2)), (0.0, 22.49, (0, 1))]),
    "south": ("y", 1, -18.28, -22.48, (-18.84, 15.45), [-16.55 + 4 * i for i in range(9)], [(-18.84, 3.45, (0, 1, 2)), (3.45, 15.45, (0, 1))]),
    "north": ("y", -1, 18.29, 22.49, (-18.84, 15.45), [-16.55 + 4 * i for i in range(9)], [(-18.84, 15.45, (0, 1))]),
}
FIXED = {"west": (0.0,), "south": (3.45,), "north": ()}  # partitions that stay where they are: a floor ends there
CLEAR = WALL / 2 + 0.03  # a partition keeps this far from a door's or window's edge

# the stairs: concrete flights in the courtyard against the gallery fronts, ground to first floor, a landing through
# a gap in the first floor's rail, on to the second floor and a landing through its rail. Each: the axis across the
# gallery front, the rail's courtyard face, the flight's width out into the courtyard, where its first tread starts
# along the front and which way it climbs
STAIRS = (
    ("x", -16.55, 1.5, -1.0, -1),  # west: along y beside the west gallery, climbing south
    ("y", -16.0, 1.5, 8.0, -1),  # south: along x beside the south gallery, climbing west
)
RAIL = 0.25  # the galleries' rail (residence03_128), between the gallery's edge and the stair
GALLERY = ((-1.79, -0.28), (0.98, 2.5))  # z of the first and second floors' rails (slab under to rail top)
LEVELS = (-4.45, -1.68, 1.10)  # the courtyard, the first floor's gallery, the second floor's
RISERS, TREAD, LANDING = 16, 0.28, 1.5
STEP, TREAD_TEX, METAL = "concrete_64hv", "step_64hv", "cj_galvanised"  # sides and landings, treads, rails
NOSING = 0.55  # step_64HV: the worn tread above this v (from the bottom), the stained riser under it


class Motel(common.Shell):
    def _room_of(self, o):
        """The room behind opening `o`: the one on its floor (the floors share their walls' planes)."""
        for r in self.rooms:
            walls, span = (r[0:2], r[2:4]) if o.axis == "x" else (r[2:4], r[0:2])
            if any(abs(w - o.inner) < 0.02 for w in walls) and o.u0 < span[1] and o.u1 > span[0] and r[4] - 0.01 <= o.z0 and o.z1 <= r[5] + 0.01:
                return r
        return None

    def room_cols(self, room, wall=0.12, roof=None, open_sides=()):
        """Shell.room_cols opens its walls at every door on the wall's plane: here a plane carries a block's twenty
        doors over three floors, so only this room's own doors count."""
        every = self.openings
        x0, x1, y0, y1, z0, z1 = room
        self.openings = [o for o in every if (o.u0 < (y1 if o.axis == "x" else x1) and o.u1 > (y0 if o.axis == "x" else x0)) and z0 - 0.01 <= o.z0 <= z1]
        super().room_cols(room, wall, roof, open_sides)
        self.openings = every

    def _curtains(self):
        """Curtains at the courtyard windows only: with the street side's too the model passes the 65535 vertices a
        geometry holds (every pleat is its own faces), so those stay bare glass."""
        every = self.openings
        self.openings = [o for o in every if not getattr(o, "bare", False)]
        super()._curtains()
        self.openings = every

    def build_leaf(self):
        """Shell.build_leaf reads the texture the same way round from both faces, so the painted knob, at the free
        edge outside, came out on the hinge edge of the room face (local +Y here, for every door): that face's u is
        turned round to put the knob at the free edge from both sides."""
        leaf = super().build_leaf()
        if leaf is None:
            return None
        (ua, _va), (ub, _vb) = next(o.door for o in self.openings if o.door)["uv"]
        mesh = leaf.data
        layer = mesh.uv_layers[0]
        for p in mesh.polygons:
            if p.material_index == 0 and p.normal.y > 0.5:
                for li in p.loop_indices:
                    layer.data[li].uv.x = ua + ub - layer.data[li].uv.x
        mesh.update()
        return leaf

    def cut(self, o, back=0.02, front=0.25):
        """The skin is long triangles spanning several bays: every skin face reaching into the hole is split at its
        edges first (Shell.cut only splits faces centred near it)."""
        n, a = common._axes(o.axis)
        skin = sum(o.outer.values()) / 4
        box = {a: (o.u0, o.u1), 2: (o.z0, o.z1)}
        for co, no in ((o.u0, a), (o.u1, a), (o.z0, 2), (o.z1, 2)):
            faces = []
            for f in self.bm.faces:
                if abs(f.calc_center_median()[n] - skin) > 0.05 or abs(f.normal[n]) < 0.9:
                    continue
                lo = {i: min(v.co[i] for v in f.verts) for i in (a, 2)}
                hi = {i: max(v.co[i] for v in f.verts) for i in (a, 2)}
                if lo[no] < co - 1e-4 and hi[no] > co + 1e-4 and all(lo[i] < box[i][1] and hi[i] > box[i][0] for i in (a, 2)):
                    faces.append(f)
            if faces:
                geom = list({v for f in faces for v in f.verts}) + list({e for f in faces for e in f.edges}) + faces
                pn, pc = [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]
                pn[no], pc[no] = 1.0, co
                bmesh.ops.bisect_plane(self.bm, geom=geom, plane_co=pc, plane_no=pn, dist=1e-4)
        return super().cut(o, back, front)


def painted(s, axis, side, depth, rect):
    """Every painted `rect` (u0, u1, v0, v1 of the texture, v down from the top) on the skin of the wall facing
    (axis, side) at `depth`: [(a0, a1, z0, z1)] in model space, found by carrying its corners through the faces' UVs."""
    n, a = common._axes(axis)
    mi = s.mat(SKIN)
    u0, u1, v0, v1 = rect
    hits = {}
    for f in s.bm.faces:
        f.normal_update()
        if f.material_index != mi or abs(f.calc_center_median()[n] - depth) > 0.03 or f.normal[n] * side < 0.9:
            continue
        loops = f.loops
        for i in range(1, len(loops) - 1):
            tri = (loops[0], loops[i], loops[i + 1])
            uvs = [Vector(lp[s.uv].uv).to_3d() for lp in tri]
            lo_u, hi_u = int(min(v.x for v in uvs)) - 1, int(max(v.x for v in uvs)) + 1
            lo_v, hi_v = int(min(v.y for v in uvs)) - 1, int(max(v.y for v in uvs)) + 1
            for cu in (u0, u1):
                for cv in (v0, v1):
                    for ou in range(lo_u, hi_u + 1):
                        for ov in range(lo_v, hi_v + 1):
                            q = Vector((cu + ou, 1.0 - cv + ov, 0.0))
                            if intersect_point_tri_2d(q.to_2d(), *[v.to_2d() for v in uvs]):
                                co = barycentric_transform(q, *uvs, *[lp.vert.co for lp in tri])
                                hits[(round(co[a], 2), round(co.z, 2))] = (cu, cv)
    # pair the corners up: every corner on the rectangle's u0 edge with the nearest one on its u1 edge in the same
    # row, about the rectangle's width away (the texture spans a bay of about 4 m, a little more or less here and
    # there: the street faces' upper bays are mapped wider)
    width = (u1 - u0) * 4.0
    out = []
    bottoms = sorted({z for (_a, z), (_cu, cv) in hits.items() if cv == v1})
    for zb in bottoms:
        left = sorted({ua for (ua, z), (cu, cv) in hits.items() if z == zb and cu == u0})
        right = sorted({ua for (ua, z), (cu, cv) in hits.items() if z == zb and cu == u1})
        tops = [z for (_ua, z), (_cu, cv) in hits.items() if cv == v0 and 1.0 < z - zb < 3.0]
        zt = min(tops, key=lambda z: abs(z - zb - (v1 - v0) * 2.77)) if tops else None
        used = set()
        for ul in left:
            cand = [ur for ur in right if ur not in used and 0.65 * width < abs(ur - ul) < 1.35 * width]
            if not cand or zt is None:
                continue
            ur = min(cand, key=lambda ur: abs(abs(ur - ul) - width))
            used.add(ur)
            out.append((min(ul, ur), max(ul, ur), zb, zt))
    return out


s = Motel("tamomotel1")


def floor_of(z):
    return min(range(3), key=lambda i: abs(z - FLOORS[i][0]))


# ---- what is painted on both faces of every block, found before anything is cut ---------------------------------
# every opening: (kind, axis, outward side, inner face depth, a0, a1, painted bottom, painted top, floor)
holes = []
for key, (axis, side, front, back, _ext, _parts, _spans) in BLOCKS.items():
    for face, depth, out in (("front", front, side), ("back", back, -side)):
        for kind, rect in (("door", DOOR_UV), ("window", WINDOW_UV)):
            got = painted(s, axis, out, depth, rect)
            if kind == "door":
                # one leaf hangs in every doorway, but the painted doors measure 0.89..1.01 m (the street faces'
                # bays are mapped wider): every doorway is cut DOOR_W wide about its painted door's centre, so the
                # leaf fills each one (cut to its own paint, a wide one showed 7 cm of daylight past the leaf)
                got = [((a0 + a1 - DOOR_W) / 2, (a0 + a1 + DOOR_W) / 2, zb, zt) for a0, a1, zb, zt in got]
            holes += [(kind, axis, out, depth - out * WALL, a0, a1, zb, zt, floor_of(zb)) for a0, a1, zb, zt in got]
            print(f"tamomotel1: {key} {face}: {len(got)} {kind}s")


def partitions(key):
    """Where block `key`'s partitions stand: at the bays' lines, each moved clear of every door and window on either
    face (the street side's doors keep a rhythm of their own), the block's ends first and last."""
    axis, _side, front, back, ext, parts, _spans = BLOCKS[key]
    d0, d1 = min(front, back), max(front, back)
    mine = [(a0, a1) for _k, ax, _o, inner, a0, a1, _zb, _zt, _f in holes if ax == axis and d0 - 0.01 <= inner <= d1 + 0.01]

    def clear(p):
        return all(p < a0 - CLEAR or p > a1 + CLEAR for a0, a1 in mine)

    out = []
    for p in parts:
        if not ext[0] + 0.5 < p < ext[1] - 0.5:
            continue
        if p in FIXED[key] or clear(p):
            if not clear(p):
                print(f"tamomotel1: {key}: partition {p} cuts an opening")
            out.append(p)
            continue
        moved = next((p + sgn * d / 100 for d in range(1, 151) for sgn in (-1, 1) if clear(p + sgn * d / 100)), None)
        if moved is not None:
            out.append(round(moved, 3))
    return [ext[0]] + sorted(set(out)) + [ext[1]]


def span(axis, d0, d1, a0, a1):
    d0, d1 = min(d0, d1), max(d0, d1)
    return (d0, d1, a0, a1) if axis == "x" else (a0, a1, d0, d1)


def inside(h, box):
    """Opening `h` lies in a wall of plan box `box` (x0, x1, y0, y1) and along it."""
    _k, axis, _o, inner, a0, a1, _zb, _zt, _f = h
    x0, x1, y0, y1 = box
    walls, along = ((x0, x1), (y0, y1)) if axis == "x" else ((y0, y1), (x0, x1))
    return any(abs(w - inner) < 0.02 for w in walls) and along[0] - 0.01 <= a0 and a1 <= along[1] + 0.01


OUTER_ENDS = {"west": (True, True), "south": (False, True), "north": (False, True)}  # block ends on an outside wall
cells = []  # (block key, plan box of the room, plan box of the whole cell, floor, openings in it)
for key, (axis, side, front, back, ext, _parts, spans) in BLOCKS.items():
    fin, bin_ = front - side * WALL, back + side * WALL
    ps = partitions(key)
    print(f"tamomotel1: {key} partitions {ps}")
    for i, (a0, a1) in enumerate(zip(ps, ps[1:])):
        lo = a0 + (WALL if i == 0 and OUTER_ENDS[key][0] else WALL / 2)
        hi = a1 - (WALL if i == len(ps) - 2 and OUTER_ENDS[key][1] else WALL / 2)
        room = span(axis, fin, bin_, lo, hi)
        whole = span(axis, front, back, a0, a1)
        mid = (a0 + a1) / 2
        for fl in next(f for s0, s1, f in spans if s0 - 0.01 <= mid <= s1 + 0.01):
            mine = [h for h in holes if h[8] == fl and inside(h, room)]
            cells.append((key, room, whole, fl, mine))
rooms_at = [c for c in cells if any(h[0] == "door" for h in c[4])]
placed = {id(h) for c in rooms_at for h in c[4]}
lost = [h for h in holes if id(h) not in placed]
print(f"tamomotel1: {len(rooms_at)} rooms, {len(lost)} painted openings left painted")
for h in lost:
    print("  left painted:", h)

# ---- openings: the doors first (the first is the leaf's pattern), then the windows -----------------------------
# a courtyard door first: the leaf is cut from it
order = sorted((h for c in rooms_at for h in c[4]), key=lambda h: (h[0] != "door", h[2] != BLOCKS["west"][1] or h[1] != "x"))
for kind, axis, out, inner, a0, a1, zb, zt, fl in order:
    if kind == "door":
        o = s.opening("door", axis, out, a0, a1, FLOORS[fl][1], FLOORS[fl][1] + DOOR_H, inner, hinge="right", reveal=PLASTER)
        # the leaf, hinged on the right, wears the painted door the right way round: hinge edge at the texture's
        # u1, the knob's edge at u0; v from the room's floor to the painted head
        u0, u1, v0, v1 = DOOR_UV
        per_m = (v1 - v0) / (zt - zb)
        o.door["uv"] = [[u1, 1.0 - v1 - (zb - FLOORS[fl][1]) * per_m], [u0, 1.0 - v0]]
        o.door["texture"] = SKIN
    else:
        w = s.opening("window", axis, out, a0, a1, zb, zt, inner, frame=MULLION, reveal=PLASTER)
        w.bare = (axis == "x" and out != BLOCKS["west"][1]) or (axis == "y" and any(out == -b[1] and abs(inner - (b[3] + b[1] * WALL)) < 0.02 for b in BLOCKS.values() if b[0] == "y"))

# ---- rooms --------------------------------------------------------------------------------------------------------
rooms = []
for k, (key, (x0, x1, y0, y1), _whole, fl, _mine) in enumerate(rooms_at):
    _line, floor, ceil = FLOORS[fl]
    wall, carpet = ((BED_WALL, BED_FLOOR), (LIVING_WALL, BED_FLOOR))[k % 2]
    before = set(s.bm.faces)
    rooms.append(s.room(x0, x1, y0, y1, floor, ceil, floor=carpet, walls=wall, ceiling=CEILING))
    stretch_walls(s, set(s.bm.faces) - before, floor, ceil)


# ---- stairs -------------------------------------------------------------------------------------------------------
def plan_box(axis, c0, c1, l0, l1, z0, z1):
    """(lo, hi) of a box c0..c1 across the gallery front (`axis`), l0..l1 along it."""
    c0, c1, l0, l1 = min(c0, c1), max(c0, c1), min(l0, l1), max(l0, l1)
    return ((c0, l0, z0), (c1, l1, z1)) if axis == "x" else ((l0, c0, z0), (l1, c1, z1))


def open_rail(axis, face, l0, l1, z0, z1):
    """A gap l0..l1 in the gallery rail standing against `face`: its faces there cut away, its ends capped, its
    collision box split."""
    n, a = (0, 1) if axis == "x" else (1, 0)
    c0, c1 = face - RAIL - 0.02, face + 0.02
    l0, l1 = min(l0, l1), max(l0, l1)

    def near(f):
        c = f.calc_center_median()
        us = [v.co[a] for v in f.verts]
        return c0 <= c[n] <= c1 and z0 - 0.02 <= c.z <= z1 + 0.02 and min(us) < l1 and max(us) > l0

    for cut in (l0, l1):
        faces = [f for f in s.bm.faces if near(f)]
        geom = list({v for f in faces for v in f.verts}) + list({e for f in faces for e in f.edges}) + faces
        pn, pc = [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]
        pn[a], pc[a] = 1.0, cut
        bmesh.ops.bisect_plane(s.bm, geom=geom, plane_co=pc, plane_no=pn, dist=1e-4)
    dead = [f for f in s.bm.faces if near(f) and l0 + 1e-3 < f.calc_center_median()[a] < l1 - 1e-3]
    bmesh.ops.delete(s.bm, geom=dead, context="FACES")
    plaster = s.mat(PLASTER)
    for cut, way in ((l0, 1), (l1, -1)):  # the cut ends, facing into the gap
        lo, hi = plan_box(axis, face - RAIL, face, cut, cut, z0, z1)
        q = [Vector((lo[0], lo[1], z0)), Vector((hi[0], hi[1], z0)), Vector((hi[0], hi[1], z1)), Vector((lo[0], lo[1], z1))]
        want = [0.0, 0.0, 0.0]
        want[a] = way
        if (q[1] - q[0]).cross(q[2] - q[1]).dot(Vector(want)) < 0:
            q.reverse()
        s.face(q, plaster, light="out", scale=common.SCALE[PLASTER])
    split = []
    for b in s.cols:
        thin = b[3 + n] - b[n] < 0.6
        if thin and b[n] < c1 and b[3 + n] > c0 and b[a] < l1 and b[3 + a] > l0 and b[2] < z1 and b[5] > z0:
            split.append(b)
    for b in split:
        s.cols.remove(b)
        for p0, p1 in ((b[a], l0), (l1, b[3 + a])):
            if p1 - p0 > 0.01:
                nb = list(b)
                nb[a], nb[3 + a] = p0, p1
                s.cols.append(nb)
    return len(dead), len(split)


concrete, metal, tread_mat, plaster = (s.mat(name) for name in (STEP, METAL, TREAD_TEX, PLASTER))
CURB = 0.11
RUN = (RISERS - 1) * TREAD
SLAB = 0.32


def flight(axis, face, width, start, way, leg):
    """Local coordinates run uphill, across from the gallery, and up. Mirror the winding on the south block."""
    low, high = LEVELS[leg:leg + 2]
    rise = (high - low) / RISERS
    end = RUN + LANDING
    outer = width - CURB
    slope = rise / TREAD
    west = axis == "x"

    def point(r, c, z):
        along = start + way * r
        return (face + c, along, z) if west else (along, face + c, z)

    def collision(r0, r1, c0, c1, z0, z1):
        s.col_box(*plan_box(axis, face + c0, face + c1, start + way * r0, start + way * r1, z0, z1))

    def panel(quad, material, uv=None, tone=1.0):
        # The west gallery is in sun, the south one in shade. Bake the same difference into the new masonry,
        # with a darker foot and soffit. Tint the zinc to echo the green enamel on the motel doors.
        if west != (way < 0):
            quad = quad[::-1]
            if uv:
                uv = uv[::-1]
        f = s.face([point(*p) for p in quad], material, uvs=uv, scale=1.6 if material == concrete else 0.85)
        nx, ny, nz = f.normal
        day = (112 if west else 55) + 35 * nx - 5 * ny
        if nz > 0.5:
            day = 126 if west else 92
        elif nz < -0.5:
            day = 31
        night = 77 if west else 83
        tint = (0.32, 0.52, 0.48) if material == metal else (1.0, 0.99, 0.96)
        for loop, (_, c, z) in zip(f.loops, quad):
            shade = tone * (0.55 + 0.45 * min(1, (z - LEVELS[0]) / 0.85)) * (0.76 + 0.24 * max(0, c) / width)
            loop[s.day] = (*[day * k * shade / 255 for k in tint], 1)
            loop[s.night] = (*[night * k * shade * warm / 255 for k, warm in zip(tint, (1, 0.96, 0.79))], 1)

    def beam(r0, r1, c0, c1, z0, z1, material, pitch=0, tone=1.0, skip=()):
        """A rectangular section with vertical ends. Pitch both edges equally for the raking rails and stringers."""
        dz = (r1 - r0) * pitch
        a, b, c, d = (r0, c0, z0), (r1, c0, z0 + dz), (r1, c1, z0 + dz), (r0, c1, z0)
        e, f, g, h = (r0, c0, z1), (r1, c0, z1 + dz), (r1, c1, z1 + dz), (r0, c1, z1)
        for side, q in (("top", [e, f, g, h]), ("bottom", [d, c, b, a]), ("front", [a, e, h, d]),
                        ("back", [b, c, g, f]), ("inside", [a, b, f, e]), ("outside", [d, h, g, c])):
            if side not in skip:
                panel(q, material, tone=tone)

    def plaster_wall(near, far, c, top0, top1):
        # Keep the plaster's dark painted border out of the field, including on the sloping panels.
        q = [(near, c, low), (near, c, top0), (far, c, top1), (far, c, low)]
        if c == 0:
            q.reverse()
        panel(q, plaster, [(r / 2, 0.04 + (z - low) / 3.2) for r, _, z in q], tone=0.85)

    open_rail(axis, face, start + way * RUN, start + way * end, *GALLERY[leg])
    # A continuous cast flight. Only the walking surface has teeth. The upper flight has a single flat soffit.
    base = low + rise - SLAB if leg else low
    underside = high - SLAB if leg else low
    for i in range(RISERS):
        r = i * TREAD
        z = low + (i + 1) * rise
        panel([(r, CURB, z - rise), (r, CURB, z), (r, outer, z), (r, outer, z - rise)], tread_mat,
              [(0.5, 0), (0.5, NOSING), (1.5, NOSING), (1.5, 0)], tone=0.86)
        if i < RISERS - 1:
            panel([(r, CURB, z), (r + TREAD, CURB, z), (r + TREAD, outer, z), (r, outer, z)], tread_mat,
                  [(0.5, NOSING), (0.5, 1), (1.5, 1), (1.5, NOSING)])
            collision(r, r + TREAD, 0, width, z - SLAB if leg else low, z)
            collision(r, r + TREAD, outer, width, z, z + 0.98)
    if leg:
        panel([(0, width, base), (RUN, width, underside), (RUN, 0, underside), (0, 0, base)], concrete)
    else:
        for c in (0, width):
            plaster_wall(0, RUN, c, low + 0.04, high - rise + 0.04)
            plaster_wall(RUN, end, c, high - rise + 0.04, high - rise + 0.04)
        beam(-0.012, end + 0.012, -0.012, width + 0.012, low, low + 0.13, concrete, tone=0.61, skip=("bottom",))

    # Edge beams close both sides of the stair and carry the handrail. The inner one ends at the gallery opening.
    for c in (0, outer):
        beam(0, RUN, c, c + CURB, base if leg else low + 0.04, low + rise + 0.04, concrete,
             pitch=slope, skip=("bottom", "back") if c else ("bottom",))
    # Only the deck bridges the gap through the gallery parapet.
    edge = underside if leg else high - rise + 0.04
    beam(RUN, end, 0, width, underside, high, concrete, skip=("front", "outside", "inside", "top"))
    beam(RUN, end, -RAIL, 0, edge, high, concrete, skip=("outside", "top"))
    panel([(RUN, -RAIL, high), (end, -RAIL, high), (end, outer, high), (RUN, outer, high)], concrete)
    collision(RUN, end, 0, width, underside, high)
    collision(RUN, end, -RAIL, 0, edge, high)
    panel([(RUN, width, edge), (RUN, width, high), (end, width, high), (end, width, edge)], concrete)
    beam(RUN, end, outer, width, high, high + 0.04, concrete, skip=("front", "bottom") if leg else ("front", "bottom", "back"))
    # A single broad pier with a capital and foot supports the cantilevered landing, leaving the passage clear.
    if leg:
        for w, z0, z1, tone in ((0.43, LEVELS[0], LEVELS[0] + 0.26, 0.75),
                               (0.32, LEVELS[0] + 0.26, underside - 0.23, 0.85),
                               (0.48, underside - 0.23, underside, 0.65)):
            mid = RUN + LANDING / 2
            beam(mid - w, mid + w, 0.72 - w, 0.72 + w, z0, z1, concrete, tone=tone)
            collision(mid - w, mid + w, 0.72 - w, 0.72 + w, z0, z1)

    # The handrail and intermediate rail meet flush at each change of pitch. Return both into the top gallery.
    pc = width - CURB / 2
    for h, half in ((0.53, 0.019), (0.98, 0.034)):
        beam(0, RUN, pc - half, pc + half, low + rise + h - half, low + rise + h + half, metal,
             pitch=slope, skip=("back",))
        beam(RUN, end, pc - half, pc + half, high + h - half, high + h + half, metal, skip=("front",))
        if leg:
            beam(end - 2 * half, end, -0.01, pc - half, high + h - half, high + h + half, metal, skip=("outside",))
    for r in (0.035, RUN / 3, 2 * RUN / 3, RUN, end - 0.035):
        z = min(high, low + rise + r * slope)
        beam(r - 0.031, r + 0.031, pc - 0.031, pc + 0.031, z, z + 0.98, metal, skip=("bottom", "top"))
    collision(RUN, end, outer, width, high, high + 0.98)
    if leg:
        beam(end - 0.066, end - 0.004, 0.02, 0.082, high, high + 0.98, metal, skip=("bottom", "top"))
        collision(end - 0.07, end, -RAIL, width, high, high + 0.98)


for axis, face, width, start, way in STAIRS:
    for leg in (0, 1):
        flight(axis, face, width, start + way * leg * (RUN + LANDING), way, leg)
print("tamomotel1: stairs built")

# ---- collision ------------------------------------------------------------------------------------------------
drop_cols(
    s,
    (-23.03, -22.48, -4.45, 15.45, -18.28, 0.98),
    (-23.03, -22.48, 1.1, 3.45, -18.28, 3.75),
    (-23.03, -22.48, 1.1, -18.84, 0.0, 3.75),
    (-23.03, 18.29, -1.68, 15.45, 22.49, 0.98),
    (-24.85, -24.29, -4.45, -18.84, 20.51, -1.79),
    (-24.85, -24.29, -4.45, 15.45, -18.28, -1.79),
    (-23.03, -22.48, -1.68, -18.84, 22.49, 0.98),
    (-24.85, 18.29, -4.45, 19.45, 24.3, -1.79),
)
# the plinths under the street galleries, which those boxes also filled
s.col_box((-24.85, -24.29, -4.45), (-23.03, 20.51, -1.79))
s.col_box((-24.85, -24.29, -4.45), (15.45, -22.48, -1.79))
s.col_box((-24.85, 22.49, -4.45), (19.45, 24.3, -1.79))
s.col_box((15.45, 18.29, -4.45), (19.45, 22.49, -1.79))
for key, _room, (x0, x1, y0, y1), fl, mine in cells:
    if not any(h[0] == "door" for h in mine):
        s.col_box((x0, y0, FLOORS[fl][0]), (x1, y1, SLAB_TOP[fl] - 0.12))
for r in rooms:
    fl = min(range(3), key=lambda i: abs(r[4] - FLOORS[i][1]))
    s.room_cols(r, wall=WALL, roof=SLAB_TOP[fl] - 0.12)

if "--no-render" not in args():
    only = [a for a in args() if not a.startswith("--")]
    views = (
        ("court_stairs", (4.0, 6.0, -2.3), (-12.0, -14.0, -2.0), 18, 0),
        ("court_west", (8.0, 0.0, -2.5), (-19.0, 0.0, -2.0), 20, 0),
        ("court_south", (0.0, 6.0, -2.5), (0.0, -19.0, -1.5), 20, 0),
        ("court_north", (0.0, -6.0, -2.5), (0.0, 19.0, -2.5), 20, 0),
        ("stair_west", (-8.0, 2.0, -1.0), (-16.0, -7.0, -1.5), 22, 0),
        ("stair_south", (10.0, -9.0, -1.0), (1.0, -16.0, -1.5), 22, 0),
        ("stair_top", (-15.4, -2.0, 0.6), (-17.5, -11.6, 1.6), 22, 0),
        ("doors_pair", (-14.5, -8.0, -3.2), (-18.9, -8.0, -3.4), 26, 75),
        ("street_west", (-31.0, -6.0, 0.5), (-23.0, -6.0, -0.5), 24, 0),
        ("street_gallery", (-24.2, -15.0, -0.4), (-24.2, 10.0, -0.9), 22, 0),
        ("inside_ground_out", (-22.6, -5.0, -2.6), (-19.0, -6.6, -3.4), 16, 75),
        ("inside_back", (-19.5, -6.0, 0.2), (-22.9, -7.0, -0.8), 16, 0),
        # closed doors close up: a courtyard one (0.94 m painted) and a street one (1.01 m painted), from both sides
        ("door_court_in", (-21.6, -13.6, -3.2), (-18.85, -15.3, -3.4), 18, 0),
        ("door_court_out", (-14.6, -13.4, -3.3), (-18.84, -15.3, -3.4), 18, 0),
        ("door_street_in", (-19.4, -14.9, -0.4), (-23.0, -12.75, -0.6), 18, 0),
        ("door_street_out", (-24.6, -10.6, -0.4), (-23.03, -12.75, -0.6), 18, 0),
        ("v_top", (0.0, 0.0, 80.0), (0.0, 0.1, 0.0), 35, 0),
    )
    lamps = {"lamp_w0": (-21.0, -6.0, -2.3), "lamp_w1": (-21.0, -6.0, 0.4), "lamp_s2": (-6.5, -20.4, 3.2), "lamp_n0": (-6.5, 20.4, -2.3)}
    first = True
    copies = []
    for view, eye, target, lens, swing in views:
        if only and view not in only:
            continue
        s.render(view, eye, target, lens=lens, size=(960, 600), door_open=swing)
        if first:  # render() makes the set on its first call: the ground at the paving, lamps in the rooms seen
            first = False
            g = bpy.data.objects["ground"]
            g.location.z = -4.46
            g.scale = (3, 3, 1)
            for name, at in lamps.items():
                lamp = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
                lamp.data.energy = 120
                lamp.location = at
                bpy.context.scene.collection.objects.link(lamp)
            # render() hangs the first door's leaf only: a closed copy in every other doorway
            for i, o in enumerate([o for o in s.openings if o.door][1:]):
                copy = bpy.data.objects.new(f"leaf_copy{i}", s.leaf.data)
                copy.location = o.door["hinge"]
                copy.rotation_euler = (0, 0, math.radians(o.door["rz"]))
                bpy.context.scene.collection.objects.link(copy)
                copies.append(copy.name)
            s.render(view, eye, target, lens=lens, size=(960, 600), door_open=swing)
    for name in list(lamps) + copies:
        if bpy.data.objects.get(name):
            bpy.data.objects.remove(bpy.data.objects[name])
s.export()
with open(os.path.join(BUILD, "tamomotel1_doors.json"), "w") as f:
    json.dump({"doors": [{"hinge": [round(v, 4) for v in o.door["hinge"]], "rz": round(o.door["rz"], 1)} for o in s.openings if o.door]}, f, indent=2)
