"""Models the School Bus in Blender and exports it as a GTA vehicle.

    blender -b --python tools/build_school_bus.py -- GTA_DIR SCOUT_DIR

The body is modelled here from nothing: the Kickstart stadium wreck (object 13590, kickbus04) only gave the
proportions of a conventional, long-nosed school bus. The shell is a lofted solid hollowed by a second one, and the
windows, the door, the step well and the wheel wells are cut out of it with booleans, so every opening has its
reveal and the inside is the same mesh. GTA's own bus (bus.dff) supplies the frame hierarchy, the wheel and the
light materials.

Writes resources/[scavengesurvive]/school_bus/files/schoolbus.dff and .txd, and in SCOUT_DIR/output/schoolbus the
editable parts (schoolbus_source.blend) and the exported model read back in (schoolbus.blend).
"""
import copy
import math
import os
import subprocess
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
game, scout = [Path(p).resolve() for p in sys.argv[sys.argv.index("--") + 1:][:2]]
work = scout / "output/schoolbus"
out = ROOT / "resources/[scavengesurvive]/school_bus/files"
work.mkdir(exist_ok=True, parents=True)
out.mkdir(exist_ok=True, parents=True)
sys.path[:0] = [str(ROOT), str(scout / "references/DragonFF")]
from gtaLib import col, dff  # noqa: E402
from tools.extract_samp_models import merge_txd, read_img_entry, read_img_index, trim_txd, txd_natives  # noqa: E402
from tools.school_bus_textures import REGIONS  # noqa: E402

# ------------------------------------------------------------------------------------------------- dimensions
# +Y is the bonnet, the wheels' radius is 0.5 and their dummies sit at z -0.5, so the road is z -1.
SKIRT, FLOOR, SILL, WTOP, EAVE = -.52, .12, .98, 1.60, 1.66
HALF, REAR, WALL = 1.36, -5.50, .05
PITCH, WIN0, WINW, WINDOWS = .76, -4.91, .66, 11
DOOR = (2.68, 3.60)
AXLE_F, AXLE_R, WHEEL_X, WHEEL_Z = 4.72, -2.60, 1.08, -.50
# In game a wheel is drawn wider than its mesh: the wheel dummies are scaled along the axle by the model's wheel
# size over 0.7 (measured on a client: 1.4286 for the bus, radius unchanged), children and their offsets with them,
# and the left dummy is turned half round, so +x is outboard on both sides. The tyre is 0.5 wide.
WHEEL_WIDEN, TWIN = 1 / .7, -.52  # the inner rear wheel, this far inboard of the outer
NOSE, COWL = 5.50, 3.93
HINGE = Vector((1.345, 3.60, 0))


def front(z):
    """Where the body's front wall is at this height: upright to the sill, a raked windscreen, a brow above."""
    if z <= SILL:
        return 3.95
    if z <= EAVE:
        return 3.95 - .23 * (z - SILL) / (EAVE - SILL)
    return 3.72 + .05 * min((z - EAVE) / .08, 1)


RAKE = math.atan2(.23, EAVE - SILL)

# ------------------------------------------------------------------------------------------------- materials
# name -> texture, colour, alpha, glossy, how the UVs are made. Alpha materials come last: GTA draws in this order.
# The textures are the game's own, used the way its vehicles use them: the body is vehiclegrunge256 under the paint
# colour, trim and the underside are pieces of vehiclegeneric256, the inside is the bus's dash92interior128 and the
# lamps are vehiclelights128. Only the lettering (ssbus_decals) is drawn for this bus.
#   "grunge"          the body's planar mapping, rain runs under the roof edge and road dirt along the skirt
#   ("atlas", rect)   each face stretched over that rectangle (left, top, right, bottom) of the texture
#   ("band", rect)    the rectangle's gradient from the top of the part to its bottom
YELLOW = (236, 162, 28)
GENERIC, INTERIOR, LIGHTS = "vehiclegeneric256", "dash92interior128", "vehiclelights128"
DARK, CHROME = (.27, .525, .48, .73), (.02, .592, .23, .655)
MATERIALS = {
    "paint": ("vehiclegrunge256", YELLOW, 255, True, "grunge"),
    "redpaint": ("vehiclegrunge256", (176, 22, 20), 255, True, "grunge"),
    "black": (GENERIC, (255, 255, 255), 255, False, ("atlas", DARK)),
    "steel": (GENERIC, (88, 90, 94), 255, True, ("band", CHROME)),
    "chrome": (GENERIC, (255, 255, 255), 255, True, ("band", CHROME)),
    "under": (GENERIC, (170, 170, 170), 255, False, ("atlas", (.52, .525, .985, .73))),
    "lining": (INTERIOR, (220, 214, 196), 255, False, ("atlas", (.52, .03, .985, .97))),
    "floor": (GENERIC, (255, 255, 255), 255, False, ("atlas", DARK)),
    "vinyl": (INTERIOR, (150, 215, 160), 255, False, ("atlas", (.02, .04, .235, .47))),
    "lights": (LIGHTS, (255, 255, 255), 255, True, ("atlas", (.775, .515, .975, .735))),
    # the bumpers are GTA's bus bumpers: this chrome strip, with this rubber insert
    "bumper": (GENERIC, (255, 255, 255), 255, True, ("band", (.885, .752, .995, .787))),
    "rubber": (GENERIC, (255, 255, 255), 255, False, ("atlas", (.012, .752, .243, .812))),
    # the engine writes each vehicle's number on carplate and picks the plate behind it for carpback
    "plate_back": ("carpback", (255, 255, 255), 255, False, None),
    "plate_text": ("carplate", (255, 255, 255), 255, False, None),
    "mirror": (None, (142, 156, 164), 255, True, None),
    "light_fl": (LIGHTS, (255, 175, 0), 255, True, None),
    "light_fr": (LIGHTS, (0, 255, 200), 255, True, None),
    "light_rl": (LIGHTS, (185, 255, 0), 255, True, None),
    "light_rr": (LIGHTS, (255, 60, 0), 255, True, None),
    "decal": ("ssbus_decals", (255, 255, 255), 255, False, None),
    "glass": (None, (46, 62, 62), 96, True, None),
}
# pieces of vehiclelights128
RED_ROUND, AMBER_ROUND, PALE_ROUND = (.525, .772, .73, .98), (.632, .632, .745, .745), (.272, .772, .478, .98)
AMBER_LENS, RED_LENS = (.775, .515, .975, .735), (.52, .03, .98, .23)
HEADLAMP_UV = (.010, .265, .487, .487)  # the paired rectangular lamps of vehiclelights128
TAILLAMP_UV = (.506, .505, .619, .619)  # its round red lamp

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
materials = {name: bpy.data.materials.new(name) for name in MATERIALS}
groups = {name: bpy.data.collections.new(name) for name in ("chassis", "door_rf_ok", "door_lf_ok")}
for collection in groups.values():
    scene.collection.children.link(collection)
cutters = bpy.data.collections.new("cutters")
scene.collection.children.link(cutters)


# ------------------------------------------------------------------------------------------------- modelling
def obj(name, bm, mat, group="chassis", smooth=35):
    """A bmesh becomes an object of the group. Faces without a material slot get `mat`."""
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(materials[mat])
    result = bpy.data.objects.new(name, mesh)
    (cutters if group is None else groups[group]).objects.link(result)
    result["smooth"] = smooth
    return result


def lens(part, rect, axis=1):
    """The part shows this rectangle of its texture, as seen along the axis (0 x, 1 y, 2 z)."""
    part["rect"], part["axis"] = rect, axis
    return part


def box(name, center, size, mat, bevel=0, group="chassis", rot=None, segments=1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=segments, affect="EDGES", profile=.5)
    if rot:
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=rot, verts=bm.verts)
    bmesh.ops.translate(bm, vec=center, verts=bm.verts)
    return obj(name, bm, mat, group)


def span(name, lo, hi, mat, bevel=0, group="chassis"):
    """A box from its two corners."""
    lo, hi = Vector(lo), Vector(hi)
    return box(name, (lo + hi) / 2, [abs(v) for v in hi - lo], mat, bevel, group)


def cylinder(name, center, axis, radius, depth, mat, segments=10, group="chassis", radius2=None, caps=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=segments, radius1=radius,
                          radius2=radius if radius2 is None else radius2, depth=depth)
    turn = Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized()).to_matrix()
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=turn, verts=bm.verts)
    bmesh.ops.translate(bm, vec=center, verts=bm.verts)
    return obj(name, bm, mat, group, 50)


def tube(name, a, b, radius, mat, segments=6, group="chassis"):
    a, b = Vector(a), Vector(b)
    return cylinder(name, (a + b) / 2, b - a, radius, (b - a).length, mat, segments, group)


def loft(name, rings, mat, group="chassis", smooth=35):
    """A closed solid through rings that are mirrored left to right (see mirrored); both ends are capped."""
    bm = bmesh.new()
    verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for a, b in zip(verts, verts[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for ring in (verts[0], verts[-1]):
        for i in range(n // 2):
            corners = [ring[i], ring[i + 1], ring[n - 2 - i], ring[n - 1 - i]]
            if corners[1] is corners[2]:
                del corners[2]
            bm.faces.new(corners)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return obj(name, bm, mat, group, smooth)


def mirrored(half):
    """A ring from its right half, listed from the bottom outer corner to the top on the centre line."""
    return half + [Vector((-p.x, p.y, p.z)) for p in reversed(half[:-1])]


def quad(name, corners, mat, uv=None, group="chassis", both=False):
    """One flat face, its corners anticlockwise from the bottom left as seen from the front. `uv` is the texture
    rectangle (left, top, right, bottom) it shows."""
    bm = bmesh.new()
    layer = bm.loops.layers.uv.new("UVMap")
    left, top, right, bottom = uv or (0, 0, 0, 0)
    coords = [(left, bottom), (right, bottom), (right, top), (left, top)]
    face = bm.faces.new([bm.verts.new(c) for c in corners])
    for loop, (u, v) in zip(face.loops, coords):
        loop[layer].uv = (u, 1 - v)
    if both:
        back = bm.faces.new([bm.verts.new(c) for c in reversed(corners)])
        for loop, (u, v) in zip(back.loops, reversed(coords)):
            loop[layer].uv = (u, 1 - v)
    result = obj(name, bm, mat, group)
    result["fixed_uv"] = 1
    return result


def cut(target, tools, exact=True):
    """Boolean difference; the cut faces keep the material of the tool that made them."""
    for tool in tools:
        mod = target.modifiers.new("cut", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = tool
        mod.solver = "EXACT"
        try:
            mod.material_mode = "TRANSFER"
        except (AttributeError, TypeError):
            pass
        bpy.context.view_layer.objects.active = target
        with bpy.context.temp_override(object=target, active_object=target, selected_objects=[target]):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for tool in tools:
        bpy.data.objects.remove(tool)


def repaint(target, rule):
    """Give each face the material the rule names for it (or leave it)."""
    mesh = target.data
    slots = {m.name: i for i, m in enumerate(mesh.materials)}
    for poly in mesh.polygons:
        name = rule(mesh.materials[poly.material_index].name, poly.normal, poly.center)
        if name:
            if name not in slots:
                mesh.materials.append(materials[name])
                slots[name] = len(mesh.materials) - 1
            poly.material_index = slots[name]


# ------------------------------------------------------------------------------------------------- the body
def body_profile(inset=0.0, bottom=SKIRT):
    side = HALF - inset
    rx, rz = .42, .36 - inset * .9
    points = ([(side - .015, bottom), (side, bottom + .22)] if not inset else [(side, bottom)])
    points += [(side, SILL), (side - .025, EAVE)]
    cx = side - .025 - rx
    points += [(cx + rx * math.cos(math.radians(a)), EAVE + rz * math.sin(math.radians(a))) for a in (22.5, 45, 67.5, 90)]
    return points + [(.45, EAVE + rz + .06), (0, EAVE + rz + .08)]


def body_ring(profile, y, widen=1.0, drop=0.0):
    top = profile[-1][1]
    half = []
    for x, z in profile:
        k = min(max((z - EAVE) / (top - EAVE), 0), 1)
        half.append(Vector((x * widen, y(z) if callable(y) else y, z - drop * k * k)))
    return mirrored(half)


outer = body_profile()
shell = loft("Body shell", [body_ring(outer, REAR, .96, .05), body_ring(outer, REAR + .12),
                            body_ring(outer, lambda z: front(z) - .12), body_ring(outer, front, .96, .05)], "paint")
inner = body_profile(WALL, FLOOR)
cabin = loft("Cabin", [body_ring(inner, REAR + .07), body_ring(inner, lambda z: front(z) - .07)], "lining", None)
# the rear wheels' housings stand proud of the floor, under the seats
cut(cabin, [span("Housing", (side * .27, AXLE_R - .74, 0), (side * 1.5, AXLE_R + .74, .42), "lining", group=None)
            for side in (-1, 1)])
tools = [cabin]
for i in range(WINDOWS):
    y = WIN0 + i * PITCH
    tools.append(span("Window", (-1.6, y, SILL), (1.6, y + WINW, WTOP), "black", group=None))
tools.append(span("Doorway", (1.0, DOOR[0], -.7), (1.6, DOOR[1], 1.64), "black", group=None))
# GTA sends the driver to the left side, so the driver has a door of their own there
tools.append(span("Driver doorway", (-1.6, DOOR[0], -.7), (-1.0, DOOR[1], 1.64), "black", group=None))
tools.append(span("Lower step", (.92, DOOR[0], -.7), (1.33, DOOR[1], FLOOR + .01), "floor", group=None))
tools.append(span("Upper step", (.50, DOOR[0], -.20), (.93, DOOR[1], FLOOR + .01), "floor", group=None))
tilt = Matrix.Rotation(RAKE, 3, "X")
for side in (-1, 1):
    tools.append(box("Windscreen", (side * .61, 3.837, 1.315), (1.10, .5, .60), "black", rot=tilt, group=None))
    tools.append(span("Rear window", (side * .56, REAR - .3, 1.02), (side * 1.12, REAR + .3, 1.58), "black", group=None))
    tools.append(cylinder("Wheel well", (side * .95, AXLE_R, WHEEL_Z), (1, 0, 0), .64, 1.3, "under", 20, None))
tools.append(span("Rear door window", (-.31, REAR - .3, 1.02), (.31, REAR + .3, 1.58), "black", group=None))
cut(shell, tools)


def body_rule(name, normal, center):
    if name == "lining" and normal.z > .7 and center.z < .6:
        return "floor"
    if name == "paint":
        if normal.z < -.7:
            return "under"
    return None


repaint(shell, body_rule)

# glazing: one sheet a side inside the wall, a sash bar across every window
for side in (-1, 1):
    x = side * (HALF - .028)
    last = WIN0 + (WINDOWS - 1) * PITCH - (PITCH - WINW)
    quad("Side glass", [(x, WIN0 - .02, SILL - .02), (x, last + .02, SILL - .02), (x, last + .02, WTOP + .02),
                        (x, WIN0 - .02, WTOP + .02)], "glass", both=True)
    span("Sash bar", (x - .012, WIN0 - .02, 1.275), (x + .012, last + .02, 1.305), "black")
quad("Windscreen glass", [Vector((-1.2, front(z) - .03, z)) if left else Vector((1.2, front(z) - .03, z))
                          for left, z in ((0, 1.0), (1, 1.0), (1, 1.63), (0, 1.63))], "glass", both=True)
quad("Rear glass", [(-1.14, REAR + .035, 1.0), (1.14, REAR + .035, 1.0), (1.14, REAR + .035, 1.6),
                    (-1.14, REAR + .035, 1.6)], "glass", both=True)
for side in (-1, 1):  # wipers, parked
    lean = Matrix.Rotation(side * math.radians(72), 3, "Y")
    box("Wiper", (side * .62, front(1.17) + .02, 1.17), (.022, .016, .50), "black", rot=tilt @ lean)

# rub rails, broken where a wheel arch or the door is in the way
for side in (-1, 1):
    x = side * (HALF + .010)
    end = DOOR[0] - .03
    for z, pieces in ((.84, [(REAR + .16, end)]), (.42, [(REAR + .16, end)]),
                      (-.06, [(REAR + .16, AXLE_R - .70), (AXLE_R + .70, end)]),
                      (-.44, [(REAR + .16, AXLE_R - .66), (AXLE_R + .66, end)])):
        for lo, hi in pieces:
            span("Rub rail", (x - .022, lo, z - .034), (x + .022, hi, z + .034), "black", .012)
    span("Rub rail", (x - .022, DOOR[1] + .03, .84 - .034), (x + .022, 3.82, .84 + .034), "black", .012)

# lettering
r = REGIONS
for side in (-1, 1):
    x = side * (HALF + .004)

    def on_side(y, width, z, height, region, x=x, side=side):
        a, b = (y + width / 2, y - width / 2) if side < 0 else (y - width / 2, y + width / 2)
        quad("Lettering", [(x, a, z), (x, b, z), (x, b, z + height), (x, a, z + height)], "decal", r[region])

    on_side(-.55, 3.20, .505, .25, "county")
    on_side(-4.70, .32, .49, .28, "number")
    on_side(-.55, 1.60, 1.69, .10, "exit")

# ------------------------------------------------------------------------------------------------- the two ends
def face_y(name, x0, x1, y, z0, z1, mat, uv=None, facing=1):
    """A quad that faces +Y (facing 1) or -Y."""
    if facing > 0:
        x0, x1 = x1, x0
    return quad(name, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], mat, uv)


def number_plate(x, y, z, facing):
    """A plate the size of the stock bus's: the plate itself and, just proud of it, the number."""
    face_y("Number plate", x - .177, x + .177, y, z - .104, z + .104, "plate_back", (0, 0, 1, 1), facing)
    face_y("Plate number", x - .145, x + .145, y + facing * .006, z - .048, z + .049, "plate_text", (0, 0, 1, 1), facing)


for facing, wall in ((1, 3.77), (-1, REAR)):
    y = wall + facing * .022
    box("Sign board", (0, wall + facing * .008, 1.845), (1.34, .03, .26), "paint", .008)
    face_y("School bus", -.63, .63, wall + facing * .025, 1.742, 1.948, "decal", r["school_bus"], facing)
    for x in (-1.0, -.81, .81, 1.0):
        cylinder("Warning lamp bezel", (x, y, 1.845), (0, facing, 0), .094, .044, "black", 12)
        lens(cylinder("Warning lamp", (x, y + facing * .028, 1.845), (0, facing, 0), .076, .03, "lights", 12,
                      radius2=.060), RED_ROUND if abs(x) > .9 else AMBER_ROUND)
    for x in (-.24, 0, .24):
        lens(box("Clearance lamp", (x, wall + facing * .012, 2.005), (.085, .04, .036), "lights", .008),
             AMBER_LENS if facing > 0 else RED_LENS)

# the rear: emergency door, lamps, bumper
y = REAR - .006
for x0, x1, z0, z1 in ((-.47, -.44, -.30, 1.66), (.44, .47, -.30, 1.66), (-.47, .47, 1.63, 1.66), (-.47, .47, -.30, -.27)):
    span("Emergency door seal", (x0, y - .006, z0), (x1, y + .01, z1), "black")
for z in (-.05, .68, 1.40):
    span("Emergency door hinge", (.46, y - .014, z), (.52, y + .01, z + .11), "steel")
span("Emergency door handle", (-.36, y - .035, .60), (-.31, y + .01, .84), "chrome", .008)
face_y("Emergency door", -.36, .36, REAR - .004, .86, .95, "decal", r["emergency"], -1)
for side, lamp in ((-1, "light_rl"), (1, "light_rr")):
    span("Tail lamp housing", (side * .88, y - .02, .26), (side * 1.20, y + .01, .92), "black", .012)
    face_y("Tail lamp", side * 1.04 - .105, side * 1.04 + .105, y - .024, .45, .66, lamp, TAILLAMP_UV, -1)
    lens(cylinder("Turn lamp", (side * 1.04, y - .028, .79), (0, -1, 0), .085, .03, "lights", 12, radius2=.068),
         AMBER_ROUND)
    lens(cylinder("Reverse lamp", (side * 1.04, y - .026, .355), (0, -1, 0), .07, .028, "lights", 12, radius2=.056),
         PALE_ROUND)
box("Rear bumper", (0, REAR - .10, -.40), (2.76, .22, .26), "bumper", .045, segments=2)
span("Bumper rubber", (-1.30, REAR - .222, -.44), (1.30, REAR - .20, -.36), "rubber")
number_plate(-.675, REAR - .008, .13, -1)

# roof hatches
for y in (-2.86, 1.32):
    box("Roof hatch", (0, y, outer[-1][1] - .005), (.64, .64, .06), "paint", .014)

# ------------------------------------------------------------------------------------------------- the bonnet
def bonnet_ring(t, shrink=1.0, sink=0.0):
    width, fender = 1.355 + (1.30 - 1.355) * t, .68 + (.58 - .68) * t
    hood, top, bottom = .74 + (.62 - .74) * t, .96 + (.86 - .96) * t - sink, -.42
    y = COWL + (NOSE - COWL) * t
    half = [(width - .02, bottom), (width, bottom + .2), (width, fender - .10), (width - .035, fender - .03),
            (width - .11, fender), (hood + .16, fender + .015), (hood + .05, fender + .07), (hood, top - .10),
            (hood - .035, top - .03), (hood - .11, top), (0, top + .02)]
    return mirrored([Vector((x * shrink, y, z)) for x, z in half])


bonnet = loft("Bonnet", [bonnet_ring(0), bonnet_ring(.5), bonnet_ring(.94), bonnet_ring(1, .97, .03)], "paint")
cut(bonnet, [cylinder("Wheel well", (side * 1.15, AXLE_F, WHEEL_Z), (1, 0, 0), .64, .9, "under", 20, None)
             for side in (-1, 1)])
repaint(bonnet, lambda name, normal, center: "under" if name == "paint" and normal.z < -.7 else None)
for side in (-1, 1):  # the bonnet's shut line and its hinge strip
    span("Bonnet vents", (side * .755, 4.25, .76), (side * .772, 4.95, .86), "black")

y = NOSE
span("Grille", (-.53, y - .03, .09), (.53, y + .012, .77), "black")
for z0, z1 in ((.06, .10), (.76, .80)):
    span("Grille frame", (-.56, y - .02, z0), (.56, y + .03, z1), "chrome", .008)
for x in (-.56, .53):
    span("Grille frame", (x, y - .02, .06), (x + .03, y + .03, .80), "chrome", .008)
for i in range(8):
    z = .15 + i * .078
    span("Grille bar", (-.53, y, z), (.53, y + .024, z + .03), "chrome")
span("Grille post", (-.02, y, .10), (.02, y + .027, .76), "chrome")
for side, lamp in ((-1, "light_fl"), (1, "light_fr")):
    span("Headlamp housing", (side * .64, y - .04, .17), (side * 1.21, y + .014, .50), "black", .012)
    span("Headlamp bezel", (side * .67, y, .20), (side * 1.18, y + .022, .47), "chrome", .01)
    face_y("Headlamp", side * .925 - .235, side * .925 + .235, y + .024, .225, .445, lamp, HEADLAMP_UV)
    lens(span("Front turn lamp", (side * 1.27, y - .30, .34), (side * 1.315, y - .12, .44), "lights", .01),
         AMBER_LENS, 0)
    # the crossview mirror on its stalk
    tube("Crossview stalk", (side * 1.20, 5.30, .58), (side * 1.32, 5.46, 1.02), .014, "black", 5)
    cylinder("Crossview mirror", (side * 1.30, 5.455, 1.10), (side * -.25, -1, -.12), .12, .03, "black", 10)
    cylinder("Crossview glass", (side * 1.296, 5.438, 1.098), (side * -.25, -1, -.12), .10, .01, "mirror", 10)
box("Front bumper", (0, NOSE + .10, -.30), (2.72, .22, .28), "bumper", .045, segments=2)
for side in (-1, 1):  # the rubber insert, either side of the plate
    span("Bumper rubber", (side * .22, NOSE + .20, -.34), (side * 1.28, NOSE + .222, -.26), "rubber")
number_plate(0, NOSE + .215, -.30, 1)
for side in (-1, 1):
    span("Tow hook", (side * .62, NOSE + .20, -.34), (side * .70, NOSE + .27, -.26), "steel", .012)

# door mirrors, on brackets from the front corners
for side in (-1, 1):
    x = side * 1.60
    for z in (1.30, 1.62):
        tube("Mirror bracket", (side * 1.30, 3.86, z), (x, 3.98, z), .013, "black", 5)
    box("Mirror", (x, 3.985, 1.46), (.17, .05, .40), "black", .015)
    quad("Mirror glass", [(x + side * .07, 3.958, 1.28), (x - side * .07, 3.958, 1.28), (x - side * .07, 3.958, 1.64),
                          (x + side * .07, 3.958, 1.64)][::side], "mirror")

# the stop arm, folded against the driver's side
x = -(HALF + .034)
cylinder("Stop arm hinge", (x + .01, 2.42, .63), (0, 0, 1), .02, .34, "steel", 6)
arm = cylinder("Stop arm", (x - .012, 2.14, .63), (-1, 0, 0), .255, .024, "redpaint", 8)
arm.data.transform(Matrix.Translation(Vector((x - .012, 2.14, .63))) @ Matrix.Rotation(math.radians(22.5), 4, "X")
                   @ Matrix.Translation(-Vector((x - .012, 2.14, .63))))
quad("Stop", [(x - .026, 2.14 + .245, .385), (x - .026, 2.14 - .245, .385), (x - .026, 2.14 - .245, .875),
              (x - .026, 2.14 + .245, .875)], "decal", r["stop"])

# ------------------------------------------------------------------------------------------------- underneath
for side in (-1, 1):
    span("Frame rail", (side * .19, REAR + .25, -.66), (side * .28, NOSE - .15, -.50), "under")
    span("Mud flap", (side * .32, AXLE_R - .80, -.86), (side * 1.34, AXLE_R - .775, -.50), "black")
    span("Leaf spring", (side * .70, AXLE_F - .55, -.50), (side * .78, AXLE_F + .55, -.43), "under")
tube("Front axle", (-1.0, AXLE_F, WHEEL_Z), (1.0, AXLE_F, WHEEL_Z), .06, "under")
tube("Rear axle", (-1.0, AXLE_R, WHEEL_Z), (1.0, AXLE_R, WHEEL_Z), .085, "under", 8)
cylinder("Differential", (0, AXLE_R + .02, WHEEL_Z), (0, 1, 0), .21, .30, "under", 8, radius2=.13)
tube("Driveshaft", (0, AXLE_R + .15, WHEEL_Z), (0, 3.6, -.46), .045, "under")
tube("Exhaust", (-.78, 3.0, -.60), (-.78, AXLE_R + .95, -.60), .045, "under")
tube("Exhaust", (-.78, AXLE_R + .95, -.60), (-HALF - .02, AXLE_R + .95, -.60), .045, "under")
tube("Silencer", (-.78, .2, -.60), (-.78, 1.2, -.60), .12, "under", 8)
span("Fuel tank", (.62, -.60, -.74), (1.26, .90, -.50), "under", .03)
span("Lower step", (.90, DOOR[0] - .02, -.56), (1.34, DOOR[1] + .02, -.50), "floor")

# ------------------------------------------------------------------------------------------------- inside
recline = Matrix.Rotation(math.radians(-7), 3, "X")
for side in (-1, 1):
    for row in range(10):
        y = WIN0 + row * PITCH + .24
        x = side * .80
        box("Seat", (x, y + .03, FLOOR + .40), (.96, .44, .13), "vinyl", .035)
        box("Seat back", (x, y - .225, FLOOR + .72), (.96, .095, .66), "vinyl", .035, rot=recline)
        for leg in (-.36, .30):
            span("Seat leg", (x + leg, y - .14, FLOOR), (x + leg + .04, y + .18, FLOOR + .34), "steel")
box("Driver seat", (-.72, 3.02, FLOOR + .50), (.52, .48, .12), "vinyl", .035)
box("Driver seat back", (-.72, 2.78, FLOOR + .88), (.52, .09, .70), "vinyl", .035, rot=recline)
span("Driver seat base", (-.87, 2.86, FLOOR), (-.57, 3.16, FLOOR + .44), "steel")
box("Dashboard", (-.66, 3.71, .86), (1.24, .34, .26), "black", .04)
span("Instrument panel", (-1.02, 3.52, .87), (-.42, 3.545, .97), "steel")
box("Heater", (.62, 3.74, FLOOR + .16), (.60, .26, .30), "steel", .02)
hub, lean = Vector((-.72, 3.46, 1.02)), Matrix.Rotation(math.radians(-58), 4, "X")
bm = bmesh.new()
bmesh.ops.create_circle(bm, segments=5, radius=.022)
bmesh.ops.translate(bm, vec=(.225, 0, 0), verts=bm.verts)
bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"), verts=bm.verts)
bmesh.ops.spin(bm, geom=bm.verts[:] + bm.edges[:], cent=(0, 0, 0), axis=(0, 0, 1), angle=math.tau, steps=12)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
wheel_rim = obj("Steering wheel", bm, "black", smooth=60)
wheel_rim.data.transform(Matrix.Translation(hub) @ lean)
for turn in (0, 120, 240):
    spoke = box("Steering spoke", (.11, 0, 0), (.22, .03, .014), "black")
    spoke.data.transform(Matrix.Translation(hub) @ lean @ Matrix.Rotation(math.radians(turn + 90), 4, "Z"))
tube("Steering column", hub, hub + Vector((0, .30, -.26)), .028, "black")
# the entry: a guard behind the step well and the rails to hold
span("Step guard", (.50, DOOR[0] - .06, FLOOR), (1.31, DOOR[0] - .03, .92), "lining")
tube("Step stanchion", (.50, DOOR[0] - .045, FLOOR), (.50, DOOR[0] - .045, 1.98), .018, "chrome")
tube("Step rail", (.52, DOOR[0] + .04, .62), (.52, DOOR[1] - .06, .98), .016, "chrome", 5)
tube("Driver rail", (-.30, 2.52, 1.18), (-1.30, 2.52, 1.18), .016, "chrome", 5)
tube("Driver rail post", (-.30, 2.52, FLOOR), (-.30, 2.52, 1.18), .016, "chrome", 5)

# ------------------------------------------------------------------------------------------------- the door
leaf = span("Entry door", (HINGE.x - .03, DOOR[0] + .012, -.50), (HINGE.x + .012, DOOR[1] - .012, 1.63), "paint",
            group="door_rf_ok")
panes = []
for y0, y1 in ((DOOR[0] + .06, 3.115), (3.165, DOOR[1] - .06)):
    for z0, z1 in ((-.32, .56), (.72, 1.54)):
        panes.append(span("Door pane", (1.2, y0, z0), (1.5, y1, z1), "black", group=None))
cut(leaf, panes)
x = HINGE.x - .009
quad("Door glass", [(x, DOOR[0] + .04, -.34), (x, DOOR[1] - .04, -.34), (x, DOOR[1] - .04, 1.56),
                    (x, DOOR[0] + .04, 1.56)], "glass", group="door_rf_ok", both=True)
span("Door seam", (HINGE.x - .034, 3.128, -.50), (HINGE.x + .018, 3.152, 1.63), "black", group="door_rf_ok")
span("Door handle", (HINGE.x - .06, 3.03, .60), (HINGE.x - .03, 3.06, .82), "chrome", group="door_rf_ok")

# the driver's door: one leaf, its window on the line of the others
leaf = span("Driver door", (-HINGE.x - .012, DOOR[0] + .012, -.50), (-HINGE.x + .03, DOOR[1] - .012, 1.63), "paint",
            group="door_lf_ok")
cut(leaf, [span("Door pane", (-1.5, DOOR[0] + .08, SILL), (-1.2, DOOR[1] - .08, WTOP - .02), "black", group=None)])
x = -HINGE.x + .009
quad("Door glass", [(x, DOOR[1] - .06, SILL - .02), (x, DOOR[0] + .06, SILL - .02), (x, DOOR[0] + .06, WTOP),
                    (x, DOOR[1] - .06, WTOP)], "glass", group="door_lf_ok", both=True)
for z in (.84, .42, -.06, -.44):
    span("Rub rail", (-HINGE.x - .034, DOOR[0] + .02, z - .034), (-HINGE.x + .01, DOOR[1] - .02, z + .034), "black", .012,
         group="door_lf_ok")
span("Door handle", (-HINGE.x - .04, DOOR[0] + .06, .56), (-HINGE.x - .01, DOOR[0] + .20, .60), "chrome", group="door_lf_ok")
span("Door pull", (-HINGE.x + .03, DOOR[0] + .10, .80), (-HINGE.x + .06, DOOR[0] + .40, .84), "black", group="door_lf_ok")

bpy.data.collections.remove(cutters)

# ------------------------------------------------------------------------------------------------- UVs, normals
def grunge(p, axis):
    """The body on vehiclegrunge256: its black runs hang from the roof edge, a dirt line lies along the skirt."""
    # from the roof edge to the skirt's bottom is the texture's rows .14 to .44: the tail of the runs, the clean
    # field, then its first dirt line along the very bottom. The second line and the scuffs below stay unused.
    down = .14 + (1.70 - p.z) * .135
    if axis == 0:
        return .64 - .2 * p.y, down
    if axis == 1:
        return .5 + .18 * p.x, down
    return .64 - .2 * p.y, .25 + (p.x + HALF) * .045  # the roof and the bonnet's top, on the cleanest band


def unwrap(target):
    mesh = target.data
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.set_sharp_from_angle(angle=math.radians(target.get("smooth", 35)))
    if target.get("fixed_uv"):
        return
    layer = mesh.uv_layers.new(name="UVMap") if not mesh.uv_layers else mesh.uv_layers[0]
    own, forced = target.get("rect"), target.get("axis")
    axis_of = {}
    extent = {}  # (material, axis) -> the box of the faces mapped together
    for poly in mesh.polygons:
        axis = forced if forced is not None else max(range(3), key=lambda i: abs(poly.normal[i]))
        axis_of[poly.index] = axis
        lo, hi = extent.setdefault((poly.material_index, axis), (Vector((1e9,) * 3), Vector((-1e9,) * 3)))
        for vert in poly.vertices:
            co = mesh.vertices[vert].co
            for i in range(3):
                lo[i], hi[i] = min(lo[i], co[i]), max(hi[i], co[i])
    for poly in mesh.polygons:
        how = MATERIALS[mesh.materials[poly.material_index].name][4]
        axis = axis_of[poly.index]
        lo, hi = extent[(poly.material_index, axis)]
        size = [max(hi[i] - lo[i], 1e-6) for i in range(3)]
        for loop in poly.loop_indices:
            p = mesh.vertices[mesh.loops[loop].vertex_index].co
            if how == "grunge":
                u, v = grunge(p, axis)
            elif how and how[0] == "band":
                left, top, right, bottom = how[1]
                along = max((0, 1), key=lambda i: size[i])
                u = left + (right - left) * (p[along] - lo[along]) / size[along]
                v = top + (bottom - top) * (hi.z - p.z) / size[2] if size[2] > .004 else top
            elif how:
                left, top, right, bottom = own or how[1]
                a, b = ((1, 2), (0, 2), (0, 1))[axis]
                s, t = (p[a] - lo[a]) / size[a], (hi[b] - p[b]) / size[b]
                if (axis == 1 and poly.normal.y > 0) or (axis == 0 and poly.normal.x < 0):
                    s = 1 - s  # read left to right from outside
                u, v = left + (right - left) * s, top + (bottom - top) * t
            else:
                u, v = 0, 0
            layer.data[loop].uv = (u, 1 - v)


for collection in groups.values():
    for part in collection.objects:
        unwrap(part)
bpy.ops.wm.save_as_mainfile(filepath=str(work / "schoolbus_source.blend"))

# ------------------------------------------------------------------------------------------------- export
img = game / "models/gta3.img"
index = read_img_index(img)
bus = dff.dff()
bus.load_memory(read_img_entry(img, index["bus.dff"]))
rig = bus.clumps[0]
frames = {f.name: f for f in rig.frame_list}
stock = {rig.frame_list[a.frame].name: rig.geometry_list[a.geometry] for a in rig.atomic_list}
wheel = stock["wheel"]
wheel.extensions.pop("mat_split", None)
lights = {"light_fl": 8, "light_rl": 9, "light_fr": 10, "light_rr": 11}


def game_material(name):
    texture, colour, alpha, glossy, _ = MATERIALS[name]
    if name in lights:  # the engine finds each lamp by this material's colour
        result = copy.deepcopy(stock["chassis"].materials[lights[name]])
        result.plugins.pop("env_map", None)  # needs a second UV set
        return result
    result = copy.deepcopy(wheel.materials[1])
    result.color = dff.RGBA(*colour, alpha)
    if texture:
        result.textures[0].name = texture
    else:
        result.textures = []
    if not glossy:
        result.plugins = {}
    return result


def geometry(collection, origin=Vector()):
    geo = dff.Geometry()
    geo.uv_layers = [[]]
    geo.materials = []
    geo.normals = []
    order = list(MATERIALS)
    slots, lookup, faces = {}, {}, []
    for part in collection.objects:
        mesh = part.data
        mesh.calc_loop_triangles()
        normals = mesh.corner_normals
        uvs = mesh.uv_layers[0].data
        for tri in mesh.loop_triangles:
            name = mesh.materials[tri.material_index].name
            corners = []
            for loop, vert in zip(tri.loops, tri.vertices):
                p, n, uv = mesh.vertices[vert].co - origin, normals[loop].vector, uvs[loop].uv
                key = (round(p.x, 4), round(p.y, 4), round(p.z, 4), round(n.x, 2), round(n.y, 2), round(n.z, 2),
                       round(uv.x, 4), round(uv.y, 4))
                if key not in lookup:
                    lookup[key] = len(geo.vertices)
                    geo.vertices.append(dff.Vector(*p))
                    geo.normals.append(dff.Vector(*n))
                    geo.uv_layers[0].append(dff.TexCoords(uv.x, 1 - uv.y))
                corners.append(lookup[key])
            if len(set(corners)) == 3:
                faces.append((order.index(name), name, corners))
    for _, name, (a, b, c) in sorted(faces, key=lambda face: face[0]):
        if name not in slots:
            slots[name] = len(geo.materials)
            geo.materials.append(game_material(name))
        geo.triangles.append(dff.Triangle(b, a, slots[name], c))
    geo.bounding_sphere = dff.Sphere(0, 0, 0, max(Vector(v).length for v in geo.vertices))
    return geo


shell_geo = geometry(groups["chassis"])
door_geo = geometry(groups["door_rf_ok"], HINGE)
driver_door_geo = geometry(groups["door_lf_ok"], Vector((-HINGE.x, HINGE.y, HINGE.z)))
print("TRIANGLES chassis", len(shell_geo.triangles), "verts", len(shell_geo.vertices), "door", len(door_geo.triangles))

seat_z = FLOOR + .56
# A passenger boards where GTA's own bus has them: on the step, 0.51 behind the door's hinge.
locations = {"ped_frontseat": (.72, 3.02, seat_z - .03), "ped_backseat": (.75, HINGE.y - .51, -.45),
             "door_rf_dummy": tuple(HINGE), "door_lf_dummy": (-HINGE.x, HINGE.y, HINGE.z),
             "headlights": (.925, NOSE + .03, .335), "taillights": (1.04, REAR - .03, .555),
             "engine": (0, 4.8, .45), "exhaust": (-HALF - .02, AXLE_R + .95, -.60)}
for side, x in (("l", -WHEEL_X), ("r", WHEEL_X)):
    for axle, y in (("f", AXLE_F), ("b", AXLE_R)):
        locations[f"wheel_{side}{axle}_dummy"] = (x, y, WHEEL_Z)
for name, position in locations.items():
    frames[name].position = dff.Vector(*position)
keep = set(locations) | {"bus", "wheel", "chassis", "chassis_dummy", "door_rf_ok", "door_lf_ok"}
old = rig.frame_list
rig.frame_list = [f for f in old if f.name in keep]
for f in rig.frame_list:
    if f.parent >= 0:
        f.parent = rig.frame_list.index(old[f.parent])
atoms = {old[a.frame].name: a for a in rig.atomic_list}
rig.atomic_list = []
rig.geometry_list = []
for name, geo in (("chassis", shell_geo), ("wheel", wheel), ("door_rf_ok", door_geo), ("door_lf_ok", driver_door_geo)):
    atom = atoms[name]
    atom.frame = rig.frame_list.index(frames[name])
    atom.geometry = len(rig.geometry_list)
    rig.geometry_list.append(geo)
    rig.atomic_list.append(atom)
# Twin rear wheels: a copy of the wheel hung on each rear wheel dummy turns and rides the suspension with it.
for side in ("r", "l"):
    frame = copy.deepcopy(frames["wheel"])
    frame.name = f"wheel_in_{side}b"
    frame.parent = rig.frame_list.index(frames[f"wheel_{side}b_dummy"])
    frame.position = dff.Vector(TWIN / WHEEL_WIDEN, 0, 0)
    atom = copy.deepcopy(atoms["wheel"])
    atom.frame, atom.geometry = len(rig.frame_list), len(rig.geometry_list)
    rig.frame_list.append(frame)
    rig.geometry_list.append(copy.deepcopy(wheel))
    rig.atomic_list.append(atom)

col.Sections.init_sections(3)
body = col.ColModel()
body.model_name, body.version = "schoolbus", 3
body.bounds = col.TBounds((-1.48, REAR - .25, -.87), (1.48, NOSE + .25, 2.20), (0, 0, .66), 6.2)
surface = col.TSurface(0, 0, 0, 0)
body.boxes = [col.TBox((-HALF, REAR - .2, SKIRT), (HALF, 3.95, 2.08), surface),
              col.TBox((-1.30, 3.95, -.44), (1.30, NOSE + .2, .88), surface)]
for x in (-.67, .67):
    for y in (-4.80, -3.20, -1.60, 0, 1.60, 3.20, 4.80):
        body.spheres.append(col.TSphere((x, y, .16), .70, surface))
        if y < 4:
            body.spheres.append(col.TSphere((x, y, 1.42), .67, surface))
rig.collisions = [dff.ExtensionColl(dff.types["Collision Model"], col.coll(body).write_memory())]
bus.write_file(str(out / "schoolbus.dff"), 0x36003)

needed = {t.name.lower() for geo in rig.geometry_list for m in geo.materials for t in m.textures}
needed.update(("vehiclelights128", "vehiclelightson128", "vehiclespecdot64"))
parts = []


def collect(data):
    chunk = trim_txd(data, needed)
    entries = txd_natives(chunk)[2]
    if entries:
        parts.append(chunk)
        needed.difference_update(n[32:64].split(b"\0")[0].decode("latin1").lower() for n in entries)


custom = work / "paint.txd"
subprocess.run(["python", "-m", "tools.school_bus_textures", str(custom), str(work / "paint")], cwd=ROOT, check=True)
for stale in (work / "paint").glob("ssbus_*.png"):
    if stale.stem != "ssbus_decals":
        stale.unlink()
collect(custom.read_bytes())
collect(read_img_entry(img, index["bus.txd"]))
collect((game / "models/generic/vehicle.txd").read_bytes())
assert not needed, needed
(out / "schoolbus.txd").write_bytes(merge_txd(parts))

# Read the export back in as Blender sees it, to check the rig and to render what the game gets.
roundtrip = dff.dff()
roundtrip.load_memory((out / "schoolbus.dff").read_bytes())
assert len(roundtrip.clumps[0].atomic_list) == 6 and len(roundtrip.clumps[0].collisions) == 1
bpy.ops.wm.read_factory_settings(use_empty=True)
sys.path.insert(0, str(scout / "references"))
import DragonFF  # noqa: E402

DragonFF.register()
bpy.ops.import_scene.dff(filepath=str(out / "schoolbus.dff"), remove_doubles=False)
texdir = work / "bus_textures"
subprocess.run(["node", str(ROOT / "tools/trailer_shells/txd_png.mjs"), str(out / "schoolbus.txd"), str(texdir)],
               env={**os.environ, "GTA_SCOUT": str(scout)}, check=True)
pictures = {p.stem.lower(): p for folder in (texdir, work / "paint") for p in folder.glob("*.png")}
for image in bpy.data.images:
    path = pictures.get(Path(image.filepath).stem.lower())
    if path:
        image.filepath = str(path)
        image.reload()
        image.pack()
# GTA multiplies a texture by its material's colour (the paint over the grunge). DragonFF's import does not.
tinted = set()  # the doors share the body's materials
for part in bpy.data.objects:
    geo = {"chassis": shell_geo, "door_rf_ok": door_geo, "door_lf_ok": driver_door_geo}.get(part.name.split(".")[0])
    if not geo or part.type != "MESH":
        continue
    for slot, source in zip(part.material_slots, geo.materials):
        tree = slot.material.node_tree
        shader = next((n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if tree else None
        link = shader and next(iter(shader.inputs["Base Color"].links), None)
        colour = tuple(source.color)[:3]
        keyed = colour in {MATERIALS[name][1] for name in lights}  # a lamp's colour is its key, not a tint
        if link and colour != (255, 255, 255) and not keyed and slot.material.name not in tinted:
            tinted.add(slot.material.name)
            tint = tree.nodes.new("ShaderNodeMix")
            tint.data_type, tint.blend_type = "RGBA", "MULTIPLY"
            tint.inputs["Factor"].default_value = 1
            tint.inputs["B"].default_value = [(c / 255) ** 2.2 for c in tuple(source.color)[:3]] + [1]
            tree.links.new(link.from_socket, tint.inputs["A"])
            tree.links.new(tint.outputs["Result"], shader.inputs["Base Color"])
# DragonFF stores material alpha in Base Color. The renderers use the separate Alpha input.
for material in bpy.data.materials:
    if material.node_tree:
        for node in material.node_tree.nodes:
            if node.type == "BSDF_PRINCIPLED" and node.inputs["Base Color"].default_value[3] < 1:
                node.inputs["Alpha"].default_value = node.inputs["Base Color"].default_value[3]
                node.inputs["Roughness"].default_value = .18
bpy.ops.wm.save_as_mainfile(filepath=str(work / "schoolbus.blend"))
