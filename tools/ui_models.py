"""Every item model as a small GLB for the web interface (Three.js), one file per model id.

    python -m tools.ui_models [--gta DIR] [--blender EXE] [--batch 100] [--max-tex 256] [--quality 75]

Selects the item types like `render_item_models --all` (model > 0, no NULL placeholders, no VEHICLE_WEAPON), stages their
dff/txd with tools.render_item_models, and imports them in Blender (DragonFF) in batches, one Blender process at a time.
Each model is centred on its bounding box middle, effect faces and collision meshes are dropped, hats are turned the way
the item renders turn them, textures are downscaled to --max-tex px and embedded as WebP; no cameras, lights, animations,
skins or Draco. Textures a model's own TXD lacks are found in the game's other TXDs and the model is exported again.

Writes resources/[scavengesurvive]/items/web/models/: m<modelId>.glb and index.json
  {"items": {uname: "modelId"}, "models": {"modelId": {"dims": [x, y, z], "thin": "x|y|z", "long": "x|y|z"}}}
dims are the bounding box size in Blender axes (x, y, z before the glTF Y-up conversion).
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

OUT = ROOT / "resources" / "[scavengesurvive]" / "items" / "web" / "models"
# faces left out by texture name: muzzle flashes, laser beams and other effect planes
HIDDEN_PARTS = re.compile(r"flash|muzzle|laserbeam|gunflash")
# faces left out by model: the toxic cloud masks' head straps
ICON_HIDDEN = {20310: {"mp_snow"}, 20311: {"cj_black_rub2"}}


def texture_nodes(mat) -> list:
    return [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"] if mat and mat.node_tree else []


def build_in_blender(jobs_file: Path, out_dir: Path, report_file: Path, max_tex: int, quality: int) -> None:
    import bmesh
    import bpy
    from math import pi
    from mathutils import Matrix, Vector
    from tools.port_hats import HATS, SAMP_HAT_TEXTURES
    from tools.render_item_models import CaseDict

    hat_models = set(SAMP_HAT_TEXTURES) | {hat["model"] for hat in HATS}
    upright_hats = {18636, 18961, 19066, 19352}  # the others use head-bone space, +X towards the crown
    report = {}
    for job in json.loads(jobs_file.read_text()):
        model = job["model"]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.preferences.addon_enable(module="DragonFF")
        from DragonFF.ops import dff_importer, txd_importer  # noqa: PLC0415

        scn = bpy.context.scene
        images = CaseDict()
        for t in job["txds"]:
            images.update({k.lower(): v for k, v in txd_importer.import_txd({"file_name": os.path.join(job["dir"], t + ".txd"), "skip_mipmaps": True, "pack": True}).images.items()})
        dff_importer.import_dff({"file_name": os.path.join(job["dir"], job["dff"] + ".dff"), "txd_images": images, "image_ext": None, "connect_bones": False, "use_mat_split": True, "remove_doubles": False, "create_backfaces": False, "group_materials": False, "import_normals": False, "materials_naming": "DEFAULT", "hide_damage_parts": False})
        for o in [o for o in scn.objects if o.type == "MESH" and o.dff.type == "COL"]:
            bpy.data.objects.remove(o)
        meshes = [o for o in scn.objects if o.type == "MESH"]
        for o in meshes:
            for slot in o.material_slots:
                for n in texture_nodes(slot.material):
                    if not n.image and n.label in images:
                        n.image = images[n.label][0]
        lost = sorted({n.label for o in meshes for sl in o.material_slots for n in texture_nodes(sl.material) if not n.image and not HIDDEN_PARTS.search(n.label.lower())})
        if lost:
            print("UIM missing", model, job["dff"], ",".join(lost))
        hidden = ICON_HIDDEN.get(model, set())
        for o in meshes:
            drop = [i for i, sl in enumerate(o.material_slots) if any(HIDDEN_PARTS.search(n.label.lower()) or n.label.lower() in hidden for n in texture_nodes(sl.material))]
            if drop:
                bm = bmesh.new()
                bm.from_mesh(o.data)
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in drop], context="FACES")
                bm.to_mesh(o.data)
                bm.free()
        for o in [o for o in meshes if not o.data.polygons]:
            bpy.data.objects.remove(o)
        meshes = [o for o in scn.objects if o.type == "MESH"]
        bpy.context.view_layer.update()
        if model in hat_models and model not in upright_hats:
            for o in meshes:
                o.matrix_world = Matrix.Rotation(-pi / 2, 4, "Y") @ o.matrix_world
            bpy.context.view_layer.update()
        pts = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
        if not pts:
            print("UIM nothing", model)
            continue
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        mid, dims = (lo + hi) / 2, hi - lo
        for o in meshes:  # centred, so a viewer turns the item about its middle
            if o.parent is None or o.parent.type != "MESH":
                o.matrix_world = Matrix.Translation(-mid) @ o.matrix_world
        bpy.context.view_layer.update()
        used = {n.image for o in meshes for sl in o.material_slots for n in texture_nodes(sl.material) if n.image}
        for img in used:
            w, h = img.size
            if max(w, h) > max_tex:
                k = max_tex / max(w, h)
                img.scale(max(1, round(w * k)), max(1, round(h * k)))
        thin = min(range(3), key=lambda i: dims[i])
        long = max(range(3), key=lambda i: dims[i])
        report[str(model)] = {"dims": [round(d, 4) for d in dims], "thin": "xyz"[thin], "long": "xyz"[long]}
        bpy.ops.export_scene.gltf(
            filepath=str(out_dir / f"m{model}.glb"), export_format="GLB", export_apply=True, export_yup=True,
            export_image_format="WEBP", export_image_quality=quality, export_cameras=False, export_lights=False,
            export_animations=False, export_skins=False, export_draco_mesh_compression_enable=False,
        )
        print("UIM ok", model)
    report_file.write_text(json.dumps(report))


def run_batches(blender: Path, jobs: list[dict], work: Path, max_tex: int, quality: int, batch: int) -> tuple[dict, list[str], dict[int, set[str]]]:
    """Runs Blender over the jobs, `batch` models per process. Returns (report by model, problems, missing textures by model)."""
    report: dict = {}
    problems: list[str] = []
    lost: dict[int, set[str]] = {}
    for n, start in enumerate(range(0, len(jobs), batch)):
        chunk = jobs[start : start + batch]
        jobs_file, rep_file = work / f"jobs_{n}.json", work / f"report_{n}.json"
        jobs_file.write_text(json.dumps(chunk))
        res = subprocess.run([str(blender), "-b", "--python", __file__, "--", str(jobs_file), str(OUT), str(rep_file), str(max_tex), str(quality)], capture_output=True, text=True)
        for line in (res.stdout + res.stderr).splitlines():
            if line.startswith("UIM missing"):
                _, _, model, _, names = line.split(" ", 4)
                lost[int(model)] = {x.lower() for x in names.split(",")}
            elif line.startswith("UIM nothing"):
                problems.append(f"{line.split()[2]}: empty mesh")
            elif "Traceback" in line or "Error" in line:
                problems.append(f"blender batch {n}: {line.strip()}")
        if rep_file.is_file():
            report.update(json.loads(rep_file.read_text()))
        else:
            problems.append(f"blender batch {n}: no report written (crash?)")
        print(f"batch {n}: {len(chunk)} jobs, {len(report)} models so far", flush=True)
    return report, problems, lost


def main(argv=None) -> int:
    from tools.extract_ped_models import find_blender
    from tools.extract_samp_models import detect_gta
    from tools.render_item_models import find_txds, item_models, stage

    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--gta", type=Path)
    ap.add_argument("--blender")
    ap.add_argument("--batch", type=int, default=100, help="models per Blender process")
    ap.add_argument("--max-tex", type=int, default=256, help="longest texture side in px")
    ap.add_argument("--quality", type=int, default=75, help="WebP quality")
    args = ap.parse_args(argv)
    gta, blender = args.gta or detect_gta(), find_blender(args.blender)
    if not gta or not blender:
        print("ui_models: need GTA:SA (--gta) and Blender (--blender)", file=sys.stderr)
        return 2
    types = item_models()
    by_model: dict[int, list[str]] = {}
    for u, (m, _) in types.items():
        if m > 0 and not u.startswith("NULL") and u != "VEHICLE_WEAPON":
            by_model.setdefault(m, []).append(u)
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("m*.glb"):
        old.unlink()
    work = Path(tempfile.mkdtemp(prefix="ui_models_"))
    jobs, problems = stage(set(by_model), gta, work)
    report, more, lost = run_batches(blender, jobs, work, args.max_tex, args.quality, args.batch)
    problems += more
    if lost:  # textures a model's own TXD lacks: take them from whichever game TXD holds them, then export those models again
        where = find_txds(set().union(*lost.values()), gta)
        again = []
        for j in jobs:
            for t in sorted({where[n][0] for n in lost.get(j["model"], ()) if n in where}):
                if t not in j["txds"]:
                    (Path(j["dir"]) / (t + ".txd")).write_bytes(next(d for n, (x, d) in where.items() if x == t))
                    j["txds"].append(t)
                    if j not in again:
                        again.append(j)
        for model, names in lost.items():
            for n in sorted(names - set(where)):
                problems.append(f"{model}: texture {n} is in no game TXD")
        if again:
            print(f"second pass: {len(again)} models")
            rep2, more, _ = run_batches(blender, again, work, args.max_tex, args.quality, args.batch)
            report.update(rep2)
            problems += more
    models = {m: report[m] for m in sorted(report, key=int)}
    items = {u: str(m) for m, us in by_model.items() if str(m) in models for u in us}
    for m in by_model:
        if str(m) not in models and not any(p.startswith(f"{m}:") for p in problems):
            problems.append(f"{m}: no glb written")
    (OUT / "index.json").write_text(json.dumps({"items": items, "models": models}, separators=(",", ":"), sort_keys=True) + "\n")
    files = sorted(OUT.glob("m*.glb"), key=lambda p: p.stat().st_size, reverse=True)
    total = sum(p.stat().st_size for p in files)
    print(f"{len(files)} models written, {len(items)} items mapped, {total} bytes ({total / 1e6:.2f} MB) -> {OUT.relative_to(ROOT)}")
    print("largest:")
    for p in files[:15]:
        print(f"  {p.name} {p.stat().st_size}")
    for p in problems:
        print("problem:", p, file=sys.stderr)
    return 0


if __name__ == "__main__":
    if "bpy" in sys.modules:
        rest = sys.argv[sys.argv.index("--") + 1 :]
        build_in_blender(Path(rest[0]), Path(rest[1]), Path(rest[2]), int(rest[3]), int(rest[4]))
    else:
        sys.exit(main())
