"""Prototype art for the web interface: a few item models as GLB (Three.js) and as icons in three looks.

    python -m tools.ui_proto_assets [--unames Wrench,Hammer] [--gta DIR] [--blender EXE] [--size 512]

Writes web/public/proto/: glb/<uname>.glb, ink|flat|sign/<uname>.webp and manifest.json. The models are staged by
tools.render_item_models (DragonFF); every look is rendered in EEVEE from the same import:
  ink   three-quarter view, banded toon light with violet shadows, black Freestyle outlines (GTA cover art)
  flat  seen from above along the model's thinnest axis, soft light, a baked contact shadow (workbench flat-lay)
  sign  the same view as a one-colour pictogram with the inner edges knocked out (roadside sign), tinted in CSS
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

OUT = ROOT / "web" / "public" / "proto"
SAMPLE = (
    "Wrench,Hammer,Crowbar,Screwdriver,Spanner,Knife,AK47Rifle,M9Pistol,PumpShotgun,Chainsaw,Backpack,Satchel,Medkit,"
    "Bandage,Pills,GasMask,MotoHelmet,Battery,GasCan,Bottle,CanDrink,Pizza,Burger,Flashlight,FieldRadio,WheelOffroad,Key"
)
# faces left out of every look, by texture name: muzzle flashes and other effect planes
HIDDEN_PARTS = re.compile(r"flash|muzzle|laserbeam|gunflash")


def texture_nodes(mat):
    return [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"] if mat and mat.node_tree else []


def socket(sockets, identifier):
    return next(s for s in sockets if s.identifier == identifier)


def restyle(mat, look):
    """Rewires a DragonFF material for a look; its texture and alpha stay."""
    nt = mat.node_tree
    out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not out or not bsdf:
        return
    if look == "flat":
        bsdf.inputs["Roughness"].default_value = 0.72
        bsdf.inputs["Metallic"].default_value = 0.0
        return
    base, alpha = bsdf.inputs["Base Color"], bsdf.inputs["Alpha"]
    new = nt.nodes.new
    if look == "sign":
        colour = new("ShaderNodeRGB")
        colour.outputs[0].default_value = (1, 1, 1, 1)
        colour_out = colour.outputs[0]
    else:
        diffuse = new("ShaderNodeBsdfDiffuse")
        to_rgb = new("ShaderNodeShaderToRGB")
        ramp = new("ShaderNodeValToRGB")
        ramp.color_ramp.interpolation = "CONSTANT"
        e = ramp.color_ramp.elements
        e[0].position, e[0].color = 0.0, (0.34, 0.27, 0.50, 1)  # violet shadow, as on the key art
        e[1].position, e[1].color = 0.30, (0.84, 0.80, 0.84, 1)
        lit = e.new(0.74)
        lit.color = (1.12, 1.07, 0.96, 1)
        nt.links.new(diffuse.outputs[0], to_rgb.inputs[0])
        nt.links.new(to_rgb.outputs[0], ramp.inputs[0])
        sat = new("ShaderNodeHueSaturation")
        sat.inputs["Saturation"].default_value = 1.3
        sat.inputs["Value"].default_value = 1.08
        if base.is_linked:
            nt.links.new(base.links[0].from_socket, sat.inputs["Color"])
        else:
            sat.inputs["Color"].default_value = base.default_value
        mix = new("ShaderNodeMix")
        mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
        socket(mix.inputs, "Factor_Float").default_value = 1.0
        nt.links.new(sat.outputs[0], socket(mix.inputs, "A_Color"))
        nt.links.new(ramp.outputs[0], socket(mix.inputs, "B_Color"))
        colour_out = socket(mix.outputs, "Result_Color")
    emit = new("ShaderNodeEmission")
    nt.links.new(colour_out, emit.inputs[0])
    clear = new("ShaderNodeBsdfTransparent")
    blend = new("ShaderNodeMixShader")
    if alpha.is_linked:
        nt.links.new(alpha.links[0].from_socket, blend.inputs[0])
    else:
        blend.inputs[0].default_value = alpha.default_value
    nt.links.new(clear.outputs[0], blend.inputs[1])
    nt.links.new(emit.outputs[0], blend.inputs[2])
    nt.links.new(blend.outputs[0], out.inputs["Surface"])


def build_in_blender(jobs_file: Path, out_dir: Path, size: int):
    import bmesh
    import bpy
    from math import radians
    from mathutils import Matrix, Vector
    from tools.render_item_models import CaseDict

    report = {}
    for job in json.loads(jobs_file.read_text()):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.preferences.addon_enable(module="DragonFF")
        from DragonFF.ops import dff_importer, txd_importer  # noqa: PLC0415

        scn = bpy.context.scene
        try:
            scn.render.engine = "BLENDER_EEVEE"
        except TypeError:
            scn.render.engine = "BLENDER_EEVEE_NEXT"
        scn.render.resolution_x = scn.render.resolution_y = size
        scn.render.film_transparent = True
        scn.render.image_settings.file_format = "PNG"
        scn.render.image_settings.color_mode = "RGBA"
        scn.view_settings.view_transform = "Standard"
        images = CaseDict()
        for t in job["txds"]:
            images.update({k.lower(): v for k, v in txd_importer.import_txd({"file_name": os.path.join(job["dir"], t + ".txd"), "skip_mipmaps": True, "pack": True}).images.items()})
        dff_importer.import_dff({"file_name": os.path.join(job["dir"], job["dff"] + ".dff"), "txd_images": images, "image_ext": None, "connect_bones": False, "use_mat_split": True, "remove_doubles": False, "create_backfaces": False, "group_materials": False, "import_normals": False, "materials_naming": "DEFAULT", "hide_damage_parts": False})
        meshes = [o for o in scn.objects if o.type == "MESH" and not o.dff.type == "COL"]
        for o in [o for o in scn.objects if o.type == "MESH" and o.dff.type == "COL"]:
            bpy.data.objects.remove(o)
        for o in meshes:
            for slot in o.material_slots:
                for n in texture_nodes(slot.material):
                    if not n.image and n.label in images:
                        n.image = images[n.label][0]
            drop = [i for i, sl in enumerate(o.material_slots) if any(HIDDEN_PARTS.search(n.label.lower()) for n in texture_nodes(sl.material))]
            if drop:
                bm = bmesh.new()
                bm.from_mesh(o.data)
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in drop], context="FACES")
                bm.to_mesh(o.data)
                bm.free()
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
        if not pts:
            print("PROTO nothing", job["uname"])
            continue
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        mid, dims, diag = (lo + hi) / 2, hi - lo, (hi - lo).length
        for o in meshes:  # centred, so a viewer turns the item about its middle
            if o.parent is None or o.parent.type != "MESH":
                o.matrix_world = Matrix.Translation(-mid) @ o.matrix_world
        bpy.context.view_layer.update()
        thin = min(range(3), key=lambda i: dims[i])
        long = max(range(3), key=lambda i: dims[i])
        report[job["uname"]] = {"dims": [round(d, 4) for d in dims], "thin": "xyz"[thin], "long": "xyz"[long]}
        bpy.ops.export_scene.gltf(filepath=str(out_dir / "glb" / (job["uname"] + ".glb")), export_format="GLB", export_apply=True, export_yup=True)

        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        scn.collection.objects.link(cam)
        scn.camera = cam
        cam.data.type = "ORTHO"
        cam.data.clip_start, cam.data.clip_end = 0.001, diag * 20

        def aim(direction, right_hint, scale):
            z = direction.normalized()
            x = (right_hint - z * right_hint.dot(z)).normalized()
            y = z.cross(x)
            xs, ys = [(p - mid).dot(x) for p in pts], [(p - mid).dot(y) for p in pts]
            centre = x * (min(xs) + max(xs)) / 2 + y * (min(ys) + max(ys)) / 2
            cam.matrix_world = Matrix.Translation(centre + z * diag * 3) @ Matrix((x, y, z)).transposed().to_4x4()
            cam.data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * scale

        def lay_flat():
            axis = Vector([1.0 if i == thin else 0.0 for i in range(3)])
            right = Vector([1.0 if i == long else 0.0 for i in range(3)])
            if dims[thin] / max(dims[long], 1e-6) > 0.45:  # a boxy item seen straight from above is a rectangle: tilt
                third = Vector([1.0 if i not in (thin, long) else 0.0 for i in range(3)])
                axis = axis + third * -0.55 + right * 0.25 if thin == 2 else Vector((0.35, -0.55, 1.0))
                right = Vector((1, 0, 0)) if thin != 2 else right
            aim(axis, right, 1.3)

        def light(kind, energy, rotation):
            data = bpy.data.lights.new(kind, "SUN")
            data.energy, data.angle = energy, radians(25)
            ob = bpy.data.objects.new(kind, data)
            ob.rotation_euler = [radians(a) for a in rotation]
            scn.collection.objects.link(ob)

        world = bpy.data.worlds.new("w")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.5, 0.52, 1)
        scn.world = world
        light("key", 3.2, (38, -18, 25))
        light("fill", 0.8, (60, 30, -140))
        materials = {sl.material for o in meshes for sl in o.material_slots if sl.material and sl.material.node_tree}

        def render(name):
            scn.render.filepath = str(out_dir / "raw" / f"{job['uname']}_{name}.png")
            bpy.ops.render.render(write_still=True)

        for mat in materials:
            restyle(mat, "flat")
        lay_flat()
        render("flat")

        for mat in materials:
            restyle(mat, "ink")
        scn.render.use_freestyle = True
        scn.render.line_thickness_mode = "ABSOLUTE"
        scn.render.line_thickness = size / 512 * 7.5
        fs = bpy.context.view_layer.freestyle_settings
        fs.crease_angle = radians(128)
        ls = fs.linesets.new("ink")
        ls.select_silhouette = ls.select_border = ls.select_crease = ls.select_external_contour = True
        ls.select_material_boundary = True
        ls.linestyle.thickness = 1.0
        ls.linestyle.color = (0.006, 0.004, 0.009)
        aim(Vector((1.0, -1.0, 0.75)), Vector((1.0, 1.0, 0.0)), 1.16)
        render("ink")

        for mat in materials:
            restyle(mat, "sign")
        ls.select_silhouette = ls.select_external_contour = False
        ls.linestyle.color = (0, 0, 0)
        scn.render.line_thickness = size / 512 * 5.0
        lay_flat()
        render("sign")
        print("PROTO ok", job["uname"])
    (out_dir / "raw" / "report.json").write_text(json.dumps(report))


def finish(out: Path, unames: list[str], size: int):
    """Trims every render to a padded square; bakes the flat-lay shadow and cuts the pictogram."""
    from PIL import Image, ImageChops, ImageFilter

    def squared(im, pad=0.08):
        box = im.getchannel("A").getbbox()
        if not box:
            return im
        im = im.crop(box)
        side = round(max(im.size) * (1 + pad * 2))
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
        return sq.resize((size, size), Image.LANCZOS)

    for u in unames:
        raw = {k: out / "raw" / f"{u}_{k}.png" for k in ("flat", "ink", "sign")}
        if not all(p.is_file() for p in raw.values()):
            continue
        squared(Image.open(raw["ink"]).convert("RGBA"), 0.06).save(out / "ink" / f"{u}.webp", quality=92)
        flat = squared(Image.open(raw["flat"]).convert("RGBA"), 0.12)
        alpha = flat.getchannel("A")
        shadow = Image.new("RGBA", flat.size, (0, 0, 0, 0))
        soft = ImageChops.offset(alpha.filter(ImageFilter.GaussianBlur(size / 36)), round(size / 46), round(size / 34))
        tight = ImageChops.offset(alpha.filter(ImageFilter.GaussianBlur(size / 140)), round(size / 170), round(size / 128))
        shadow.putalpha(ImageChops.lighter(soft.point(lambda v: v * 0.42), tight.point(lambda v: v * 0.5)))
        shadow.alpha_composite(flat)
        shadow.save(out / "flat" / f"{u}.webp", quality=92)
        sign = Image.open(raw["sign"]).convert("RGBA")
        body = sign.getchannel("A").filter(ImageFilter.MaxFilter(2 * round(size / 170) + 1))  # thin parts stay readable small
        inside = sign.getchannel("A").filter(ImageFilter.MinFilter(2 * round(size / 64) + 1))  # edges on the outline stay solid
        edges = ImageChops.multiply(inside, ImageChops.invert(sign.convert("L")))
        cut = ImageChops.multiply(body, ImageChops.invert(edges))  # the inner edges go clear
        pict = Image.new("RGBA", sign.size, (255, 255, 255, 0))
        pict.putalpha(cut)
        squared(pict, 0.1).save(out / "sign" / f"{u}.webp", lossless=True)


def main(argv=None) -> int:
    from tools.extract_ped_models import find_blender
    from tools.extract_samp_models import detect_gta
    from tools.render_item_models import ITEM_TYPES, item_models, stage

    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--unames", default=SAMPLE)
    ap.add_argument("--gta", type=Path)
    ap.add_argument("--blender")
    ap.add_argument("--size", type=int, default=512)
    args = ap.parse_args(argv)
    gta, blender = args.gta or detect_gta(), find_blender(args.blender)
    if not gta or not blender:
        print("ui_proto_assets: need GTA:SA (--gta) and Blender (--blender)", file=sys.stderr)
        return 2
    types = item_models()
    unames = [u for u in args.unames.split(",") if u in types]
    for sub in ("glb", "ink", "flat", "sign", "raw"):
        (OUT / sub).mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix="ui_proto_"))
    staged, problems = stage({types[u][0] for u in unames}, gta, work)
    by_model = {j["model"]: j for j in staged}
    jobs = [dict(by_model[types[u][0]], uname=u) for u in unames if types[u][0] in by_model]
    jobs_file = work / "jobs.json"
    jobs_file.write_text(json.dumps(jobs))
    res = subprocess.run([str(blender), "-b", "--python", __file__, "--", str(jobs_file), str(OUT), str(args.size)], capture_output=True, text=True)
    for line in (res.stdout + res.stderr).splitlines():
        if line.startswith("PROTO nothing") or "Error" in line or "Traceback" in line:
            print(line)
    report = json.loads((OUT / "raw" / "report.json").read_text()) if (OUT / "raw" / "report.json").is_file() else {}
    finish(OUT, list(report), args.size)
    sizes = {}
    for line in ITEM_TYPES.read_text(encoding="utf8").splitlines():
        m = re.match(r"M\.byUname\.(\w+) = \{", line)
        s = re.search(r"\bsize = (\d+)", line)
        if m and s:
            sizes[m.group(1)] = int(s.group(1))
    items = [{"uname": u, "name": types[u][1], "size": sizes.get(u, 1), **report[u]} for u in unames if u in report]
    (OUT / "manifest.json").write_text(json.dumps({"items": items}, indent=1) + "\n")
    for p in problems:
        print("problem:", p, file=sys.stderr)
    print(f"{len(items)} of {len(unames)} items -> {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    if "bpy" in sys.modules:
        rest = sys.argv[sys.argv.index("--") + 1 :]
        build_in_blender(Path(rest[0]), Path(rest[1]), int(rest[2]))
    else:
        sys.exit(main())
