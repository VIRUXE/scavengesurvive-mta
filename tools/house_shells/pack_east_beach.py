"""Validate the East Beach Blender export and package it for house_shell.

Run with the same GTA_SCOUT_PATH as tools/house_shells/east_beach.py.
"""

import json
import math
import struct
from pathlib import Path

import numpy as np
from PIL import Image

from tools.extract_samp_models import txd_natives
from tools.make_vending import chunk
from tools.ped_hd import native_dxt1, native_name
from tools.sa_style_survey import _dragon, txd_headers

ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / "tools/trailer_shells/build"
TEMP = BUILD / "east_beach"
OUT = ROOT / "resources/[scavengesurvive]/house_shell/files"
WORLD = OUT.parents[1] / "world/files"


def texture_dictionary(data):
    """Keep retail compressed levels. Supply mipmaps to flat PC textures.

    The shelf print covers a closed cabinet, so encode that one as opaque.
    """
    headers = txd_headers(data)
    _, device, natives = txd_natives(data)
    result = []
    for original in natives:
        name = native_name(original)
        key = name.lower()
        head = headers[key]
        if head["mips"] > 1:
            result.append(original)
            continue
        with Image.open(TEMP / "tex" / (key + ".png")) as image:
            assert image.size == (head["w"], head["h"])
            levels = native_dxt1(name, image)
        if head["fmt"] == "DXT1" and not head["alpha"]:
            # D3D9 native and struct headers, then the uint32 level byte count.
            size = struct.unpack_from("<I", original, 112)[0]
            assert original[112:116] == levels[112:116] and size == head["w"] * head["h"] // 2
            levels = levels[:116] + original[116 : 116 + size] + levels[116 + size :]
        result.append(levels)
    return chunk(0x16, chunk(1, struct.pack("<HH", len(result), device)) + b"".join(result) + chunk(3, b""))


def check_windows(geo):
    """Double-sided intersections through the three windows, in the model frame.

    Rays follow world Y, so barycentric coordinates can be computed on XZ.
    Check both panes at several heights and a solid point on the centre bar.
    """
    vertices = np.asarray(geo.vertices)
    a, b, c = vertices[[[t.a, t.b, t.c] for t in geo.triangles]].transpose(1, 0, 2)
    u, v = b - a, c - a
    det = u[:, 0] * v[:, 2] - u[:, 2] * v[:, 0]
    keep = np.abs(det) > 1e-8
    a, u, v, det = (arr[keep] for arr in (a, u, v, det))

    def blocked(x, y, z):
        dx, dz = x - a[:, 0], z - a[:, 2]
        s = (dx * v[:, 2] - dz * v[:, 0]) / det
        t = (dz * u[:, 0] - dx * u[:, 2]) / det
        depth = a[:, 1] + s * u[:, 1] + t * v[:, 1]
        return np.any((s >= 0) & (t >= 0) & (s + t <= 1) & (np.abs(depth - y) < 0.55))

    for x, y, z in [(-51.74833, -33.73616, -10.375), (-41.57833, -30.53616, -7.175), (-51.12833, -31.30616, -7.175)]:
        for offset in (0.15, 0.45, 0.83, 1.06, 1.41, 1.71):
            for height in (1.34, 1.58, 1.79):
                assert not blocked(x - offset, y, z + height), (x, offset, height)
        assert blocked(x - 0.93, y, z + 1.51)


def validate(files, placement):
    dff = _dragon()
    from gtaLib import col

    used = set()
    for key in ("east_beach", "east_beach_door", "eb_south", "eb_north"):
        obj = dff.dff()
        obj.clear()
        obj.load_memory(files[key + ".dff"])
        (clump,) = obj.clumps
        (geo,) = clump.geometry_list
        assert all(len(f.name) < 24 and "_dam" not in f.name for f in clump.frame_list)
        n = len(geo.vertices)
        assert 0 < n < 65536 and not geo.normals
        assert n == len(geo.prelit_colors) == len(geo.extensions["extra_vert_color"].colors) == len(geo.uv_layers[0])
        assert {i for t in geo.triangles for i in (t.a, t.b, t.c)} == set(range(n))
        assert {t.material for t in geo.triangles} == set(range(len(geo.materials)))
        sphere = geo.bounding_sphere
        assert all(math.dist(sphere[:3], p) <= sphere.radius for p in geo.vertices)
        names = {m.textures[0].name.lower() for m in geo.materials}
        if key.startswith("eb_"):
            assert names == {"alleydoor8"} == set(txd_headers(files["eb_shutters.txd"]))
        else:
            used.update(names)
        library = col.coll()
        library.load_memory(files[key + ".col"])
        (model,) = library.models
        assert len(model.boxes) < 256 and len(model.mesh_verts) < 65536
        for box in model.boxes:
            assert all(lo <= a < b <= hi for lo, a, b, hi in zip(model.bounds.min, box.min, box.max, model.bounds.max))
        assert all(0 <= j < len(model.mesh_verts) for f in model.mesh_faces for j in (f.a, f.b, f.c))
        assert [i for g in model.face_groups for i in range(g.start, g.end + 1)] == list(range(len(model.mesh_faces)))
        if key == "east_beach":
            check_windows(geo)
        elif key.startswith("eb_"):
            (panel,) = model.boxes
            assert all(all(lo - 1e-5 <= v <= hi + 1e-5 for lo, v, hi in zip(panel.min, pt, panel.max)) for pt in geo.vertices)
        else:
            # The closed leaf should stop inside the far jamb of each opening.
            assert len(placement["doors"]) == 4 and len(model.boxes) == 1
            ends = [
                (-51.063, -33.736, -10.357),
                (-40.773, -30.536, -7.157),
                (-49.813, -31.306, -7.157),
                (-37.908, -38.281, -10.357),
            ]
            for door, (x, y, z) in zip(placement["doors"], ends):
                angle = math.radians(door["rz"])
                hx, hy, hz = door["hinge"]
                width = model.boxes[0].max[0]
                assert math.dist((hx + width * math.cos(angle), hy + width * math.sin(angle), hz), (x, y, z)) < 0.002
        print(
            key,
            n,
            "vertices,",
            len(geo.triangles),
            "triangles,",
            len(model.boxes),
            "boxes,",
            len(model.mesh_faces),
            "collision faces",
        )
    headers = txd_headers(files["east_beach.txd"])
    assert used == set(headers), used ^ set(headers)
    assert all(h["mips"] >= 2 and not h["alpha"] for h in headers.values())
    print(len(used), "texture bindings, 54 clear window rays, 3 mullions and 4 closed door spans verified")


def main():
    placement = json.loads((TEMP / "placement.json").read_text())
    files = {
        name: (TEMP / name).read_bytes()
        for name in ("east_beach.dff", "east_beach.col", "east_beach.txd", "east_beach_door.dff", "east_beach_door.col")
    }
    files["east_beach.txd"] = texture_dictionary(files["east_beach.txd"])
    for name in ("eb_south.dff", "eb_south.col", "eb_north.dff", "eb_north.col", "eb_shutters.txd"):
        files[name] = (TEMP / name).read_bytes()
    files["eb_shutters.txd"] = texture_dictionary(files["eb_shutters.txd"])
    validate(files, placement)
    for name, data in files.items():
        if name.startswith("eb_"):
            (WORLD / name).write_bytes(data)
        else:
            (OUT / name.replace("east_beach.", "east_beach_v2.")).write_bytes(data)
    (BUILD / "east_beach_doors.json").write_text(json.dumps(placement, indent=2))
    path = ROOT / "tools/shell_rooms.json"
    rooms = json.loads(path.read_text())
    rooms["east_beach"] = placement["rooms"]
    path.write_text(json.dumps(dict(sorted(rooms.items())), indent=1), newline="\n")


if __name__ == "__main__":
    main()
