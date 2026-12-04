"""Convert humanoid animations (Mixamo FBX, other FBX or BVH rigs with Mixamo-like bone names) into a GTA:SA IFP block
that MTA loads with engineLoadIFP. The `convert-animation` skill (.claude/skills) covers the whole workflow.

    python -m tools.anim_convert "animations/Flip Kick.fbx" --gta D:/Games/gtasa \
        --block ssr_poses --out "resources/[scavengesurvive]/character/files/poses.ifp" --merge --plot shots.png

Steps: Blender (tools/anim_convert_blender.py) dumps the source rig's rest pose and every frame as world matrices;
the GTA ped skeleton comes from a ped DFF in gta3.img (default wfyri), read with DragonFF's gtaLib; each mapped
GTA bone takes its source bone's rotation change from rest, after a per-bone correction for the two rigs' different
rest poses (GTA's has the arms down, Mixamo's is a T-pose), and the root carries the hips' movement scaled to GTA
size. Every animation in the block is named after its file (lowercase, underscores, at most 23 characters) unless
--names gives the names.

Root: frame type 4, translation in ped space (Z up, the ped origin about 1 m above the ground, +0.023 standing).
--in-place drops the horizontal hips movement; the height always follows. --no-ground keeps the scaled height as it is
instead of moving the clip so its lowest joint over all frames sits at standing foot level.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

from tools import ifp
from tools.extract_ped_models import find_blender
from tools.extract_samp_models import detect_gta, read_img_entry, read_img_index

ROOT = Path(__file__).resolve().parents[1]
DUMP_SCRIPT = ROOT / "tools" / "anim_convert_blender.py"

# GTA bone id -> (source bone candidates, source child candidates for the bone direction, GTA child id)
# Names are matched without a "prefix:" (Mixamo's "mixamorig:"); the first candidate present wins.
BONES = {
    0: (["Hips"], [], None),
    1: (["Hips"], [], None),
    2: (["Spine"], ["Spine1", "Spine2", "Neck"], 3),
    3: (["Spine2", "Spine1"], ["Neck"], 4),
    4: (["Neck"], ["Head"], 5),
    5: (["Head"], ["HeadTop_End"], None),
    21: (["RightShoulder"], ["RightArm"], 22),
    22: (["RightArm"], ["RightForeArm"], 23),
    23: (["RightForeArm"], ["RightHand"], 24),
    24: (["RightHand"], ["RightHandMiddle1", "RightHandIndex1"], 25),
    31: (["LeftShoulder"], ["LeftArm"], 32),
    32: (["LeftArm"], ["LeftForeArm"], 33),
    33: (["LeftForeArm"], ["LeftHand"], 34),
    34: (["LeftHand"], ["LeftHandMiddle1", "LeftHandIndex1"], 35),
    51: (["RightUpLeg"], ["RightLeg"], 52),
    52: (["RightLeg"], ["RightFoot"], 53),
    53: (["RightFoot"], ["RightToeBase"], 54),
    54: (["RightToeBase"], [], None),
    41: (["LeftUpLeg"], ["LeftLeg"], 42),
    42: (["LeftLeg"], ["LeftFoot"], 43),
    43: (["LeftFoot"], ["LeftToeBase"], 44),
    44: (["LeftToeBase"], [], None),
}
STAND_ROOT_Q = (0.008, 0.0, 0.708, 0.706)  # PED/IDLE_stance root
STAND_ROOT_P = (0.0, 0.0, 0.023)
TICKS_PER_SECOND = 60  # IFP key times


# ---------------------------------------------------------------------------------------------------------------
# rotation helpers


def q2m(q) -> np.ndarray:
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])


def m2q(m: np.ndarray) -> np.ndarray:
    t = np.trace(m)
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m)))
        if i == 0:
            s = math.sqrt(1 + m[0, 0] - m[1, 1] - m[2, 2]) * 2
            q = [s / 4, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s, (m[2, 1] - m[1, 2]) / s]
        elif i == 1:
            s = math.sqrt(1 + m[1, 1] - m[0, 0] - m[2, 2]) * 2
            q = [(m[0, 1] + m[1, 0]) / s, s / 4, (m[1, 2] + m[2, 1]) / s, (m[0, 2] - m[2, 0]) / s]
        else:
            s = math.sqrt(1 + m[2, 2] - m[0, 0] - m[1, 1]) * 2
            q = [(m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, s / 4, (m[1, 0] - m[0, 1]) / s]
    q = np.array(q)
    return q / np.linalg.norm(q)


def rot_between(a, b) -> np.ndarray:
    a = a / np.linalg.norm(a)
    b = b / np.linalg.norm(b)
    v = np.cross(a, b)
    c = float(np.dot(a, b))
    if c < -0.9999:
        axis = np.cross(a, [1, 0, 0])
        if np.linalg.norm(axis) < 1e-6:
            axis = np.cross(a, [0, 1, 0])
        axis /= np.linalg.norm(axis)
        return 2 * np.outer(axis, axis) - np.eye(3)
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx / (1 + c)


def pure_rotation(m4) -> np.ndarray:
    u, _, vt = np.linalg.svd(np.asarray(m4)[:3, :3])
    return u @ vt


# ---------------------------------------------------------------------------------------------------------------
# GTA skeleton


def find_dragonff() -> Path | None:
    cands = [os.environ.get("DRAGONFF_PATH")]
    appdata = os.environ.get("APPDATA")
    if appdata:
        base = Path(appdata) / "Blender Foundation" / "Blender"
        for ver in sorted(base.glob("*"), reverse=True):
            cands += [ver / "scripts" / "addons" / "DragonFF", *ver.glob("extensions/*/DragonFF")]
    for c in cands:
        if c and (Path(c) / "gtaLib" / "dff.py").is_file():
            return Path(c)
    return None


def load_skeleton(dff_bytes: bytes) -> list[dict]:
    dragon = find_dragonff()
    if not dragon:
        raise SystemExit("anim_convert: DragonFF not found (install the Blender add-on or set DRAGONFF_PATH)")
    sys.path.insert(0, str(dragon))
    from gtaLib import dff  # noqa: PLC0415

    with tempfile.NamedTemporaryFile(suffix=".dff", delete=False) as fh:
        fh.write(dff_bytes)
    try:
        model = dff.dff()
        model.load_file(fh.name)
    finally:
        os.unlink(fh.name)
    return [
        {
            "i": i, "name": f.name, "parent": f.parent,
            "id": f.bone_data.header.id if f.bone_data else None,
            "R": np.array(f.rotation_matrix).T, "t": np.array(f.position),
        }
        for i, f in enumerate(model.clumps[0].frame_list)
    ]


def ped_dff(gta: Path, ped: str) -> bytes:
    img = gta / "models" / "gta3.img"
    index = read_img_index(img)
    key = next((k for k in index if k.lower() == f"{ped.lower()}.dff"), None)
    if key is None:
        raise SystemExit(f"anim_convert: {ped}.dff not in {img}")
    return read_img_entry(img, index[key])


def world(bones, local_r, local_t):
    w, p = {}, {}
    for b in bones:
        i = b["i"]
        if b["parent"] < 0:
            w[i], p[i] = local_r[i], local_t[i]
        else:
            w[i] = w[b["parent"]] @ local_r[i]
            p[i] = w[b["parent"]] @ local_t[i] + p[b["parent"]]
    return w, p


# ---------------------------------------------------------------------------------------------------------------
# retarget


def strip(name: str) -> str:
    return name.split(":")[-1]


def pick(table: dict, names: list[str]):
    return next((n for n in names if n in table), None)


def basis(up, left) -> np.ndarray:
    up = up / np.linalg.norm(up)
    left = left - up * np.dot(left, up)
    left /= np.linalg.norm(left)
    return np.column_stack([left, np.cross(up, left), up])


def retarget(bones: list[dict], dump: dict, in_place: bool, ground: bool) -> tuple[list[dict], dict]:
    """Returns the IFP objects and diagnostics (frames, seconds, root heights, missing bones, posed joint points)."""
    by_id = {b["id"]: b for b in bones if b["id"] is not None}
    root = by_id[0]
    rest_r = {b["i"]: b["R"] for b in bones}
    rest_t = {b["i"]: b["t"] for b in bones}
    rest_r[root["i"]] = q2m(STAND_ROOT_Q)
    rest_t[root["i"]] = np.array(STAND_ROOT_P)
    w_rest, p_rest = world(bones, rest_r, rest_t)

    def gta_pos(bone_id):
        return p_rest[by_id[bone_id]["i"]]

    src_rest = {strip(k): np.array(v) for k, v in dump["rest"].items()}
    poses = [{strip(k): np.array(v) for k, v in frame.items()} for frame in dump["poses"]]

    need = ["Hips", "Head", "LeftHand", "RightHand"]
    missing_core = [n for n in need if n not in src_rest]
    if missing_core:
        raise SystemExit(f"anim_convert: the source rig lacks {missing_core}; extend BONES for its names")

    # source world -> GTA ped space, from both rest poses: up = hips->head, left = right hand->left hand
    a = basis(gta_pos(5) - gta_pos(1), gta_pos(34) - gta_pos(24)) @ basis(
        src_rest["Head"][:3, 3] - src_rest["Hips"][:3, 3],
        src_rest["LeftHand"][:3, 3] - src_rest["RightHand"][:3, 3],
    ).T

    # per bone: source name and the rest-direction correction C
    mapping, missing = {}, []
    for bone_id, (cands, child_cands, gta_child) in BONES.items():
        name = pick(src_rest, cands)
        if name is None or bone_id not in by_id:
            missing.append(cands[0])
            continue
        corr = np.eye(3)
        child = pick(src_rest, child_cands)
        if child and gta_child is not None and gta_child in by_id:
            d_gta = gta_pos(gta_child) - gta_pos(bone_id)
            d_src = a @ (src_rest[child][:3, 3] - src_rest[name][:3, 3])
            if np.linalg.norm(d_gta) > 1e-4 and np.linalg.norm(d_src) > 1e-6:
                corr = rot_between(d_gta, d_src)
        mapping[by_id[bone_id]["i"]] = (name, corr)

    # size: source leg (hips over lowest toe) against GTA's, both at rest
    toe = pick(src_rest, ["LeftToeBase", "LeftFoot"])
    if toe is None:
        raise SystemExit("anim_convert: the source rig has no LeftToeBase or LeftFoot to measure its size by")
    scale = (gta_pos(1)[2] - gta_pos(44)[2]) / (src_rest["Hips"][2, 3] - src_rest[toe][2, 3])
    hips0 = poses[0]["Hips"][:3, 3]

    per_frame_local, per_frame_root, per_frame_points = [], [], []
    for pose in poses:
        target = {}
        for i, (name, corr) in mapping.items():
            delta = a @ pure_rotation(pose[name]) @ pure_rotation(src_rest[name]).T @ a.T
            target[i] = delta @ corr @ w_rest[i]
        wp, local = {}, {}
        for b in bones:
            i = b["i"]
            parent_w = wp[b["parent"]] if b["parent"] >= 0 else np.eye(3)
            wp[i] = target.get(i, parent_w @ rest_r[i])
            local[i] = parent_w.T @ wp[i]
        hips = pose["Hips"][:3, 3]
        shift = a @ (hips - hips0) * scale
        root_p = np.array([
            0.0 if in_place else STAND_ROOT_P[0] + shift[0],
            0.0 if in_place else STAND_ROOT_P[1] + shift[1],
            STAND_ROOT_P[2] + (a @ (hips - src_rest["Hips"][:3, 3]))[2] * scale,
        ])
        _, pts = world(bones, local, {**rest_t, root["i"]: root_p})
        per_frame_local.append(local)
        per_frame_root.append(root_p)
        per_frame_points.append({b["id"]: pts[b["i"]] for b in bones if b["id"] is not None})

    lift = 0.0
    if ground:
        lowest = min(p[2] for pts in per_frame_points for p in pts.values())
        lift = gta_pos(44)[2] - lowest
    for root_p, pts in zip(per_frame_root, per_frame_points):
        root_p[2] += lift
        for p in pts.values():
            p[2] += lift

    frames = dump["frames"]
    fps = dump["fps"]
    times = [round((f - frames[0]) * TICKS_PER_SECOND / fps) for f in frames]
    if len(times) == 1:  # a single pose: two keys, as GTA's own static animations have
        per_frame_local.append(per_frame_local[0])
        per_frame_root.append(per_frame_root[0])
        times = [0, 2]
    elif times[-1] == times[0]:
        raise SystemExit("anim_convert: the clip's frames all fall on one IFP tick")

    objects = []
    for b in bones:
        if b["id"] is None:
            continue
        keys, prev = [], None
        for local, root_p, t in zip(per_frame_local, per_frame_root, times):
            q = m2q(local[b["i"]])
            if prev is not None and float(np.dot(q, prev)) < 0:  # keep the shorter way between keys
                q = -q
            prev = q
            p = tuple(float(c) for c in root_p) if b["id"] == 0 else None
            keys.append((tuple(float(c) for c in q), t, p))
        objects.append({"name": b["name"], "bone": b["id"], "frames": keys})

    heights = [float(r[2]) for r in per_frame_root]
    travel = float(np.linalg.norm(per_frame_root[-1][:2] - per_frame_root[0][:2]))
    info = {
        "frames": len(dump["frames"]), "seconds": times[-1] / TICKS_PER_SECOND, "missing": missing,
        "root_z": (min(heights), max(heights)), "lift": lift, "travel": travel, "points": per_frame_points,
    }
    return objects, info


# ---------------------------------------------------------------------------------------------------------------
# CLI


def anim_name(path: Path) -> str:
    name = re.sub(r"[^a-z0-9]+", "_", path.stem.lower()).strip("_")
    return name[:23]


def dump_source(blender: Path, src: Path) -> dict:
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "dump.json"
        cmd = [str(blender), "-b", "--factory-startup", "--python", str(DUMP_SCRIPT), "--", str(src), str(out)]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
        if res.returncode != 0 or not out.is_file():
            raise SystemExit(f"anim_convert: Blender failed on {src}:\n{res.stdout[-800:]}{res.stderr[-800:]}")
        return json.loads(out.read_text())


CHAINS = [[1, 2, 3, 4, 5], [4, 31, 32, 33, 34], [4, 21, 22, 23, 24], [1, 41, 42, 43, 44], [1, 51, 52, 53, 54]]
COLOURS = ["k", "b", "r", "b", "r"]  # left blue, right red


def plot(path: Path, results: list[tuple[str, dict]], columns: int = 6) -> None:
    import matplotlib  # noqa: PLC0415

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt  # noqa: PLC0415

    fig, axes = plt.subplots(len(results) * 2, columns, figsize=(2.6 * columns, 5.2 * len(results)), squeeze=False)
    for row, (name, info) in enumerate(results):
        frames = info["points"]
        picks = sorted({round(k * (len(frames) - 1) / max(columns - 1, 1)) for k in range(columns)})
        for col in range(columns):
            for view, (i, j, label) in enumerate([(0, 2, "front X-Z"), (1, 2, "side Y-Z")]):
                ax = axes[row * 2 + view][col]
                ax.set_aspect("equal")
                ax.set_xlim(-1.3, 1.3)
                ax.set_ylim(-1.1, 1.6)
                ax.axhline(-0.975, color="g", lw=0.8)  # standing foot level
                if col >= len(picks):
                    ax.axis("off")
                    continue
                pts = frames[picks[col]]
                centre = pts[1][i]  # each frame centred on the pelvis; the travel is in the title
                for chain, colour in zip(CHAINS, COLOURS):
                    xy = np.array([pts[b] for b in chain if b in pts])
                    ax.plot(xy[:, i] - centre, xy[:, j], colour + "-o", ms=2)
                ax.set_title(f"{name} f{picks[col]} {label} ({'xy'[i]} {centre:+.2f})", fontsize=7)
                ax.tick_params(labelsize=6)
    fig.tight_layout()
    fig.savefig(path, dpi=70)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=(__doc__ or "").split("\n\n")[0])
    ap.add_argument("sources", nargs="+", type=Path, help="FBX or BVH files, one animation each")
    ap.add_argument("--out", type=Path, required=True, help="IFP file to write")
    ap.add_argument("--block", required=True, help="IFP name inside the file (engineLoadIFP takes its own block name)")
    ap.add_argument("--names", help="comma-separated animation names, one per source (default: from the file names)")
    ap.add_argument("--merge", action="store_true", help="keep the other animations already in --out")
    ap.add_argument("--in-place", action="store_true", help="drop the hips' horizontal movement")
    ap.add_argument("--no-ground", action="store_true", help="do not move the clip so its lowest joint meets the ground")
    ap.add_argument("--ped", default="wfyri", help="ped DFF in gta3.img whose skeleton to use (default wfyri)")
    ap.add_argument("--gta", type=Path, help="GTA:SA folder with models/gta3.img (default: from the registry)")
    ap.add_argument("--blender", help="blender.exe (default: $BLENDER or the newest install)")
    ap.add_argument("--plot", type=Path, help="write a PNG of stick figures across each clip, to check by eye")
    args = ap.parse_args(argv)

    names = args.names.split(",") if args.names else [anim_name(s) for s in args.sources]
    if len(names) != len(args.sources):
        print("anim_convert: --names needs one name per source", file=sys.stderr)
        return 2
    too_long = [n for n in names if len(n) > 23]
    if too_long:
        print(f"anim_convert: names over 23 characters: {too_long}", file=sys.stderr)
        return 2
    for s in args.sources:
        if not s.is_file():
            print(f"anim_convert: no such file {s}", file=sys.stderr)
            return 2
    gta = args.gta or detect_gta()
    if not gta or not (gta / "models" / "gta3.img").is_file():
        print("anim_convert: no GTA:SA install found (pass --gta)", file=sys.stderr)
        return 2
    blender = find_blender(args.blender)
    if not blender:
        print("anim_convert: no blender.exe found (pass --blender)", file=sys.stderr)
        return 2

    bones = load_skeleton(ped_dff(gta, args.ped))
    anims, results = [], []
    for src, name in zip(args.sources, names):
        objects, info = retarget(bones, dump_source(blender, src), args.in_place, not args.no_ground)
        anims.append({"name": name, "objects": objects})
        results.append((name, info))
        lo, hi = info["root_z"]
        print(f"{name}: {info['frames']} frames, {info['seconds']:.2f} s, root z {lo:.2f}..{hi:.2f}, "
              f"ground lift {info['lift']:+.3f}, travel {info['travel']:.2f} m"
              + (f", unmapped {info['missing']}" if info["missing"] else ""))

    if args.merge and args.out.is_file():
        kept = [a for a in ifp.read(args.out.read_bytes())["anims"] if a["name"].lower() not in {n.lower() for n in names}]
        anims = kept + anims
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_bytes(ifp.write(args.block, anims))
    print(f"wrote {args.out}: block {args.block}, {len(anims)} animation(s): {', '.join(a['name'] for a in anims)}")
    if args.plot:
        plot(args.plot, results)
        print(f"plot: {args.plot}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
