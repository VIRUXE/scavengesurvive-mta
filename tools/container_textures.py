"""Build the six UV-compatible shipping container textures used by world.

Run from the repository root with python -m tools.container_textures.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from tools.make_vending import write_txd
from tools.wheel_hd import native_dxt1

OUTPUT = Path(__file__).resolve().parents[1] / "resources/[scavengesurvive]/world/files/containers_hd.txd"
SIZE = 512
PAINTS = (
    ("blue", "frate_doors64", (48, 99, 109), "SEAU 286419 3"),
    ("red", "frate_doors128red", (126, 66, 56), "MRLU 704258 1"),
    ("yellow", "frate_doors64yellow", (147, 115, 55), "GLDU 520347 5"),
)


def field(rng, dims):
    samples = Image.fromarray(rng.normal(0, 1, dims[::-1]).astype(np.float32))
    return np.asarray(samples.resize((SIZE, SIZE), Image.Resampling.BICUBIC))


def side(paint):
    # The original mesh repeats this sheet along the side and across the roof.
    phase = np.arange(SIZE) % 64 / 64
    rib = np.interp(phase, [0, .10, .22, .63, .72, .83, .96, 1], [0, -18, 6, 6, 18, -9, -9, 0])
    values = np.clip(np.array(paint) + rib[None, :, None], 0, 255).astype(np.uint8)
    image = Image.fromarray(np.repeat(values, SIZE, axis=0))
    draw = ImageDraw.Draw(image)
    rail(draw, (0, 0, 511, 8), paint)
    rail(draw, (0, 470, 511, 497), paint)
    rail(draw, (0, 498, 511, 511), paint)
    return image


def shade(paint, delta):
    return tuple(max(0, min(255, channel + delta)) for channel in paint)


def rail(draw, box, paint):
    x0, y0, x1, y1 = box
    draw.rectangle(box, fill=shade(paint, -10))
    draw.line((x0, y0, x1, y0), fill=shade(paint, 23), width=2)
    draw.line((x0, y1, x1, y1), fill=shade(paint, -30), width=3)


def doors(paint, serial):
    image = Image.new("RGB", (SIZE, SIZE), paint)
    draw = ImageDraw.Draw(image)
    for left, right in ((19, 250), (262, 493)):
        for y in (35, 123, 211, 299, 387):
            draw.rounded_rectangle((left + 6, y, right - 6, y + 72), radius=5, fill=shade(paint, -8))
            draw.line((left + 9, y + 70, right - 9, y + 70), fill=shade(paint, 19), width=4)
            draw.line((left + 9, y + 74, right - 9, y + 74), fill=shade(paint, -25), width=2)
    rail(draw, (0, 0, 511, 23), paint)
    rail(draw, (0, 480, 511, 511), paint)
    for x in (0, 495):
        rail(draw, (x, 0, x + 16, 511), paint)
        for y in (7, 486):
            draw.rounded_rectangle((x + 2, y, x + 14, y + 16), radius=2, fill=(45, 36, 30))
            draw.rectangle((x + 5, y + 3, x + 11, y + 11), fill=(25, 24, 22))
    draw.rectangle((252, 22, 259, 480), fill=shade(paint, -48))
    for x in (111, 232, 280, 407):
        draw.rectangle((x - 3, 26, x + 8, 481), fill=shade(paint, -32))
        draw.rectangle((x, 25, x + 5, 480), fill=shade(paint, 12))
        draw.line((x + 1, 26, x + 1, 479), fill=shade(paint, 30))
        for y in (36, 179, 352, 462):
            rail(draw, (x - 6, y, x + 11, y + 9), paint)
        rail(draw, (x - 22, 339, x + 7, 347), paint)
    for y in (55, 168, 317, 439):
        for x in (12, 478):
            rail(draw, (x, y, x + 20, y + 13), paint)
            draw.ellipse((x + 6, y + 4, x + 10, y + 8), fill=shade(paint, -29))
    ink = (208, 202, 174)
    font = ImageFont.load_default(size=16)
    small = ImageFont.load_default(size=10)
    draw.text((287, 107), serial, fill=ink, font=font, stroke_width=1)
    draw.text((421, 130), "22G1", fill=ink, font=font)
    draw.rectangle((424, 265, 481, 305), outline=ink, width=1)
    draw.text((429, 269), "MAX GROSS", fill=ink, font=small)
    draw.text((429, 281), "30 480 KG", fill=ink, font=small)
    draw.text((429, 293), "67 200 LB", fill=ink, font=small)
    # These meshes map the door sheet left-to-right in reverse.
    return image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def weather(image, seed, door):
    rng = np.random.default_rng(seed)
    broad = field(rng, (14, 10))
    runoff = field(rng, (118, 8))
    chips = field(rng, (256, 223))
    grain = rng.normal(0, 1.6, (SIZE, SIZE))
    y, x = np.ogrid[:SIZE, :SIZE]
    edge = 0.7 * np.exp(-y / 21) + np.exp(-(SIZE - 1 - y) / 48)
    if door:
        edge = edge + 0.7 * np.exp(-np.minimum(x, SIZE - 1 - x) / 19)
    wear = np.clip((chips * .32 + broad * .26 + runoff * .16 + edge * .76 - .68) * .9, 0, .78)
    values = np.asarray(image).astype(np.float32)
    values += (broad * 4.5 + runoff * 2.7 + grain - edge * 3)[:, :, None]
    oxide = np.stack((99 + 12 * chips, 57 + 7 * chips, 36 + 5 * chips), axis=2)
    values = values * (1 - wear[:, :, None]) + oxide * wear[:, :, None]
    return Image.fromarray(np.clip(values, 0, 255).astype(np.uint8))


def main():
    natives = []
    for index, (colour, door_name, paint, serial) in enumerate(PAINTS):
        natives.append(native_dxt1("frate64_" + colour, weather(side(paint), index * 2, False)))
        natives.append(native_dxt1(door_name, weather(doors(paint, serial), index * 2 + 1, True)))
    write_txd(OUTPUT, natives)


if __name__ == "__main__":
    main()
