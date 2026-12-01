"""Where GTA's scrap pile (13591 kickcar28, gta_int.img) keeps its four shells.

kickcar28 is four copies of the la_fuckcar1 shell, three flat and one leaning on them, each scaled down. layout()
finds the placement of every copy from the two stock meshes, so the rebuilt pile sits in GTA's own collision.
"""
from pathlib import Path

import numpy as np

from DragonFF.gtaLib import dff
from tools.extract_samp_models import read_img_entry, read_img_index


def vertices(gta, archive, name):
    img = Path(gta) / "models" / archive
    model = dff.dff()
    model.load_memory(read_img_entry(img, read_img_index(img)[name]))
    return [np.array([tuple(v) for v in geo.vertices], dtype=float) for geo in model.clumps[0].geometry_list]


def components(model):
    points = np.vstack([np.array([tuple(v) for v in geo.vertices], dtype=float) for geo in model.clumps[0].geometry_list])
    parent = list(range(len(points)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    seen, offset = {}, 0
    for geo in model.clumps[0].geometry_list:
        for i, v in enumerate(geo.vertices):
            key = tuple(round(k, 3) for k in v)
            if key in seen:
                parent[root(offset + i)] = root(seen[key])
            else:
                seen[key] = offset + i
        for t in geo.triangles:
            parent[root(offset + t.a)] = root(offset + t.b)
            parent[root(offset + t.b)] = root(offset + t.c)
        offset += len(geo.vertices)
    groups = {}
    for i in range(len(points)):
        groups.setdefault(root(i), []).append(points[i])
    return [np.array(g) for g in groups.values() if len(g) > 100]


def axes(points):
    centre = points.mean(axis=0)
    values, vectors = np.linalg.eigh(np.cov((points - centre).T))
    basis = vectors[:, np.argsort(values)[::-1]]
    if np.linalg.det(basis) < 0:
        basis[:, 2] = -basis[:, 2]
    return centre, basis, np.sqrt(values.sum())


def layout(gta):
    """4x4 matrices taking la_fuckcar1's own coordinates to each shell of the pile, sorted along X."""
    reference = np.vstack(vertices(gta, "gta3.img", "la_fuckcar1.dff"))
    img = Path(gta) / "models/gta_int.img"
    model = dff.dff()
    model.load_memory(read_img_entry(img, read_img_index(img)["kickcar28.dff"]))
    centre_q, basis_q, spread_q = axes(reference)
    placements = []
    for shell in components(model):
        centre_p, basis_p, spread_p = axes(shell)
        scale = spread_p / spread_q
        best = None
        for signs in ((1, 1, 1), (1, -1, -1), (-1, 1, -1), (-1, -1, 1)):
            rotation = basis_p @ np.diag(signs) @ basis_q.T
            moved = (reference - centre_q) @ rotation.T * scale + centre_p
            # mean distance from every vertex of the copy to its nearest vertex of the moved reference
            error = np.mean([np.min(np.linalg.norm(moved - p, axis=1)) for p in shell[::7]])
            if best is None or error < best[0]:
                best = (error, rotation)
        error, rotation = best
        assert error < 0.05, error
        matrix = np.eye(4)
        matrix[:3, :3] = rotation * scale
        matrix[:3, 3] = centre_p - rotation @ centre_q * scale
        placements.append(matrix)
    assert len(placements) == 4, len(placements)
    return sorted(placements, key=lambda m: m[0, 3])


def bounds(gta):
    points = np.vstack(vertices(gta, "gta_int.img", "kickcar28.dff"))
    return tuple(points.min(axis=0)), tuple(points.max(axis=0))
