"""Renders the Bobcat Camper from a few angles for review.

    blender -b --python tools/render_bobcat_camper.py -- GTA_DIR OUT_DIR [DRAGONFF_DIR]

Imports resources/[scavengesurvive]/bobcat_camper/files/bobcat_camper.dff with its TXD and the game's vehicle.txd,
paints the truck in two car colours, hangs the wheel on all four dummies and writes OUT_DIR/camper_<view>.png: the
outside with the rear door shut, then with it open, and the room from inside. Faces draw one side only, as in the
game.
"""
import math
import sys
from pathlib import Path

import addon_utils
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
args = sys.argv[sys.argv.index("--") + 1:]
game, out = Path(args[0]), Path(args[1])
out.mkdir(parents=True, exist_ok=True)
files = ROOT / "resources/[scavengesurvive]/bobcat_camper/files"

addon_utils.enable("DragonFF", default_set=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
addon_utils.enable("DragonFF", default_set=True)

# vehicle.txd sits loose in models/generic; DragonFF imports every TXD given before the DFF
bpy.ops.import_scene.dff(
    directory=str(files) + "/",
    files=[{"name": "bobcat_camper.txd"}, {"name": "bobcat_camper.dff"}],
    txd_apply_to_objects=False,
)
bpy.ops.import_scene.dff(directory=str(game / "models/generic") + "/", files=[{"name": "vehicle.txd"}],
                         txd_apply_to_objects=True)

PAINT = {(60, 255, 0): (0.30, 0.05, 0.04), (255, 0, 175): (0.62, 0.58, 0.50)}  # maroon over sand, like the ref
LIGHT_COLOURS = {(255, 175, 0), (0, 255, 200), (185, 255, 0), (255, 60, 0)}

images = {}
for img in bpy.data.images:
    parts = img.name.split("/")
    if len(parts) == 3 and parts[2] == "0":
        images.setdefault(parts[1].lower(), img)

for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    rgba = tuple(mat.diffuse_color)
    key = tuple(round(c * 255) for c in rgba[:3])
    texture = None
    for node in mat.node_tree.nodes:
        if node.type == "TEX_IMAGE":
            texture = images.get(node.label.lower()) if node.label else None
            if texture is None and node.image:
                texture = node.image
    colour = PAINT.get(key)
    if colour is None:
        colour = (1, 1, 1) if key in LIGHT_COLOURS else rgba[:3]
    shiny = key in PAINT or "window" in (texture.name if texture else "")
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*colour, 1)
    bsdf.inputs["Roughness"].default_value = 0.3 if shiny else 0.65
    bsdf.inputs["Alpha"].default_value = rgba[3]
    output = nodes.new("ShaderNodeOutputMaterial")
    links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])
    if texture:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = texture
        tint = nodes.new("ShaderNodeMixRGB")
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1
        tint.inputs[2].default_value = (*colour, 1)
        links.new(tex.outputs["Color"], tint.inputs[1])
        links.new(tint.outputs[0], bsdf.inputs["Base Color"])
        alpha = nodes.new("ShaderNodeMath")
        alpha.operation = "MULTIPLY"
        alpha.inputs[1].default_value = rgba[3]
        links.new(tex.outputs["Alpha"], alpha.inputs[0])
        links.new(alpha.outputs[0], bsdf.inputs["Alpha"])
    mat.surface_render_method = "BLENDED" if rgba[3] < 0.99 else "DITHERED"
    mat.use_backface_culling = True

SHOWN = ("chassis", "door_lf_ok", "door_rf_ok", "bonnet_ok", "boot_ok", "bump_front_ok", "bump_rear_ok",
         "windscreen_ok", "wheel", "exhaust_ok", "door_rr_ok")
wheel = None
for obj in list(bpy.context.scene.objects):
    base = obj.name.split(".")[0]
    if obj.type == "MESH":
        visible = base in SHOWN
        obj.hide_render = obj.hide_viewport = not visible
        if base == "wheel":
            wheel = obj
    elif obj.type != "EMPTY":
        obj.hide_render = True

bpy.context.view_layer.update()
if wheel:
    origin = wheel.matrix_world.translation.copy()
    for x in (-1, 1):
        for y in (-1, 1):
            if x == 1 and y == 1:
                continue
            twin = wheel.copy()
            bpy.context.scene.collection.objects.link(twin)
            twin.parent = None
            twin.matrix_world = wheel.matrix_world.copy()
            twin.location = Vector((origin.x * x, origin.y * y, origin.z))
            if x < 0:
                twin.rotation_euler[2] += math.pi

scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
scene.render.resolution_x, scene.render.resolution_y = 1280, 720
scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in
                                                       scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
world = bpy.data.worlds.new("sky")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.72, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
scene.world = world

bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -0.9))
ground = bpy.context.object
gm = bpy.data.materials.new("ground")
gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.16, 0.16, 0.15, 1)
gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
ground.data.materials.append(gm)

sun = bpy.data.lights.new("sun", "SUN")
sun.energy = 3.2
sun.angle = math.radians(4)
sun_obj = bpy.data.objects.new("sun", sun)
scene.collection.objects.link(sun_obj)
sun_obj.rotation_euler = (math.radians(48), math.radians(8), math.radians(-35))

cam_data = bpy.data.cameras.new("cam")
cam_data.lens = 40
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

# (camera, target, rear door open, lens)
VIEWS = {
    "front34": ((6.2, 6.4, 1.4), (0, -0.8, 0.5), False, 40),
    "rear34": ((-5.6, -7.0, 1.7), (0, -0.8, 0.5), False, 40),
    "side": ((8.6, -0.6, 0.8), (0, -0.8, 0.5), False, 40),
    "back": ((0.6, -8.2, 1.0), (0, -0.8, 0.5), False, 40),
    "open": ((2.6, -7.2, 1.2), (0.2, -2.4, 0.6), True, 40),
    "inside": ((-0.45, -0.75, 1.45), (0.35, -2.9, 0.7), True, 18),
}
door = next((o for o in scene.objects if o.name.split(".")[0] == "door_rr_dummy"), None)
for name, (pos, aim, open_door, lens) in VIEWS.items():
    if door:  # GTA swings a right-hand door to +z (counter-clockwise from above)
        door.rotation_mode = "XYZ"
        door.rotation_euler = (0, 0, math.radians(72) if open_door else 0)
    cam_data.lens = lens
    cam.location = Vector(pos)
    cam.rotation_euler = (Vector(aim) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(out / f"camper_{name}.png")
    bpy.ops.render.render(write_still=True)
print("rendered", list(VIEWS))
