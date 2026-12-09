"""Render the installed DFF with decoded original and shipping TXD pixels (see tools/data/marquis_hd)."""
from pathlib import Path

import bpy
from mathutils import Vector

BUILD = Path(__file__).resolve().parent / "build"
FILES = BUILD.parents[2] / "resources/[scavengesurvive]/marquis_cabin/files"
OUT = BUILD / "renders"
OUT.mkdir(exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="DragonFF")
bpy.ops.import_scene.dff(filepath=str(FILES / "marquis.dff"), read_mat_split=True,
                         remove_doubles=False, load_images=False)
for obj in bpy.context.scene.objects:
    obj.hide_render = obj.dff.type != "OBJ" or obj.name == "boat_vlo"

# Use the diffuse maps, vehicle paint colours and native decal alpha.
# Neutral lighting is shared across both passes, including two soft saloon lights.
bindings = []
for material in bpy.data.materials:
    tree = material.node_tree
    if not tree:
        continue
    texture = next((n.label for n in tree.nodes if n.type == "TEX_IMAGE"), None)
    rgba = tuple(material.diffuse_color)
    tree.nodes.clear()
    shader = tree.nodes.new("ShaderNodeBsdfPrincipled")
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Alpha"].default_value = rgba[3]
    if texture:
        node = tree.nodes.new("ShaderNodeTexImage")
        bindings.append((node, texture.lower()))
        tint = tree.nodes.new("ShaderNodeMixRGB")
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1
        tint.inputs[2].default_value = {
            "primary": (0.84, 0.86, 0.89, 1), "secondary": (0.48, 0.53, 0.65, 1),
        }.get(material.name.split(".")[0], rgba)
        tree.links.new(node.outputs["Color"], tint.inputs[1])
        tree.links.new(tint.outputs[0], shader.inputs["Base Color"])
        opacity = tree.nodes.new("ShaderNodeMath")
        opacity.operation = "MULTIPLY"
        opacity.inputs[1].default_value = rgba[3]
        tree.links.new(node.outputs["Alpha"], opacity.inputs[0])
        tree.links.new(opacity.outputs[0], shader.inputs["Alpha"])


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.cycles.seed = 484
scene.world = bpy.data.worlds.new("Overcast daylight")
scene.world.use_nodes = True
sky = scene.world.node_tree.nodes.get("Background")
sky.inputs["Color"].default_value = (0.40, 0.52, 0.64, 1)
sky.inputs["Strength"].default_value = 0.75
scene.view_settings.view_transform = "AgX"
bpy.ops.object.light_add(type="SUN", location=(-8, -10, 18))
sun = bpy.context.object
aim(sun, (0, 0, 0))
sun.data.energy = 2.5
sun.data.angle = 0.25
for y in (1.2, 4.6):
    bpy.ops.object.light_add(type="AREA", location=(-0.25, y, 2.30))
    fill = bpy.context.object.data
    fill.energy, fill.shape, fill.size = 25, "DISK", 1.2

bpy.ops.object.camera_add()
cam = bpy.context.object
cam.data.clip_start = 0.025
scene.camera = cam
views = (
    ("exterior", (30, -18, 19), (0, 0, 11.5), "ORTHO", 33, (1000, 1200)),
    ("deck", (-1.65, -8.8, 3.6), (0.15, 0.6, 1.35), "PERSP", 32, (1400, 900)),
    ("cabin", (-0.16, 0.30, 1.61), (0.23, 3.3, 1.12), "PERSP", 16, (1400, 900)),
)
for phase in ("before", "after"):
    for node, name in bindings:
        path = BUILD / ("hd-tex" if phase == "after" else "tex") / (name + ".png")
        if not path.exists():
            path = BUILD / "tex" / (name + ".png")  # shared vehicle textures
        node.image = bpy.data.images.load(str(path), check_existing=True)
    for view, position, target, projection, lens, size in views:
        cam.location = position
        aim(cam, target)
        cam.data.type = projection
        if projection == "ORTHO":
            cam.data.ortho_scale = lens
        else:
            cam.data.lens = lens
        scene.render.resolution_x, scene.render.resolution_y = size
        scene.render.resolution_percentage = 100
        scene.render.filepath = str(OUT / f"{view}-{phase}.png")
        bpy.ops.render.render(write_still=True)
