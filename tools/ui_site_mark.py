"""Compose the HUD's website mark with MTA's loading screen type.

    python -m tools.ui_site_mark [--font PATH]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = Path("C:/Program Files (x86)/MTA San Andreas 1.6/MTA/cgui/sabankgothic.ttf")
LOGO = ROOT / "docs/images/logo-reborn.png"
OUT = ROOT / "web/src/assets/site_mark.webp"
ADDRESS = "scavengesurvive-reborn.com"
EMBER = (255, 122, 0)


def shadowed(mark: Image.Image) -> Image.Image:
    # A tight edge for bright sky and a softer shadow falling down and right.
    alpha = mark.getchannel("A")
    edge = alpha.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(2.3))
    drop = Image.new("L", mark.size)
    drop.paste(alpha.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(3.8)), (2, 4))
    shade = ImageChops.screen(edge.point(lambda a: a * 0.95), drop.point(lambda a: a * 0.84))
    black = Image.new("RGBA", mark.size)
    # Round only the shadow's opacity to keep the lossless WebP small.
    black.putalpha(shade.point([5 * round(a / 5) for a in range(256)]))
    return Image.alpha_composite(black, mark)


def compose(font_path: Path) -> Image.Image:
    # Coordinates at 3x the 272 x 46 px mark on a 1080p screen.
    mark = Image.new("RGBA", (816, 138))
    with Image.open(LOGO) as logo:
        # The original has a transparent rim around the circle.
        mark.alpha_composite(logo.convert("RGBA").resize((108, 108), Image.Resampling.LANCZOS), (12, 14))

    font = ImageFont.truetype(font_path, 144)

    def lettering(text, x, y, width, height, colour=(255, 255, 255), stroke=1):
        # Fit the ink itself so the wide Bank Gothic small caps stay tall at HUD size.
        left, top, right, bottom = font.getbbox(text, stroke_width=stroke)
        mask = Image.new("L", (right - left, bottom - top))
        ImageDraw.Draw(mask).text((-left, -top), text, font=font, fill=255, stroke_width=stroke)
        ink = Image.new("RGBA", (width, height), colour)
        ink.putalpha(mask.crop(mask.getbbox()).resize(ink.size, Image.Resampling.LANCZOS))
        mark.alpha_composite(ink, (x, y))

    lettering("SCAVENGE & SURVIVE", 138, 30, 513, 24, stroke=0)
    # Fit the punctuation separately so the hyphen reads as a dash even after downscaling.
    name, hyphen, rest = ADDRESS.partition("-")
    edition, dot, suffix = rest.partition(".")
    lettering(name, 138, 69, 381, 36)
    lettering(hyphen, 524, 84, 16, 6, EMBER)
    lettering(edition, 545, 69, 158, 36, EMBER)
    lettering(dot, 708, 97, 7, 8)
    lettering(suffix, 720, 69, 80, 36)
    return shadowed(mark)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", type=Path, default=FONT, help="Path to MTA's sabankgothic.ttf")
    args = parser.parse_args()
    mark = compose(args.font)
    mark.save(OUT, "WEBP", lossless=True, quality=90)
    print(f"{OUT.relative_to(ROOT)}  {mark.width}x{mark.height}  {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
