"""Build the Fort Carson diner block and motel sign dictionary.

    python -m tools.fort_carson_textures PHOTO_DIR [--fonts FONT_DIR]

Place Poly Haven's 2K diffuse JPGs for tarred_gravel, gravel_floor and
yellow_plaster in PHOTO_DIR as <asset name>.jpg. Signs use the Windows fonts
Impact, Arial Bold and Trebuchet MS Bold. All dimensions below are in UV space
on the original strip block and roadside sign.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from tools.make_vending import write_txd
from tools.wheel_hd import native_dxt1

OUTPUT = Path(__file__).resolve().parents[1] / "resources/[scavengesurvive]/world/files/fort_carson_strip.txd"


def photo(folder, name, size):
    with Image.open(folder / f"{name}.jpg") as image:
        return np.asarray(image.convert("RGB").resize(size, Image.Resampling.LANCZOS), dtype=np.float32)


def tint(detail, rgb):
    return Image.fromarray(np.clip(detail[:, :, None] + rgb, 0, 255).astype(np.uint8))


def roof(folder):
    # On the diner, one UV repeat covers 6.2 x 15 metres. Repeat the fine
    # gravel at metre scale, with a separate, uninterrupted field of worn tar.
    stone = photo(folder, "gravel_floor", (512, 410)).mean(axis=2)
    stone = np.tile(stone - stone.mean(), (5, 2))
    stone = np.asarray(Image.fromarray(stone).resize((1024, 2048), Image.Resampling.BILINEAR))
    tar = photo(folder, "tarred_gravel", (1024, 2048)).mean(axis=2)
    return tint(stone * 0.82 + (tar - tar.mean()) * 1.20, (89, 85, 73))


def parapet(folder):
    plaster = photo(folder, "yellow_plaster", (1024, 1024)).mean(axis=2)
    return tint((plaster - plaster.mean()) * 1.30, (198, 172, 136))


def lettering(image, fonts, label, box, ink, face="arialbd.ttf", arch=0):
    """Fit a letter mask to its painted panel. Arch adjusts only the cap line."""
    x, y, width, height = box
    font = ImageFont.truetype(str(fonts / face), height * 2)
    left, top, right, bottom = font.getbbox(label)
    mask = Image.new("L", (right - left, bottom - top))
    ImageDraw.Draw(mask).text((-left, -top), label, font=font, fill=255)
    mask = mask.resize((width, height), Image.Resampling.LANCZOS)
    if arch:
        curved = Image.new("L", mask.size)
        for u in range(width):
            offset = abs(u * 2 / (width - 1) - 1)
            inset = round(abs(arch) * (offset if arch > 0 else 1 - offset))
            column = mask.crop((u, 0, u + 1, height)).resize((1, height - inset), Image.Resampling.LANCZOS)
            curved.paste(column, (u, inset))
        mask = curved
    image.paste(ink, (x, y, x + width, y + height), mask)


def enamel(image, folder):
    # A little mottling through the paint, shared across letters and panel.
    wear = photo(folder, "yellow_plaster", image.size).mean(axis=2)
    grain = np.random.default_rng(16068).normal(0, 2, wear.shape)
    delta = (wear - wear.mean()) * 0.50 + grain
    return Image.fromarray(np.clip(np.asarray(image) + delta[:, :, None], 0, 255).astype(np.uint8))


def diner(fonts, folder):
    image = Image.new("RGB", (1024, 512), "#32281e")
    draw = ImageDraw.Draw(image)
    # The sign mesh cuts a hexagon out of the texture. Extend the paint
    # beyond the rim so mip filtering cannot pull black into the silhouette.
    draw.polygon([(-12, 122), (512, 0), (1036, 122), (1036, 356), (512, 510), (-12, 356)], fill="#bd7451")
    draw.polygon([(7, 135), (512, 18), (1017, 135), (1017, 343), (512, 486), (7, 343)], fill="#f3d9a6")
    draw.line([(17, 145), (512, 30), (1007, 145)], fill="#d9a477", width=4)
    lettering(image, fonts, "DINER", (92, 43, 840, 229), "#b6271b", "impact.ttf", arch=87)
    lettering(image, fonts, "6 AM – 12 AM   SUN – THUR", (81, 291, 862, 38), "#3d3025", "trebucbd.ttf")
    lettering(image, fonts, "OPEN 24 HR'S", (296, 351, 432, 39), "#3d3025", "trebucbd.ttf")
    lettering(image, fonts, "FRI & SAT", (369, 410, 286, 38), "#3d3025", "trebucbd.ttf")
    return enamel(image, folder)


def motel(fonts, folder):
    image = Image.new("RGB", (512, 512), "#b98528")
    draw = ImageDraw.Draw(image)
    red, cream = "#974e3a", "#e4d6bc"
    lettering(image, fonts, "MOTEL", (24, 34, 464, 183), "#312c25", "impact.ttf", arch=-80)
    # The top and the changeable reader board are separate faces on the model.
    draw.rectangle((0, 231, 511, 511), fill=cream)
    draw.rectangle((0, 231, 511, 292), fill=red)
    lettering(image, fonts, "GATEWAY MOTEL", (23, 243, 466, 38), cream, "impact.ttf")
    for y in (302, 349, 399, 444):
        draw.line((10, y, 502, y), fill="#ac947b", width=2)
    draw.line((140, 350, 140, 441), fill="#ac947b", width=2)
    lettering(image, fonts, "PHONE   DAILY   WEEKLY RATES", (16, 313, 480, 27), red)
    lettering(image, fonts, "31", (37, 356, 75, 76), red, "impact.ttf")
    lettering(image, fonts, "HBO", (262, 359, 86, 30), red)
    lettering(image, fonts, "CABLE CHANNEL TV", (166, 406, 320, 28), red)
    draw.rectangle((0, 449, 511, 511), fill=red)
    lettering(image, fonts, "VACANCY", (160, 464, 190, 26), cream, "trebucbd.ttf")
    draw.line((47, 478, 140, 478), fill=cream, width=4)
    draw.line((369, 478, 466, 478), fill=cream, width=4)
    draw.polygon([(467, 471), (484, 478), (467, 485)], fill=cream)
    return enamel(image, folder)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("photos", type=Path)
    parser.add_argument("--fonts", type=Path, default=Path("C:/Windows/Fonts"))
    args = parser.parse_args()
    textures = {
        "ws_rooftarmac1": roof(args.photos),
        "compcouwall1": parapet(args.photos),
        "kb_diner_2b": diner(args.fonts, args.photos),
        "des_rosigns2": motel(args.fonts, args.photos),
    }
    write_txd(OUTPUT, [native_dxt1(name, image) for name, image in textures.items()])


if __name__ == "__main__":
    main()
