"""Paint the wrecks' common San Andreas diffuse atlas and lay out its panel projections.

Use face_uv from Blender. Build the dictionary with system Python, Pillow and NumPy.
Dimensions in REGIONS are image pixels; gutter texels extend the last surface colour.
The two flanks and the upper panels are unique to each car. Small mechanical parts
reuse the unpainted trim sheet. The radiator, dash and lenses accept part-local bounds.

The paint itself is neutral grey: world/client/blackout.fx colours it per wreck from
the paint mask written beside the atlas (wreck_paint.dds, one channel per car's body
and per car's odd panel, PAINT_CHANNELS) and the palette (wreck_palette.png, a column
per row of PAINTS, a row per channel), so no two wrecks need wear the same colour.
A client that cannot run that shader shows the cars in grey primer.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import sys


SIZE = 1024
GUTTER = 4
TEXTURE = "wreck_finish"
# mask channel of each car's body paint and of its one panel from another car (blackout.fx Paint0..Paint3)
PAINT_CHANNELS = {3593: (0, 1), 3594: (2, 3)}
# faded car paints
COLOURS = {
    "teal": (69, 115, 115), "red": (133, 71, 61), "cream": (168, 158, 128), "mustard": (158, 128, 56),
    "sky": (92, 120, 153), "olive": (87, 102, 69), "brown": (102, 74, 54), "white": (179, 179, 173),
    "navy": (51, 64, 92), "orange": (161, 97, 51), "black": (51, 51, 51), "silver": (107, 112, 117),
}
# one column of the palette each: the convertible's body and its odd door, the wagon's body and its odd door and
# tailgate. A car mostly wears one colour.
PAINTS = [
    ("teal", "teal", "red", "red"), ("cream", "cream", "sky", "sky"), ("red", "red", "white", "mustard"),
    ("olive", "olive", "brown", "brown"), ("navy", "cream", "orange", "orange"), ("mustard", "mustard", "teal", "teal"),
    ("white", "white", "silver", "silver"), ("black", "black", "cream", "olive"), ("orange", "orange", "navy", "navy"),
    ("sky", "white", "black", "black"), ("silver", "silver", "olive", "olive"), ("brown", "brown", "mustard", "red"),
    ("red", "red", "cream", "cream"), ("teal", "teal", "silver", "navy"), ("cream", "brown", "teal", "teal"),
    ("navy", "navy", "white", "white"),
]
# the odd panel, as (face, first and last fraction of the car's length): the convertible's right door, the wagon's
# left front door and its tailgate
ODD_PANELS = {3593: {"right": (0.40, 0.62)}, 3594: {"left": (0.47, 0.62), "rear": (0.0, 1.0)}}
REGIONS = {}
for model, row in ((3593, 0), (3594, 512)):
    REGIONS[model, "top"] = (0, row, 704, 256)
    REGIONS[model, "left"] = (0, row + 256, 704, 128)
    REGIONS[model, "right"] = (0, row + 384, 704, 128)
    end_row = 0 if model == 3593 else 96
    REGIONS[model, "front"] = (704, end_row, 160, 96)
    REGIONS[model, "rear"] = (864, end_row, 160, 96)
REGIONS.update({
    "steel": (704, 192, 160, 128),
    "rust": (864, 192, 160, 128),
    "trim": (704, 320, 160, 128),
    "rubber": (864, 320, 160, 128),
    "floor": (704, 448, 320, 128),
    "seat": (704, 576, 320, 128),
    "dash": (704, 704, 320, 128),
    "radiator": (704, 832, 320, 96),
    "headlamp": (704, 928, 160, 96),
    "taillamp": (864, 928, 160, 96),
})


def face_uv(model_id, surface, points, normal, bounds, part_bounds=None):
    """Return Blender loop UVs, Y forward; use whole-car bounds for exterior paint."""
    axis = max(range(3), key=lambda i: abs(normal[i]))
    if surface == "paint":
        direction = (("left", "right"), ("rear", "front"), ("top", "top"))[axis]
        region = REGIONS[model_id, direction[normal[axis] > 0]]
    else:
        region = REGIONS[surface]
    start, end = bounds if surface == "paint" or part_bounds is None else part_bounds
    across, down = ((1, 2), (0, 2), (1, 0))[axis]
    if surface in ("dash", "radiator", "headlamp", "taillamp") and axis == 2:
        across, down = 0, 1
    x, y, width, height = region
    def fraction(point, i):
        span = end[i] - start[i]
        return min(1., max(0., (point[i] - start[i]) / span)) if span > 1e-6 else .5

    uv = []
    for point in points:
        u, v = fraction(point, across), fraction(point, down)
        # Both sides run tail to nose; all elevations run sill to roof.
        uv.append(((x + GUTTER + .5 + u * (width - 2 * GUTTER - 1)) / SIZE,
                   1 - (y + GUTTER + .5 + (1 - v) * (height - 2 * GUTTER - 1)) / SIZE))
    return uv


def noise(rng, width, height, spacing_x, spacing_y=None):
    """A band of smooth, signed noise with features measured in image pixels."""
    import numpy as np
    from PIL import Image

    spacing_y = spacing_x if spacing_y is None else spacing_y
    grid = rng.integers(0, 256, (max(2, height // spacing_y + 1),
                                 max(2, width // spacing_x + 1)), dtype=np.uint8)
    return np.asarray(Image.fromarray(grid).resize((width, height), Image.Resampling.BICUBIC),
                      dtype=np.float32) / 127.5 - 1


def blend(base, cover, mask):
    import numpy as np

    opacity = np.clip(mask, 0, 1)[..., None]
    return base * (1 - opacity) + cover * opacity


def painted(rng, model, face, width, height):
    """Oxidised paint, fine exposed primer margins, flaking scale and rain trails."""
    import numpy as np
    from PIL import Image, ImageDraw

    v, u = np.mgrid[0:height, 0:width] / np.array([height - 1, width - 1])[:, None, None]
    wide = noise(rng, width, height, 70)
    islands = noise(rng, width, height, 23)
    chips = noise(rng, width, height, 6)
    grit = rng.normal(0, 1, (height, width))
    streak = noise(rng, width, height, 2, 45)
    is_top = face == "top"
    blue = model == 3593
    pigment = np.array((128, 128, 128))
    # Oxidation chalks the upward facing panels. On the flanks water sits in
    # the folded sill, with a broader impact/scorch patch at one fender.
    chalk = (.25 + .17 * wide + .12 * islands) * (1.28 if is_top else 1 - .52 * v)
    chalk_color = np.array((176, 175, 170))
    paint = blend(pigment, chalk_color, chalk)
    paint += (4 * chips + 2.2 * grit + (0 if is_top else 5) * streak)[..., None]
    field = .65 * wide + .64 * islands + .34 * chips + .08 * grit
    if is_top:
        # Rust collects inside the gutters and where paint has baked off the hood.
        field += .55 * np.exp(-np.minimum(v, 1 - v) * 18)
        field += .46 * np.exp(-((u - (.79 if blue else .24)) / .14) ** 2)
    else:
        field += .94 * v ** 2.6 + .16 * streak
        if face in ("left", "right"):
            field += .60 * np.exp(-((u - (.19 if face == "left" else .82)) / .085) ** 2) * (.3 + .7 * v)
            # An intermittent two-line coach stripe on surviving upper door skins.
            y = v * height
            stripe = (abs(y - height * .52) < 1.1) | (abs(y - height * .52 - 3) < .7)
            paint = blend(paint, (182, 178, 166),
                          stripe * np.clip(.72 - .9 * islands - .3 * grit, 0, 1))
    primer = np.array((155, 142, 115)) + (7 * chips + 5 * grit)[..., None]
    scale = np.array((92, 65, 48)) + ((15 * islands + 8 * chips + 5 * grit)[..., None]
                                      * np.array((1.25, .75, .48)))
    metal = np.array((112, 109, 97)) + (11 * islands + 9 * chips + 5 * grit)[..., None]
    paint = blend(paint, primer, (field - .35) * 7)
    paint = blend(paint, scale, (field - .49) * 14)
    paint = blend(paint, metal, (field - 1.04) * 4)
    # What is left of the paint takes the wreck's colour; chalked paint takes less of it.
    cover = (1 - np.clip((field - .35) * 7, 0, 1)) * (1 - .45 * np.clip(chalk, 0, 1))
    # Localised fire discoloration follows the driver's quarter on the lowrider,
    # and the engine compartment and cowl on the wagon.
    if face in ("left", "right", "top"):
        center = .24 if blue else .80
        char = np.exp(-((u - center) / (.13 if blue else .21)) ** 2)
        char *= (.28 + .19 * wide + .19 * islands) * (1 if is_top else 1 - .32 * v)
        paint = blend(paint, (54, 53, 48), char)
        cover = cover * (1 - np.clip(char, 0, 1))
    pixels = Image.fromarray(np.uint8(np.clip(paint, 0, 255)))
    draw = ImageDraw.Draw(pixels, "RGBA")
    # Small groups of parallel scrapes reveal the bright substrate in the centre
    # of larger scuffs. Under DXT these survive without a grainy blanket of lines.
    for _ in range(max(3, width * height // 3400)):
        xx = int(rng.integers(width))
        yy = int(rng.integers(height))
        dx = int(rng.integers(4, 24))
        dy = int(rng.integers(-4, 4))
        for step in range(int(rng.integers(1, 4))):
            pos = yy + step * int(rng.integers(1, 3))
            draw.line((xx, pos, xx + dx, pos + dy), fill=(58, 51, 44, 98))
            draw.line((xx + 2, pos + 1, xx + dx // 2, pos + dy // 2 + 1), fill=(195, 185, 159, 106))
    body, odd = PAINT_CHANNELS[model]
    mask = np.zeros((height, width, 4), dtype=np.float32)
    span = ODD_PANELS[model].get(face)
    panel = (u >= span[0]) & (u <= span[1]) if span else np.zeros_like(u, dtype=bool)
    mask[..., body] = cover * ~panel
    mask[..., odd] = cover * panel
    return np.asarray(pixels), np.uint8(np.clip(mask * 255, 0, 255))


def mechanical(rng, name, width, height):
    """Trim-sheet surfaces: oxidised hardware, ripped upholstery and stripped fittings."""
    import numpy as np
    from PIL import Image, ImageDraw

    y, x = np.mgrid[:height, :width]
    broad = noise(rng, width, height, 20)
    flakes = noise(rng, width, height, 4)
    grain = rng.normal(0, 1, (height, width))
    wear = broad * .7 + flakes * .39 + grain * .10
    colors = {
        "steel": (98, 96, 84), "rust": (96, 60, 41), "trim": (138, 137, 122),
        "rubber": (48, 46, 43), "floor": (78, 78, 66), "seat": (87, 78, 62),
        "dash": (58, 59, 52), "radiator": (80, 79, 66),
        "headlamp": (140, 134, 112), "taillamp": (107, 43, 34),
    }
    color = np.array(colors[name], dtype=float) + (8 * broad + 5 * flakes + 2.6 * grain)[..., None]
    if name in ("steel", "trim", "floor", "rust"):
        color = blend(color, (103, 70, 49), (wear - .16) * 3)
        color = blend(color, (68, 57, 46), (wear - .5) * 5)
    if name == "floor":
        # Longitudinal stamped beads and short spot-welded cross channels.
        distance = abs((y + 11) % 20 - 10)
        bead = .5 * np.clip(1 - abs(distance - 2) / 2, 0, 1)
        color = blend(color, (138, 129, 101), bead * (1 - .45 * flakes))
        color = blend(color, (38, 39, 32), (distance < 1.3) * .65)
        color = blend(color, (51, 51, 43), (abs(x - width * .34) < 2) * .7)
    if name == "seat":
        pleat = (np.cos(y * 2 * np.pi / 18) + 1) ** 6 / 64
        color *= (1 - .29 * pleat)[..., None]
        color = blend(color, (161, 126, 77), (wear - .48) * 6)
        color = blend(color, (58, 49, 36), (wear - .64) * 7)
    if name == "radiator":
        ribs = np.where((y % 4) == 0, 1., np.where((y % 4) == 1, .21, .58))
        color *= ribs[..., None]
        color = blend(color, (106, 97, 79), (x % 21 < 2) * .77)
    if name in ("headlamp", "taillamp"):
        color *= (.72 + .23 * (x % 8) / 8 + .08 * (y % 7) / 7)[..., None]
        color = blend(color, (52, 49, 41), (wear - .43) * 4)
    pixels = Image.fromarray(np.uint8(np.clip(color, 0, 255)))
    if name == "dash":
        # Glovebox and paired empty instrument bezels face into the cabin.
        draw = ImageDraw.Draw(pixels, "RGBA")
        for xx in (.23, .36):
            cx, cy = int(xx * width), int(height * .48)
            rx, ry = int(width * .058), int(height * .22)
            draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(28, 30, 26, 220),
                         outline=(118, 109, 87, 230), width=2)
            draw.arc((cx-rx+4, cy-ry+5, cx+rx-4, cy+ry-5), 200, 308, fill=(116, 113, 91, 145), width=2)
        draw.rounded_rectangle((width * .63, height * .35, width * .91, height * .72),
                               radius=3, outline=(31, 34, 29, 195), width=2)
    if name == "floor":
        draw = ImageDraw.Draw(pixels, "RGBA")
        for xx in range(8, width, 23):
            for yy in (7, height - 9):
                draw.ellipse((xx, yy, xx+3, yy+3), fill=(45, 46, 39, 180))
                draw.point((xx+1, yy), fill=(152, 139, 110, 210))
    return np.asarray(pixels)


def build(png, txd, mask=None, palette=None):
    import numpy as np
    from PIL import Image
    from tools.make_vending import write_txd
    from tools.wheel_hd import native_dxt1

    rng = np.random.default_rng(35933594)
    atlas = Image.new("RGB", (SIZE, SIZE))
    paint = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    pad = ((GUTTER, GUTTER), (GUTTER, GUTTER), (0, 0))
    for key, (x, y, width, height) in REGIONS.items():
        w, h = width - GUTTER * 2, height - GUTTER * 2
        if isinstance(key, tuple):
            region, cover = painted(rng, *key, w, h)
            paint.paste(Image.fromarray(np.pad(cover, pad, "edge"), "RGBA"), (x, y))
        else:
            region = mechanical(rng, key, w, h)
        atlas.paste(Image.fromarray(np.pad(region, pad, "edge")), (x, y))
    atlas.save(png)
    write_txd(txd, [native_dxt1(TEXTURE, atlas)])
    if mask is not None:
        from tools.vehicle_wheel_hd import dds_bytes

        mask.write_bytes(dds_bytes(paint, "DXT5"))
    if palette is not None:
        swatches = Image.new("RGB", (len(PAINTS), 4))
        for column, row in enumerate(PAINTS):
            for channel, name in enumerate(row):
                swatches.putpixel((column, channel), COLOURS[name])
        swatches.save(palette)


if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--png", required=True, type=Path)
    parser.add_argument("--txd", required=True, type=Path)
    parser.add_argument("--mask", type=Path)
    parser.add_argument("--palette", type=Path)
    args = parser.parse_args()
    build(args.png, args.txd, args.mask, args.palette)
