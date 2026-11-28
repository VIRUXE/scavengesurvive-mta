"""The bin bags, tied shut and torn open: box_models' wbox_binbag, wbox_rubbishbag and wbox_trashbag (the BinBag,
RubbishBag and TrashBag items) and prop_models' binbag_open, rubbishbag_open and trashbag_open, with their textures.

    python -m tools.make_bags              textures, models, props.lua and meta.xml
    python -m tools.make_bags txd          binbags.txd and the closed bags' txds from the PNGs
    python -m tools.make_bags models       the six dff and col (Blender + DragonFF)
    python -m tools.make_bags preview DIR  renders of the six (texture times day prelight) into DIR

The closed bags (CLOSED: radius, height, seed) take the place of the parts tools/extract_world_boxes.py cut out of
GTA's BlackBag models (tools/world_boxes.py PARTS `made`), same ids, file names, footprint and height: a full sack
sitting on the ground, lumpy with what it holds, its plastic gathered in pleats up to a tied neck with the two ears
of the knot above it, closed underneath since it is carried. Each brings bag_plastic in a TXD of its own name.

items draws one of the torn ones in place of a BinBag, RubbishBag or TrashBag that was torn open (items/server/spill.lua,
smallitems.lua TORN_BAG_MODELS). Each is modelled from nothing (BAGS: the closed bag's radius, the height the emptied
sack slumps to, the compass angle its split side faces, a seed): a sack with its top torn off, standing as a crumpled,
pleated wall round an open mouth, sagging to one side, and split down the other, where the wall lies flat on the
ground as a tongue of plastic with its inside up. The wall is one skin from the base up the outside, over the ragged
rim and down the inside to the floor, so nothing shows through; two twisted tails of the torn knot hang off the rim.

Textures (tools/data/bag_hd/binbags, see the README there): bag_plastic on the outside, v running from the base to
the rim along the pleats; bag_inside on the inside; bag_torn on the band either side of the rim, its torn edge at
the rim. Day and night prelight are painted per ring: darker towards the ground and down inside the sack, and as dark
overall as the closed bags' own (about 0.2), so a torn bag is no paler than the bags lying beside it.
Origin: the centre of the base, z = 0 on the ground, as the closed bags of box_models.
"""
from __future__ import annotations

import math
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ROOT / "resources" / "[scavengesurvive]" / "prop_models" / "files"
SOURCE = ROOT / "tools" / "data" / "bag_hd" / "binbags"
TXD = "binbags"
TEXTURES = {"bag_plastic": (512, 512), "bag_inside": (256, 256), "bag_torn": (256, 128)}
SEGMENTS = 28
BOX_FILES = ROOT / "resources" / "[scavengesurvive]" / "box_models" / "files"

# file of box_models: radius (m), height with the knot (m), seed of its lumps and pleats
CLOSED = {
    "wbox_binbag": (0.46, 0.87, 21),
    "wbox_rubbishbag": (0.46, 0.70, 22),
    "wbox_trashbag": (0.38, 0.50, 23),
}
CLOSED_SEGMENTS = 20
# A closed bag's rings from the ground to the tied neck: (radius, height) in units of its radius and height, how
# deep the pleats cut there (of the radius) and the ring's day light
CLOSED_RINGS = [
    ((0.62, 0.00), 0.00, 0.13),
    ((0.96, 0.09), 0.02, 0.17),
    ((1.00, 0.30), 0.03, 0.24),
    ((0.92, 0.52), 0.05, 0.30),
    ((0.70, 0.71), 0.08, 0.34),
    ((0.38, 0.83), 0.09, 0.33),
    ((0.14, 0.89), 0.04, 0.27),
    ((0.09, 0.92), 0.01, 0.24),
]

# name: port model id, radius of the closed bag (m), height the torn one slumps to (m), the compass angle (degrees
# from +X) its split side faces, seed of its pleats and rags
BAGS = {
    "binbag_open": (20323, 0.47, 0.38, 250, 3),
    "rubbishbag_open": (20324, 0.47, 0.33, 300, 11),
    "trashbag_open": (20325, 0.38, 0.25, 215, 5),
}

# The skin's rings from the base up the outside, over the rim and down the inside: (radius, height) in units of the
# bag's radius and slumped height, where the wall stands and where it lies split on the ground, then the surface the
# band up to the next ring is drawn with and the ring's day light where it stands and where it lies.
RINGS = [
    ((0.90, 0.00), (0.92, 0.000), "plastic", 0.17, 0.15),
    ((1.07, 0.30), (1.12, 0.050), "plastic", 0.25, 0.17),
    ((0.88, 0.76), (1.32, 0.085), "plastic", 0.33, 0.18),
    ((0.68, 0.98), (1.50, 0.075), "torn", 0.38, 0.20),
    ((0.57, 1.06), (1.66, 0.050), "torn", 0.56, 0.52),
    ((0.50, 0.82), (1.48, 0.110), "inside", 0.26, 0.36),
    ((0.42, 0.36), (1.02, 0.130), "inside", 0.18, 0.30),
    ((0.22, 0.12), (0.46, 0.130), "inside", 0.13, 0.23),
]
RIM = 4  # the ring that is the torn edge
SPLIT_WIDTH = 62  # degrees either side of the split's middle over which the wall goes from lying to standing
SAG = 0.38  # the standing wall is this much lower on its sagging side
LEAN = 0.10  # and its upper rings lean this far (of the radius) away from the split
PLEAT, RAG = 0.10, 0.13  # how far the pleats move the wall, and the rags the rim, in units of the radius
TAIL = (0.26, 0.06)  # a tail of the knot, a twisted ribbon: its length and width at the root (m)


def props_rows() -> list[dict]:
    return [{"id": spec[0], "name": name, "dist": 120, "prop_txd": TXD} for name, spec in BAGS.items()]


def bag_mesh(name: str):
    """The bag as plain lists: verts [(x, y, z)], faces [(vertex indices, surface, [(u, v)], [day light])]."""
    import random

    _id, radius, height, split, seed = BAGS[name]
    rnd = random.Random(seed)
    phase = [rnd.uniform(0, 2 * math.pi) for _ in range(8)]
    split_at = math.radians(split)
    n = SEGMENTS
    rag = [rnd.uniform(-1, 1) for _ in range(n)]

    def pleat(a, k):
        return 0.5 * math.sin(5 * a + phase[k]) + 0.3 * math.sin(9 * a + phase[k + 1]) + 0.2 * math.sin(14 * a + phase[k + 2])

    def lying(a):  # 1 in the middle of the split side, 0 where the wall stands
        d = abs((a - split_at + math.pi) % (2 * math.pi) - math.pi)
        t = max(0.0, 1.0 - d / math.radians(SPLIT_WIDTH))
        return t * t * (3 - 2 * t)

    verts, rings, lights, along = [], [], [], []
    for k, (stand, lie, _surface, light_up, light_down) in enumerate(RINGS):
        ring, ring_light = [], []
        for j in range(n):
            a = 2 * math.pi * j / n
            t = lying(a)
            fold = pleat(a, 0) * (1.0 if 0 < k < 6 else 0.3)
            r = stand[0] + PLEAT * fold
            z = stand[1] * (1.0 - SAG * (0.5 + 0.5 * math.cos(a - split_at - 2.2)))
            z *= 1.0 + 0.16 * pleat(a, 3) * (1.0 if 1 < k < 6 else 0.0)
            if k == RIM:
                r += RAG * rag[j] * 0.6
                z += RAG * (abs(rag[j]) * 1.4 - 0.3)
            r = r * (1 - t) + (lie[0] + (RAG * rag[j] if k == RIM else 0.05 * fold)) * t
            z = z * (1 - t) + lie[1] * (1.0 + 0.5 * pleat(a, 4)) * t
            lean = LEAN * min(1.0, stand[1]) * (1 - t)
            x = radius * (r * math.cos(a) - lean * math.cos(split_at))
            y = radius * (r * math.sin(a) - lean * math.sin(split_at))
            ring.append(len(verts))
            verts.append((x, y, max(0.0, z * height)))
            light = light_up * (1 - t) + light_down * t
            ring_light.append(max(0.06, min(1.0, light * (1.0 + 0.22 * fold))))
        rings.append(ring)
        lights.append(ring_light)
    for k in range(len(RINGS)):  # how far along the skin each ring lies, for v
        step = 0.0 if k == 0 else math.dist(RINGS[k][0], RINGS[k - 1][0]) * radius
        along.append((along[-1] if along else 0.0) + step)

    faces = []

    def uv(k, turn, surface, top):
        if surface == "torn":  # the torn edge of the strip at the rim
            return (turn * 6.0 / n, 1.0 if top else 0.0)
        return (turn * (2.0 if surface == "plastic" else 3.0) / n, along[k] / 0.55)

    for k in range(len(RINGS) - 1):
        surface = RINGS[k][2]
        for j in range(n):
            m = (j + 1) % n
            corners = [(k, j, j), (k, m, j + 1), (k + 1, m, j + 1), (k + 1, j, j)]
            faces.append((
                [rings[c[0]][c[1]] for c in corners],
                surface,
                [uv(c[0], c[2], surface, (c[0] == RIM)) for c in corners],
                [lights[c[0]][c[1]] for c in corners],
            ))
    # the floor of the sack
    last = len(RINGS) - 1
    centre = len(verts)
    verts.append((-radius * LEAN * 0.2 * math.cos(split_at), -radius * LEAN * 0.2 * math.sin(split_at), 0.07 * height + 0.02))
    for j in range(n):
        m = (j + 1) % n
        faces.append((
            [rings[last][j], rings[last][m], centre],
            "inside",
            [uv(last, j, "inside", False), uv(last, j + 1, "inside", False), ((j + 0.5) * 3.0 / n, (along[last] + 0.12) / 0.55)],
            [lights[last][j], lights[last][m], 0.1],
        ))
    # the two halves of the knot: twisted tails hanging off the rim away from the split
    for turn, droop in ((150, 1.0), (212, 0.6)):
        j = round(((split + turn) % 360) / 360 * n) % n
        root = verts[rings[RIM][j]]
        a = 2 * math.pi * j / n
        out = (math.cos(a), math.sin(a))
        length, thick = TAIL[0] * (0.8 + 0.4 * rnd.random()), TAIL[1]
        steps, sides, prev = 4, 3, None
        for s in range(steps + 1):
            f = s / steps
            reach = length * (math.sin(f * 1.9) * 0.75)
            lift = length * (0.25 * math.sin(f * math.pi) - 0.8 * droop * f * f)
            mid = (root[0] + out[0] * reach, root[1] + out[1] * reach, max(0.015, root[2] + lift))
            w = thick * (1 - 0.8 * f)
            loop = []
            for q in range(sides):
                b = 2 * math.pi * q / sides + f * 2.4
                loop.append(len(verts))
                verts.append((mid[0] - out[1] * w * math.cos(b), mid[1] + out[0] * w * math.cos(b), max(0.005, mid[2] + 0.4 * w * math.sin(b))))
            if prev:
                for q in range(sides):
                    r2 = (q + 1) % sides
                    faces.append((
                        [prev[q], prev[r2], loop[r2], loop[q]],
                        "plastic",
                        [(q / sides, (f - 1 / steps) * 0.6), ((q + 1) / sides, (f - 1 / steps) * 0.6), ((q + 1) / sides, f * 0.6), (q / sides, f * 0.6)],
                        [0.3 + 0.1 * f] * 4,
                    ))
            prev = loop
    return verts, faces


def closed_mesh(name: str):
    """A closed bag as bag_mesh gives the torn ones: verts and faces, every face of plastic."""
    import random

    radius, height, seed = CLOSED[name]
    rnd = random.Random(seed)
    phase = [rnd.uniform(0, 2 * math.pi) for _ in range(8)]
    n = CLOSED_SEGMENTS
    lean = (rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08))  # the neck sits off the middle

    def pleat(a):
        return 0.6 * math.sin(7 * a + phase[0]) + 0.4 * math.sin(11 * a + phase[1])

    def lump(a, k):  # what is inside pushes the plastic out here and there
        return 0.6 * math.sin(2 * a + phase[2] + 0.9 * k) + 0.4 * math.sin(3 * a + phase[3] - 0.7 * k)

    verts, rings, lights, along = [], [], [], []
    for k, ((r0, z0), cut, light) in enumerate(CLOSED_RINGS):
        ring, ring_light = [], []
        for j in range(n):
            a = 2 * math.pi * j / n
            fold = pleat(a)
            bulge = 0.11 * lump(a, k) * (1.0 if 0 < k < 5 else 0.3)
            r = r0 * (1.0 + bulge) + cut * fold
            z = z0 * (1.0 + (0.05 * lump(a + 1.3, k) if 1 < k < 6 else 0.0))
            up = min(1.0, z0 / 0.9)
            ring.append(len(verts))
            verts.append((radius * (r * math.cos(a) + lean[0] * up), radius * (r * math.sin(a) + lean[1] * up), z * height))
            ring_light.append(max(0.08, light * (1.0 + 0.25 * fold * min(1.0, cut * 20) + 0.6 * bulge)))
        rings.append(ring)
        lights.append(ring_light)
        step = 0.0 if k == 0 else math.hypot((r0 - CLOSED_RINGS[k - 1][0][0]) * radius, (z0 - CLOSED_RINGS[k - 1][0][1]) * height)
        along.append((along[-1] if along else 0.0) + step)

    faces = []
    for k in range(len(CLOSED_RINGS) - 1):
        for j in range(n):
            m = (j + 1) % n
            corners = [(k, j, j), (k, m, j + 1), (k + 1, m, j + 1), (k + 1, j, j)]
            faces.append((
                [rings[c[0]][c[1]] for c in corners],
                "plastic",
                [(c[2] * 2.0 / n, along[c[0]] / 0.55) for c in corners],
                [lights[c[0]][c[1]] for c in corners],
            ))
    # underneath, seen when the bag is carried
    under = len(verts)
    verts.append((0.0, 0.0, 0.0))
    for j in range(n):
        m = (j + 1) % n
        faces.append(([rings[0][m], rings[0][j], under], "plastic", [((j + 1) * 2.0 / n, 0.0), (j * 2.0 / n, 0.0), ((j + 0.5) * 2.0 / n, -0.5)], [0.12, 0.12, 0.1]))
    # the knot: the neck's plastic flares out above the tie as two ears
    top = len(CLOSED_RINGS) - 1
    cx, cy, cz = radius * lean[0], radius * lean[1], CLOSED_RINGS[top][0][1] * height
    turn = rnd.uniform(0, math.pi)
    for side in (0, 1):
        a = turn + side * math.pi + rnd.uniform(-0.3, 0.3)
        out, across = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
        reach, rise, wide = radius * 0.30, height - cz, radius * 0.17
        pts = [
            (cx - across[0] * 0.03, cy - across[1] * 0.03, cz),
            (cx + across[0] * 0.03, cy + across[1] * 0.03, cz),
            (cx + out[0] * reach + across[0] * wide, cy + out[1] * reach + across[1] * wide, cz + rise * (0.75 + 0.25 * side)),
            (cx + out[0] * reach * 1.25, cy + out[1] * reach * 1.25, cz + rise * 0.35),
            (cx + out[0] * reach - across[0] * wide, cy + out[1] * reach - across[1] * wide, cz + rise * (1.0 - 0.3 * side)),
        ]
        uvs = [(0.45, 0.0), (0.55, 0.0), (0.9, 0.5), (0.5, 0.62), (0.1, 0.5)]
        lit = [0.26, 0.26, 0.36, 0.3, 0.36]
        for order, shade in (((0, 1, 2, 3, 4), 1.0), ((4, 3, 2, 1, 0), 0.75)):  # both sides of the ear
            base = len(verts)
            verts.extend(pts)
            faces.append(([base + i for i in order], "plastic", [uvs[i] for i in order], [lit[i] * shade for i in order]))
    return verts, faces


def write_txd() -> None:
    from PIL import Image

    from tools.make_vending import write_txd as write
    from tools.wheel_hd import native_dxt1

    natives = []
    for name, size in TEXTURES.items():
        with Image.open(SOURCE / f"{name}.png") as image:
            if image.size != size:
                raise SystemExit(f"make_bags: {name}.png is {image.size}, expected {size}")
            natives.append(native_dxt1(name, image))
    write(FILES / f"{TXD}.txd", natives)
    for name in CLOSED:  # box_models loads each box with a TXD of its own name
        write(BOX_FILES / f"{name}.txd", natives[:1])
    print(f"make_bags: wrote {TXD}.txd and the closed bags' txds")


def _blender(*args: str) -> None:
    from tools.extract_ped_models import find_blender

    blender = find_blender(None)
    if not blender:
        raise SystemExit("make_bags: blender not found")
    res = subprocess.run([str(blender), "-b", "--python", str(Path(__file__).resolve()), "--", *args], capture_output=True, text=True)
    lines = [ln for ln in (res.stdout + res.stderr).splitlines() if "make_bags" in ln or "Error" in ln or "Traceback" in ln]
    print("\n".join(lines[-30:]))
    if res.returncode != 0:
        raise SystemExit(f"make_bags: blender failed ({res.returncode})")


def export_models() -> None:
    from tools.vanilla_props import box_col, geometry_bounds

    _blender("export", str(FILES))
    for name in list(BAGS) + list(CLOSED):
        path = (BOX_FILES if name in CLOSED else FILES) / f"{name}.dff"
        if not path.is_file() or path.stat().st_size < 500:
            raise SystemExit(f"make_bags: missing {path.name}")
        lo, hi = geometry_bounds(path.read_bytes())
        path.with_suffix(".col").write_bytes(box_col(name, lo, hi))
        print(f"make_bags: {name} bounds {tuple(round(v, 3) for v in lo)} .. {tuple(round(v, 3) for v in hi)}")


def register() -> None:
    from tools.make_props import PROPS, render_props
    from tools.stock_wheels import write_meta_rows

    PROPS.write_text(render_props(), encoding="ascii", newline="\n")
    write_meta_rows(list(BAGS), [TXD])
    print("make_bags: wrote props.lua and meta.xml")


def _in_blender(mode: str, out_dir: str) -> None:
    import bmesh
    import bpy

    out = Path(out_dir)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="DragonFF")
    slot = {"plastic": 0, "inside": 1, "torn": 2}
    texture = {"plastic": "bag_plastic", "inside": "bag_inside", "torn": "bag_torn"}

    def material(surface):
        mat = bpy.data.materials.new(texture[surface])
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        node = nodes.new("ShaderNodeTexImage")
        if mode == "preview":  # the real pixels times the day prelight, unlit, as the game draws it
            node.image = bpy.data.images.load(str(SOURCE / f"{texture[surface]}.png"))
            colour = nodes.new("ShaderNodeVertexColor")
            colour.layer_name = "Day"
            mix = nodes.new("ShaderNodeMixRGB")
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            links.new(node.outputs["Color"], mix.inputs[1])
            links.new(colour.outputs["Color"], mix.inputs[2])
            emit = nodes.new("ShaderNodeEmission")
            emit.inputs["Strength"].default_value = 4.0  # lifted as GTA's own lighting lifts prelight by day
            links.new(mix.outputs["Color"], emit.inputs["Color"])
            links.new(emit.outputs["Emission"], next(n for n in nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
        else:
            node.image = bpy.data.images.new(texture[surface] + ".png", 4, 4)  # DragonFF writes the name
            links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
        return mat

    def build(name):
        verts, faces = closed_mesh(name) if name in CLOSED else bag_mesh(name)
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        uv = bm.loops.layers.uv.new("UVMap")
        day = bm.loops.layers.color.new("Day")
        night = bm.loops.layers.color.new("Night")
        made = [bm.verts.new(v) for v in verts]
        for corners, surface, uvs, light in faces:
            face = bm.faces.new([made[i] for i in corners])
            face.material_index = slot[surface]
            face.smooth = True
            for loop, (u, v), lit in zip(face.loops, uvs, light):
                loop[uv].uv = (u, v)
                loop[day] = (lit, lit, lit, 1.0)
                loop[night] = (lit * 0.3, lit * 0.3, lit * 0.33, 1.0)
        bm.normal_update()
        bm.to_mesh(mesh)
        bm.free()
        mesh.set_sharp_from_angle(angle=math.radians(38))
        for surface in ("plastic",) if name in CLOSED else ("plastic", "inside", "torn"):
            mesh.materials.append(material(surface))
        ob = bpy.data.objects.new(name, mesh)
        ob.dff.type = "OBJ"
        ob.dff.day_cols = True
        ob.dff.night_cols = True
        bpy.context.scene.collection.objects.link(ob)
        return ob

    if mode == "export":
        for name in list(BAGS) + list(CLOSED):
            ob = build(name)
            bpy.ops.object.select_all(action="DESELECT")
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
            bpy.ops.export_dff.scene(filepath=str((BOX_FILES if name in CLOSED else out) / f"{name}.dff"), export_coll=False, only_selected=True, export_version="0x36003")
            tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
            print(f"make_bags: wrote {name}.dff ({tris} triangles)")
            bpy.data.objects.remove(ob)
        return

    from mathutils import Vector

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1500, 620
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.42, 0.40, 1)
    scene.world = world
    ground = bpy.data.meshes.new("ground")
    ground.from_pydata([(-6, -6, 0), (6, -6, 0), (6, 6, 0), (-6, 6, 0)], [], [(0, 1, 2, 3)])
    gmat = bpy.data.materials.new("ground")
    gmat.use_nodes = True
    emit = gmat.node_tree.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.30, 0.30, 0.28, 1)
    gmat.node_tree.links.new(emit.outputs["Emission"], next(n for n in gmat.node_tree.nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
    ground.materials.append(gmat)
    scene.collection.objects.link(bpy.data.objects.new("ground", ground))
    for i, (torn, closed) in enumerate(zip(BAGS, CLOSED)):
        build(torn).location = ((i - 1) * 1.5, -0.55, 0)
        build(closed).location = ((i - 1) * 1.5, 0.75, 0)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50
    scene.collection.objects.link(cam)
    scene.camera = cam
    for view, (yaw, pitch, dist) in {"front": (270, 28, 6.4), "side": (200, 22, 6.8), "top": (270, 62, 6.6), "back": (60, 30, 6.4)}.items():
        a, e = math.radians(yaw), math.radians(pitch)
        cam.location = Vector((dist * math.cos(e) * math.cos(a), dist * math.cos(e) * math.sin(a), dist * math.sin(e)))
        cam.rotation_euler = (Vector((0, 0, 0.12)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(out / f"bags_{view}.png")
        bpy.ops.render.render(write_still=True)
        print(f"make_bags: rendered bags_{view}.png")


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    what = args[0] if args else "all"
    if what in ("txd", "all"):
        write_txd()
    if what in ("models", "all"):
        export_models()
    if what == "all":
        register()
    if what == "preview":
        Path(args[1]).mkdir(parents=True, exist_ok=True)
        _blender("preview", args[1])
    return 0


if __name__ == "__main__":
    if "--" in sys.argv:  # run by Blender (_blender)
        sys.path.insert(0, str(ROOT))
        tail = sys.argv[sys.argv.index("--") + 1:]
        _in_blender(tail[0], tail[1])
    else:
        raise SystemExit(main())
