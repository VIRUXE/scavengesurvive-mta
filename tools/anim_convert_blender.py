"""Runs inside Blender (python -m tools.anim_convert starts it): imports one FBX with an armature and writes its rest
pose and every frame of its first action as world-space bone matrices, for tools/anim_convert.py to retarget.

    blender -b --python tools/anim_convert_blender.py -- <in.fbx> <out.json>

Output: {"fps", "frames": [frame numbers], "rest": {bone: 4x4}, "poses": [{bone: 4x4}, ...]} with the bone names as
the FBX has them (a Mixamo rig's carry the "mixamorig:" prefix).
"""
import json
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
if src.lower().endswith(".bvh"):
    bpy.ops.import_anim.bvh(filepath=src, update_scene_fps=True, update_scene_duration=True)
else:
    bpy.ops.import_scene.fbx(filepath=src)
arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
if not arms:
    sys.exit(f"anim_convert_blender: no armature in {src}")
arm = arms[0]
scene = bpy.context.scene
action = arm.animation_data.action if arm.animation_data else None
first, last = (int(action.frame_range[0]), int(action.frame_range[1])) if action else (1, 1)


def mat(m):
    return [list(row) for row in m]


res = {
    "fps": scene.render.fps / scene.render.fps_base,
    "frames": list(range(first, last + 1)),
    "rest": {b.name: mat(arm.matrix_world @ b.matrix_local) for b in arm.data.bones},
    "poses": [],
}
for f in res["frames"]:
    scene.frame_set(f)
    res["poses"].append({pb.name: mat(arm.matrix_world @ pb.matrix) for pb in arm.pose.bones})
with open(out, "w") as fh:
    json.dump(res, fh)
print(f"anim_convert_blender: {len(res['rest'])} bones, frames {first}-{last} at {res['fps']} fps")
