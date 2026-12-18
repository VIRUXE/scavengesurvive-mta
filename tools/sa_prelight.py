"""Vanilla-style day and night vertex colours for a model built in Blender (docs/gtasa-model-style.md).

Inside Blender, from a build script:

    sys.path.insert(0, str(ROOT))
    from tools.sa_prelight import bake
    bake([house, porch], lamps=[((2.0, -4.1, 2.6), 6.0)])     # a porch light, reach 6 m

Writes the "Day" and "Night" colour attributes (per corner, bytes) and sets the DragonFF flags that export them and
leave the normals out. The numbers are the medians measured on the vanilla map: walls near 72, faces looking up near
86, undersides near 34, a soft sun from one side, darker into corners and at the foot of a wall, nothing above 215;
at night near black with warm pools round the lamps given.
Check the result with `python -m tools.sa_style_survey check <file.dff>`.
"""
from __future__ import annotations

import math
import random

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DOWN, WALL, UP = 34.0, 72.0, 86.0  # day brightness by where the face looks
SUN_GAIN = 95.0  # added on the face square to the sun
SHADE_SIDE = 0.72  # walls turned away from the sun
CEILING = 215.0
NIGHT_BASE = (9.0, 10.0, 12.0)
WARM = (255.0, 186.0, 104.0)  # the amber of vanilla door and street lamps
FLUORESCENT = (176.0, 232.0, 190.0)  # the green-white under shop canopies


def _hemisphere(count: int, seed: int = 7) -> list[Vector]:
    rng = random.Random(seed)
    out = []
    while len(out) < count:
        v = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.08, 1)))
        if 0.05 < v.length <= 1:
            out.append(v.normalized())
    return out


def _to_normal(direction: Vector, normal: Vector) -> Vector:
    """A direction from the +Z hemisphere turned into the hemisphere round `normal`."""
    return Vector((0, 0, 1)).rotation_difference(normal) @ direction


def bake(
    objects,
    sun=(-0.45, -0.6, 0.66),
    lamps=(),
    occlusion=0.7,
    reach=3.0,
    rays=24,
    foot=0.5,
    interior=False,
):
    """Paint `objects` (mesh objects, lit as one scene) with vanilla-like prelight.

    lamps: ((x, y, z), radius) or ((x, y, z), radius, (r, g, b)) in world space, for the night colours. Light is
    per vertex, as in the game: a pool only shows where the mesh has vertices inside the radius (the corners of the
    door cut-out, the canopy, the posts), so give a radius that reaches them.
    occlusion: how much a fully enclosed corner darkens (0 none, 1 black). reach: how far a neighbour shades.
    foot: height of the dirt band where walls meet the lowest ground, in metres. interior: a room, lit from its lamps
    by day too (brighter, slightly warm, no sun side).
    """
    objects = list(objects)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    for obj in objects:
        base = len(verts)
        mw = obj.matrix_world
        verts.extend(mw @ v.co for v in obj.data.vertices)
        polys.extend([base + i for i in p.vertices] for p in obj.data.polygons)
    tree = BVHTree.FromPolygons(verts, polys, all_triangles=False)
    del depsgraph
    sun_dir = Vector(sun).normalized()
    dirs = _hemisphere(rays)
    ground = min(v.z for v in verts)

    for obj in objects:
        mesh = obj.data
        for name in ("Day", "Night"):
            if name in mesh.color_attributes:
                mesh.color_attributes.remove(mesh.color_attributes[name])
        day = mesh.color_attributes.new(name="Day", type="BYTE_COLOR", domain="CORNER").data
        night = mesh.color_attributes.new(name="Night", type="BYTE_COLOR", domain="CORNER").data
        mw = obj.matrix_world
        rot = mw.to_3x3().inverted().transposed()
        for poly in mesh.polygons:
            n = (rot @ poly.normal).normalized()
            centre = mw @ poly.center
            if n.z >= 0:
                facing = WALL + (UP - WALL) * n.z
            else:
                facing = WALL + (DOWN - WALL) * -n.z
            for loop_index in poly.loop_indices:
                p = mw @ mesh.vertices[mesh.loops[loop_index].vertex_index].co
                # sample a little inside the face so shared corners do not all read as blocked
                origin = p + (centre - p) * 0.12 + n * 0.03
                blocked = 0.0
                for d in dirs:
                    hit = tree.ray_cast(origin, _to_normal(d, n), reach)
                    if hit[0] is not None:
                        blocked += 1.0 - hit[3] / reach
                shade = 1.0 - occlusion * blocked / len(dirs)
                if interior:
                    value = (facing + 24.0) * shade
                    rgb = [value * 1.05, value, value * 0.94]
                else:
                    lit = max(0.0, n.dot(sun_dir))
                    if lit > 0 and tree.ray_cast(origin, sun_dir, 60.0)[0] is not None:
                        lit *= 0.25  # in another part's shadow
                    away = SHADE_SIDE + (1.0 - SHADE_SIDE) * min(1.0, 1.0 + n.dot(sun_dir)) if abs(n.z) < 0.7 else 1.0
                    value = (facing * away + SUN_GAIN * lit) * shade
                    if abs(n.z) < 0.5 and p.z - ground < foot:
                        value *= 0.78 + 0.22 * (p.z - ground) / foot
                    rgb = [value, value, value * 0.97]
                rgb = [min(CEILING, max(0.0, c)) for c in rgb]

                dark = [c * shade for c in NIGHT_BASE]
                for lamp in lamps:
                    pos, radius = Vector(lamp[0]), float(lamp[1])
                    colour = lamp[2] if len(lamp) > 2 else WARM
                    to = pos - origin
                    dist = to.length
                    if dist >= radius or dist < 1e-4:
                        continue
                    direction = to / dist
                    hit = tree.ray_cast(origin, direction, dist - 0.05)
                    if hit[0] is not None:
                        continue
                    power = (1.0 - dist / radius) * (0.25 + 0.75 * max(0.0, n.dot(direction)))
                    dark = [a + b * power for a, b in zip(dark, colour)]
                    if interior:
                        rgb = [min(CEILING, a + b * power * 0.35) for a, b in zip(rgb, colour)]
                dark = [min(245.0, c) for c in dark]

                day[loop_index].color_srgb = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0)
                night[loop_index].color_srgb = (dark[0] / 255, dark[1] / 255, dark[2] / 255, 1.0)
        if hasattr(obj, "dff"):
            obj.dff.day_cols = obj.dff.night_cols = True
            obj.dff.export_normals = False


def summary(objects) -> str:
    """Median and spread of the day colours, to compare with the vanilla 52 (buildings) and 62 (props)."""
    values = []
    for obj in objects:
        layer = obj.data.color_attributes.get("Day")
        if layer:
            values.extend(sum(c.color_srgb[:3]) / 3 * 255 for c in layer.data)
    if not values:
        return "no Day colours"
    values.sort()
    mean = sum(values) / len(values)
    spread = math.sqrt(sum((v - mean) ** 2 for v in values) / len(values))
    return f"day median {values[len(values) // 2]:.0f}, low {values[len(values) // 20]:.0f}, high {values[-len(values) // 20]:.0f}, stdev {spread:.0f}"
