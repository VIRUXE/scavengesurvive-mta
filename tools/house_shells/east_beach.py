"""East Beach garage, model 17541. Run in background Blender with GTA_SA_PATH and GTA_SCOUT_PATH set.

    blender -b --factory-startup --python-exit-code 1 -P tools/house_shells/east_beach.py
    python -m tools.house_shells.pack_east_beach
    python -m tools.house_shells.doors --gta <game>
    python -m tools.geom_overlay

Coordinates in the workshop are metres right, inward and up from the south jamb.
Keep the original block in its own frame. Only the recessed bay changes on the street.
"""

import copy
import itertools
import json
import math
import os
import subprocess
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
SCOUT = Path(os.environ.get("GTA_SCOUT_PATH", ROOT.parent / "tools/gta-scout"))
GTA = Path(os.environ["GTA_SA_PATH"])
sys.path[:0] = [str(ROOT), str(SCOUT / "references/DragonFF")]

from gtaLib import col, dff

from tools.extract_samp_models import (
    merge_txd,
    parse_col_library,
    read_img_entry,
    read_img_index,
    trim_txd,
)
from tools.sa_prelight import bake, summary

BUILD = ROOT / "tools/trailer_shells/build"
TEMP = BUILD / "east_beach"
TEMP.mkdir(parents=True, exist_ok=True)
NAME = "east_beach"
PIVOT = Vector((2803.3984375, -1573.8046875, 20.296875))
ORIGIN = Vector((2765.6101, -1618.7408, 9.921875)) - PIVOT
L, R, END, TOP = -1.0, 17.50, 16.4, 6.45
DECK = 3.20
COL_LIGHT = 0x2B  # lae2_1.col: day 11 (low nibble), night 2
# The two bays aren't the same size. Vertices on 17541 in BL, BR, TR, TL order.
BAYS = [
    ("eb_south", 1.131, 6.053, 2.775, (957, 956, 952, 953)),
    ("eb_north", 9.478, 15.038, 2.707, (955, 954, 950, 951)),
]
# The wicket in the middle pier, between the south chain and the notice: x from, x to, head.
# The shutters' chains hang only inside, so this is the way in when both are down.
WICKET = (6.60, 7.70, 2.25)
STAIR, RUN, N = 1.6, 5.12, 18
LAND = STAIR + RUN
# Both bays stay clear to drive into. The stair climbs behind the middle pier, north of the wicket, to a landing
# that bridges to the loft; the front wing of the loft starts past the north bay's jamb.
SX = 7.80
PLAT, DOCK = 7.74, 1.70
WING = 15.30
# GTA Scout texture selections. Retain the retail mip chains.
SURFACES = {
    "vegashse5": "ws_garagedoor2_green",
    "carshow_sfse": "ws_transfender_dirty",
    "int/rystuff": "mp_apt1_sofatest",
    "int/cjtemp": "cj_mattress2",
    "int/lee_bdupsflat": "bdup_pillow",
    "cj_money_bags": "cj_kit_bag",
    "ciggarx": "cj_kitchdoor",
    "int/sweetsmain": "mp_cj_big_telly1",
    "a51": "concretewall22_256",
    "subpen1_sfse": "ws_sub_pen_conc",
    "col_wall2x": "mp_burn_wall2",
    "int_doors": "cj_wooddoor5",
    "lee_kitch": "metal1",
    "kb_skip_txd": "metpat64",
    "vgssairport02": "chevronyb_64",
    "airportcpark_sfse": "ws_fluorescent2",
    "zombtest1": "grate_zedcit1",
    "hubprops2_sfse": "tool_store tool_store2 toolwall1",
    "cunte_gas01": "sw_gasshelves",
    "int/genintintcarint3": "concretebigc256",
    "col_wall1x": "ab_wood1",
    "int/mafcas_signs": "sign_caution",
    "int/picture_frame": "cj_painting30",
    "int/picture_frame_clip": "cj_painting27",
    "int/ab_vegasgymbits01": "lockers",
    "int/whore_rms": "wh_rug1",
}
FLOOR, CAST, BLOCK = "concretebigc256", "concretewall22_256", "ws_sub_pen_conc"
PAINT, WOOD, STEEL, TREAD = "mp_burn_wall2", "ab_wood1", "metal1", "metpat64"
TUBE, STRIPE, DOOR = "ws_fluorescent2", "chevronyb_64", "cj_wooddoor5"

archives = [GTA / "models" / name for name in ("gta3.img", "gta_int.img")]
indexes = [read_img_index(path) for path in archives]


def native(key):
    for img, index in zip(archives, indexes):
        if key in index:
            return read_img_entry(img, index[key])
    raise KeyError(key)


def read_dff(data):
    model = dff.dff()
    model.clear()
    model.load_memory(data)
    return model


def model_point(p):
    x, y, z = p
    return tuple(ORIGIN + Vector((-y, x, z)))


def plan(p):
    v = Vector(p) - ORIGIN
    return (v.y, -v.x, v.z)


def texture_names(geo):
    return [m.textures[0].name.lower() for m in geo.materials]


def dictionary(geo):
    pieces = [trim_txd(native("eastbeach2a_lae2.txd"), set(texture_names(geo)))]
    for key, names in SURFACES.items():
        i = int(key.startswith("int/"))
        data = read_img_entry(archives[i], indexes[i][key.split("/")[-1] + ".txd"])
        pieces.append(trim_txd(data, set(names.split())))
    path = TEMP / (NAME + ".txd")
    path.write_bytes(merge_txd(pieces))
    subprocess.run(
        ["node", str(ROOT / "tools/trailer_shells/txd_png.mjs"), str(path), str(TEMP / "tex")],
        env={**os.environ, "GTA_SCOUT": str(SCOUT)},
        check=True,
    )
    return path


def open_bay(geo):
    # Retain the stock pier, notice, light, brick soffit and returns. Only
    # the four painted triangles become moving leaves.
    assert len(geo.triangles) == 697 and len(geo.vertices) == 1159
    labels = texture_names(geo)
    assert [i for i, t in enumerate(geo.triangles) if labels[t.material] == "alleydoor8"] == [546, 547, 548, 549]
    # The pier's face (580, 582) is one quad: rebuild it round the wicket, its UVs and both
    # colour sets carried over bilinearly from the four stock corners.
    assert labels[geo.triangles[580].material] == labels[geo.triangles[582].material] == "plaintarmac1"
    pier = geo.triangles[580].material
    t580, t582 = geo.triangles[580], geo.triangles[582]
    corners = [t580.a, t582.a, t580.b, t580.c]  # BL, BR, TR, TL
    assert all(abs(plan(geo.vertices[j])[0] - x) < 0.01 for j, x in zip(corners, (6.054, 9.476, 9.481, 6.05)))
    streams = [geo.vertices, geo.prelit_colors, geo.extensions["extra_vert_color"].colors, *geo.uv_layers]

    def lerp(s, t):
        w = [(1 - s) * (1 - t), s * (1 - t), s * t, (1 - s) * t]
        for stream in streams:
            vals = [stream[j] for j in corners]
            mixed = [sum(wi * v[k] for wi, v in zip(w, vals)) for k in range(len(vals[0]))]
            if stream is geo.vertices:
                stream.append(dff.Vector(*mixed))
            elif any(stream is layer for layer in geo.uv_layers):
                stream.append(dff.TexCoords(*mixed))
            else:
                stream.append(dff.RGBA(*(round(v) for v in mixed)))
        return len(geo.vertices) - 1

    bl, br = (plan(geo.vertices[j]) for j in corners[:2])
    tl = plan(geo.vertices[corners[3]])
    a, b, head = (WICKET[0] - bl[0]) / (br[0] - bl[0]), (WICKET[1] - bl[0]) / (br[0] - bl[0]), WICKET[2] / tl[2]
    pieces = [(0, a, 0, 1), (b, 1, 0, 1), (a, b, head, 1)]
    for s0, s1, t0, t1 in pieces:
        q = [lerp(s0, t0), lerp(s1, t0), lerp(s1, t1), lerp(s0, t1)]
        # the stock triangles' winding (580 runs BL, TR, TL)
        for i, j, k in [(q[0], q[2], q[3]), (q[1], q[2], q[0])]:
            geo.triangles.append(dff.Triangle(b=j, a=i, material=pier, c=k))
    del geo.triangles[582]
    del geo.triangles[580]
    del geo.triangles[546:550]
    geo.extensions.pop("mat_split", None)
    geo.export_flags.update(export_normals=False, light=bool(geo.flags & 32))
    # Remove the now unused shutter vertices and materials in the same order
    # from every stream, including San Andreas' second colour set.
    used = sorted({j for t in geo.triangles for j in (t.a, t.b, t.c)})
    verts = {j: i for i, j in enumerate(used)}
    mats = {m: i for i, m in enumerate(sorted({t.material for t in geo.triangles}))}
    for stream in [geo.vertices, geo.prelit_colors, geo.extensions["extra_vert_color"].colors, *geo.uv_layers]:
        stream[:] = [stream[j] for j in used]
    geo.materials = [geo.materials[j] for j in mats]
    geo.triangles = [dff.Triangle(verts[t.b], verts[t.a], mats[t.material], verts[t.c]) for t in geo.triangles]
    return geo


def new_collection(label):
    c = bpy.data.collections.new(label)
    bpy.context.scene.collection.children.link(c)
    return c


def mesh_object(label, verts, faces, collection):
    me = bpy.data.meshes.new(label)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(label, me)
    collection.objects.link(ob)
    return ob


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    if not m.node_tree:
        m.use_nodes = True
    nodes = m.node_tree.nodes
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(TEMP / "tex" / (name + ".png")))
    tex.location = (-540, 180)
    bs = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    m.node_tree.links.new(tex.outputs[0], bs.inputs["Base Color"])
    if name == TUBE:
        bs.inputs["Emission Color"].default_value = (1, 0.83, 0.61, 1)
        bs.inputs["Emission Strength"].default_value = 5
    return m


def camera(name, eye, target, lens):
    cam = bpy.data.objects.new("CAM_" + name, bpy.data.cameras.new(name))
    cameras.objects.link(cam)
    cam.location = eye
    cam.data.lens = lens
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    return cam


bpy.ops.wm.read_factory_settings(use_empty=True)
building = read_dff(native("lbeachblok1z_lae2.dff"))
stock = copy.deepcopy(building.clumps[0].geometry_list[0])
geo = open_bay(building.clumps[0].geometry_list[0])
txd = dictionary(geo)
game = new_collection("COL_Workshop")
collision = new_collection("COL_Collision")
cameras = new_collection("COL_Cameras")
lights = new_collection("COL_Practicals")
refs = new_collection("COL_References")
bpy.context.scene.camera = camera("Entrance", (6.46, -5, 1.64), (8.8, 10, 2.2), 18)
camera("Hall", (-0.34, 2, 1.58), (10.4, 10.8, 2.68), 19)
camera("Gallery", (11.54, 7.2, 4.78), (12.8, 14.6, 4.3), 21)
camera("Bedroom", (12.3, 12.2, 1.55), (15.3, 15.3, 1.1), 19)
batches = {}
boxes = []
lamps = []
doors = []


def face(label, points, skin, scale=2, uv=None):
    pts = list(map(Vector, points))
    if uv is None:
        normal = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
        right = Vector((1, 0, 0)) if abs(normal.z) > 0.95 else Vector((-normal.y, normal.x, 0)).normalized()
        up = normal.cross(right)
        uv = [(p.dot(right) / scale, p.dot(up) / scale) for p in pts]
    elif len(uv) == 4 and isinstance(uv[0], (int, float)):
        u, v, r, t = uv
        uv = [(u, v), (r, v), (r, t), (u, t)]
    batches.setdefault(label, []).append((pts, skin, uv))


def box(label, lo, hi, skin, scale=2, show="WESNBT", solid=False, uv=None):
    x, y, z = lo
    a, b, c = hi
    assert x <= a and y <= b and z <= c
    if solid:
        boxes.append((lo, hi))
    corners = [(x, y, z), (a, y, z), (a, b, z), (x, b, z), (x, y, c), (a, y, c), (a, b, c), (x, b, c)]
    for side, idx in zip("WESNBT", ("3047", "1265", "0154", "2376", "3210", "4567")):
        if side in show:
            face(label, [corners[int(k)] for k in idx], skin, scale, uv)


def make_part(label, collection):
    verts, polys, coords, skins, indices = [], [], [], [], []
    for pts, skin, uv in batches[label]:
        if skin not in skins:
            skins.append(skin)
        indices.append(skins.index(skin))
        polys.append(tuple(range(len(verts), len(verts) + len(pts))))
        verts.extend(pts)
        coords.extend(uv)
    ob = mesh_object(label, verts, polys, collection)
    me = ob.data
    assert not me.validate()
    for s in skins:
        me.materials.append(material(s))
    for p, i in zip(me.polygons, indices):
        assert p.area > 1e-6, (label, p.index)
        p.material_index = i
    uv = me.uv_layers.new()
    for loop, st in zip(uv.data, coords):
        loop.uv = st
    return ob


def structure():
    # The street side is part of the original DFF. Finish the inside of the
    # reveals and the back face, leaving a pocket in the wall for each roller.
    for a, b in [(L, BAYS[0][1]), (BAYS[1][2], R)]:
        box("Returns", (a, 0, 0), (b, 0.24, TOP), CAST, 3, "WEN", True)
    # The pier either side of the wicket. Its inside face stops at the shutter guide and the door jamb, which
    # cover the seams, so no corner of it is baked inside them; narrow strips close it above the hood and the head.
    south, north = (BAYS[0][2], WICKET[0]), (WICKET[1], BAYS[1][1])
    for a, b in (south, north):
        box("Returns", (a, 0, 0), (b, 0.24, TOP), CAST, 3, "WE", True)
    head = WICKET[2] + 0.06
    for a, b, z in [
        (south[0] + 0.08, south[1] - 0.05, 0),
        (south[0], south[0] + 0.08, BAYS[0][3] + 0.184),
        (south[1] - 0.05, south[1], head),
        (north[0] + 0.05, north[1] - 0.08, 0),
        (north[0], north[0] + 0.05, head),
        (north[1] - 0.08, north[1], BAYS[1][3] + 0.184),
    ]:
        box("Returns", (a, 0, z), (b, 0.24, TOP), CAST, 3, "N")
    box("Returns", (WICKET[0], 0, WICKET[2]), (WICKET[1], 0.24, TOP), CAST, 3, "NB", True)
    for v in WICKET[:2]:
        box("Joinery", (v - 0.044, -0.035, 0), (v + 0.044, 0.275, WICKET[2]), WOOD, 1, "WESN", True)
    box(
        "Joinery",
        (WICKET[0] - 0.044, -0.035, WICKET[2] - 0.04),
        (WICKET[1] + 0.044, 0.275, WICKET[2] + 0.06),
        WOOD,
        1,
        "WESNBT",
        True,
    )
    for _, a, b, h, _ in BAYS:
        box("Returns", (a, 0, h), (b, 0.24, TOP), CAST, 3, "NB", True)
        for x in (a - 0.038, b + 0.038):
            box("Guides", (x - 0.038, 0.235, 0), (x + 0.038, 0.276, h), STEEL, 1, "WEN")
        box("Hoods", (a - 0.058, 0.235, h), (b + 0.058, 0.47, h + 0.184), STEEL, 1, "WENBT")
    # Floor patch corners carry the pools of light between the trusses.
    xs = [L, 2, 5.2, 8.4, 11.1, 14.45, R]
    ys = [0, 3, 6.72, 10, 13.4, END]
    for x, a in itertools.pairwise(xs):
        for y, b in itertools.pairwise(ys):
            box("Slab", (x, y, 0), (a, b, 0), FLOOR, 3.4, "T")
            box("Ceiling", (x, y, TOP), (a, b, TOP), CAST, 4, "B")
    boxes.extend([((L, -0.04, -0.05), (R, END, 0)), ((L, 0, TOP), (R, END, TOP + 0.22))])
    for z, c in [(0, 3.0), (3.0, TOP)]:
        for y, b in itertools.pairwise(ys):
            box("Blockwork", (L - 0.12, y, z), (L, b, c), BLOCK, 3.2, "E", True)
            box("Blockwork", (R, y, z), (R + 0.12, b, c), PAINT, 3.15, "W", True)
        for x, a in itertools.pairwise(xs):
            box("Blockwork", (x, END, z), (a, END + 0.12, c), BLOCK, 3.2, "S", True)
    for y in (1.15, 5.04, 9.04, 13.05, 16.22):
        box("Trusses", (L, y - 0.12, TOP - 0.35), (R, y + 0.12, TOP), CAST, 3, "SNB")
    for x in (4.65, 10.85):
        box("Trusses", (x - 0.14, 0.24, TOP - 0.48), (x + 0.14, END, TOP), CAST, 3, "WEB")
    box("Gallery", (10.8, LAND, DECK - 0.24), (R, END, DECK), CAST, 3, "WSBT", True)
    box("Gallery", (WING, 0.24, DECK - 0.24), (R, LAND, DECK), CAST, 3, "WSBT", True)
    box("Gallery", (PLAT, LAND, DECK - 0.24), (10.8, LAND + DOCK, DECK), CAST, 3, "WSNBT", True)
    box("Gallery", (10.8, LAND, DECK - 0.48), (11.13, END, DECK - 0.24), CAST, 2, "WESB", True)
    for x, y, h in [
        (10.97, LAND + 0.18, DECK - 0.48),
        (10.97, 11.55, DECK - 0.48),
        (10.97, 16.17, DECK - 0.48),
        (WING + 0.19, 0.46, DECK - 0.24),
        (WING + 0.19, 5.05, DECK - 0.24),
        (PLAT + 0.18, LAND + 0.18, DECK - 0.24),
        (PLAT + 0.18, LAND + DOCK - 0.18, DECK - 0.24),
    ]:
        box("Pillars", (x - 0.18, y - 0.18, 0), (x + 0.18, y + 0.18, h), CAST, 2.4, "WESN", True)
        for side in "WESN":
            box("Bollards", (x - 0.195, y - 0.195, 0.03), (x + 0.195, y + 0.195, 0.92), STRIPE, show=side, uv=(0, 0, 1, 2))


def rail(x, y, b, z, rise=0, skip_first=False):
    # A post at either landing, with matching sloped rails between them.
    count = math.ceil((b - y) / 1.65)
    for i in range(int(skip_first), count + 1):
        t = i / count
        v, h = y + t * (b - y), z + rise * t
        box("Balustrade", (x - 0.036, v - 0.036, max(h - 0.08, 0)), (x + 0.036, v + 0.036, h + 1.02), STEEL, 1, "WESNT")
    for h, w in [(0.51, 0.032), (1.02, 0.05)]:
        beam("Balustrade", x, y, b, z + h, z + h + rise, w, w, STEEL)


def rail_x(a, b, y, z, ends=(True, True)):
    # The same balustrade along the facade's axis, for the edges that face the street or the back wall.
    # An end that meets another rail's post leaves its own out.
    count = math.ceil((b - a) / 1.65)
    for i in range(int(not ends[0]), count + int(ends[1])):
        u = a + i * (b - a) / count
        box("Balustrade", (u - 0.036, y - 0.036, z - 0.08), (u + 0.036, y + 0.036, z + 1.02), STEEL, 1, "WESNT")
    for h, w in [(0.51, 0.032), (1.02, 0.05)]:
        box("Balustrade", (a, y - w, z + h - w), (b, y + w, z + h + w), STEEL, 1, "SNBT")
    boxes.append(((a, y - 0.07, z), (b, y + 0.07, z + 1.06)))


def beam(label, x, y, b, z, c, w, h, mat):
    # Four long faces, sloped along the run, square ends against the landings.
    a = (x - w, y, z - h)
    d = (x + w, y, z - h)
    e = (x + w, b, c - h)
    f = (x - w, b, c - h)
    g = (x - w, y, z + h)
    j = (x + w, y, z + h)
    k = (x + w, b, c + h)
    m = (x - w, b, c + h)
    for pts in [(a, f, m, g), (d, j, k, e), (g, m, k, j), (a, d, e, f)]:
        face(label, pts[::-1], mat)


def stairs():
    for i in range(N):
        y = STAIR + i * RUN / N
        z = (i + 1) * DECK / N
        box("Flight", (SX, y, z - 0.065), (SX + 1.61, y + RUN / N, z), TREAD, 0.65, "SNBT")
    for x in (SX + 0.03, SX + 1.58):
        beam("Stringers", x, STAIR, LAND, 0.128, DECK - 0.064, 0.061, 0.128, STEEL)
        rail(x, STAIR, LAND, 0.08, DECK)
    # The landing: its outer edge, its back, and the front from the stair to the wing along the loft's edge.
    back = LAND + DOCK - 0.06
    rail(SX + 0.03, LAND, back, DECK, skip_first=True)
    rail_x(SX + 0.03, 10.90, back, DECK, (False, True))
    rail_x(SX + 1.58, WING + 0.06, LAND + 0.04, DECK, (False, False))
    rail(10.90, back, END, DECK, skip_first=True)
    rail(WING + 0.06, 0.24, LAND + 0.04, DECK)
    for z in (DECK + 0.47, DECK + 0.96):
        box("Balustrade", (WING, 0.25, z), (R, 0.33, z + 0.084), STEEL)
    for x in (WING + 0.06, 16.40, 17.42):
        box("Balustrade", (x - 0.04, 0.25, DECK), (x + 0.04, 0.33, DECK + 1.03), STEEL, 1, "WESN")
    boxes.append(((WING, 0.24, DECK), (R, 0.35, DECK + 1.04)))
    boxes.extend(
        [
            ((10.8, back, DECK), (10.99, END, DECK + 1.06)),
            ((WING - 0.01, 0.24, DECK), (WING + 0.13, LAND, DECK + 1.06)),
            ((PLAT, LAND, DECK), (PLAT + 0.16, LAND + DOCK, DECK + 1.06)),
        ]
    )


def room(label, x, y, b, z, ceiling, door, win, wall):
    # Internal workshop windows look into the rooms. The opening in the collision
    # matches the window, with narrow solid centre bars.
    def partition(v, w, h, t, skin=PAINT):
        box(label, (x, v, h), (x + 0.16, w, t), skin, 2.8, "WE", True)

    for a, d, h in [(y, door, 0), (door, door + 1.1, 2.25), (door + 1.1, win, 0), (win, win + 1.86, 2.28), (win + 1.86, b, 0)]:
        partition(a, d, z + h, ceiling)
    partition(win, win + 1.86, z, z + 0.96)
    for a, d, h, t in [(door, door + 1.1, z, z + 2.25), (win, win + 1.86, z + 0.96, z + 2.28)]:
        for v in (a, d):
            box("Joinery", (x - 0.035, v - 0.044, h), (x + 0.195, v + 0.044, t), WOOD, 1, "WESN", True)
        box("Joinery", (x - 0.035, a - 0.044, t - 0.04), (x + 0.195, d + 0.044, t + 0.06), WOOD, 1, "WEB", True)
    box("Joinery", (x - 0.065, win - 0.05, z + 0.93), (x + 0.2, win + 1.91, z + 1.01), WOOD, 1, "WET", True)
    box("Mullions", (x + 0.04, win + 0.91, z + 1), (x + 0.12, win + 0.95, z + 2.28), WOOD, 1, "WESN", True)
    box("Mullions", (x + 0.04, win, z + 1.96), (x + 0.12, win + 1.86, z + 2.0), WOOD, 1, "WEBT", True)
    box(label, (x, wall, z), (R, wall + 0.16, ceiling), PAINT, 2.9, "SNW", True)
    # The leaf's long axis is local +X, facing along workshop +Y (world -X).
    doors.append({"hinge": model_point((x + 0.08, door + 0.055, z + 0.018)), "rz": 180.0})


def interiors():
    room("Ground room", 11.12, 11.65, END, 0, DECK - 0.24, 12.23, 13.96, 11.49)
    room("Rear room", 13.55, 10.2, END, DECK, TOP, 10.98, 13.34, 10.04)


TUBE_ROWS = (3, 7.1, 11, 14.65)
TUBE_LINES = (2.05, 8.25)
NORTH_TUBE = 12.6


def practicals():
    # The last tube hangs over the north bay, which the loft no longer roofs.
    for x, y in [*((x, y) for y in TUBE_ROWS for x in TUBE_LINES), (NORTH_TUBE, TUBE_ROWS[0])]:
        box("Fluorescents", (x - 1.06, y - 0.158, 5.58), (x + 1.06, y + 0.158, 5.72), STEEL, 1, "WESNT")
        box("Fluorescents", (x - 1.01, y - 0.14, 5.56), (x + 1.01, y + 0.14, 5.58), TUBE, show="B", uv=(0, 0, 1, 1))
        for u in (x - 0.80, x + 0.80):
            box("Hangers", (u - 0.013, y - 0.013, 5.72), (u + 0.013, y + 0.013, TOP), STEEL, 1, "WESN")
        lamps.append(((x, y, 5.38), 8, (160, 138, 115)))
    for x, y, z in [
        (16.8, 4.68, 2.39),
        (16.8, 8.92, 2.39),
        (16.8, 14.65, 2.39),
        (16.8, 3.4, 5.59),
        (16.8, 8.2, 5.59),
        (16.8, 13.55, 5.59),
    ]:
        box("Sconces", (R - 0.18, y - 0.18, z - 0.14), (R, y + 0.18, z + 0.14), STEEL, 1, "SNBT")
        box("Sconces", (R - 0.18, y - 0.18, z - 0.14), (R, y + 0.18, z + 0.14), TUBE, show="W", uv=(0, 0, 1, 1))
        lamps.append(((x, y, z), 5.6, (254, 162, 78)))


def conduit():
    """The box is a separate power object. Continue its 32 mm steel tube in the shell, without collision."""
    label = "Mains conduit"

    def pipe(points, normal=(0, 0, 1), sides=6):
        # A run lies in one plane. Share a mitred ring at each change of direction.
        path, u = list(map(Vector, points)), Vector(normal)
        axes = [(b - a).normalized() for a, b in itertools.pairwise(path)]
        rings = []
        for p, before, after in zip(path, [axes[0], *axes], [*axes, axes[-1]]):
            tangent = (before + after).normalized()
            v = tangent.cross(u) / tangent.dot(before)
            rings.append(
                [
                    p + 0.016 * (u * math.cos(angle) + v * math.sin(angle))
                    for angle in (math.tau * i / sides for i in range(sides))
                ]
            )
        for a, b in itertools.pairwise(rings):
            for i in range(sides):
                face(label, (a[i - 1], a[i], b[i], b[i - 1]), STEEL, 1)

    # build_mains_box: local (0.075, 0.075, 0.500), turned 90 degrees about Z. Match the ten
    # sides at the joint, enclosing the 1 mm black insert. Change to six inside the first saddle.
    # Subtract the houses.lua placement before converting to Blender's single precision.
    x, y, start = plan((2765.369 - 0.075 - 2803.398, -1618.741 + 0.075 + 1573.805, 11.372 + 0.500 - 20.297))
    pipe([(x, y, start), (x, y, 2.17)], (0, 1, 0), 10)
    for level in (2.17, 3.7, 5.22):
        box(label, (x - 0.066, 0.24, level - 0.025), (x + 0.066, 0.26, level + 0.025), STEEL, 0.5, "WENBT")
        box(label, (x - 0.024, 0.26, level - 0.021), (x + 0.024, y + 0.024, level + 0.021), STEEL, 0.5, "WENBT")

    # Below the trusses, level with the fitting bodies. Both elbows have a short 45 degree section.
    z, cross, end = 5.65, 2.48, NORTH_TUBE
    pipe([(x, y, 2.17), (x, y, z - 0.1), (x, y + 0.1, z), (x, 1.15, z)], (1, 0, 0))
    pipe(
        [
            (x, 1.15, z),
            (x, cross - 0.1, z),
            (x + 0.1, cross, z),
            (end - 0.1, cross, z),
            (end, cross + 0.1, z),
            (end, TUBE_ROWS[0] - 0.15, z),
        ]
    )

    def hanger(a, b, top):
        box(label, (a - 0.012, b - 0.012, z), (a + 0.012, b + 0.012, top), STEEL, 1, "WESN")

    hanger(x, 1.15, TOP - 0.35)
    # Coupling where the two bend planes meet under the first truss.
    box(label, (x - 0.025, 1.125, z - 0.024), (x + 0.025, 1.175, z + 0.024), STEEL, 0.5)
    for a in (4.65, 10.85):
        hanger(a, cross, TOP - 0.48)
    for a in TUBE_LINES:
        # Suspended T junction with a cover underneath. Through-wire the cases in each row.
        box(label, (a - 0.012, cross - 0.012, z + 0.08), (a + 0.012, cross + 0.012, TOP), STEEL, 1, "WESN")
        box(label, (a - 0.115, cross - 0.09, z - 0.08), (a + 0.115, cross + 0.09, z + 0.08), STEEL, 0.6, "WESNT")
        box(label, (a - 0.125, cross - 0.1, z - 0.1), (a + 0.125, cross + 0.1, z - 0.08), STEEL, 0.4)
        pipe([(a, cross + 0.08, z), (a, TUBE_ROWS[0] - 0.15, z)], (1, 0, 0))
        for b, c in itertools.pairwise(TUBE_ROWS):
            pipe([(a, b + 0.15, z), (a, c - 0.15, z)], (1, 0, 0))
        for b in (5.04, 9.04, 13.05):
            hanger(a, b, TOP - 0.35)
    return make_part(label, game)


def write_mesh(g, parts, transform):
    names = texture_names(g)
    for ob in parts:
        me = ob.data
        me.calc_loop_triangles()
        offset = len(g.vertices)
        luminous = {i for p in me.polygons if me.materials[p.material_index].name == TUBE for i in p.loop_indices}
        for loop in me.loops:
            i = loop.index
            g.vertices.append(dff.Vector(*transform(me.vertices[loop.vertex_index].co)))
            u, v = me.uv_layers.active.data[i].uv
            g.uv_layers[0].append(dff.TexCoords(u, 1 - v))
            for layer, colors in [("Day", g.prelit_colors), ("Night", g.extensions["extra_vert_color"].colors)]:
                rgb = me.color_attributes[layer].data[i].color_srgb
                if i in luminous:
                    rgb = (1, 0.93, 0.77, 1)
                colors.append(dff.RGBA(*(round(c * 255) for c in rgb)))
        for tri in me.loop_triangles:
            name = me.materials[tri.material_index].name
            if name not in names:
                names.append(name)
                m = copy.deepcopy(geo.materials[0])
                m.textures[0].name = name
                m.color = dff.RGBA(255, 255, 255, 255)
                g.materials.append(m)
            a, b, c = [offset + i for i in tri.loops]
            g.triangles.append(dff.Triangle(b, a, names.index(name), c))
    assert len(g.vertices) == len(g.prelit_colors) == len(g.extensions["extra_vert_color"].colors)
    assert len(g.vertices) < 65536


def box_surface(material):
    # SA reads box lighting from byte 3 (DragonFF's brightness). Faces use TFace.light.
    return col.TSurface(material, 0, COL_LIGHT, 0)


def moving_part(ob, name, lo, hi, surface):
    leaf = read_dff(native("lbeachblok1z_lae2.dff"))
    clump = leaf.clumps[0]
    clump.frame_list[0].name = name
    g = dff.Geometry()
    g.uv_layers = [[]]
    g.extensions["extra_vert_color"] = dff.ExtraVertColorExtension([])
    centre = tuple((a + b) / 2 for a, b in zip(lo, hi))
    radius = round(math.dist(lo, hi) / 2 + 0.013, 2)
    g.bounding_sphere = dff.Sphere(*centre, radius)
    g.export_flags.update(export_normals=False, light=False)
    clump.geometry_list = [g]
    write_mesh(g, [ob], tuple)
    (TEMP / (name + ".dff")).write_bytes(leaf.write_memory(0x36003))
    m = col.ColModel()
    m.model_name = name
    m.version = 3
    m.bounds = col.TBounds(lo, hi, centre, radius)
    m.boxes = [col.TBox(m.bounds.min, m.bounds.max, box_surface(surface))]
    (TEMP / (name + ".col")).write_bytes(col.coll(m).write_memory())


def export_shutters():
    # Mirror the roll on the inside. Preserve the UVs and the two sets of
    # street colours at the original corners. The extra lip runs in the jambs.
    data = trim_txd(native("eastbeach2a_lae2.txd"), {"alleydoor8"})
    path = TEMP / "eb_shutters.txd"
    path.write_bytes(data)
    subprocess.run(
        ["node", str(ROOT / "tools/trailer_shells/txd_png.mjs"), str(path), str(TEMP / "tex")],
        env={**os.environ, "GTA_SCOUT": str(SCOUT)},
        check=True,
    )
    for name, a, b, h, indices in BAYS:
        w = (b - a) / 2 + 0.018
        z = h / 2
        lo, hi = (-w, -0.04, -z), (w, 0.04, z + 0.035)
        box(name, lo, hi, "alleydoor8", show="WENBT", uv=(0, 0, 1, 1))
        corners = [(-w, -0.04, -z), (w, -0.04, -z), (w, -0.04, z + 0.035), (-w, -0.04, z + 0.035)]
        face(name, corners, "alleydoor8", uv=[(stock.uv_layers[0][i].u, 1 - stock.uv_layers[0][i].v) for i in indices])
        ob = make_part(name, refs)
        bake([ob], interior=True, lamps=[((0, 2, 2.3), 5, (140, 112, 81))])
        for layer, colors in [("Day", stock.prelit_colors), ("Night", stock.extensions["extra_vert_color"].colors)]:
            for j, i in zip(ob.data.polygons[-1].loop_indices, indices):
                ob.data.color_attributes[layer].data[j].color_srgb = tuple(x / 255 for x in colors[i])
        moving_part(ob, name, lo, hi, 56)
        ob.location = ((a + b) / 2, 0.08, z)
        ob["open_z"] = z + h + 0.025
    # Stock facade for the editable scene. The final building already has
    # these faces, so this collection is excluded from its export.
    for idx in [*range(550, 562), *range(572, 587), 532, 533, 535, 536, 538, 539, 540, 541, 542]:
        t = stock.triangles[idx]
        js = (t.a, t.b, t.c)
        if any(abs(plan(stock.vertices[i])[0] - 8) > 12 for i in js):
            continue
        face(
            "Original frontage",
            [plan(stock.vertices[i]) for i in js],
            texture_names(stock)[t.material],
            uv=[(stock.uv_layers[0][i].u, 1 - stock.uv_layers[0][i].v) for i in js],
        )
    make_part("Original frontage", refs)


def export_leaf():
    box("Door", (0, -0.025, 0), (0.99, 0.025, 2.18), DOOR, show="SN", uv=(0, 0, 1, 1))
    box("Door", (0, -0.025, 0), (0.99, 0.025, 2.18), WOOD, 1, "WEBT")
    ob = make_part("Door", refs)
    bake([ob], interior=True, lamps=[((0.5, -1.6, 2.33), 4, (101, 73, 51)), ((0.5, 1.6, 2.33), 4, (105, 78, 55))])
    moving_part(ob, NAME + "_door", (0, -0.025, 0), (0.99, 0.025, 2.18), 0)
    for i, d in enumerate(doors):
        leaf_ob = ob if i == 0 else ob.copy()
        if i:
            refs.objects.link(leaf_ob)
        leaf_ob.location = plan(d["hinge"])
        leaf_ob.rotation_euler.z = math.radians(d["rz"] - 90)


def build():
    structure()
    stairs()
    interiors()
    # Last, so the rooms' doors keep their places in houses.lua. Hung on the north jamb, it opens clear of the chain.
    doors.append({"hinge": model_point((WICKET[1] - 0.055, 0.12, 0.018)), "rz": 270.0})
    practicals()
    workshop()
    parts = [make_part(k, game) for k in batches]
    bake(parts, lamps=lamps, interior=True)
    # Keep the fine pipework out of the original shell's occlusion bake.
    run = conduit()
    bake([run], lamps=lamps, interior=True)
    parts.append(run)
    print(summary(parts))
    write_mesh(geo, parts, model_point)
    (TEMP / (NAME + ".dff")).write_bytes(building.write_memory(0x36003))
    print("Exported", len(geo.triangles), "triangles", len(geo.vertices), "vertices")
    return parts


def workshop():
    # Service bench and red drawer chests sit clear of the parking bays.
    def cabinet(x, y, w, d, h, front, side="S", body=STEEL):
        lo, hi = (x, y, 0), (x + w, y + d, h)
        box("Cabinets", lo, hi, body, 1, "WESNT".replace(side, ""), True)
        box("Faces", lo, hi, front, show=side, uv=(0, 0, 1, 1))

    cabinet(-0.68, 15.57, 1.76, 0.80, 2.2, "lockers")
    cabinet(1.22, 15.54, 1.18, 0.80, 1.25, "tool_store")
    cabinet(2.58, 15.65, 1.87, 0.72, 0.97, "tool_store2", body=WOOD)
    cabinet(4.46, 15.65, 1.87, 0.72, 0.97, "tool_store2", body=WOOD)
    box("Worktop", (2.50, 15.52, 0.97), (6.39, 16.38, 1.065), WOOD, 1.5, "WESBT")
    box("Toolboard", (2.7, 16.29, 1.19), (6.17, 16.35, 2.38), "toolwall1", show="S", uv=(0, 0, 1, 1))
    cabinet(6.59, 15.61, 1.12, 0.73, 1.31, "tool_store")
    cabinet(7.94, 15.75, 2.39, 0.62, 2.2, "sw_gasshelves")
    for x in (7.97, 9.14, 10.30):
        box("Rack", (x - 0.032, 15.70, 0), (x + 0.032, 15.84, 2.25), STEEL, 1, "WES")
    for z in (0.085, 0.698, 1.43, 2.2):
        box("Rack", (7.9, 15.65, z), (10.37, 16.39, z + 0.055), STEEL, 1, "WESBT")
    # The original SA body shop fascia. No additional business or survivor branding.
    box("Fascia", (1.88, 16.22, 3.11), (8.2, 16.39, 4.86), STEEL, 1, "WEBT")
    box("Fascia", (1.88, 16.217, 3.11), (8.2, 16.39, 4.86), "ws_transfender_dirty", show="S", uv=(0, 0, 1, 1))
    lamps.append(((5, 15.35, 4.1), 4, (167, 139, 105)))
    for y in (5.5, 12.65):
        cabinet(-0.99, y, 0.61, 1.5, 2.0, "lockers", "E")
    cabinet(-0.99, 3.58, 0.65, 1.26, 1.27, "tool_store", "E")
    for y in (7.42, 11.96):
        box("Shutter", (L, y, 0), (L + 0.19, y + 0.16, 3.48), STEEL, 1, "ESN", True)
    box("Shutter", (L, 7.42, 3.38), (L + 0.35, 12.12, 3.71), STEEL, 1, "ESNBT")
    box("Shutter", (L, 7.58, 0), (L + 0.05, 11.96, 3.38), "ws_garagedoor2_green", show="E", uv=(0, 0, 1, 1))
    box("Notice", (L, 2.16, 1.52), (L + 0.012, 2.81, 1.94), "sign_caution", show="E", uv=(0.01, 0.51, 0.49, 0.99))
    box("Drain", (0.17, 4.15, 0.008), (9.16, 4.35, 0.008), "grate_zedcit1", show="T", uv=(0, 0, 42, 1))
    for x, y, z, w, h, pic in [
        (13.36, 16.38, 1.52, 2.93, 1.1, "cj_painting30"),
        (14.96, 11.47, 1.40, 1.75, 1.04, "cj_painting27"),
        (14.64, 16.38, 4.77, 2.05, 1.14, "cj_painting27"),
    ]:
        box("Frames", (x - 0.05, y - 0.028, z - 0.05), (x + w + 0.05, y + 0.01, z + h + 0.05), WOOD, 1.1, "WESBT")
        box("Prints", (x, y - 0.04, z), (x + w, y, z + h), pic, show="S", uv=(0, 0, 1, 1))
    for x, y, w, d, z in [(12.16, 7.05, 3.65, 3.93, 0), (12.86, 12.02, 3.47, 3.54, 0), (14.0, 11.02, 3.1, 4.56, DECK)]:
        box("Rugs", (x, y, z + 0.012), (x + w, y + d, z + 0.012), "wh_rug1", show="T", uv=(0, 0, 1, 1))
    for x, y, z in [(13.16, 15.91, 0), (16.26, 15.91, 0), (15.82, 10.93, 0), (14.49, 15.93, DECK)]:
        box("Nightstands", (x - 0.33, y - 0.29, z), (x + 0.33, y + 0.29, z + 0.67), WOOD, 1, "WENT", True)
        box(
            "Nightstands",
            (x - 0.33, y - 0.29, z),
            (x + 0.33, y + 0.29, z + 0.67),
            "tool_store2",
            show="S",
            uv=(0, 0, 0.45, 0.74),
        )
        if x == 16.26:
            continue
        box("Table lamps", (x - 0.07, y - 0.07, z + 0.67), (x + 0.07, y + 0.07, z + 1.02), WOOD, 1, "WESN")
        for j in range(8):

            def point(i, h, r, x=x, y=y, z=z):
                a = i * math.pi / 4
                return (x + r * math.cos(a), y + r * math.sin(a), z + h)

            face(
                "Table lamps",
                [point(j, 0.97, 0.215), point(j + 1, 0.97, 0.215), point(j + 1, 1.21, 0.128), point(j, 1.21, 0.128)],
                TUBE,
                uv=(0.12, 0.12, 0.26, 0.31),
            )
        lamps.append(((x, y - 0.32, z + 1.04), 3.65, (240, 144, 58)))
    for x, z in [(14.77, 0), (15.94, DECK)]:
        box("Bedstead", (x - 1, 13.74, z + 0.012), (x + 1, 16.28, z + 0.33), WOOD, 1.6, "WESB")
        box("Bedstead", (x - 1.03, 16.2, z), (x + 1.03, 16.36, z + 1.13), WOOD, 1.7, "WEST", True)
        box("Mattress", (x - 0.97, 13.78, z + 0.33), (x + 0.97, 16.2, z + 0.59), "cj_mattress2", 2, "WEST")
        box("Quilt", (x - 0.99, 13.76, z + 0.25), (x + 0.99, 15.54, z + 0.641), "cj_kit_bag", 1.95, "WESNT")
        for u in (x - 0.46, x + 0.46):
            box(
                "Pillows",
                (u - 0.42, 15.59, z + 0.59),
                (u + 0.42, 16.14, z + 0.76),
                "bdup_pillow",
                show="WESNT",
                uv=(0.11, 0.12, 0.89, 0.91),
            )
        boxes.append(((x - 1, 13.74, z), (x + 1, 16.2, z + 0.64)))
    # Build in the big fittings so their shadows and brightness match the shell.
    fabric = "mp_apt1_sofatest"
    box("Settee", (12.02, 7.63, 0.012), (13.02, 10.37, 0.34), fabric, 1.1, "WESNB")
    box("Settee", (12.02, 7.63, 0.34), (12.29, 10.37, 1.02), fabric, 1.1, "WESNT")
    for v in (7.63, 10.17):
        box("Settee", (12.29, v, 0.34), (13.04, v + 0.20, 0.71), fabric, 0.7, "ESNT")
    for v in (7.845, 8.625, 9.405):
        box("Settee", (12.29, v, 0.34), (13.04, v + 0.75, 0.50), fabric, 0.87, "ESNT")
        box("Settee", (12.29, v, 0.50), (12.44, v + 0.75, 0.94), fabric, 0.93, "ESNT")
    boxes.extend([((12.02, 7.63, 0), (12.32, 10.37, 1.02)), ((12.32, 7.63, 0), (13.04, 10.37, 0.57))])

    def table(x, y, w, d, h):
        box("Tables", (x - w, y - d, h - 0.085), (x + w, y + d, h), WOOD, 1.15, solid=True)
        for u in (x - w + 0.08, x + w - 0.08):
            for v in (y - d + 0.08, y + d - 0.08):
                box("Tables", (u - 0.048, v - 0.048, 0.008), (u + 0.048, v + 0.048, h - 0.085), WOOD, 1, "WESN", True)

    table(14.17, 9.02, 0.395, 0.76, 0.48)
    table(8.75, LAND + 0.85, 0.6, 0.4, 0.815)  # the break table, under the landing
    box("TV unit", (16.71, 7.84, 0), (R, 10.07, 0.59), WOOD, 1, "WSNT", True)
    box("TV unit", (16.80, 8.27, 0.59), (17.46, 9.63, 1.56), STEEL, 1, "SNT", True)
    box("TV unit", (16.80, 8.27, 0.59), (17.46, 9.63, 1.56), "mp_cj_big_telly1", show="W", uv=(0, 0.51, 1, 1))
    box("Kitchen", (16.67, 1.88, 0), (R, 4.92, 0.92), WOOD, 1, "SN", True)
    box("Kitchen", (16.67, 1.88, 0), (R, 4.92, 0.92), "cj_kitchdoor", show="W", uv=(0, 0, 4, 1))
    box("Kitchen", (16.60, 1.85, 0.92), (R, 4.95, 1.01), CAST, 1, "WSNT", True)
    box("Kitchen", (16.75, 2.28, 1.01), (17.34, 3.16, 1.04), STEEL, 1, "WESNT")
    box("Kitchen", (17.32, 2.72, 1.04), (17.38, 2.78, 1.37), STEEL)
    box("Kitchen", (17.11, 2.72, 1.325), (17.34, 2.78, 1.37), STEEL)
    for v in (2, 2.78, 3.56):
        box("Kitchen", (17.06, v, 1.64), (R, v + 0.76, 2.35), WOOD, 1, "SNBT", True)
        box("Kitchen", (17.06, v, 1.64), (R, v + 0.76, 2.35), "cj_kitchdoor", show="W", uv=(0, 0, 1, 1))


def furnishings():
    # Stock objects are placed by the resource. Anchor each pivot on the floor
    # using the centre of its rotated visual footprint.
    layout = [
        (2147, 16.98, 1.33, 0, -90),
        (1810, 8.75, LAND + 0.21, 0, 180),
        (1810, 8.75, LAND + 1.49, 0, 0),
        (948, 16.96, 5.78, 0, 0),
        (948, 16.92, 10.94, 0, 0),
        (948, 16.95, 15.91, 0, 0),
        (2025, 16.94, 12.86, 0, -90),
        (2173, 16.96, 4.15, DECK, -90),
        (1671, 15.94, 4.20, DECK, 90),
        (2007, 17.18, 1.98, DECK, -90),
        (948, 16.83, 5.91, DECK, 0),
        (2200, 17.1, 8.45, DECK, -90),
    ]
    result = []
    from tools.sa_style_survey import ide_models

    models = {m["id"]: m["name"] for m in ide_models(GTA)}
    for mid, x, y, z, yaw in layout:
        model = read_dff(native(models[mid] + ".dff")).clumps[0]
        assert len(model.frame_list) == 1
        points = [v for g in model.geometry_list for v in g.vertices]
        a = math.radians(yaw)
        cx, cy = [(min(q[j] for q in points) + max(q[j] for q in points)) / 2 for j in (0, 1)]
        pivot = (x - cx * math.cos(a) + cy * math.sin(a), y - cx * math.sin(a) - cy * math.cos(a), z - min(q.z for q in points))
        result.append({"model": mid, "pos": model_point(pivot), "rz": (90 + yaw) % 360})
    return result


def carve(box, lo, hi):
    # Subtract only the usable volume. Preserve the shopfront, garden, adjacent
    # wings and upper storeys even when a stock solid spans several of them.
    a, b = list(box.min), list(box.max)
    if any(lo[i] >= b[i] or hi[i] <= a[i] for i in range(3)):
        yield box
        return
    for i in range(3):
        if a[i] < lo[i]:
            end = b.copy()
            end[i] = lo[i]
            yield col.TBox(tuple(a), tuple(end), box.surface)
            a[i] = lo[i]
        if b[i] > hi[i]:
            start = a.copy()
            start[i] = hi[i]
            yield col.TBox(tuple(start), tuple(b), box.surface)
            b[i] = hi[i]


def export_col():
    archive = parse_col_library(native("lae2_1.col"))
    c = col.coll()
    c.load_memory(next(data for k, data in archive.items() if k.lower() == "lbeachblok1z_lae2"))
    m = c.models[0]
    assert len(m.boxes) == 10 and len(m.mesh_faces) == 353
    for x, y, z, a, b, h in [(L, 0, 0, R, END, TOP)]:
        lo, hi = model_point((x, b, z)), model_point((a, y, h))
        m.boxes = [piece for original in m.boxes for piece in carve(original, lo, hi)]

    def add_quad(points, material):
        i = len(m.mesh_verts)
        m.mesh_verts.extend(model_point(p) for p in points)
        # COL faces have clockwise winding when viewed from the collidable side.
        m.mesh_faces.extend(
            [col.TFace(i, i + 2, i + 1, material, COL_LIGHT), col.TFace(i, i + 3, i + 2, material, COL_LIGHT)]
        )

    # Remove the two shutter faces, updating the original broad-phase groups.
    for f in m.mesh_faces[45:47]:
        assert all(abs(plan(m.mesh_verts[j])[1]) < 0.05 for j in (f.a, f.b, f.c))
    del m.mesh_faces[45:47]
    m.face_groups = [g._replace(start=g.start - 2 * (g.start > 46), end=g.end - 2 * (g.end > 46)) for g in m.face_groups]
    start = len(m.mesh_faces)
    step = RUN / N
    h = DECK / N
    y0, y1 = STAIR, LAND - step / 2

    def slope(x):
        return [(x, y0, h / 2), (x, y1, DECK)]

    west, east = SX - 0.01, SX + 1.63
    l, t = slope(west)
    r, u = slope(east)
    # Each tread centre is on the ramp. Last half-tread is the level transition.
    add_quad([l, r, u, t], 0)
    add_quad([t, u, (east, LAND, DECK), (west, LAND, DECK)], 0)
    for x in (SX + 0.03, SX + 1.58):
        side = [(x, y0, 0), (x, y1, DECK - 0.18), (x, y1, DECK + 1.08), (x, y0, 1.15)]
        add_quad(side, 0)
        add_quad(side[::-1], 0)
    # Solid underside and riser, avoiding an invisible block across the well.
    add_quad([(west, y0, 0), (west, y1, DECK - 0.18), (east, y1, DECK - 0.18), (east, y0, 0)], 0)
    add_quad([(west, y0, 0), (east, y0, 0), r, l], 0)
    m.face_groups.append(
        col.TFaceGroup(
            model_point((SX - 0.07, LAND, -0.01)), model_point((SX + 1.73, STAIR - 0.02, DECK + 1.10)), start, len(m.mesh_faces) - 1
        )
    )
    for lo, hi in boxes:
        x, y, z = lo
        a, b, hgt = hi
        m.boxes.append(col.TBox(model_point((x, b, z)), model_point((a, y, hgt)), box_surface(0)))
        proxy = bpy.data.objects.new("COL_box", None)
        proxy.empty_display_type = "CUBE"
        proxy.location = (Vector(hi) + Vector(lo)) / 2
        proxy.scale = (Vector(hi) - Vector(lo)) / 2
        collision.objects.link(proxy)
    mesh_object("COL_ramp", [l, r, u, t], [(0, 1, 2, 3)], collision)
    collision.hide_render = collision.hide_viewport = True
    print("Collision", len(m.boxes), len(m.mesh_faces))
    (TEMP / (NAME + ".col")).write_bytes(c.write_memory())


parts = build()
export_col()
export_leaf()
export_shutters()
props = furnishings()


def room_bounds(x, y, z, a, b, c):
    lo, hi = model_point((x, b, z)), model_point((a, y, c))
    return [round(v, 4) for pair in zip(lo, hi) for v in pair]


rooms = [
    room_bounds(L, 0.24, 0, 10.8, END, TOP),
    room_bounds(WING, 0.24, 0, R, 6.72, DECK - 0.24),
    room_bounds(11.13, LAND, 0, R, 11.49, DECK - 0.24),
    room_bounds(11.28, 11.65, 0, R, END, DECK - 0.24),
    room_bounds(13.71, 10.2, DECK, R, END, TOP),
]
(TEMP / "placement.json").write_text(json.dumps({"doors": doors, "props": props, "rooms": rooms}, indent=2))


# Keep the working model editable and self-contained. Permanent game lights are
# vertex colours. The Blender lights preview the same fitting positions.
scene = bpy.context.scene
scene["model_id"] = 17541
scene["origin_world"] = tuple(PIVOT + ORIGIN)
scene["yaw_degrees"] = 90
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1600, 900
scene.render.resolution_percentage = 100
scene.world = bpy.data.worlds.new("Dusk")
scene.world.color = (0.065, 0.075, 0.10)
for i, (position, radius, color) in enumerate(lamps):
    lamp = bpy.data.lights.new("Tube" if i < 9 else "Practical", "POINT")
    lamp.color = tuple((v / max(color)) ** 2 for v in color)
    lamp.energy = 370 if i < 9 else (100 if radius > 4 else 50)
    lamp.shadow_soft_size = 0.84 if i < 9 else 0.25
    obj = bpy.data.objects.new(lamp.name, lamp)
    obj.location = position
    lights.objects.link(obj)
for p in props:
    ref = bpy.data.objects.new(f"Stock_{p['model']}", None)
    ref.location = plan(p["pos"])
    ref.rotation_euler.z = math.radians(p["rz"] - 90)
    ref.empty_display_size = 0.25
    ref["model"] = p["model"]
    refs.objects.link(ref)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        space = area.spaces.active
        space.region_3d.view_perspective = "CAMERA"
        space.overlay.show_overlays = False
        space.shading.color_type = "TEXTURE"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "tools/blender/east_beach.blend"), compress=True)
