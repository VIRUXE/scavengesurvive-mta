"""Build the tutorial's GTA:SA room and render a PNG from inside.

blender -b --factory-startup --python-exit-code 1 -P tools/build_tutorial_room.py
Use -- --qa to run the Blender asset checks as part of the build.
"""

import argparse
import json
import os
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from types import SimpleNamespace

import bpy
from mathutils import Vector
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SCOUT = Path(os.environ.get("GTA_SCOUT_PATH", ROOT.parents[3] / "gta-scout"))
OUTPUT = ROOT / ".cache/tutorial-room"
FILES = ROOT / "resources/[scavengesurvive]/tutorial/files"
NAME = "tutorial_room"
TEXTURE = "tutorial_room_tile"
TILE_SOURCE = ROOT / "tools/data/tutorial_room/mp_cloth_vicfloor.png"
RW_VERSION = 0x36003

# Inner dimensions in metres, matching tutorial/shared/logic/tutorial.lua.
HALF = 30
HEIGHT = 12
THICKNESS = 3
# Prelight of every face (sRGB): a dimmed white, below the glare of 1.0.
ROOM_TINT = (0.8, 0.8, 0.8)


def make_tile():
    # GTA's own white marble floor from the Victim clothes shop (mp_cloth_vicfloor, intclothesa.txd in gta_int.img),
    # found with gta-scout: light tiles with dark grout, seamless, 256x256.
    image = bpy.data.images.load(str(TILE_SOURCE))
    size = image.size[0]
    assert image.size[1] == size and size & (size - 1) == 0, "The tile must be square, a power of two"
    pixels = np.empty(size * size * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    rgba = (pixels.reshape(size, size, 4)[::-1] * 255).round().astype(np.uint8)
    rgba[:, :, 3] = 255
    image.name = TEXTURE + ".png"
    return image, rgba


def make_material(image):
    material = bpy.data.materials.new(TEXTURE)
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    shader = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
    material.dff.tex_filters = "6"  # trilinear
    material.dff.tex_u_addr = material.dff.tex_v_addr = "1"  # wrap
    return material


def make_room(material):
    h, z = HALF, HEIGHT
    vertices = [
        (-h, -h, 0), (h, -h, 0), (h, h, 0), (-h, h, 0),
        (-h, -h, z), (h, -h, z), (h, h, z), (-h, h, z),
    ]
    faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    mesh = bpy.data.meshes.new(NAME)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    mesh.materials.append(material)
    uv = mesh.uv_layers.new(name="Tile").data
    day = mesh.color_attributes.new(name="Day", type="BYTE_COLOR", domain="CORNER").data
    night = mesh.color_attributes.new(name="Night", type="BYTE_COLOR", domain="CORNER").data
    inside = Vector((0, 0, z / 2))
    for face in mesh.polygons:
        assert face.normal.dot(inside - face.center) > 0, "The room must face inward"
        # One prelight for every face, so floor, walls and ceiling blend into each other and the corners disappear.
        # The game draws this room's prelight about 1:1 (0.5 came out mid-grey, 1.0 glaring white in game,
        # 2026-12-09).
        tint = ROOM_TINT
        if face.index in (0, 1):
            axes, tile = (0, 1), 6
        else:
            axes = (0 if abs(face.normal.y) > 0.5 else 1, 2)
            tile = 6
        for loop_index in face.loop_indices:
            p = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            uv[loop_index].uv = tuple(p[axis] / tile for axis in axes)
            day[loop_index].color_srgb = night[loop_index].color_srgb = (*tint, 1)

    obj = bpy.data.objects.new(NAME, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.dff.type = "OBJ"
    obj.dff.day_cols = obj.dff.night_cols = True
    obj.dff.export_split_normals = True
    obj.dff.light = False
    return obj


def make_collision():
    collision = bpy.data.collections.new(NAME)
    bpy.context.scene.collection.children.link(collision)
    h, z, t = HALF, HEIGHT, THICKNESS
    # Six slabs meet along their edges. Their inner faces align with the render mesh.
    slabs = {
        "floor": ((0, 0, -t / 2), (h + t, h + t, t / 2)),
        "ceiling": ((0, 0, z + t / 2), (h + t, h + t, t / 2)),
        "west": ((-h - t / 2, 0, z / 2), (t / 2, h + t, z / 2)),
        "east": ((h + t / 2, 0, z / 2), (t / 2, h + t, z / 2)),
        "south": ((0, -h - t / 2, z / 2), (h, t / 2, z / 2)),
        "north": ((0, h + t / 2, z / 2), (h, t / 2, z / 2)),
    }
    for name, (centre, half_extents) in slabs.items():
        box = bpy.data.objects.new(name, None)
        collision.objects.link(box)
        box.empty_display_type = "CUBE"
        box.location = centre
        box.scale = half_extents
        box.dff.type = "COL"
        box.dff.col_material = 1  # tarmac, a grippy solid surface for the driving exercise
        box.dff.col_day_light = box.dff.col_night_light = 15
    return collision


def export_assets(obj, collision, pixels, target):
    from DragonFF.gtaLib import txd
    from DragonFF.ops.col_exporter import export_col
    from DragonFF.ops.dff_exporter import export_dff

    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.context.view_layer.update()
    export_dff(dict(
        selected=True, export_frame_names=True, exclude_geo_faces=False, mass_export=False,
        preserve_positions=True, preserve_rotations=True, directory=str(target), version=RW_VERSION,
        export_coll=False, coll_ext_type=0, apply_coll_trans=True, from_outliner=False,
        file_name=str(target / (NAME + ".dff")),
    ))
    export_col(dict(
        version=3, collection=collision, apply_transformations=True, only_selected=False,
        clean_mesh=True, export_face_groups=False, file_name=str(target / (NAME + ".col")),
    ))

    # Explicit mip levels keep the grout lines readable without shimmering while driving.
    native = txd.TextureNative()
    native.name = TEXTURE
    native.platform_id = txd.NativePlatformType.D3D9
    native.filter_mode = 6  # trilinear
    native.uv_addressing = 0x11  # wrap U and V
    native.width = native.height = pixels.shape[0]
    native.depth = 32
    native.raster_type = 4  # texture
    native.raster_format_flags = (txd.RasterFormat.RASTER_8888 << 8) | 0x8000  # mipmapped
    native.d3d_format = txd.D3DFormat.D3D_8888
    native.platform_properties = SimpleNamespace(alpha=False)
    while True:
        native.pixels.append(pixels[:, :, [2, 1, 0, 3]].tobytes())
        if pixels.shape[0] == 1:
            break
        half = pixels.shape[0] // 2
        pixels = pixels.reshape(half, 2, half, 2, 4).mean(axis=(1, 3)).round().astype(np.uint8)
    native.num_levels = len(native.pixels)
    dictionary = txd.txd()
    dictionary.device_id = txd.DeviceType.DEVICE_D3D9
    dictionary.native_textures.append(native)
    dictionary.write_file(str(target / (NAME + ".txd")), RW_VERSION)


def render_inside(material):
    # Render an approximation of the game's prelight without Blender's indirect lighting.
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    texture = next(node for node in nodes if node.type == "TEX_IMAGE")
    output = next(node for node in nodes if node.type == "OUTPUT_MATERIAL")
    prelight = nodes.new("ShaderNodeVertexColor")
    prelight.layer_name = "Day"
    multiply = nodes.new("ShaderNodeVectorMath")
    multiply.operation = "MULTIPLY"
    links.new(texture.outputs["Color"], multiply.inputs[0])
    links.new(prelight.outputs["Color"], multiply.inputs[1])
    emission = nodes.new("ShaderNodeEmission")
    links.new(multiply.outputs["Vector"], emission.inputs["Color"])
    emission.inputs["Strength"].default_value = 2.8 ** 2.2
    links.new(emission.outputs[0], output.inputs["Surface"])

    scene = bpy.context.scene
    camera = bpy.data.objects.new("Interior review", bpy.data.cameras.new("Interior review"))
    scene.collection.objects.link(camera)
    camera.location = (-21, 23, 2.4)
    camera.rotation_euler = (Vector((12, -17, 4.3)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 21
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(OUTPUT / "tutorial_room_inside.png")
    bpy.ops.render.render(write_still=True)


def check_room(obj):
    skills = Path(os.environ.get("BLENDER_SKILLS_PATH", "/opt/blender-skills/skills"))
    sys.path.insert(0, str(skills / "blender-asset-qa/scripts"))
    import qa_check
    import review_shots

    qa = qa_check.run(objects=[obj.name], profile="game")
    print(json.dumps(qa))
    # The closed render surface is the inner face of a room. make_room verifies every normal points inside.
    expected = f"{obj.name}: 1 closed parts with normals pointing inward"
    warnings = [warning for warning in qa["warnings"] if "UV overlap" not in warning]
    if qa["errors"] != [expected] or warnings:
        raise RuntimeError("Unexpected room geometry findings")
    if qa["objects"][obj.name]["boundary_edges"] != 0:
        raise RuntimeError("The room has open boundaries")
    for mode in ("random", "wire"):
        review_shots.run(objects=[obj.name], mode=mode, out=str(OUTPUT / f"qa_{mode}.png"), res=256)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--qa", action="store_true", help="run the installed Blender asset QA scripts")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    sys.path.insert(0, str(SCOUT / "references"))
    import DragonFF
    DragonFF.register()

    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    image, pixels = make_tile()
    obj = make_room(make_material(image))
    collision = make_collision()
    if options.qa:
        check_room(obj)
    with TemporaryDirectory(dir=OUTPUT) as temporary:
        target = Path(temporary)
        export_assets(obj, collision, pixels, target)
        render_inside(obj.data.materials[0])
        FILES.mkdir(exist_ok=True)
        for ext in ("dff", "col", "txd"):
            name = f"{NAME}.{ext}"
            (target / name).replace(FILES / name)
    print(f"{NAME}: {tuple(obj.dimensions)} m, 12 triangles, six collision boxes, one material")


if __name__ == "__main__":
    main()
