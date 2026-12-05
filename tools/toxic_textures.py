"""The toxic cloud's textures: `python -m tools.toxic_textures` writes three files into `toxic/files/`.

`puff.png` (256x256 RGBA): one billowing lump of gas on a transparent ground, white so the client tints it: a
cauliflower outline made of overlapping discs, broken up by cloud noise, lit from above and thinning to nothing at
the foot so a puff standing on the ground has no hard edge there.

`puff_atlas.png` (2048x1024 RGBA): a 4x2 grid of 512x512 cells, one gas puff per cell, numbered left to right and
top to bottom, so cell `i` covers u = (i % 4) / 4 .. +0.25 and v = (i // 4) / 2 .. +0.5:

    +--------+--------+--------+--------+
    |   0    |   1    |   2    |   3    |   0-3  tall billowing banks for land (land_1..4): the foot stands on the
    |  bank  |  bank  |  bank  |  bank  |        cell's bottom margin and thins out there, uneven towering crowns
    +--------+--------+--------+--------+
    |   4    |   5    |   6    |   7    |   4-5  low, wide, flat sheets for open water (sea_1..2), foot at the bottom
    | sheet  | sheet  |  wisp  |  wisp  |   6-7  thin ragged horizontal tendrils (wisp_1..2), low alpha, centred
    +--------+--------+--------+--------+

The puffs are not drawn here: they come from the pictures in `tools/data/toxic_textures/` (1024x1024, white gas on
black), cut to their gas and fitted into the cell with their proportions kept, so a bank fills the cell's width and
only its lower part; the run prints the span of the gas in each cell. Every cell keeps its outer 12 px fully
transparent, so neighbours never bleed under filtering or in the first mips. Alpha carries shape and density (a
solid core near 0.95-1, a soft fringe; wisps stay under about 0.5). RGB is white with the picture's own
self-shadow as luminance, 0.6 in the folds up to 1.0 on the lit crowns, so the client's tint still works; it is not
multiplied by alpha, and the shade of the solid gas is carried out under the fringe and on under the transparent
pixels, so filtering draws no dark halo.

`noise.png` (256x256 RGBA, alpha 255): fractal noise for the shader's erosion, tiling seamlessly on both axes.
Three independent layers, each with a mean near 0.5, so any one channel or all three read as usable noise:
    R  billowy cloud noise (Perlin + cellular, 4 cells across, domain warped): the main erosion layer
    G  a second, unrelated billowy layer (3 cells across): scroll it at another speed against R
    B  fine wispy detail (8 cells across)

The seeds are fixed, so a run gives the same files, and a file whose pixels come out the same is left untouched.
"""

from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 256
FILES = Path(__file__).resolve().parents[1] / "resources" / "[scavengesurvive]" / "toxic" / "files"
OUT = FILES / "puff.png"
ATLAS_OUT = FILES / "puff_atlas.png"
NOISE_OUT = FILES / "noise.png"

CELL = 512  # atlas cell size
COLS, ROWS = 4, 2
MARGIN = 12  # fully transparent pixels on every cell border
SOURCES = Path(__file__).resolve().parent / "data" / "toxic_textures"
ATLAS_CELLS = [  # source picture and kind, in cell order
    ("land_1", "land"),
    ("land_2", "land"),
    ("land_3", "land"),
    ("land_4", "land"),
    ("sea_1", "sea"),
    ("sea_2", "sea"),
    ("wisp_1", "wisp"),
    ("wisp_2", "wisp"),
]
BLACK_FLOOR = 0.03  # source brightness that still counts as the black ground
SOLID = {"land": 0.5, "sea": 0.5}  # source brightness above the floor at which the gas is 0.95 opaque
WISP_ALPHA = 0.5  # the densest a wisp gets
CORE_ALPHA = 0.97  # alpha of the solid body
DEEP = {"land": 9, "sea": 5}  # source pixels in from the rim before the gas counts as whole
NOISE_SIZE = 256


def noise(rng, size, octaves=5):
    """Cloud noise 0..1: random grids of doubling detail, each smoothed up to the full size and halved in weight."""
    total, weight, amp = np.zeros((size, size)), 0.0, 1.0
    for o in range(octaves):
        cells = 4 * 2**o
        grid = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
        total += amp * np.asarray(grid.resize((size, size), Image.BICUBIC), dtype=float) / 255
        weight += amp
        amp *= 0.5
    return total / weight


def puff(rng):
    y, x = np.mgrid[0:SIZE, 0:SIZE] / (SIZE - 1)
    # a broad mound standing on the bottom edge, with lumps along its crown: big in the middle, smaller at the sides
    mound = np.sqrt(((x - 0.5) / 0.44) ** 2 + ((y - 0.74) / 0.42) ** 2)
    body = np.clip((1 - mound) / 0.35, 0, 1)
    for _ in range(34):
        cx = rng.uniform(0.12, 0.88)
        spread = 1 - abs(cx - 0.5) * 1.6
        cy = rng.uniform(0.26, 0.6) + (1 - spread) * 0.22
        r = rng.uniform(0.1, 0.19) * (0.6 + spread * 0.6)
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        body = np.maximum(body, np.clip(1 - d / r, 0, 1) ** 0.5)
    n = noise(rng, SIZE)
    alpha = np.clip(body * 1.6 - (1 - n) * 0.55, 0, 1) ** 0.8
    alpha *= np.clip((1 - y) / 0.18, 0, 1)  # thins out at the foot
    alpha *= np.clip(np.minimum(x, 1 - x) / 0.06, 0, 1) * np.clip(y / 0.06, 0, 1)  # never touches the border
    alpha = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC)) / 255
    light = np.clip(0.62 + (1 - y) * 0.3 + (n - 0.5) * 0.35, 0, 1)  # brighter crowns, darker folds
    rgba = np.dstack([light, light, light, alpha])
    return Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")


# --- tiling noise -----------------------------------------------------------------------------------------------


def perlin(rng, size, cells_x, cells_y=None):
    """Gradient noise, about -0.7..0.7, that repeats exactly at the edges; fewer cells across than down stretches it."""
    cells_y = cells_y or cells_x
    angle = rng.uniform(0, 2 * np.pi, (cells_y, cells_x))
    gx, gy = np.cos(angle).astype(np.float32), np.sin(angle).astype(np.float32)
    px, py = np.arange(size) * cells_x / size, np.arange(size) * cells_y / size
    x0, y0 = np.floor(px).astype(int), np.floor(py).astype(int)
    x1, y1 = (x0 + 1) % cells_x, (y0 + 1) % cells_y
    fx, fy = (px - x0).astype(np.float32)[None, :], (py - y0).astype(np.float32)[:, None]

    def corner(iy, ix, dx, dy):
        return gx[np.ix_(iy, ix)] * dx + gy[np.ix_(iy, ix)] * dy

    u, v = fx**3 * (fx * (fx * 6 - 15) + 10), fy**3 * (fy * (fy * 6 - 15) + 10)
    top = corner(y0, x0, fx, fy) * (1 - u) + corner(y0, x1, fx - 1, fy) * u
    bottom = corner(y1, x0, fx, fy - 1) * (1 - u) + corner(y1, x1, fx - 1, fy - 1) * u
    return (top * (1 - v) + bottom * v).astype(float)


def worley(rng, size, cells_x, cells_y=None):
    """Cellular noise 0..1, round billows peaking at one random point per cell, repeating exactly at the edges."""
    cells_y = cells_y or cells_x
    points = rng.random((cells_y, cells_x, 2)).astype(np.float32)
    x = ((np.arange(size) + 0.5) * cells_x / size).astype(np.float32)
    y = ((np.arange(size) + 0.5) * cells_y / size).astype(np.float32)
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    nearest = np.full((size, size), np.inf, dtype=np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            p = points[np.ix_((iy + dy) % cells_y, (ix + dx) % cells_x)]
            px, py = p[..., 0] + (ix + dx - x)[None, :], p[..., 1] + (iy + dy - y)[:, None]
            nearest = np.minimum(nearest, px * px + py * py)
    return (1 - np.clip(np.sqrt(nearest), 0, 1)).astype(float)


def fbm(rng, size, cells, octaves=4, stretch=1, cellular=0.0):
    """Tiling fractal noise, roughly -1..1: octaves of Perlin, with a share of cellular billows mixed in."""
    total, weight, amp = np.zeros((size, size)), 0.0, 1.0
    for o in range(octaves):
        cy = cells * 2**o
        cx = max(1, round(cy / stretch))
        layer = perlin(rng, size, cx, cy) * 1.5
        if cellular:
            layer = layer * (1 - cellular) + (worley(rng, size, cx, cy) * 2 - 0.9) * cellular
        total += amp * layer
        weight += amp
        amp *= 0.5
    return total / weight


def sample(img, x, y, wrap):
    """`img` read at fractional pixel positions, bilinear; `wrap` repeats the image, otherwise the edge is held."""
    h, w = img.shape
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    if wrap:
        xa, xb, ya, yb = x0 % w, (x0 + 1) % w, y0 % h, (y0 + 1) % h
    else:
        xa, xb = np.clip(x0, 0, w - 1), np.clip(x0 + 1, 0, w - 1)
        ya, yb = np.clip(y0, 0, h - 1), np.clip(y0 + 1, 0, h - 1)
    return (img[ya, xa] * (1 - fx) + img[ya, xb] * fx) * (1 - fy) + (img[yb, xa] * (1 - fx) + img[yb, xb] * fx) * fy


def warped(rng, field, cells, amount, stretch=1):
    """`field` read through a tiling noise displacement of up to about `amount` pixels (more along x if stretched)."""
    size = field.shape[0]
    y, x = np.mgrid[0:size, 0:size].astype(float)
    dx, dy = fbm(rng, size, cells, 3, stretch), fbm(rng, size, cells, 3, stretch)
    return sample(field, x + dx * amount * 2 * stretch**0.5, y + dy * amount * 2, wrap=True)


def blur(img, sigma_x, sigma_y=None):
    """Gaussian blur done in frequency space (wraps at the edges, which are empty or tiling wherever it is used)."""
    sigma_y = sigma_x if sigma_y is None else sigma_y
    fy, fx = np.fft.fftfreq(img.shape[0])[:, None], np.fft.rfftfreq(img.shape[1])[None, :]
    kernel = np.exp(-2 * np.pi**2 * ((fx * sigma_x) ** 2 + (fy * sigma_y) ** 2))
    return np.fft.irfft2(np.fft.rfft2(img) * kernel, s=img.shape)


def smoothstep(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def tiling_noise(rng, cells, cellular, warp, octaves=5):
    """One channel of `noise.png`, 0..1 with its mean at 0.5 and a spread wide enough to erode with."""
    n = warped(rng, fbm(rng, NOISE_SIZE, cells, octaves, cellular=cellular), 2, warp)
    return np.clip(0.5 + (n - n.mean()) / n.std() * 0.21, 0, 1)


def noise_texture():
    r = tiling_noise(np.random.default_rng(20261205), 4, 0.35, 3.5)
    g = tiling_noise(np.random.default_rng(20261206), 3, 0.35, 4.5)
    b = tiling_noise(np.random.default_rng(20261207), 8, 0.2, 2, octaves=4)
    rgba = np.dstack([r, g, b, np.ones_like(r)])
    return Image.fromarray(np.round(rgba * 255).astype(np.uint8), "RGBA")


# --- atlas puffs ------------------------------------------------------------------------------------------------


def spread_colour(light, weight):
    """`light` carried outwards from where `weight` is high, so every pixel holds the shade of the nearest solid gas."""
    out, known = np.zeros_like(light), np.zeros_like(light)
    for sigma in (3, 8, 20, 50, 120):  # near neighbours first, wider and wider for what they did not reach
        cover = blur(weight, sigma)
        reach = np.clip(cover / 0.02, 0, 1) * (1 - known)
        out += reach * blur(light * weight, sigma) / np.maximum(cover, 1e-6)
        known += reach
    return out + (1 - known) * (light * weight).sum() / weight.sum()


def source_puff(name, kind):
    """One source picture (white gas on black) as alpha and light, both 0..1 at the picture's own size.

    The picture's brightness is cover and shading at once. Alpha is a steep curve of it, so the body turns solid
    while the fringe stays soft, and shaded folds inside the body are closed. Deep inside the body the brightness
    is shading alone: remapped to 0.6..1 it is the light, and it is carried out from there under the rim and the
    fringe, whose own brightness only falls because they thin out, so the gas never darkens towards its edge.
    """
    with Image.open(SOURCES / f"{name}.png") as picture:
        grey = np.asarray(picture.convert("L"), dtype=float) / 255
    size = grey.shape[0]
    y, x = np.mgrid[0:size, 0:size]
    grey = grey * smoothstep(np.minimum(np.minimum(x, size - 1 - x), np.minimum(y, size - 1 - y)) / 28)
    lit = np.clip(grey - BLACK_FLOOR, 0, None)
    if kind == "wisp":  # no solid body: a low alpha that follows the strands, a shade that barely varies
        strength = np.clip(lit / np.percentile(lit[lit > 0.02], 99), 0, 1)
        return WISP_ALPHA * strength**0.65, 0.8 + 0.2 * np.clip(blur(strength, 2), 0, 1) ** 0.6
    alpha = 1 - np.exp(-lit / SOLID[kind] * 3)  # 0.95 at the brightness that counts as solid
    # shaded folds and hollows are dark, not thin: whatever the body surrounds stays closed
    alpha = np.maximum(alpha, CORE_ALPHA * smoothstep((blur(alpha, 12) - 0.6) / 0.2))
    alpha = np.maximum(alpha, CORE_ALPHA * smoothstep((blur((alpha > 0.5).astype(float), 40) - 0.72) / 0.12))
    deep = smoothstep((blur(alpha, DEEP[kind]) - 0.72) / 0.25)
    low, high = np.percentile(grey[deep > 0.9], [3, 99.5])
    light = 0.6 + 0.4 * np.clip((grey - low) / (high - low), 0, 1) ** 0.8
    carried = spread_colour(light, deep**2 + 1e-9)
    carried = carried + (1 - carried) * 0.3  # thin gas lets the light through
    return alpha, deep * light + (1 - deep) * carried


def atlas_cell(name, kind):
    """One atlas cell, RGBA floats 0..1: the source cut to its gas, fitted into the cell and stood on its foot."""
    alpha, light = source_puff(name, kind)
    rows, cols = np.nonzero(alpha > 0.012)
    box = (cols.min(), rows.min(), cols.max() + 1, rows.max() + 1)
    room = CELL - 2 * (MARGIN + 2)
    scale = min(room / (box[2] - box[0]), room / (box[3] - box[1]))
    width, height = round((box[2] - box[0]) * scale), round((box[3] - box[1]) * scale)

    def fitted(channel):  # resized as a float image, so nothing is rounded before the last step
        image = Image.fromarray(channel.astype(np.float32), "F").crop(box)
        return np.asarray(image.resize((width, height), Image.LANCZOS, reducing_gap=None), dtype=float)

    left = (CELL - width) // 2
    top = (CELL - height) // 2 if kind == "wisp" else CELL - MARGIN - 2 - height  # the foot stands on the ground
    cover, colour = np.zeros((CELL, CELL)), np.zeros((CELL, CELL))
    cover[top : top + height, left : left + width] = np.clip(fitted(alpha), 0, 1)
    colour[top : top + height, left : left + width] = fitted(alpha * light)  # weighted by alpha while resizing

    y, x = np.mgrid[0:CELL, 0:CELL]
    cover = cover * smoothstep((np.minimum(np.minimum(x, CELL - 1 - x), np.minimum(y, CELL - 1 - y)) - MARGIN + 1) / 8)
    cover[cover < 1.5 / 255] = 0
    seen = cover > 0.02
    light = np.where(seen, colour / np.maximum(cover, 1e-6), 0)
    weight = np.where(seen, cover, 0)
    light = np.clip(np.where(seen, light, spread_colour(light, weight)), 0.6, 1)  # no black under the fringe
    return np.dstack([light, light, light, cover])


def atlas():
    sheet = np.zeros((ROWS * CELL, COLS * CELL, 4))
    for i, (name, kind) in enumerate(ATLAS_CELLS):
        cell = atlas_cell(name, kind)
        row, col = divmod(i, COLS)
        sheet[row * CELL : (row + 1) * CELL, col * CELL : (col + 1) * CELL] = cell
        rows, cols = np.nonzero(cell[..., 3] > 0.02)
        print(f"  cell {i} {name}: gas spans x {cols.min()}..{cols.max()}, y {rows.min()}..{rows.max()} of {CELL}")
    return Image.fromarray(np.round(sheet * 255).astype(np.uint8), "RGBA")


def save(image, path):
    """Writes `image`, unless the file already holds exactly these pixels: a rerun then leaves it byte for byte."""
    if path.exists():
        with Image.open(path) as old:
            if old.mode == image.mode and old.size == image.size and old.tobytes() == image.tobytes():
                print(f"unchanged {path}")
                return
    image.save(path, optimize=True)
    print(f"wrote {path}")


def main():
    FILES.mkdir(parents=True, exist_ok=True)
    save(puff(np.random.default_rng(20261122)), OUT)
    save(atlas(), ATLAS_OUT)
    save(noise_texture(), NOISE_OUT)


if __name__ == "__main__":
    main()
