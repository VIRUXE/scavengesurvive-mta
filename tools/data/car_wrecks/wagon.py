"""Strip and buckle a Regina estate in its donor coordinate system (+Y forward).

The body pressings, tailgate and engine block come from regina.dff. Crumple the
glazing frames together with their jambs so that the crushed roof meets them.
"""
import math
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

from DragonFF.gtaLib import dff
from tools.extract_samp_models import read_img_entry, read_img_index


def buckle(p):
    x, y, z = p
    # A load fell across the right rear of the roof. The folded gutter also
    # draws that pillar towards the cargo compartment.
    upper = max(0.0, (z - 0.26) / 0.68)
    indent = math.exp(-((y + 1.34 - 0.25 * x) / 0.76) ** 2)
    right = min(1.0, max(0.0, (x + 0.85) / 1.60))
    front_hit = max(0.0, (y - 1.14) / 1.54) ** 1.8 * (0.24 + 0.76 * right)
    x -= upper * indent * (0.035 + 0.13 * right)
    z -= upper * (0.048 + indent * (0.12 + 0.31 * right))
    y -= front_hit * 0.27
    z -= front_hit * 0.075
    return x, y, z


class Shell:
    def __init__(self):
        self.points = []
        self.point_index = {}
        self.faces = []
        self.surfaces = []
        self.face_keys = set()

    def face(self, points, surface):
        indices = []
        for p in points:
            p = tuple(round(k, 5) for k in buckle(p))
            if p not in self.point_index:
                self.point_index[p] = len(self.points)
                self.points.append(p)
            indices.append(self.point_index[p])
        key = tuple(sorted(indices))
        if len(set(indices)) != len(indices) or key in self.face_keys:
            return
        self.face_keys.add(key)
        self.faces.append(indices)
        self.surfaces.append(surface)

    def rod(self, start, end, radius, surface, sides=6, *, tip=None, caps=True):
        a, b = Vector(start), Vector(end)
        axis = (b - a).normalized()
        radial = axis.cross(Vector((0, 0, 1)))
        if radial.length < 0.01:
            radial = axis.cross(Vector((1, 0, 0)))
        radial.normalize()
        tangent = axis.cross(radial)
        circle = [radial * math.cos(i * math.tau / sides) + tangent * math.sin(i * math.tau / sides)
                  for i in range(sides)]
        ends = [[center + r * direction for direction in circle]
                for center, r in ((a, radius), (b, tip if tip is not None else radius))]
        if caps:
            self.face(ends[0][::-1], surface)
            self.face(ends[1], surface)
        for i in range(sides):
            j = (i + 1) % sides
            self.face([ends[0][i], ends[0][j], ends[1][j], ends[1][i]], surface)

    def path(self, points, radius, surface, sides=5):
        for a, b in zip(points, points[1:]):
            self.rod(a, b, radius, surface, sides, caps=False)

    def object(self):
        mesh = bpy.data.meshes.new("wagon_shell")
        mesh.from_pydata(self.points, [], self.faces)
        mesh.update()
        obj = bpy.data.objects.new("wagon_shell", mesh)
        bpy.context.collection.objects.link(obj)
        kinds = list(dict.fromkeys(self.surfaces))
        for name in kinds:
            mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
        for poly, kind in zip(mesh.polygons, self.surfaces):
            poly.material_index = kinds.index(kind)
            poly.use_smooth = True
        # Much of the production car was triangulated across planar door
        # skins and trim strips. Remove those diagonals before atlas mapping.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.5),
                                 verts=list(bm.verts), edges=list(bm.edges), delimit={"MATERIAL"})
        bm.to_mesh(mesh)
        bm.free()
        mesh.set_sharp_from_angle(angle=math.radians(38))
        return obj


def split_y(points, plane):
    """Insert a common fold line across roof skin, gutter and headlining."""
    if not min(v.y for v in points) < plane < max(v.y for v in points):
        return [points]
    lower, upper = [], []
    for a, b in zip(points, points[1:] + points[:1]):
        if a.y <= plane:
            lower.append(a)
        if a.y >= plane:
            upper.append(a)
        if (a.y - plane) * (b.y - plane) < 0:
            cut = a.lerp(b, (plane - a.y) / (b.y - a.y))
            lower.append(cut)
            upper.append(cut)
    return [side for side in (lower, upper) if len(side) >= 3]


def surface_for(part, idx, m, points):
    tex = m.textures[0].name if m.textures else ""
    center = sum(points, Vector()) / len(points)
    x, y, z = center
    if tex in {"vehiclescratch64", "vehicleshatter128", "vehiclesteering128"}:
        return None
    if "lights" in tex:
        if "door" in part or z > 0.60:
            return None
        if y < -2.64 and idx in (7, 9, 11):
            return "taillamp" if x < 0 else "rust"
        if y > 2.35 and idx in (6, 8):
            return "headlamp" if x < 0 else None
        if y > 2.35 and idx == 11 and x > 0:
            return None
        return "steel"
    if m.color.a < 255:
        return None
    if m.color.r == 60 or m.color.g == 0 and m.color.b == 175:
        return "paint"
    if "interior" in tex:
        # Remove both upholstered buckets. Keep the pressed pan and dash.
        if part == "chassis" and all(.158 < abs(p.x) < .825 and -.55 < p.y < .36 for p in points):
            return None
        if part == "chassis" and z > 0.17 and y > 0.15:
            return "dash"
        return "floor"
    if part.startswith("bump"):
        return "steel"
    if part.startswith("door") and z < 0.25:
        return "trim"
    if z < -0.18:
        return "rust"
    if part == "chassis" and idx == 3 and y > 2.48 and abs(x) < .5:
        return "radiator"
    return "steel" if abs(x) > 0.7 or y > 1.0 else "trim"


def donor(shell, gta):
    img = Path(gta) / "models/gta3.img"
    model = dff.dff()
    model.load_memory(read_img_entry(img, read_img_index(img)["regina.dff"]))
    clump = model.clumps[0]
    frames = []
    for frame in clump.frame_list:
        matrix = Matrix(frame.rotation_matrix).transposed().to_4x4()
        matrix.translation = Vector(frame.position)
        frames.append(frames[frame.parent] @ matrix if frame.parent >= 0 else matrix)
    keep = {"chassis", "door_lf_dam", "door_rr_dam", "bump_front_dam", "bump_rear_dam", "boot_dam"}
    for atomic in clump.atomic_list:
        name = clump.frame_list[atomic.frame].name
        if name not in keep:
            continue
        geo = clump.geometry_list[atomic.geometry]
        positions = [frames[atomic.frame] @ Vector(v) for v in geo.vertices]
        for tri in geo.triangles:
            points = [positions[v] for v in (tri.a, tri.b, tri.c)]
            kind = surface_for(name, tri.material, geo.materials[tri.material], points)
            if kind is None:
                continue
            # Long rectangular faces in the donor roof need extra stations to fold.
            polys = [points]
            if max(p.z for p in points) > 0.53:
                for plane in (-1.76, -1.20):
                    polys = [section for poly in polys for section in split_y(poly, plane)]
            for poly in polys:
                shell.face(poly, kind)


def running_gear(shell):
    for x in (-1, 1):
        for y in (-1.59, 1.70):
            # The suspension has collapsed, with the left rear disc slightly askew.
            z = -.32 if x < 0 and y < 0 else -.335
            def hub(axial):
                return (x * axial, y + (0.045 * axial if x < 0 and y < 0 else 0), z)
            shell.rod(hub(.63), hub(.845), .063, "rust", 6, caps=False)
            shell.rod(hub(.84), hub(.89), .192, "rust", 12)
            shell.rod(hub(.89), hub(.914), .103, "steel", 8, tip=.082)
            for k in range(5 if y > 0 else 0):
                angle = math.tau * k / 5
                yy = hub(.914)[1] + .069 * math.cos(angle)
                zz = z + .069 * math.sin(angle)
                shell.rod((x * .91, yy, zz), (x * .939, yy, zz), .013, "rust", 3)
            shell.rod((x * .55, y - .15, z + .05), hub(.86), .049, "steel", 5, caps=False)


def stripped_cabin(shell):
    for x in (-.5, .5):
        for xx in (x - .24, x + .24):
            shell.path([(xx, .24, -.34), (xx, .24, -.12), (xx, -.35, -.10), (xx, -.42, -.32)],
                       .024, "rust", 4)
        # A cab fire left the zigzag spring runs and curved back frame exposed.
        a, b = x - .25, x + .25
        lean = .20 if x > 0 else 0
        sag = .10 if x > 0 else 0
        shell.path([(a, -.34, -.10), (a, -.47 - lean, .32 - sag), (a + .06, -.48 - lean, .38 - sag),
                    (b - .06, -.48 - lean, .38 - sag), (b, -.47 - lean, .30 - sag),
                    (b, -.34, -.10)], .026, "steel", 5)
        for yy, zz in ((.22, -.12), (-.34, -.10), (-.40 - lean*.4, .07 - sag*.4),
                       (-.44 - lean*.7, .21 - sag*.7)):
            shell.rod((a, yy, zz), (b, yy, zz), .019, "rust", 5)
        for dx in ((-.13, .13) if x > 0 else (.15,)):
            shell.path([(x + dx, .22, -.12), (x + dx + .025, .05, -.146),
                        (x + dx - .018, -.14, -.16), (x + dx, -.34, -.10)], .012, "steel", 4)
        if x < 0:
            # A torn wedge of the driver's squab survives over the seat rails.
            rim = [(a+.015, .20, -.086), (x+.10, .20, -.07), (x+.07, .03, -.075),
                   (x+.14, -.06, -.09), (x+.06, -.14, -.073), (b-.04, -.30, -.075),
                   (a+.025, -.30, -.068)]
            base = [(px, py, pz-.065) for px, py, pz in rim]
            shell.face(rim[::-1], "seat")
            for i in range(len(rim)):
                j = (i+1) % len(rim)
                shell.face([rim[i], rim[j], base[j], base[i]], "seat")

    # Replace the original steering wheel's textured rectangle with an open rim.
    ring = [(-.50 + .153 * math.cos(i * math.tau / 12), .30 + .021 * math.sin(i * math.tau / 12),
             .325 + .153 * math.sin(i * math.tau / 12)) for i in range(12)]
    shell.path(ring + ring[:1], .018, "rubber", 4)
    for i in (0, 6, 9):
        shell.rod((-.50, .333, .325), ring[i], .012, "steel", 5)


def engine_detail(shell):
    # Valve covers run fore and aft either side of the stock intake and air cleaner.
    for x in (-.27, .27):
        shell.rod((x, 1.33, .207), (x, 1.99, .207), .095, "rust", 8)
        for y in (1.44, 1.62, 1.80):
            shell.path([(x * .41, y, .292), (x * .76, y - .04, .33), (x * 1.20, y, .265)],
                       .015, "rubber", 4)
    shell.rod((.12, 1.68, .28), (.15, 1.67, .306), .115, "trim", 10)


def build(gta=Path("D:/Games/gtasa")):
    shell = Shell()
    donor(shell, gta)
    running_gear(shell)
    stripped_cabin(shell)
    engine_detail(shell)
    return shell.object()

