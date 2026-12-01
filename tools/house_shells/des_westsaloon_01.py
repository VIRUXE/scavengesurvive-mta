"""des_westsaloon_01 (model 16051): the Las Brujas saloon, the two-storey board hall behind an adobe false front and a
porch at the south end of the ghost town's street (the grey shed beside it, in the same model, stays as it is). The
hall gets its two floors: the bar room behind the double front door, a closed stair along the south wall, and under
the sagging roof a front room behind the two upper windows and a loft at the head of the stair.

    blender -b --python tools/house_shells/des_westsaloon_01.py [-- --no-render]

Run tools/house_shells/prep_westsaloon.py, then tools/westsaloon_textures.py, first. Vanilla skin: single faces. The
hall is x -0.47..13.53 (the false front's back to the back wall), y -1.96..7.04, the ground at -3.16, the eaves at
1.95 (the north one falling to 1.27 at the back), the ridge along y 2.55 sagging from 5.27 to 3.83. The front door
(des_ntwndoor2, a pair of glazed leaves painted on one quad, 1.85 x 2.2 m) and the six sash windows (des_ntwnwin3) are painted 0.15 into the false front, at
x -0.66: the door becomes two leaves of one model (both faces mapped alike, so one leaf serves either jamb, its
lights cut through and glazed), each window keeps its painted frame and loses the glass inside it. The vanilla COL has
no box for the hall (its walls and roof are in the triangle mesh, which is kept): only the false front's box makes way
for walls either side of the doorway. Writes house_shell/files/des_westsaloon_01.dff/.col and
des_westsaloon_01_door.dff/.col, build/des_westsaloon_01.json and build/des_westsaloon_01_doors.json (every leaf's hinge and heading).
"""
import json
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "trailer_shells"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
from bighus import TRIM, drop_cols  # noqa: E402
from common import BUILD, DOOR_GAP, DOOR_THICK, GLASS, GLASS_DAY, GLASS_NIGHT, OUT_DAY, OUT_NIGHT, SCALE, Opening, args  # noqa: E402

BOARDS, PLANKS, ADOBE, DOOR_TEX, SHINGLES = "des_woodslats2", "ab_wood1", "des_adobewall3", "des_ntwndoor2", "des_shingles"
SCALE.update({BOARDS: 2.0, PLANKS: 1.6, ADOBE: 2.0})
X0, X1, Y0, Y1 = -0.45, 13.45, -1.90, 6.98  # the rooms' walls, inside the skin
SKIN = -0.66  # the painted door and windows
GROUND, CEIL, UPPER = -3.13, -0.60, -0.40  # bar room floor and ceiling, upper floor
# the stair: 13 treads up the south wall, the 14th riser onto the upper floor; the well over it
STEPS, RUN, WIDTH = 14, 0.28, 1.10
RISE = (UPPER - GROUND) / STEPS
HX0, HY0, HY1 = 6.40, Y0, Y0 + WIDTH
HX1 = HX0 + (STEPS - 1) * RUN
PX0, PX1, PDOOR, PDOOR_TOP = 4.50, 4.70, (2.05, 3.05), UPPER + 2.05  # the partition upstairs and its doorway
RAIL = 0.95
# the painted windows (y0, y1, z0, z1) and how far the glass stands in from each edge of the quad
WINDOWS = ((-1.43, -0.21, -2.79, -0.63), (0.08, 1.30, -2.79, -0.63), (3.78, 5.00, -2.79, -0.63), (5.38, 6.60, -2.79, -0.63), (0.42, 1.43, 0.45, 2.24), (3.50, 4.51, 0.45, 2.24))
GLASS_IN = (0.078, 0.148, 0.043, 0.047)  # low y, high y, bottom, top, as shares of the quad
SASH = [("h", 0.5, 0.05), ("v", 1 / 3, 0.03), ("v", 2 / 3, 0.03), ("h", 0.25, 0.025), ("h", 0.75, 0.025)]
FRAME = ("des_ntwnwin3", (0.02, 0.30, 0.10, 0.60))  # a patch of the painted frame, over every bar
# one leaf's lights in des_ntwndoor2 (128 x 256, one leaf the half of it): across as shares of the leaf from its
# jamb, each with its rows as shares of the height from the floor; then its half of the transom
ROWS = ((0.240, 0.363), (0.370, 0.497), (0.504, 0.631), (0.638, 0.766))
TRANSOM = ((0.826, 0.934),)
LIGHTS = (((0.270, 0.566), ROWS), ((0.590, 0.891), ROWS), ((0.223, 0.598), TRANSOM), ((0.625, 0.960), TRANSOM))
RAIL_UV = (0.65, 1.19, 0.85, 1.22)  # a patch of the painted bottom rail, lining the lights


class Saloon(common.Shell):
    def _curtains(self):
        """A ghost town's windows are bare."""

    def build_leaf(self):
        """One leaf of the pair: a slab wearing its half of the painted doors on both faces, mapped alike from the
        hinge to the meeting edge (the painting is symmetric), so the same model hangs on either jamb. Its eight
        lights and its half of the transom are cut through, lined with the painted rail and glazed with house_window,
        seen from both sides."""
        d = next((o.door for o in self.openings if o.door), None)
        name = self.name + "_door"
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UVMap")
        day, night = bm.loops.layers.color.new("Col"), bm.loops.layers.color.new("Col.001")
        for t in (d["texture"], TRIM, GLASS):
            m = bpy.data.materials.new(t)
            m.use_nodes = True
            bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            node = m.node_tree.nodes.new("ShaderNodeTexImage")
            node.image = self._image(t)
            m.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
            if t == GLASS:
                m.node_tree.links.new(node.outputs["Alpha"], bsdf.inputs["Alpha"])
                if hasattr(m, "surface_render_method"):
                    m.surface_render_method = "BLENDED"
            mesh.materials.append(m)
        w, h, t = d["width"], d["height"], DOOR_THICK
        (ua, va), (ub, vb) = d["uv"]

        def tex(x, z):
            return (ua + x / w * (ub - ua), va + z / h * (vb - va))

        def quad(vs, mi, uvs, light=(OUT_DAY, OUT_NIGHT)):
            f = bm.faces.new([bm.verts.new(v) for v in vs])
            f.material_index = mi
            for loop, c in zip(f.loops, uvs):
                loop[uv].uv = c
                loop[day], loop[night] = light

        y0, y1 = -t / 2, t / 2
        panes = [(a * w, b * w, c * h, e * h) for (a, b), rows in LIGHTS for c, e in rows]
        xs = sorted({0.0, w} | {v for p in panes for v in p[:2]})
        zs = sorted({0.0, h} | {v for p in panes for v in p[2:]})
        for xa, xb in zip(xs, xs[1:]):
            for za, zb in zip(zs, zs[1:]):
                cx, cz = (xa + xb) / 2, (za + zb) / 2
                if any(p[0] < cx < p[1] and p[2] < cz < p[3] for p in panes):
                    continue
                c = [tex(xa, za), tex(xb, za), tex(xb, zb), tex(xa, zb)]
                quad([(xa, y0, za), (xb, y0, za), (xb, y0, zb), (xa, y0, zb)], 0, c)
                quad([(xb, y1, za), (xa, y1, za), (xa, y1, zb), (xb, y1, zb)], 0, [c[1], c[0], c[3], c[2]])
        mu0, mv0, mu1, mv1 = RAIL_UV
        m = [(mu0, mv0), (mu1, mv0), (mu1, mv1), (mu0, mv1)]
        g = [(0, 0), (1, 0), (1, 1), (0, 1)]
        for xa, xb, za, zb in panes:  # the linings of each light, facing into it
            quad([(xa, y1, za), (xa, y0, za), (xa, y0, zb), (xa, y1, zb)], 0, m)
            quad([(xb, y0, za), (xb, y1, za), (xb, y1, zb), (xb, y0, zb)], 0, m)
            quad([(xa, y0, za), (xa, y1, za), (xb, y1, za), (xb, y0, za)], 0, m)
            quad([(xa, y1, zb), (xa, y0, zb), (xb, y0, zb), (xb, y1, zb)], 0, m)
        e = [(0, 0), (1, 0), (1, 0.1), (0, 0.1)]
        quad([(0, y1, 0), (0, y0, 0), (0, y0, h), (0, y1, h)], 1, e)
        quad([(w, y0, 0), (w, y1, 0), (w, y1, h), (w, y0, h)], 1, e)
        quad([(0, y0, h), (w, y0, h), (w, y1, h), (0, y1, h)], 1, e)
        quad([(0, y1, 0), (w, y1, 0), (w, y0, 0), (0, y0, 0)], 1, e)
        lit = (GLASS_DAY, GLASS_NIGHT)  # the glass last, so the game draws it after the leaf around it
        for xa, xb, za, zb in panes:
            quad([(xa, 0, za), (xb, 0, za), (xb, 0, zb), (xa, 0, zb)], 2, g, lit)
            quad([(xb, 0, za), (xa, 0, za), (xa, 0, zb), (xb, 0, zb)], 2, [g[1], g[0], g[3], g[2]], lit)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()
        self.leaf = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(self.leaf)
        return self.leaf


s = Saloon("des_westsaloon_01")


def quad(verts, tex, toward, light="in"):
    """A face of `verts` wearing `tex`, wound to face `toward`."""
    verts = [Vector(v) for v in verts]
    if (verts[1] - verts[0]).cross(verts[2] - verts[1]).dot(Vector(toward)) < 0:
        verts.reverse()
    return s.face(verts, s.mat(tex), light=light, scale=SCALE.get(tex, 1.0))


def plate(z, up, tex, rects):
    """Floor (up) or ceiling pieces at `z`: (x0, x1, y0, y1) each."""
    for x0, x1, y0, y1 in rects:
        quad([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], tex, (0, 0, 1 if up else -1))


def roof(x, y):
    """Height of the vanilla roof over (x, y)."""
    d = s.ray((x, y, 0.6), (0, 0, 1), 20.0)
    if d is None:
        raise RuntimeError(f"no roof over {x:.2f}, {y:.2f}")
    return 0.6 + d


def wall(axis, d, toward, ua, ub, tex, holes=(), marks=()):
    """An upstairs wall across `axis` at `d`, facing `toward` (+1/-1 along the axis), from the floor up to just
    under the roof, with `holes` (u0, u1, z0, z1) left open. `marks`: where the roof over it breaks."""
    n = [0.0, 0.0, 0.0]
    n[0 if axis == "x" else 1] = toward

    def top(u):
        p = common._point(axis, d, u, 0.0)
        return roof(p.x, p.y) - 0.04

    us = {ua, ub} | {m for m in marks if ua < m < ub} | {v for h in holes for v in h[:2]}
    us |= {ua + i for i in range(1, int(ub - ua) + 1) if ua + i < ub - 0.2}
    us = sorted(us)
    for u0, u1 in zip(us, us[1:]):
        hole = next((h for h in holes if h[0] < (u0 + u1) / 2 < h[1]), None)
        spans = [(UPPER, None)] if hole is None else [(UPPER, hole[2]), (hole[3], None)]
        for z0, z1 in spans:
            if z1 is not None and z1 - z0 < 0.005:
                continue
            ta, tb = (top(u0), top(u1)) if z1 is None else (z1, z1)
            quad([common._point(axis, d, u0, z0), common._point(axis, d, u1, z0), common._point(axis, d, u1, tb), common._point(axis, d, u0, ta)], tex, n)


# ---- openings: the door first (its leaf is the pattern), then the windows -------------------------------------
door = s.opening("door", "x", -1, 1.62, 3.47, GROUND, -0.96, X0, outer=SKIN, hinge="left", reveal=ADOBE)
half = (door.u1 - door.u0) / 2 - DOOR_GAP
door.door.update({"width": half, "uv": [[1.0, 1.0], [0.5, 2.0]]})  # from the jamb (the painting's edge) to its middle
other = Opening("door", "x", -1, door.u0, door.u1, door.z0, door.z1, X0)
hx, hy, hz = door.door["hinge"]
other.door = dict(door.door, hinge=[hx, door.u0 + door.u1 - hy, hz], rz=(door.door["rz"] + 180) % 360)
s.openings.append(other)
for y0, y1, z0, z1 in WINDOWS:
    w, h = y1 - y0, z1 - z0
    s.opening("window", "x", -1, y0 + GLASS_IN[0] * w, y1 - GLASS_IN[1] * w, z0 + GLASS_IN[2] * h, z1 - GLASS_IN[3] * h, X0, outer=SKIN, frame=SASH, reveal=ADOBE, frame_skin=FRAME)

# ---- the bar room -------------------------------------------------------------------------------------------
before = set(s.bm.faces)
s.room(X0, X1, Y0, Y1, GROUND, CEIL, floor=PLANKS, walls=BOARDS, ceiling=TRIM)
whole = [f for f in set(s.bm.faces) - before if all(abs(v.co.z - CEIL) < 1e-4 for v in f.verts)]
bmesh.ops.delete(s.bm, geom=whole, context="FACES")  # the ceiling, laid again round the stair well
AROUND = ((X0, HX0, Y0, Y1), (HX0, HX1, HY1, Y1), (HX1, X1, Y0, Y1))
plate(CEIL, False, TRIM, AROUND)

# ---- the stair ----------------------------------------------------------------------------------------------
for i in range(STEPS - 1):
    xa, xb, top = HX0 + i * RUN, HX0 + (i + 1) * RUN, GROUND + (i + 1) * RISE
    quad([(xa, HY0, top), (xb, HY0, top), (xb, HY1, top), (xa, HY1, top)], PLANKS, (0, 0, 1))
    quad([(xa, HY0, top - RISE), (xa, HY1, top - RISE), (xa, HY1, top), (xa, HY0, top)], TRIM, (-1, 0, 0))
    quad([(xa, HY1, GROUND), (xb, HY1, GROUND), (xb, HY1, top), (xa, HY1, top)], BOARDS, (0, 1, 0))
quad([(HX1, HY0, UPPER - RISE), (HX1, HY1, UPPER - RISE), (HX1, HY1, UPPER), (HX1, HY0, UPPER)], TRIM, (-1, 0, 0))  # the last riser
quad([(HX1, HY0, GROUND), (HX1, HY1, GROUND), (HX1, HY1, CEIL), (HX1, HY0, CEIL)], BOARDS, (1, 0, 0))  # the stair's back
# the well's sides through the floor between, and the south wall's strip there
quad([(HX0, HY0, CEIL), (HX0, HY1, CEIL), (HX0, HY1, UPPER), (HX0, HY0, UPPER)], TRIM, (1, 0, 0))
quad([(HX0, HY1, CEIL), (HX1, HY1, CEIL), (HX1, HY1, UPPER), (HX0, HY1, UPPER)], TRIM, (0, -1, 0))
quad([(HX0, Y0, CEIL), (HX1, Y0, CEIL), (HX1, Y0, UPPER), (HX0, Y0, UPPER)], BOARDS, (0, 1, 0))

# ---- upstairs: the floor, the walls up to the roof, the partition, the roof's underside -------------------------
plate(UPPER, True, PLANKS, AROUND)
RIDGE, BREAKS = (2.55,), (2.39, 5.49, 8.94)
panes = [(o.u0, o.u1, o.z0, o.z1) for o in s.openings if o.kind == "window" and o.z0 > UPPER]
wall("x", X0, 1, Y0, Y1, BOARDS, holes=panes, marks=RIDGE)
wall("x", X1, -1, Y0, Y1, BOARDS, marks=RIDGE)
wall("y", Y0, 1, X0, X1, BOARDS, marks=BREAKS)
wall("y", Y1, -1, X0, X1, BOARDS, marks=BREAKS)
way = [(PDOOR[0], PDOOR[1], UPPER, PDOOR_TOP)]
wall("x", PX0, -1, Y0, Y1, BOARDS, holes=way, marks=RIDGE)
wall("x", PX1, 1, Y0, Y1, BOARDS, holes=way, marks=RIDGE)
quad([(PX0, PDOOR[0], UPPER), (PX1, PDOOR[0], UPPER), (PX1, PDOOR[0], PDOOR_TOP), (PX0, PDOOR[0], PDOOR_TOP)], TRIM, (0, 1, 0))
quad([(PX0, PDOOR[1], UPPER), (PX1, PDOOR[1], UPPER), (PX1, PDOOR[1], PDOOR_TOP), (PX0, PDOOR[1], PDOOR_TOP)], TRIM, (0, -1, 0))
quad([(PX0, PDOOR[0], PDOOR_TOP), (PX1, PDOOR[0], PDOOR_TOP), (PX1, PDOOR[1], PDOOR_TOP), (PX0, PDOOR[1], PDOOR_TOP)], TRIM, (0, 0, -1))

# the roof's underside: the vanilla shingle faces a little lower, cut to the rooms, facing down
shingles = s.mat(SHINGLES)
under = bmesh.new()
for f in [f for f in s.bm.faces if f.material_index == shingles and f.normal.z > 0.1]:
    under.faces.new([under.verts.new(v.co - Vector((0, 0, 0.08))) for v in f.verts])
for co, no in (((X0, 0, 0), (-1, 0, 0)), ((X1, 0, 0), (1, 0, 0)), ((0, Y0, 0), (0, -1, 0)), ((0, Y1, 0), (0, 1, 0))):
    bmesh.ops.bisect_plane(under, geom=list(under.verts) + list(under.edges) + list(under.faces), plane_co=co, plane_no=no, clear_outer=True, dist=1e-4)
for f in under.faces:
    quad([v.co.copy() for v in f.verts], TRIM, (0, 0, -1))
under.free()

# the rail round the well: along its open side and across its foot end
for x in (HX0, HX0 + 1.2, HX0 + 2.4, HX1 - 0.07):
    s.box((x, HY1, UPPER), (x + 0.07, HY1 + 0.07, UPPER + RAIL), s.mat(TRIM), scale=SCALE[TRIM], skip=("-z",))
for z in (UPPER + 0.48, UPPER + RAIL):
    s.box((HX0, HY1 + 0.01, z - 0.06), (HX1, HY1 + 0.06, z), s.mat(TRIM), scale=SCALE[TRIM])
    s.box((HX0 - 0.05, Y0, z - 0.06), (HX0, HY1 + 0.07, z), s.mat(TRIM), scale=SCALE[TRIM])

# the rooms the loot points are measured from: upstairs as far out as a head clears the roof
s.rooms.append([X0, PX0, Y0 + 0.6, Y1 - 0.6, UPPER, UPPER + 2.2])
s.rooms.append([PX1, X1, HY1 + 0.2, Y1 - 1.2, UPPER, UPPER + 2.0])

# ---- collision ------------------------------------------------------------------------------------------------
drop_cols(s, (-0.81, -1.96, -3.16, -0.47, 7.04, 3.75))  # the false front, solid across the doorway
s.keep_col_mesh()  # the hall's walls and roof, the porch, the shed
s.col_box((-0.81, -1.96, -3.16), (X0, door.u0, 3.75))
s.col_box((-0.81, door.u0, -0.96), (X0, door.u1, 3.75))
s.col_box((-0.81, door.u1, -3.16), (X0, 7.04, 3.75))
s.col_box((X0, -1.96, GROUND - 0.3), (13.53, 7.04, GROUND))
for x0, x1, y0, y1 in ((X0, HX0, -1.96, 7.04), (HX0, HX1, HY1, 7.04), (HX1, 13.53, -1.96, 7.04)):
    s.col_box((x0, y0, CEIL), (x1, y1, UPPER))
for i in range(STEPS - 1):
    s.col_box((HX0 + i * RUN, -1.96, GROUND), (HX0 + (i + 1) * RUN, HY1, GROUND + (i + 1) * RISE))
s.col_box((HX0, HY1, UPPER), (HX1, HY1 + 0.07, UPPER + RAIL))
s.col_box((HX0 - 0.05, -1.96, UPPER), (HX0, HY1 + 0.07, UPPER + RAIL))
for y0, y1, z0, z1 in ((-1.96, PDOOR[0], UPPER, 2.1), (PDOOR[1], 7.04, UPPER, 1.9), (PDOOR[0], PDOOR[1], PDOOR_TOP, 3.6), (0.0, PDOOR[0], 2.1, 3.2), (PDOOR[1], 5.1, 1.9, 3.2)):
    s.col_box((PX0, y0, z0), (PX1, y1, z1))

if "--no-render" not in args():
    only = [a for a in args() if not a.startswith("--")]
    views = (
        ("outside_front", (-13.0, -4.0, -0.5), (0.0, 2.5, -0.6), 24, 0),
        ("outside_door", (-6.0, 1.2, -1.6), (-0.6, 2.6, -2.0), 28, 70),
        ("outside_back", (24.0, 14.0, 4.0), (6.0, 2.5, -0.5), 28, 0),
        ("bar_room", (0.2, -1.2, -1.5), (9.0, 2.0, -2.4), 14, 0),
        ("bar_room_front", (12.8, 6.2, -1.5), (0.0, 1.5, -2.2), 16, 60),
        ("stair", (3.5, 2.6, -1.6), (9.0, -1.6, -1.9), 18, 0),
        ("loft", (12.8, 5.0, 1.0), (4.8, 1.0, 0.2), 14, 0),
        ("loft_well", (5.2, 3.5, 1.2), (9.5, -1.5, -0.8), 16, 0),
        ("front_room", (4.2, -0.5, 1.2), (-0.4, 2.8, 0.9), 14, 0),
        ("front_room_back", (0.0, 5.5, 1.1), (4.5, 1.5, 0.4), 14, 0),
    )
    lamps = {"lamp_bar": (9.0, 3.5, -1.0), "lamp_front": (2.0, 2.5, 2.0), "lamp_loft": (9.5, 3.0, 2.2)}
    first = True
    for view, eye, target, lens, swing in views:
        if only and view not in only:
            continue
        s.render(view, eye, target, lens=lens, size=(960, 600), door_open=swing)
        if first:  # render() makes the set on its first call: the ground at the sill, a lamp on each floor
            first = False
            bpy.data.objects["ground"].location.z = -3.17
            for name, at in lamps.items():
                lamp = bpy.data.objects.new(name, bpy.data.lights.new(name, "POINT"))
                lamp.data.energy = 300
                lamp.data.use_shadow = False  # three shadowed point lamps overran EEVEE's shadow buffer
                lamp.location = at
                bpy.context.scene.collection.objects.link(lamp)
            s.render(view, eye, target, lens=lens, size=(960, 600), door_open=swing)
    for name in lamps:
        if bpy.data.objects.get(name):
            bpy.data.objects.remove(bpy.data.objects[name])
s.export()
with open(os.path.join(BUILD, "des_westsaloon_01_doors.json"), "w") as f:
    json.dump({"doors": [{"hinge": [round(v, 4) for v in o.door["hinge"]], "rz": round(o.door["rz"], 1)} for o in s.openings if o.door]}, f, indent=2)
