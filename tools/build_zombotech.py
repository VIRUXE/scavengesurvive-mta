"""Build Zombotech's abandoned lift between SF models 19593 and 19594.

python -m tools.build_zombotech --blender <blender.exe> --scout <gta-scout>
Requires Pillow and GTA Scout's references/DragonFF. Coordinates relative to the
lobby sill (-1951.61, 638.476, 45.570). The lab sill is at 23.937.
"""

import argparse
import itertools
import math
import random
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NAME = "zt_shaft"
LAB = -21.633
CUSTOM = ROOT / "docs/images/capitol-shaft/textures/custom"
METAL = ROOT / "textures/drvin-projhut/source"
TEXTURES = {
    "zt_scrap": (ROOT / "tools/data/zombotech/salvage.png", 1024),
    "zt_cement": (CUSTOM / "shaft_concrete.png", 512),
    "zt_steel": (METAL / "scratchedmetal.png", 256),
    "zt_plate": (METAL / "des_rustpanel.png", 128),
    "zt_lab": (ROOT / "tools/data/zombotech/lab.png", 512),
    "zt_warning": (ROOT / "tools/data/zombotech/warning.png", 512),
}
GREY = (0.64, 0.70, 0.69)
IRON = (0.35, 0.38, 0.40)
GOLD = (1.23, 0.84, 0.23)
RED = (0.86, 0.29, 0.15)
WHITE = (1, 1, 1)


def rectangle(u0, v0, u1, v1):
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


# UV islands in salvage.png, inset to keep neighbouring tiles out of the mip chain.
TREAD = rectangle(0.006, 0.506, 0.493, 0.993)
TAPE = rectangle(0.505, 0.402, 0.995, 0.494)
FORMS = [rectangle(0.506, 0.008, 0.742, 0.39), rectangle(0.757, 0.008, 0.993, 0.39)]
TIMBER = [rectangle(0.01, i / 6 + 0.009, 0.49, (i + 1) / 6 - 0.01) for i in range(3)]
PAINT = rectangle(0.51, 0.51, 0.99, 0.98)
PAPER = (1.12, 1.1, 1.05)
WOOD = (1.25, 1.12, 0.98)
SOOT = (0.20, 0.19, 0.17)


def light(p, normal, tint, night):
    """Prelight the concrete beside the work lamps, leaving the corners in shadow."""
    x, y, z = p
    if y >= 0.315:
        # Cool lobby fill with contact shadow along the floor.
        occlusion = 0.57 if z < 0.04 and normal.z < 0.1 else 1
        lum = (0.65 if night else 0.81) * occlusion
        return (*[min(1, s * lum * c) for s, c in zip(tint, (0.86, 1, 1))], 1)
    if tint == WHITE:
        return (1, 0.47, 0.17, 1) if z > 0 else (1, 0.82, 0.62, 1)
    ambient = 0.27 if night else 0.37
    spill = max(
        math.exp(-((z - h) ** 2 / 3 + (x + 0.25) ** 2 / 3 + (y + 3.25) ** 2 / 8))
        for h in (2.75, -5, -13, LAB + 2.75)
    )
    lobby = math.exp(-min(z * z, (z - LAB) ** 2) / 9 - (y / 2.7) ** 2)
    factor = 0.84 + 0.13 * normal.z + 0.10 * normal.y - 0.08 * normal.x
    rgb = (
        ambient * 0.83 + spill * 1.04 + lobby * 0.33,
        ambient + spill * 0.47 + lobby * 0.43,
        ambient * 1.1 + spill * 0.26 + lobby * 0.47,
    )
    return (*[min(1, s * c * factor) for s, c in zip(rgb, tint)], 1)


class Shaft:
    def __init__(self, collision):
        self.collision = collision
        self.verts, self.faces, self.styles = [], [], []
        self.uvs = {}

    def solid(self, name, x, y, z, w, d, h):
        import bpy

        obj = bpy.data.objects.new("UCX_" + name, None)
        self.collision.objects.link(obj)
        obj.empty_display_type = "CUBE"
        obj.location = (x, y, z)
        obj.scale = (w / 2, d / 2, h / 2)
        obj.dff.type = "COL"
        obj.dff.col_material = 50
        obj.dff.col_day_light, obj.dff.col_night_light = 8, 5
        obj.hide_render = True

    def box(self, x, y, z, w, d, h, tint=GREY, tex="zt_steel", tile=1, sides="btSENW"):
        start = len(self.verts)
        for c in (-1, 1):
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                self.verts.append((x + a * w / 2, y + b * d / 2, z + c * h / 2))
        faces = ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))
        for side, face in zip("btSENW", faces):
            if side not in sides:
                continue
            self.faces.append(tuple(start + i for i in face))
            if tint == GOLD and tex == "zt_steel":
                tex2, tint2 = "zt_scrap", (1.35, 1.27, 1.05)
                self.uvs[len(self.faces) - 1] = rectangle(0.51, 0.51, 0.99, 0.98)
            else:
                tex2, tint2 = tex, tint
            self.styles.append((tex2, tint2, tile))

    def panel(self, points, uv, tint=PAPER, tex="zt_scrap"):
        start = len(self.verts)
        self.verts.extend(points)
        self.uvs[len(self.faces)] = uv
        self.faces.append(tuple(range(start, start + 4)))
        self.styles.append((tex, tint, 1))

    def rotate(self, first, pivot, pitch, yaw=0):
        from mathutils import Euler, Vector

        matrix = Euler((0, pitch, yaw)).to_matrix()
        centre = Vector(pivot)
        for i in range(first, len(self.verts)):
            self.verts[i] = tuple(centre + matrix @ (Vector(self.verts[i]) - centre))

    def plank(self, a, b, y, h, which=0):
        x, z = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        w = math.dist(a, b)
        first = len(self.verts)
        self.box(x, y, z, w, 0.082, h, WOOD, "zt_scrap")
        for i in range(6):
            self.uvs[len(self.faces) - 6 + i] = TIMBER[which]
        self.rotate(first, (x, y, z), math.atan2(a[1] - b[1], b[0] - a[0]))

    def cable(self, points, r, tint=SOOT):
        # A four-sided cable following its droop, with shared rings at the bends.
        from mathutils import Vector

        points = list(map(Vector, points))
        for i, p in enumerate(points):
            axis = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            right = axis.cross(Vector((0, 1, 0))).normalized() * r
            front = axis.cross(right)
            start = len(self.verts)
            self.verts.extend(tuple(p + v) for v in (right, front, -right, -front))
            if i:
                for j in range(4):
                    a, b = start + j, start + (j + 1) % 4
                    self.faces.append((a - 4, b - 4, b, a))
                    self.styles.append(("zt_steel", tint, 0.8))

    def pipe(self, x, y, r, tint):
        # Octagonal riser, ends buried in both slabs.
        start = len(self.verts)
        for z in (LAB, 3.5):
            for i in range(8):
                a = i * math.pi / 4
                self.verts.append((x + r * math.cos(a), y + r * math.sin(a), z))
        for i in range(8):
            j = (i + 1) % 8
            self.faces.append(tuple(start + n for n in (i, j, j + 8, i + 8)))
            self.styles.append(("zt_steel", tint, 0.75))

    def mesh(self, group, materials):
        import bpy

        mesh = bpy.data.meshes.new(NAME)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        assert not mesh.validate() and all(f.area > 1e-6 for f in mesh.polygons)
        for mat in materials.values():
            mesh.materials.append(mat)
        mesh.uv_layers.new(name="UVMap")
        for layer in ("Day", "Night"):
            mesh.color_attributes.new(name=layer, type="BYTE_COLOR", domain="CORNER")
        for f, (tex, tint, tile) in zip(mesh.polygons, self.styles):
            f.material_index = list(materials).index(tex)
            a, b, _, d = (mesh.vertices[i].co for i in f.vertices)
            u, v = (b - a).normalized(), (d - a).normalized()
            for j, i in enumerate(f.loop_indices):
                p = mesh.vertices[mesh.loops[i].vertex_index].co
                mesh.uv_layers[0].data[i].uv = (
                    self.uvs[f.index][j] if f.index in self.uvs else ((p - a).dot(u) / tile, (p - a).dot(v) / tile)
                )
                for layer in mesh.color_attributes:
                    layer.data[i].color_srgb = light(p, f.normal, tint, layer.name == "Night")
        obj = bpy.data.objects.new("SM_" + NAME, mesh)
        group.objects.link(obj)
        obj.dff.day_cols = obj.dff.night_cols = obj.dff.export_split_normals = True
        obj.dff.export_normals = False
        obj.dff.modulate_color = False
        obj.dff.light = True
        return obj


def structure(s):
    # Full-depth returns and a closed front wall between the two existing door frames.
    height, mid = 3.5 - LAB, (3.5 + LAB) / 2
    for side in (-1, 1):
        s.solid("Side", 1.9 * side, -1.85, mid, 0.24, 3.7, height)
    s.solid("Rear", 0, -3.79, mid, 3.8, 0.2, height)
    s.solid("Front", 0, 0.09, (LAB + 2.82 - 0.16) / 2, 3.8, 0.18, -LAB - 2.82 - 0.16)
    s.solid("Lintel", 0, 0.09, 3.16, 3.8, 0.18, 0.68)
    s.solid("Roof", 0, -1.85, 3.6, 4, 3.7, 0.2)
    s.solid("Lab", 0, -1.85, LAB - 0.10, 4, 3.72, 0.2)
    s.solid("Deck", 0, -0.74, -0.08, 3.6, 1.49, 0.16)
    s.solid("Guard", 0, -1.37, 0.535, 3.6, 0.10, 1.07)

    # Short courses provide vertices for the pools of light down the shaft.
    levels = [LAB, LAB + 1.4, LAB + 2.82, -16, -13, -9, -5, -2, 0, 1.6, 2.82, 3.5]
    for lo, hi in itertools.pairwise(levels):
        z, h = (lo + hi) / 2, hi - lo
        for i in (-1, 1):
            s.box(i * 1.90, -1.85, z, 0.24, 3.7, h, (0.80, 0.85, 0.83), "zt_cement", 3.7, "EW")
            s.box(i * 0.89, -3.79, z, 1.78, 0.20, h, (0.93, 0.95, 0.88), "zt_cement", 3.6, "SN")
        if LAB + 2.82 <= lo < 0 or lo >= 2.82:
            s.box(0, 0.09, z, 3.56, 0.18, h, GREY, "zt_cement", 3.6, "SN")
    s.box(0, -1.85, 3.6, 4, 3.7, 0.2, IRON, "zt_plate", 1.9)
    s.box(0, -1.85, LAB - 0.10, 4, 3.7, 0.2, GREY, "zt_steel", 1.5)
    s.box(0, -0.742, -0.08, 3.56, 1.484, 0.16, GREY)
    s.panel([(-1.78, -1.48, 0.006), (1.78, -1.48, 0.006), (1.78, 0.003, 0.006), (-1.78, 0.003, 0.006)], TREAD)
    for side in (-1, 1):
        for z in (0, LAB):
            s.box(1.72 * side, -0.11, z + 1.41, 0.12, 0.22, 2.82, IRON)
            s.box(1.62 * side, -0.16, z + 1.41, 0.08, 0.15, 2.82, GREY)


def machinery(s):
    # Paired guide rails, conduit, suspended ropes and the old counterweight.
    for side in (-1, 1):
        s.pipe(side * 1.64, -2.37, 0.093, GREY)
        s.pipe(side * 1.51, -3.33, 0.12, RED)
        for z in (0.18, -4, -8, -12, -16, LAB + 0.28):
            s.box(side * 1.51, -3.45, z, 0.34, 0.48, 0.13, IRON)
    for x in (-1.19, -1.04, -0.89):
        s.pipe(x, -3.15, 0.028, IRON)
    for z in (0.35, -4, -8, -12, -16, LAB + 0.35):
        s.box(0, -3.62, z, 3.56, 0.14, 0.15, IRON)
    s.box(-1.04, -3.15, -1.28, 0.87, 0.38, 2.45, IRON, "zt_plate", 1.25)
    for i in range(6):
        s.box(-1.04, -2.94, -0.33 - i * 0.36, 0.72, 0.07, 0.29, GREY)
    for z in (0, -7.75, -15.75, LAB):
        s.box(-0.25, -3.43, z + 2.75, 1.38, 0.46, 0.23, IRON)
        s.box(-0.25, -3.18, z + 2.73, 1.12, 0.06, 0.115, WHITE)
        s.box(-0.25, -3.36, z + 2.88, 1.50, 0.59, 0.055, GREY)
    first = len(s.verts)
    s.box(-0.28, -3.54, 1.82, 1.47, 0.12, 1.47, IRON)
    s.box(-0.28, -3.46, 1.82, 1.39, 0.05, 1.39, (1.14, 1.13, 1.11), "zt_lab", 1.39)
    s.rotate(first, (-0.28, -3.54, 1.82), 0.19)
    for z in (0, LAB):
        s.box(1.75, -0.75, z + 1.44, 0.11, 0.68, 0.94, GREY, "zt_plate", 0.86)


def ladder(s):
    # The climber faces +Y, on the far side of the apron. The rail stops
    # walking players while the usual F interaction reaches across it.
    for x in (-1.68, -0.75, 0.34, 1.14, 1.68):
        s.box(x, -1.37, 0.52, 0.075, 0.08, 1.04, GOLD)
        s.box(x, -1.37, 0.07, 0.13, 0.14, 0.14, IRON)
    # The outer end of the guard has buckled inward.
    for z, h in ((1.04, 0.086), (0.52, 0.058)):
        s.box(0.515, -1.37, z, 2.53, h, h, GOLD)
        first = len(s.verts)
        s.box(-1.215, -1.37, z - 0.115, 0.97, h, h, GOLD)
        s.rotate(first, (-1.215, -1.37, z - 0.115), -0.243)
    s.box(0, -1.37, 0.12, 3.56, 0.05, 0.18, IRON)
    for x in (0.34, 1.14):
        s.box(x, -1.54, (LAB + 1.26) / 2, 0.075, 0.083, 1.26 - LAB, GOLD)
        s.box(x, -1.45, 1.26, 0.087, 0.28, 0.084, GOLD)
        s.box(x, -1.35, 1.16, 0.087, 0.08, 0.18, GOLD)
        s.box(x, -1.54, LAB + 0.12, 0.13, 0.16, 0.24, IRON)
    # Cantilever brackets from the front wall keep the long ladder braced.
    for z in (-3.6, -7.5, -11.4, -15.3, -18.4):
        for x in (0.34, 1.14):
            s.box(x, -0.76, z, 0.08, 1.52, 0.11, IRON, sides="btEW")
    # Open-ended square rungs terminate inside the stringers.
    for i in range(66):
        s.box(0.74, -1.54, -0.18 - i * 0.325, 0.80, 0.049, 0.047, (0.95, 0.78, 0.44), sides="btSN")
    # Black bands and a ladder pictogram mark the grab point from the lobby.
    for i in range(4):
        s.box(0.44 + i * 0.20, -1.37, 1.04, 0.095, 0.093, 0.092, IRON)
    s.box(0.74, -1.312, 0.81, 0.42, 0.032, 0.51, IRON)
    s.box(0.74, -1.294, 0.81, 0.376, 0.004, 0.465, GOLD, sides="N")
    for x in (0.637, 0.843):
        s.box(x, -1.29, 0.81, 0.036, 0.004, 0.38, IRON, sides="N")
    for i in range(4):
        s.box(0.74, -1.29, 0.675 + i * 0.09, 0.17, 0.004, 0.032, IRON, sides="N")


def trolley(s):
    # An overturned hospital trolley on its side. Remains outside the approach to the ladder.
    s.solid("Cart", 3.82, 0.815, 0.415, 2.18, 0.92, 0.84)
    metal = (1.07, 1.11, 1.04)
    s.box(3.82, 0.49, 0.46, 2.14, 0.18, 0.78, metal, "zt_plate", 1.35)
    for z in (0.064, 0.858):
        s.box(3.82, 0.72, z, 2.29, 0.056, 0.053, metal)
        s.box(3.82, 0.58, z, 2.28, 0.07, 0.073, metal)
    for x in (2.745, 4.895):
        s.box(x, 0.625, 0.46, 0.061, 0.22, 0.87, metal)
        s.box(x, 0.69, 0.46, 0.085, 0.12, 0.73, IRON)
        for z in (0.112, 0.764):
            s.box(x, 0.964, z, 0.07, 0.61, 0.07, metal)
            s.box(x, 1.27, z, 0.104, 0.13, 0.07, GREY)
            # Rubber castor and its recessed steel hub.
            for r, y, tint in ((0.114, 1.368, SOOT), (0.055, 1.374, metal)):
                ring = [
                    (x + r * math.cos(i * math.pi / 4), y, z + r * math.sin(i * math.pi / 4)) for i in range(8)
                ]
                for i in (0, 2, 4, 6):
                    corners = [ring[(i + d) % 8] for d in (2, 1, 0)]
                    s.panel([*corners, (x, y, z)], PAINT, tint, "zt_steel")
                if tint == SOOT:
                    for a, b in zip(ring, ring[1:] + ring[:1]):
                        s.panel([a, b, (b[0], 1.29, b[2]), (a[0], 1.29, a[2])], PAINT, tint, "zt_steel")
        s.box(x, 1.187, 0.46, 0.062, 0.058, 0.67, GREY)
    for z in (0.19, 0.71):
        s.box(3.82, 1.15, z, 2.16, 0.05, 0.046, metal)
    for angle in (0.26, -0.26):
        first = len(s.verts)
        s.box(3.82, 1.092, 0.46, 2.16, 0.058, 0.067, GREY)
        s.rotate(first, (3.82, 1.092, 0.46), angle)
    s.panel([(4.39, 0.74, 0.077), (3.42, 0.74, 0.077), (3.42, 0.74, 0.85), (4.39, 0.74, 0.85)], TREAD)
    # Broken conduit and its open junction box to the left of the trolley.
    for i in range(2):
        x = 6.31 - 0.12 * i
        s.box(x, 0.434, 4.39, 0.076, 0.12, 5.45, GREY, "zt_plate", 0.8)
    s.box(6.23, 0.494, 1.43, 0.73, 0.29, 0.97, IRON, "zt_plate", 0.95)
    for i in range(5):
        s.box(6.23, 0.656, 1.23 + i * 0.083, 0.51, 0.06, 0.045, GREY)
    first = len(s.verts)
    s.box(6.87, 0.652, 1.51, 0.62, 0.045, 0.89, GREY, "zt_plate", 0.81)
    s.rotate(first, (6.56, 0.652, 1.51), -0.22, 0.62)
    s.cable(
        [(6.39, 0.53, 1.11), (6.41, 0.68, 0.48), (6.11, 0.79, 0.25), (5.83, 0.62, 0.4), (5.93, 0.53, 1.04)],
        0.021,
        SOOT,
    )


def aftermath(s):
    # Keep the original tiles and stainless trim continuous along the bank of lifts.
    # Only the paint strokes sit in front of the wall (local y = 0.308).
    rng = random.Random(19594)
    s.panel(
        [(-2.44, 0.324, 0.73), (-4.25, 0.324, 0.73), (-4.25, 0.324, 2.45), (-2.44, 0.324, 2.45)],
        rectangle(0, 0, 1, 1),
        (1.30, 1.05, 1.05),
        "zt_warning",
    )
    for i, (x, z, tilt) in enumerate(((2.66, 1.70, 0.08), (2.95, 1.55, -0.16), (3.37, 1.77, -0.05))):
        first = len(s.verts)
        y = 0.329 + i * 0.007
        s.panel(
            [
                (x + 0.17, y, z - 0.245),
                (x - 0.17, y, z - 0.245),
                (x - 0.17, y, z + 0.245),
                (x + 0.17, y, z + 0.245),
            ],
            FORMS[i % 2],
        )
        s.rotate(first, (x, y, z), tilt)
    # The torn planks are pinned through the existing jamb.
    for side in (-1, 1):
        s.box(side * 1.985, 0.378, 1.36, 0.095, 0.075, 1.80, IRON, "zt_plate", 1.7)
    trolley(s)
    s.solid("BoardedLeaf", -1.31, 0.255, 1.13, 1.14, 0.76, 2.26)

    # Lift leaf caught in the right jamb. Broken quarantine barrier, with the left path free.
    a = len(s.verts)
    s.box(-1.49, 0.16, 1.42, 0.65, 0.13, 2.93, GREY, "zt_plate", 1.6)
    s.box(-1.20, 0.18, 1.42, 0.08, 0.15, 2.94, IRON)
    s.rotate(a, (-1.49, 0.16, 1.42), 0.08)
    s.plank((-2.28, 0.12), (-1.97, 2.80), 0.437, 0.19, 0)
    s.plank((-2.31, 2.37), (-0.80, 0.075), 0.522, 0.205, 1)
    s.plank((-2.43, 0.52), (-0.44, 1.86), 0.613, 0.244, 2)
    s.plank((-2.17, 1.98), (-1.15, 2.18), 0.62, 0.168, 0)
    s.plank((2.26, 1.86), (1.49, 2.05), 0.429, 0.19, 2)
    s.plank((2.12, 0.78), (1.49, 0.54), 0.437, 0.16, 0)
    s.panel(
        [(-0.55, 0.666, 1.643), (-2.18, 0.666, 0.546), (-2.18, 0.666, 0.738), (-0.55, 0.666, 1.835)],
        TAPE,
        (1.5, 1.32, 1),
    )
    # Torn end dangling on the other side.
    s.panel([(1.87, 0.58, 1.03), (1.68, 0.60, 1.09), (1.86, 0.52, 1.87), (2.16, 0.488, 1.96)], TAPE[1:] + TAPE[:1])
    for x, z in ((-2.10, 0.75), (-1.41, 1.21), (-2.01, 2.03), (2.01, 1.93), (1.94, 0.73)):
        s.box(x, 0.555 if x < 0 else 0.499, z, 0.038, 0.275 if x < 0 else 0.05, 0.038, IRON)

    # Sagging cables anchored into the damaged header and a snapped lead.
    s.cable(
        [
            (-2.08, 0.46, 3.22),
            (-1.83, 0.58, 2.69),
            (-1.53, 0.60, 2.44),
            (-1.15, 0.62, 2.37),
            (-0.84, 0.59, 2.47),
            (-0.55, 0.47, 2.77),
            (-0.44, 0.31, 3.13),
        ],
        0.036,
    )
    s.cable(
        [
            (-2.20, 0.32, 3.62),
            (-2.18, 0.54, 3.23),
            (-1.63, 0.63, 2.92),
            (-0.80, 0.61, 2.75),
            (0.11, 0.52, 2.68),
            (0.88, 0.51, 2.74),
            (1.52, 0.42, 2.91),
            (1.87, 0.28, 3.29),
        ],
        0.023,
    )
    s.cable(
        [(1.72, 0.24, 3.2), (1.44, 0.32, 2.8), (1.33, 0.27, 2.42), (1.45, 0.24, 2.16), (1.43, 0.21, 1.77)], 0.024
    )
    s.cable([(1.77, 0.22, 3.16), (1.5, 0.32, 2.71), (1.51, 0.44, 2.36), (1.58, 0.48, 2.16)], 0.016, RED)

    # A series of drag marks over the metal access plates at the threshold.
    s.box(0.15, 1.39, 0.002, 2.22, 2.06, 0.012, IRON)
    s.panel([(-0.945, 0.38, 0.01), (1.245, 0.38, 0.01), (1.245, 2.40, 0.01), (-0.945, 2.40, 0.01)], TREAD)
    for x, y, w, yaw in (
        (-1.72, 1.07, 2.05, -0.53),
        (-2.52, 1.17, 1.21, 0.66),
        (1.75, 0.98, 1.17, 0.73),
        (-0.87, 2.29, 1.39, 0.37),
    ):
        start = len(s.verts)
        s.box(x, y, 0.046, w, 0.186, 0.078, WOOD, "zt_scrap")
        for j in range(6):
            s.uvs[len(s.faces) - 6 + j] = TIMBER[j % 3]
        s.rotate(start, (x, y, 0.046), 0, yaw)

    # Chunks of cladding around the jambs. Fragments thin out into the lobby.
    for i in range(54):
        side = rng.choice((-1, 1))
        size = rng.uniform(0.06, 0.42) * (1 if i < 32 else 0.55)
        x = side * rng.uniform(1.39, 3.68)
        y = 0.56 + rng.random() ** 2 * 2.05
        h = size * rng.uniform(0.18, 0.53)
        a = len(s.verts)
        s.box(
            x,
            y,
            h * 0.37,
            size,
            size * 0.72,
            h,
            rng.choice([GREY, IRON, PAPER, (1.35, 1.36, 1.3)]),
            rng.choice(["zt_cement", "zt_steel"]),
            0.74,
            sides="tSENW",
        )
        for j in (4, 5, 6, 7):
            px, py, pz = s.verts[a + j]
            s.verts[a + j] = (px + rng.uniform(-0.18, 0.18) * size, py, pz * rng.uniform(0.54, 1.18))
        s.rotate(a, (x, y, 0), rng.uniform(-0.18, 0.18), rng.uniform(0, math.pi))

    for i, (x, y) in enumerate(
        (
            (0.51, 1.75),
            (-0.61, 0.71),
            (1.13, 2.75),
            (-1.66, 2.68),
            (-0.52, 3.39),
            (2.54, 1.81),
            (1.36, 3.29),
            (-2.66, 2.9),
            (0.27, -0.41),
            (-0.16, -0.26),
        )
    ):
        a = len(s.verts)
        z = 0.018 if abs(x) < 1.25 and y < 2.41 else 0.005
        s.panel(
            [
                (x - 0.13, y - 0.19, z),
                (x + 0.13, y - 0.19, z),
                (x + 0.13, y + 0.19, z + 0.013),
                (x - 0.13, y + 0.19, z),
            ],
            FORMS[i % 2],
        )
        s.rotate(a, (x, y, z), 0, rng.uniform(-2, 2))


def build(folder, scout):
    import bpy
    from mathutils import Vector

    sys.path[:0] = [str(scout / "references"), str(ROOT)]
    import DragonFF
    from DragonFF.gtaLib import col, dff
    from DragonFF.ops.col_exporter import export_col
    from DragonFF.ops.dff_exporter import export_dff

    from tools.build_capitol_shaft import fit_bounds

    bpy.ops.wm.read_factory_settings(use_empty=True)
    DragonFF.register()
    scene = bpy.context.scene
    group = bpy.data.collections.new("COL_Zombotech")
    collision = bpy.data.collections.new(NAME)
    for c in (group, collision):
        scene.collection.children.link(c)
    camera = bpy.data.objects.new("CAM_Lobby", bpy.data.cameras.new("Lobby"))
    group.objects.link(camera)
    camera.location = (3.05, 9.4, 2.15)
    camera.rotation_euler = (Vector((-0.32, 0, 1.05)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 17
    scene.camera = camera
    materials = {}
    for key in TEXTURES:
        mat = bpy.data.materials.new("MAT_" + key)
        image = bpy.data.images.load(str(folder / (key + ".png")))
        image.pack()
        image.filepath = "//" + image.name
        nodes = mat.node_tree.nodes
        shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image
        if key == "zt_warning":
            mat.node_tree.links.new(tex.outputs["Alpha"], shader.inputs["Alpha"])
        tex.location = (-440, 300)
        mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        mat.dff.ambient, mat.dff.specular, mat.dff.diffuse = 1, 0, 1
        mat.dff.tex_filters = "6"
        mat.dff.tex_u_addr = mat.dff.tex_v_addr = "1"
        materials[key] = mat

    s = Shaft(collision)
    structure(s)
    machinery(s)
    ladder(s)
    aftermath(s)
    obj = s.mesh(group, materials)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.context.view_layer.update()
    visual, solid = (folder / (NAME + "." + ext) for ext in ("dff", "col"))
    export_dff(
        {
            "selected": True,
            "export_frame_names": True,
            "exclude_geo_faces": False,
            "mass_export": False,
            "preserve_positions": True,
            "preserve_rotations": True,
            "directory": str(folder),
            "version": 0x36003,
            "export_coll": False,
            "coll_ext_type": 0,
            "apply_coll_trans": True,
            "from_outliner": False,
            "file_name": str(visual),
        }
    )
    export_col(
        {
            "version": 3,
            "collection": collision,
            "apply_transformations": True,
            "only_selected": False,
            "clean_mesh": True,
            "export_face_groups": False,
            "file_name": str(solid),
        }
    )
    fit_bounds(visual, solid)
    model = dff.dff()
    model.load_file(str(visual))
    (g,) = model.clumps[0].geometry_list
    print(NAME, len(g.triangles), "triangles", len(g.vertices), "vertices")
    assert len(g.triangles) == len(s.faces) * 2 <= 4000
    assert [m.textures[0].name for m in g.materials] == list(TEXTURES)
    assert len(g.vertices) == len(g.prelit_colors) == len(g.extensions["extra_vert_color"].colors)
    proxy = col.coll()
    proxy.load_file(str(solid))
    (m,) = proxy.models
    assert m.model_name == NAME and len(m.boxes) == len(collision.objects)
    for box in m.boxes:
        if box.max[2] > LAB + 0.01 and box.min[2] < 3.4:
            assert box.max[1] < -2.30 or box.min[1] > -1.58 or box.min[0] > 1.1 or box.max[0] < 0.38
    collision.hide_viewport = True
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                view = area.spaces.active.region_3d
                view.view_location = (0, -1.7, 1.2)
                view.view_rotation = Vector((0.25, 1, 0.12)).to_track_quat("Z", "Y")
                view.view_distance = 6
                area.spaces.active.shading.color_type = "TEXTURE"
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / (NAME + ".blend")), compress=True, relative_remap=False)


def decal_native(name, image):
    """D3D9 BC3 with alpha and a full mip chain for the painted strokes."""
    import io
    import struct

    from PIL import Image

    from tools.make_vending import chunk

    level = image
    data = bytearray()
    for _ in range(image.width.bit_length()):
        buf = io.BytesIO()
        level.save(buf, "DDS", pixel_format="DXT5")
        block = buf.getvalue()[128:]
        data.extend(struct.pack("<I", len(block)) + block)
        if level.width == 1:
            break
        level = level.resize((level.width // 2, level.height // 2), Image.Resampling.BOX)
    header = struct.pack(
        "<II32s32sI4sHHBBBB",
        9,
        0x1106,
        name.encode(),
        b"",
        0x8500,
        b"DXT5",
        image.width,
        image.height,
        32,
        image.width.bit_length(),
        4,
        9,
    )
    return chunk(0x15, chunk(1, header + data) + chunk(3, b""))


def main():
    from PIL import Image

    from tools.make_vending import write_txd
    from tools.wheel_hd import native_dxt1

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--blender", default="blender")
    parser.add_argument("--scout", type=Path, default=ROOT.parent / "tools/gta-scout")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        natives = []
        for key, (path, size) in TEXTURES.items():
            with Image.open(path) as source:
                decal = key == "zt_warning"
                image = source.convert("RGBA" if decal else "RGB").resize((size, size), Image.Resampling.LANCZOS)
                image.save(folder / (key + ".png"))
                natives.append(decal_native(key, image) if decal else native_dxt1(key, image))
        write_txd(folder / (NAME + ".txd"), natives)
        subprocess.run(
            [
                args.blender,
                "-b",
                "--factory-startup",
                "--python-exit-code",
                "1",
                "-P",
                __file__,
                "--",
                tmp,
                str(args.scout.resolve()),
            ],
            check=True,
        )
        for ext in ("dff", "col", "txd", "blend"):
            dest = "tools/blender" if ext == "blend" else "resources/[scavengesurvive]/prop_models/files"
            shutil.copyfile(folder / (NAME + "." + ext), ROOT / dest / (NAME + "." + ext))


if __name__ == "__main__":
    if "bpy" in sys.modules:
        build(*map(Path, sys.argv[-2:]))
    else:
        main()
