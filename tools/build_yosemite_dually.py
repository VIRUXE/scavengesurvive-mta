"""Builds the Yosemite Dually's mesh from the game's own Yosemite.

    python -m tools.build_yosemite_dually [--gta DIR] [--dragonff DIR]

Writes resources/[scavengesurvive]/yosemite_dually/files/yosemite_dually.dff. Everything is added to Rockstar's
yosemite.dff (gta3.img), nothing is redrawn:

- a second pair of rear wheels, copies of the truck's own wheel hung on the rear wheel dummies so they turn and
  ride the suspension with the inner pair;
- a pontoon fender over each pair, part of the chassis mesh so it takes the truck's two paint colours, mapped on
  vehiclegrunge256 with the bed side's own planar mapping (the dirt and the colour line run straight through);
- a gooseneck plate and ball on the bed floor above the rear axle;
- the fuel flap moved up and back clear of the right fender, the bed's rubbing strips removed (the fenders sit there);
- two collision spheres a side for the wider rear.

The *_dam panels are left out: the mesh goes on a model id from engineRequestModel (see tools/dff_qa.py).
"""
from __future__ import annotations

import argparse
import copy
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "resources" / "[scavengesurvive]" / "yosemite_dually" / "files" / "yosemite_dually.dff"

AXLE_Y = -1.698  # the rear wheel dummies
# In game the wheel is not the mesh's size: the wheel dummies are scaled by the model's wheel size (0.84) over 0.64,
# children and their offsets with them, and the left dummy is turned half round, so +x is outboard on both sides.
# Measured on a client at rest: tyre radius 0.56, the rear hub 0.71 under the origin.
WHEEL_SCALE = 0.84 / 0.64
OUTER_WHEEL = 0.38  # the second wheel, this far outboard of the first (the tyres all but touch)
# The fender, right side (the left is its mirror). In plan it swells from the bed side to FULL_X and back.
BODY_X, FULL_X, INNER_X = 1.205, 1.69, 1.15
FRONT_TIP, FRONT_FULL, REAR_FULL, REAR_TIP = -0.58, -1.05, -2.345, -2.80
TOP_Z, TOP_FRONT, TOP_REAR = 0.20, -0.10, -0.12  # where it meets the bed side: over the wheels, at either tip
TOP_FLAT = (-1.25, -2.05)
ARCH_Z, ARCH_R, SILL_Z = -0.71, 0.66, -0.50  # the arch, round the hub at rest
PAINT_LINE = -0.187  # the bed side is the first colour above this, the second below
# the bed side's planar mapping on vehiclegrunge256 (and the second, environment, layer)
def uv0(y, z): return (0.4704 - 0.1816 * y, 2.3282 - 0.1818 * z)
def uv1(y, z): return (0.4704 - 0.1816 * y, 0.790 - 0.341 * z)
FLAP_UP, FLAP_BACK = 0.095, 0.12
BALL_Z = -0.24  # the bed floor


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def swell(y):
    if y > FRONT_FULL:
        return smooth((FRONT_TIP - y) / (FRONT_TIP - FRONT_FULL))
    if y < REAR_FULL:
        return smooth((y - REAR_TIP) / (REAR_FULL - REAR_TIP))
    return 1.0


def top(y):
    front, rear = TOP_FLAT
    if y > front:
        return TOP_Z + (TOP_FRONT - TOP_Z) * smooth((y - front) / (FRONT_TIP - front))
    if y < rear:
        return TOP_Z + (TOP_REAR - TOP_Z) * smooth((rear - y) / (rear - REAR_TIP))
    return TOP_Z


def arch(y):
    d = ARCH_R * ARCH_R - (y - AXLE_Y) ** 2
    return max(SILL_Z, ARCH_Z + math.sqrt(d)) if d > 0 else SILL_Z


def section(y):
    """The fender's outline at y, from the bed side over the shoulder and down the face, then the return under it."""
    s, zt, low = swell(y), top(y), arch(y)
    w = (FULL_X - BODY_X) * s
    face = zt - 0.13 * s
    skin = [
        (BODY_X - 0.025, zt),
        (BODY_X + 0.60 * w, zt - 0.012 * s),
        (BODY_X + 0.90 * w, zt - 0.05 * s),
        (BODY_X + w, face),
        (BODY_X + w, min(face, max(low, PAINT_LINE))),
        (BODY_X + w, low),
    ]
    under = [(BODY_X + w, low), (INNER_X, low)]
    return skin, under


def stations():
    half = math.sqrt(ARCH_R**2 - (SILL_Z - ARCH_Z) ** 2)  # the arch's feet on the sill
    ys = [FRONT_TIP, -0.66, -0.76, -0.86, -0.96]
    ys += [AXLE_Y + half * math.cos(math.radians(a)) for a in range(0, 181, 12)]
    ys += [-2.43, -2.53, -2.63, -2.72, REAR_TIP]
    return ys


class Mesh:
    """Triangles to append to a DragonFF geometry: smooth normals inside a group, the mirror for the left side."""

    def __init__(self):
        self.verts, self.uvs, self.tris, self.groups = [], [], [], []

    def vert(self, p, uv, group):
        self.verts.append(p)
        self.uvs.append(uv)
        self.groups.append(group)
        return len(self.verts) - 1

    def tri(self, a, b, c, material):
        pa, pb, pc = self.verts[a], self.verts[b], self.verts[c]
        if pa != pb and pb != pc and pa != pc:
            self.tris.append((a, b, c, material))

    def quad(self, a, b, c, d, material):
        self.tri(a, b, c, material)
        self.tri(a, c, d, material)

    def normals(self):
        sums = {}
        for a, b, c, _ in self.tris:
            pa, pb, pc = self.verts[a], self.verts[b], self.verts[c]
            u = [pb[i] - pa[i] for i in range(3)]
            v = [pc[i] - pa[i] for i in range(3)]
            n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
            for i in (a, b, c):
                key = (self.groups[i], tuple(round(x, 4) for x in self.verts[i]))
                acc = sums.setdefault(key, [0.0, 0.0, 0.0])
                for k in range(3):
                    acc[k] += n[k]
        out = []
        for i, p in enumerate(self.verts):
            n = sums.get((self.groups[i], tuple(round(x, 4) for x in p)), [0, 0, 1])
            length = math.sqrt(sum(x * x for x in n)) or 1.0
            out.append(tuple(x / length for x in n))
        return out

    def mirrored(self):
        m = Mesh()
        m.verts = [(-x, y, z) for x, y, z in self.verts]
        m.uvs, m.groups = list(self.uvs), list(self.groups)
        m.tris = [(a, c, b, mat) for a, b, c, mat in self.tris]
        return m


def fender(primary, secondary, dark):
    mesh = Mesh()
    rows = []
    for y in stations():
        skin, under = section(y)
        rows.append((
            [mesh.vert((x, y, z), (uv0(y, z), uv1(y, z)), "skin") for x, z in skin],
            [mesh.vert((x, y, z), ((0.0, 0.0), (0.0, 0.0)), "under") for x, z in under],
        ))
    for (skin_a, under_a), (skin_b, under_b) in zip(rows, rows[1:]):
        for k in range(len(skin_a) - 1):
            mesh.quad(skin_a[k], skin_b[k], skin_b[k + 1], skin_a[k + 1], secondary if k == 4 else primary)
        mesh.quad(under_a[0], under_b[0], under_b[1], under_a[1], dark)
    return mesh


def box(mesh, lo, hi, material, group):
    corners = [(x, y, z) for z in (lo[2], hi[2]) for y in (lo[1], hi[1]) for x in (lo[0], hi[0])]
    faces = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    for n, face in enumerate(faces):
        ids = [mesh.vert(corners[i], ((0.0, 0.0), (0.0, 0.0)), f"{group}{n}") for i in face]
        mesh.quad(*ids, material)


def lathe(mesh, profile, material, group, sides=10):
    """A turned part around the vertical through the hitch: profile is (radius, z) from the bottom up."""
    rings = []
    for r, z in profile:
        rings.append([
            mesh.vert((r * math.cos(2 * math.pi * i / sides), AXLE_Y + r * math.sin(2 * math.pi * i / sides), z),
                      ((0.0, 0.0), (0.0, 0.0)), group)
            for i in range(sides)
        ])
    for low, high in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            mesh.quad(low[i], low[j], high[j], high[i], material)


def gooseneck(steel, chrome):
    mesh = Mesh()
    box(mesh, (-0.16, AXLE_Y - 0.16, BALL_Z - 0.01), (0.16, AXLE_Y + 0.16, BALL_Z + 0.014), steel, "plate")
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 0.125, AXLE_Y + sy * 0.125
            box(mesh, (x - 0.014, y - 0.014, BALL_Z + 0.014), (x + 0.014, y + 0.014, BALL_Z + 0.024), chrome, "bolt")
    z = BALL_Z + 0.014
    lathe(mesh, [(0.045, z), (0.045, z + 0.012), (0.022, z + 0.02), (0.022, z + 0.05)], steel, "stem")
    centre, r = z + 0.088, 0.046
    ball = [(r * math.cos(math.radians(a)), centre + r * math.sin(math.radians(a))) for a in range(-55, 91, 29)]
    lathe(mesh, ball[:-1] + [(0.0005, centre + r)], chrome, "ball")
    return mesh


def append(dff, geo, mesh, flip):
    base = len(geo.vertices)
    normals = mesh.normals()
    for p, (a, b), n in zip(mesh.verts, mesh.uvs, normals):
        geo.vertices.append(dff.Vector(*p))
        geo.normals.append(dff.Vector(*((-n[0], -n[1], -n[2]) if flip else n)))
        geo.uv_layers[0].append(dff.TexCoords(*a))
        if len(geo.uv_layers) > 1:
            geo.uv_layers[1].append(dff.TexCoords(*b))
    for a, b, c, material in mesh.tris:
        if flip:
            b, c = c, b
        geo.triangles.append(dff.Triangle(base + b, base + a, material, base + c))


def winding_flipped(geo):
    """Whether this file's triangles run the other way round from Mesh's (a, b, c with the normal by the right hand)."""
    score = 0.0
    for t in geo.triangles[:400]:
        pa, pb, pc = geo.vertices[t.a], geo.vertices[t.b], geo.vertices[t.c]
        u = (pb.x - pa.x, pb.y - pa.y, pb.z - pa.z)
        v = (pc.x - pa.x, pc.y - pa.y, pc.z - pa.z)
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        vn = geo.normals[t.a]
        score += n[0] * vn.x + n[1] * vn.y + n[2] * vn.z
    return score < 0


def plain(dff, like, rgb):
    mat = copy.deepcopy(like)
    mat.color = dff.RGBA(*rgb, 255)
    mat.textures = []
    mat.is_textured = 0
    return mat


def drop_frames(clump, doomed):
    keep = [i for i, f in enumerate(clump.frame_list) if f.name not in doomed]
    frame_at = {old: new for new, old in enumerate(keep)}
    atomics = [a for a in clump.atomic_list if a.frame in frame_at]
    geos = sorted({a.geometry for a in atomics})
    geo_at = {old: new for new, old in enumerate(geos)}
    clump.frame_list = [clump.frame_list[i] for i in keep]
    for f in clump.frame_list:
        f.parent = frame_at.get(f.parent, -1)
    clump.geometry_list = [clump.geometry_list[i] for i in geos]
    for a in atomics:
        a.frame, a.geometry = frame_at[a.frame], geo_at[a.geometry]
    clump.atomic_list = atomics


def build(gta: Path, dragonff: Path) -> None:
    sys.path[:0] = [str(dragonff)]
    from gtaLib import col, dff

    from tools.extract_samp_models import read_img_entry, read_img_index

    img = gta / "models" / "gta3.img"
    model = dff.dff()
    model.load_memory(read_img_entry(img, read_img_index(img)["yosemite.dff"]))
    clump = model.clumps[0]
    drop_frames(clump, {f.name for f in clump.frame_list if f.name and f.name.endswith("_dam")})
    for geo in clump.geometry_list:
        geo.extensions.pop("mat_split", None)
    frames = {f.name: i for i, f in enumerate(clump.frame_list)}

    def geometry_of(name):
        return clump.geometry_list[next(a.geometry for a in clump.atomic_list if a.frame == frames[name])]

    chassis = geometry_of("chassis")
    flip = winding_flipped(chassis)

    # the bed's rubbing strips, where the fenders go
    def strip(t):
        vs = [chassis.vertices[i] for i in (t.a, t.b, t.c)]
        return t.material == 10 and all(abs(v.x) > 1.24 and v.y < -0.5 and -0.39 < v.z < -0.27 for v in vs)

    chassis.triangles = [t for t in chassis.triangles if not strip(t)]

    # the fuel flap, up out of the fender's way
    flap = {i for t in chassis.triangles if t.material == 13 for i in (t.a, t.b, t.c)}
    for i in flap:
        v = chassis.vertices[i]
        z = v.z + FLAP_UP
        chassis.vertices[i] = dff.Vector(1.211 - max(0.0, z - 0.066) * 0.1306 + 0.008, v.y - FLAP_BACK, z)
    cap = clump.frame_list[frames["petrolcap"]]
    cap.position = dff.Vector(cap.position.x - 0.012, cap.position.y - FLAP_BACK, cap.position.z + FLAP_UP)

    dark = len(chassis.materials)
    chassis.materials.append(plain(dff, chassis.materials[10], (16, 16, 16)))
    steel = len(chassis.materials)
    chassis.materials.append(plain(dff, chassis.materials[10], (52, 54, 56)))
    chrome = len(chassis.materials)
    chassis.materials.append(plain(dff, chassis.materials[10], (205, 207, 210)))
    right = fender(0, 1, dark)
    append(dff, chassis, right, flip)
    append(dff, chassis, right.mirrored(), flip)
    append(dff, chassis, gooseneck(steel, chrome), flip)
    radius = max(math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) for v in chassis.vertices)
    chassis.bounding_sphere = dff.Sphere(0, 0, 0, radius)

    # the outer wheels
    wheel = geometry_of("wheel")
    wheel_atomic = next(a for a in clump.atomic_list if a.frame == frames["wheel"])
    for side, dummy in ((1, "wheel_rb_dummy"), (-1, "wheel_lb_dummy")):
        geo = copy.deepcopy(wheel)
        frame = copy.deepcopy(clump.frame_list[frames["wheel"]])
        frame.name = "wheel_out_rb" if side > 0 else "wheel_out_lb"
        frame.parent = frames[dummy]
        frame.position = dff.Vector(OUTER_WHEEL / WHEEL_SCALE, 0.0, 0.0)
        atomic = copy.deepcopy(wheel_atomic)
        atomic.frame, atomic.geometry = len(clump.frame_list), len(clump.geometry_list)
        clump.frame_list.append(frame)
        clump.geometry_list.append(geo)
        clump.atomic_list.append(atomic)

    # collision: the stock model, wider at the rear
    shapes = col.coll()
    shapes.load_memory(clump.collisions[0].data)
    body = shapes.models[0]
    like = body.spheres[6]
    for side in (-1, 1):
        for y in (-1.38, -2.02):
            body.spheres.append(col.TSphere((side * 1.32, y, -0.16), 0.37, like.surface))
    lo, hi = body.bounds.min, body.bounds.max
    body.bounds = col.TBounds((-FULL_X - 0.01, lo[1], lo[2]), (FULL_X + 0.01, hi[1], hi[2]), body.bounds.center,
                              body.bounds.radius + 0.2)
    col.Sections.init_sections(body.version)
    clump.collisions = [dff.ExtensionColl(clump.collisions[0].ext_type, col.coll(body).write_memory())]

    OUT.parent.mkdir(parents=True, exist_ok=True)
    model.write_file(str(OUT), model.rw_version)

    check = dff.dff()
    check.load_file(str(OUT))
    got = check.clumps[0]
    names = [f.name for f in got.frame_list]
    assert not [n for n in names if n and (n.endswith("_dam") or len(n) > 23)], names
    assert len(got.collisions) == 1 and "wheel_out_rb" in names and "wheel_out_lb" in names
    print(f"{OUT.relative_to(ROOT)}: {OUT.stat().st_size} bytes, {len(names)} frames, {len(got.atomic_list)} atomics, "
          f"chassis {len(chassis.vertices)} vertices / {len(chassis.triangles)} triangles")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    ap.add_argument("--gta", type=Path, default=Path("D:/Games/gtasa"), help="GTA:SA folder")
    ap.add_argument("--dragonff", type=Path, default=Path("C:/dev/gta/sa/tools/gta-scout/references/DragonFF"),
                    help="a DragonFF checkout (its gtaLib reads and writes the DFF)")
    args = ap.parse_args()
    if not (args.gta / "models" / "gta3.img").is_file():
        sys.exit("build_yosemite_dually: no GTA:SA models/gta3.img (pass --gta)")
    build(args.gta, args.dragonff)


if __name__ == "__main__":
    main()
