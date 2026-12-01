"""Rebuild the two static wrecks and the scrap pile from a local PC San Andreas install.

    python -m tools.build_car_wrecks --gta D:/Games/gtasa --scout C:/dev/gta/sa/tools/gta-scout

System Python paints the shared DXT1 atlas and its paint mask. Blender 5.3 with DragonFF
builds both meshes, matches the stock DFF bounds, then reads back the staged DFFs and TXD.
The pile (13591 kickcar28, four la_fuckcar1 shells) is the two new wrecks laid where GTA
put those shells (tools/data/car_wrecks/pile.py). Only the verified render assets are
installed. GTA keeps ownership of the COLs.
"""
import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ROOT / "resources/[scavengesurvive]/world/files"
sys.path.insert(0, str(ROOT))
from tools.data.car_wrecks import surfaces
from tools.extract_samp_models import read_img_entry, read_img_index
from tools.vanilla_props import geometry_bounds

STOCK = {3593: "la_fuckcar2", 3594: "la_fuckcar1"}


def bounds(points):
    points = list(points)
    return tuple(tuple(fn(p[j] for p in points) for j in range(3)) for fn in (min, max))


def part_bounds(mesh):
    """Find connected islands within each surface for instruments, lamps and trim."""
    parents = {}

    def root(key):
        parents.setdefault(key, key)
        while parents[key] != key:
            parents[key] = parents[parents[key]]
            key = parents[key]
        return key

    for poly in mesh.polygons:
        lead = root((poly.material_index, poly.vertices[0]))
        for i in poly.vertices[1:]:
            parents[root((poly.material_index, i))] = lead
    groups = {}
    for key in parents:
        groups.setdefault(root(key), []).append(mesh.vertices[key[1]].co)
    boxes = {k: bounds(pts) for k, pts in groups.items()}
    return [boxes[root((p.material_index, p.vertices[0]))] for p in mesh.polygons]


def fit_and_skin(obj, model, envelope, material):
    from mathutils import Vector

    mesh = obj.data
    source = bounds(v.co for v in mesh.vertices)
    lo, hi = envelope
    for v in mesh.vertices:
        v.co = Vector(tuple(lo[k] + (v.co[k] - source[0][k]) * (hi[k] - lo[k])
                            / (source[1][k] - source[0][k]) for k in range(3)))
    mesh.update()
    boxes = part_bounds(mesh)
    uv = mesh.uv_layers.new(name="Panels")
    day = mesh.color_attributes.new(name="Day", type="BYTE_COLOR", domain="CORNER")
    night = mesh.color_attributes.new(name="Night", type="BYTE_COLOR", domain="CORNER")
    for face, box in zip(mesh.polygons, boxes):
        kind = mesh.materials[face.material_index].name
        pts = [mesh.vertices[i].co for i in face.vertices]
        coords = surfaces.face_uv(model, kind, pts, face.normal, envelope, part_bounds=box)
        for i, p, texcoord in zip(face.loop_indices, pts, coords):
            uv.data[i].uv = texcoord
            # Open sky lights the panel crowns; underbodies and recessed cabin parts stay sooty.
            height = (p.z-lo[2]) / (hi[2]-lo[2])
            light = .45 + .18*height + .12*max(0, face.normal.z)
            if kind in ("floor", "seat", "radiator", "rubber"):
                light *= .83
            day.data[i].color_srgb = (light, light, light, 1)
            night.data[i].color_srgb = (light*.32, light*.33, light*.40, 1)
    mesh.materials.clear()
    mesh.materials.append(material)
    mesh.update()
    obj.dff.day_cols = True
    obj.dff.night_cols = True
    obj.dff.export_normals = True
    obj.name = f"wreck_{model}"


def blender_build(gta, scout, stage):
    import bpy
    sys.path.insert(0, str(scout / "references"))
    import DragonFF
    from DragonFF.ops import dff_importer, txd_importer
    from DragonFF.ops.dff_exporter import export_dff
    from mathutils import Matrix
    from tools.data.car_wrecks import pile, roadster, wagon

    bpy.ops.wm.read_factory_settings(use_empty=True)
    DragonFF.register()
    img = gta / "models/gta3.img"
    index = read_img_index(img)
    material = bpy.data.materials.new(surfaces.TEXTURE)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    node = material.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = bpy.data.images.load(str(stage / (surfaces.TEXTURE + ".png")))
    material.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    envelopes = {}
    for model, maker in ((3593, roadster.build), (3594, wagon.build)):
        envelope = geometry_bounds(read_img_entry(img, index[STOCK[model]+".dff"]))
        envelopes[model] = envelope
        obj = maker(gta)
        fit_and_skin(obj, model, envelope, material)
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        export_dff(dict(selected=True, export_frame_names=True, exclude_geo_faces=False,
                        mass_export=False, preserve_positions=True, preserve_rotations=True,
                        directory=str(stage), version=0x36003, export_coll=False, coll_ext_type=0,
                        apply_coll_trans=True, from_outliner=False, file_name=str(stage / f"wreck_{model}.dff")))
        obj.name = f"single_{model}"

    # The pile: wagon, convertible, wagon, convertible on the four stock placements. Those are given in
    # la_fuckcar1's coordinates, so the lower convertible is first set down on that shell's floor.
    parts = []
    for i, placement in enumerate(pile.layout(gta)):
        model = (3594, 3593)[i % 2]
        part = bpy.data.objects[f"single_{model}"].copy()
        part.data = part.data.copy()
        bpy.context.scene.collection.objects.link(part)
        drop = Matrix.Translation((0, 0, envelopes[3594][0][2] - envelopes[model][0][2]))
        part.data.transform(Matrix(placement.tolist()) @ drop)
        parts.append(part)
    for model in envelopes:
        bpy.data.objects.remove(bpy.data.objects[f"single_{model}"], do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    heap = bpy.context.view_layer.objects.active
    heap.name = "wreck_13591"
    heap.dff.day_cols = True
    heap.dff.night_cols = True
    heap.dff.export_normals = True
    export_dff(dict(selected=True, export_frame_names=True, exclude_geo_faces=False,
                    mass_export=False, preserve_positions=True, preserve_rotations=True,
                    directory=str(stage), version=0x36003, export_coll=False, coll_ext_type=0,
                    apply_coll_trans=True, from_outliner=False, file_name=str(stage / "wreck_13591.dff")))
    envelopes[13591] = None  # its cars are not stretched to the heap's box: the stock placements carry them

    bpy.ops.wm.read_factory_settings(use_empty=True)
    imgs = txd_importer.import_txd(dict(file_name=str(stage / "car_wrecks.txd"),
                                        skip_mipmaps=True, pack=True)).images
    assert set(imgs) == {surfaces.TEXTURE}
    for model, envelope in envelopes.items():
        name = f"wreck_{model}"
        before = set(bpy.data.objects)
        dff_importer.import_dff(dict(file_name=str(stage / (name + ".dff")), txd_images=imgs,
                                     image_ext=None, connect_bones=False, use_mat_split=True,
                                     remove_doubles=False, create_backfaces=False, group_materials=False,
                                     import_normals=True, materials_naming="DEFAULT", hide_damage_parts=False))
        obj, = (o for o in set(bpy.data.objects)-before if o.type == "MESH")
        measured = bounds(obj.matrix_world @ v.co for v in obj.data.vertices)
        stock = envelope or pile.bounds(gta)
        delta = max(abs(a-b) for old,new in zip(stock,measured) for a,b in zip(old,new))
        assert delta < (.00001 if envelope else .35), (name, stock, measured)
        mat, = obj.data.materials
        tex, = [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"]
        assert tex.image == imgs[surfaces.TEXTURE][0] and tuple(tex.image.size) == (1024,1024)
        tris = sum(len(p.vertices)-2 for p in obj.data.polygons)
        assert 1500 <= tris <= (4000 if envelope else 14000), (name, tris)
        print(f"{name}: {tris} triangles, one bound atlas, {measured}, max delta {delta:.8f}", flush=True)


def main():
    from tools.extract_ped_models import find_blender

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gta", type=Path, default=Path("D:/Games/gtasa"))
    parser.add_argument("--scout", type=Path, default=ROOT.parent / "tools/gta-scout")
    parser.add_argument("--blender")
    args = parser.parse_args()
    blender = find_blender(args.blender)
    if not blender:
        parser.error("Blender was not found; supply --blender")
    with tempfile.TemporaryDirectory(prefix="wreck_build_") as tmp:
        stage = Path(tmp)
        surfaces.build(stage / (surfaces.TEXTURE + ".png"), stage / "car_wrecks.txd", stage / "wreck_paint.dds",
                       stage / "wreck_palette.png")
        subprocess.run([str(blender), "-b", "--factory-startup", "--python-exit-code", "1",
                        "--python", str(Path(__file__).resolve()), "--", str(args.gta.resolve()),
                        str(args.scout.resolve()), str(stage)], check=True)
        FILES.mkdir(parents=True, exist_ok=True)
        for filename in ("wreck_3593.dff", "wreck_3594.dff", "wreck_13591.dff", "car_wrecks.txd", "wreck_paint.dds",
                         "wreck_palette.png"):
            shutil.copyfile(stage / filename, FILES / filename)


if __name__ == "__main__":
    if "--" in sys.argv:
        blender_build(*map(Path, sys.argv[sys.argv.index("--")+1:]))
    else:
        main()

