"""Strip the Blade shell and rebuild its exposed running gear and burnt driver's seat."""

from math import cos, exp, pi, radians, sin

import bmesh
import bpy
from mathutils import Matrix, Vector

from DragonFF.gtaLib import dff
from tools.extract_samp_models import read_img_entry, read_img_index


class Shell:
    def __init__(self):
        self.vertices = []
        self.indices = {}
        self.faces = []
        self.surfaces = []

    def face(self, points, surface):
        face = []
        for point in points:
            key = tuple(round(v, 6) for v in point)
            if key not in self.indices:
                self.indices[key] = len(self.vertices)
                self.vertices.append(key)
            face.append(self.indices[key])
        if len(set(face)) == len(face):
            self.faces.append(face)
            self.surfaces.append(surface)

    def tube(self, start, end, radius, surface, segments=6, taper=None):
        start, end = Vector(start), Vector(end)
        axis = (end - start).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        ring = [cos(2*pi*i/segments)*u + sin(2*pi*i/segments)*v for i in range(segments)]
        a = [start + radius*p for p in ring]
        b = [end + (radius if taper is None else taper)*p for p in ring]
        self.face(a[::-1], surface)
        self.face(b, surface)
        for i in range(segments):
            self.face([a[i-1], a[i], b[i], b[i-1]], surface)

    def finish(self):
        mesh = bpy.data.meshes.new("Blade shell")
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        kinds = sorted(set(self.surfaces))
        for kind in kinds:
            mesh.materials.append(bpy.data.materials.get(kind) or bpy.data.materials.new(kind))
        for poly, kind in zip(mesh.polygons, self.surfaces):
            poly.material_index = kinds.index(kind)
            poly.use_smooth = True
        # The donor triangulates flat door skins and trim strips; merge those before atlas mapping.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.dissolve_limit(bm, angle_limit=radians(1.5), verts=list(bm.verts), edges=list(bm.edges),
                                 delimit={"MATERIAL"})
        bm.to_mesh(mesh)
        bm.free()
        mesh.set_sharp_from_angle(angle=radians(35))
        obj = bpy.data.objects.new("wreck_3593", mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def damaged_point(point, name):
    x, y, z = point
    # The left quarter has taken the impact; carry the crease through the boot and valance.
    crush = exp(-((y+2.62)/.61)**2) * max(0, -x)**1.5
    x += .19*crush
    y += .15*crush
    z -= .14*crush
    if name == "door_lf_dam":
        angle = radians(-6)
        dx, dy = x+1.08, y-.83
        x, y = -1.08 + cos(angle)*dx - sin(angle)*dy, .83 + sin(angle)*dx + cos(angle)*dy
        z -= .036 * max(0, -dy)
    if name == "bonnet_dam":
        z += .09 * max(0, y-1.15) * max(0, x+.1)
    # Bow the empty windscreen hoop down and back on the passenger side.
    if z > .22 and .22 < y < 1.05:
        sag = max(0, x+.52)*(z-.22)
        z -= .55*sag
        y -= .48*sag
    return (x,y,z)


def surface_for(name, mat, center):
    texture = mat.textures[0].name
    x,y,z = center
    if mat.color.a < 250 or texture in {"vehicleshatter128", "vehiclesteering128"}:
        return None
    if texture == "blade92interior128":
        # Driver's bucket has burnt down to its spring cage. Keep the collapsed passenger cushion.
        if -.9 < x < -.14 and -.63 < y < .32 and name == "chassis":
            return None
        if .54 < y < .96 and z > -.17:
            return "dash"
        return "floor" if z < -.28 or y < -2 else "seat"
    if texture == "vehiclelights128":
        if .3 < y < .5:
            return None  # interior mirror and stalk were torn off the empty screen
        if y < -2:
            return "taillamp" if x > 0 else "rust"
        return "headlamp" if x < -.61 or x > .78 else "rubber"
    if texture == "remapblade92body128":
        return "paint"
    if texture == "vehicledash32":
        return "steel"
    if name.startswith("bump"):
        return "trim"
    if .3 < y < .5 and z > .38 and abs(x) < .16:
        return None
    if y > 2.34 and abs(x) < .48 and z < -.1:
        return "radiator"
    if z < -.34:
        return "rust"
    return "steel"


def running_gear(shell):
    for side in (-1, 1):
        for y in (-1.73, 1.75):
            # Behind the dished rotor the axle and lower arm are visible through the arch.
            def hub(axial, dy=0, dz=0):
                return (side*axial, y+dy, -.405+dz)
            shell.tube(hub(.43), hub(.87), .077, "rust", 8)
            shell.tube(hub(.76), hub(.91), .208, "rust", 14)
            shell.tube(hub(.91), hub(.923), .177, "steel", 14)
            shell.tube(hub(.923), hub(.978), .094, "rust", 10)
            for j in range(5):
                a=2*pi*j/5
                dy,dz=.073*cos(a),.073*sin(a)
                shell.tube(hub(.977,dy,dz),hub(1.0,dy,dz),.012,"steel",5)
            shell.tube(hub(.46,-.21,.09),hub(.82,0,-.10),.037,"steel",6)


def cabin(shell):
    # Tubular driver's bucket. The two return bends and wire runs survive the upholstery fire.
    for x in (-.82,-.23):
        for a,b in [((x,.25,-.39),(x,-.45,-.35)),((x,-.45,-.35),(x,-.60,.21))]:
            shell.tube(a,b,.025,"rust",7)
    for y,z in ((.25,-.39),(-.45,-.35),(-.60,.21)):
        shell.tube((-.82,y,z),(-.23,y,z),.025,"steel",7)
    for i in range(4):
        x=-.74+.141*i
        chain=[(x+.023*(-1)**j,-.56+.029*j,.15-.11*j) for j in range(5)]
        chain += [(x,-.29,-.34),(x+.03,-.12,-.36),(x,.07,-.38),(x,.22,-.39)]
        for a,b in zip(chain,chain[1:]):
            shell.tube(a,b,.009,"steel",4)
    # Replace the stock steering wheel's flat textured disc with its actual rim, spokes and column.
    c=Vector((-.53,.16,.105))
    u,v=Vector((1,0,0)),Vector((0,.38,.925))
    rim=[c+.155*(cos(2*pi*j/14)*u+sin(2*pi*j/14)*v) for j in range(14)]
    for a,b in zip(rim,rim[1:]+rim[:1]):
        shell.tube(a,b,.014,"rubber",5)
    for j in (0,7,11):
        shell.tube(c,rim[j],.012,"steel",5)
    shell.tube(c,(-.53,.55,-.01),.035,"steel",8)


def build(gta):
    img = gta / "models/gta3.img"
    parsed = dff.dff()
    parsed.load_memory(read_img_entry(img, read_img_index(img)["blade.dff"]))
    clump = parsed.clumps[0]
    matrices = []
    for frame in clump.frame_list:
        basis = Matrix(frame.rotation_matrix).transposed().to_4x4()
        local = Matrix.Translation(frame.position) @ basis
        matrices.append(matrices[frame.parent] @ local if frame.parent >= 0 else local)

    shell = Shell()
    parts = {"chassis", "door_lf_dam", "boot_dam", "bonnet_dam", "bump_front_dam", "bump_rear_dam"}
    for atomic in clump.atomic_list:
        name = clump.frame_list[atomic.frame].name
        if name not in parts:
            continue
        geo = clump.geometry_list[atomic.geometry]
        verts = [matrices[atomic.frame] @ Vector(v) for v in geo.vertices]
        for t in geo.triangles:
            pts = [verts[i] for i in (t.a, t.b, t.c)]
            kind = surface_for(name, geo.materials[t.material], sum(pts,Vector())/3)
            if kind is not None:
                shell.face([damaged_point(p,name) for p in pts],kind)
    running_gear(shell)
    cabin(shell)
    return shell.finish()

