"""Paint the cabin's two drawn textures into tools/data/marquis_hd with python -m tools.marquis_cabin.paint.

- sf_ship_ceiling.png: the headlining and deckhouse walls, white painted tongue-and-groove boards (the game's
  riveted freighter panels read as a steel hold, not a yacht's saloon). Twelve boards a tile, grooves along u, so
  they run fore and aft on the walls and across the headlining; tiles in both directions.
- cabin_glass.png: the door's pane, a pale tinted glass with two soft diagonal reflections, alpha throughout (an
  untextured half-transparent material on an object model falls under the game's alpha test and is not drawn).

Both are drawn from a fixed seed: the same pixels every run. hd.py swaps them into the TXD.
"""
import hashlib
import json
import random

import numpy as np
from PIL import Image, ImageFilter

from tools.marquis_cabin.hd import ART

SEED = 484


def boards(size=512, count=12):
    rng = random.Random(SEED)
    noise = np.random.default_rng(SEED)
    pitch = size / count
    img = np.zeros((size, size, 3), dtype=float)
    base = np.array([226.0, 223.0, 214.0])  # warm off-white enamel
    for i in range(count):
        row0, row1 = round(i * pitch), round((i + 1) * pitch)
        tone = rng.uniform(-3.0, 3.0)
        img[row0:row1] = base + tone
        # brush strokes along the board: stretched noise that wraps in u
        streak = noise.normal(0.0, 1.0, (row1 - row0, size // 8))
        streak = np.repeat(streak, 8, axis=1)
        streak = (streak + np.roll(streak, 5, axis=1) + np.roll(streak, -5, axis=1) + np.roll(streak, 11, axis=1)) / 4
        img[row0:row1] += streak[:, :, None] * 2.2
    # the groove at each board's lower edge: a dark line, a lit bevel under it, a soft shade above it
    for i in range(count):
        row = round(i * pitch) % size
        for offset, shade in ((-3, -5.0), (-2, -11.0), (-1, -30.0), (0, -62.0), (1, -24.0), (2, 9.0), (3, 5.0)):
            img[(row + offset) % size] += shade
    # butt joints: a few boards end mid-tile
    for i in range(0, count, 3):
        row0, row1 = round(i * pitch) + 2, round((i + 1) * pitch) - 1
        x = rng.randrange(40, size - 40)
        img[row0:row1, x] -= 34.0
        img[row0:row1, (x + 1) % size] += 6.0
    # light grime gathered in the grooves and a faint mottle, both wrapping
    mottle = noise.normal(0.0, 1.0, (size // 32, size // 32))
    mottle = np.asarray(Image.fromarray(((mottle - mottle.min()) / np.ptp(mottle) * 255).astype("uint8")).resize((size, size), Image.Resampling.BICUBIC), dtype=float)
    mottle = (mottle + np.roll(mottle, size // 2, axis=0) + np.roll(mottle, size // 2, axis=1)) / 3
    img += ((mottle - mottle.mean()) / 255.0 * 14.0)[:, :, None]
    img += noise.normal(0.0, 1.1, (size, size, 1))
    return Image.fromarray(np.clip(img, 0, 255).round().astype("uint8"), "RGB")


def glass(size=64):
    y, x = np.mgrid[0:size, 0:size].astype(float) / (size - 1)
    rgb = np.zeros((size, size, 3))
    rgb[:] = (96.0, 122.0, 138.0)  # sea-grey tint
    rgb += ((1 - y) * 26.0)[:, :, None]  # lighter toward the top
    alpha = np.full((size, size), 150.0)
    d = x + y  # diagonal bands
    for centre, width, gain in ((0.62, 0.10, 1.0), (0.93, 0.045, 0.7)):
        band = np.exp(-(((d - centre) / width) ** 2))
        rgb += band[:, :, None] * 95.0 * gain
        alpha += band * 60.0 * gain
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).round().astype("uint8")
    return Image.fromarray(out, "RGBA").filter(ImageFilter.GaussianBlur(0.6))


def paint():
    made = {"sf_ship_ceiling": boards(), "cabin_glass": glass()}
    path = ART / "provenance.json"
    info = json.loads(path.read_text(encoding="utf-8"))
    for name, image in made.items():
        file = ART / (name + ".png")
        image.save(file, optimize=True)
        entry = next((e for e in info["textures"] if e["native"].lower() == name), None)
        if entry is None:
            entry = {"native": name, "original_size": [n // 4 for n in image.size], "alpha": image.mode == "RGBA", "new": True}
            info["textures"].append(entry)
        for key in ("sheet", "reference_rect", "painted_rect", "registration_pixels_removed"):
            entry.pop(key, None)
        entry["generator"] = "tools/marquis_cabin/paint.py"
        entry["png_sha256"] = hashlib.sha256(file.read_bytes()).hexdigest()
        print(f"{file.name}: {image.size[0]}x{image.size[1]} {image.mode}")
    path.write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    paint()
