"""Draws the School Bus's lettering, the one texture it does not take from the game.

    python -m tools.school_bus_textures OUT.txd [PNG_DIR]

ssbus_decals holds every word on the bus, with alpha; REGIONS names each rectangle for tools.build_school_bus.
"""
import sys
from pathlib import Path

DECAL_SIZE = (1024, 512)  # drawn at this size, stored at half of it
# name -> (left, top, right, bottom) in pixels of ssbus_decals
BOXES = {
    "school_bus": (0, 0, 1024, 168),
    "county": (0, 172, 1024, 252),
    "emergency": (0, 260, 620, 336),
    "number": (640, 260, 800, 400),
    "stop": (0, 344, 168, 512),
    "exit": (180, 344, 620, 420),
}
REGIONS = {name: (box[0] / DECAL_SIZE[0], box[1] / DECAL_SIZE[1], box[2] / DECAL_SIZE[0], box[3] / DECAL_SIZE[1])
           for name, box in BOXES.items()}


def bake(target, png_dir=None):
    from PIL import Image, ImageDraw, ImageFont

    from tools.make_vending import native_rgba, write_txd

    # --- lettering
    decals = Image.new("RGBA", DECAL_SIZE, (16, 16, 16, 0))
    draw = ImageDraw.Draw(decals)
    bold = "C:/Windows/Fonts/arialbd.ttf"

    def fit(text, box, colour, margin=6, spacing=0):
        left, top, right, bottom = box
        size = 400
        while True:
            font = ImageFont.truetype(bold, size)
            l, t, r, b = draw.textbbox((0, 0), text, font=font)
            width = r - l + spacing * (len(text) - 1)
            if width <= right - left - 2 * margin and b - t <= bottom - top - 2 * margin:
                break
            size -= 2
        x = (left + right - width) / 2 - l
        y = (top + bottom - (b - t)) / 2 - t
        for char in text:
            draw.text((x, y), char, font=font, fill=colour)
            x += draw.textlength(char, font=font) + spacing

    black = (16, 16, 16, 255)
    fit("SCHOOL BUS", BOXES["school_bus"], black, 10, 8)
    fit("BONE COUNTY SCHOOLS", BOXES["county"], black, 4, 4)
    fit("EMERGENCY DOOR", BOXES["emergency"], black, 4, 3)
    fit("27", BOXES["number"], black, 8, 4)
    fit("EMERGENCY EXIT", BOXES["exit"], black, 4, 3)
    # the stop arm's face: white rim and letters, the red is the arm itself
    left, top, right, bottom = BOXES["stop"]
    white = Image.new("RGBA", DECAL_SIZE, (245, 245, 240, 0))
    face = ImageDraw.Draw(white)
    cx, cy, radius = (left + right) / 2, (top + bottom) / 2, (right - left) / 2 - 3
    import math
    ring = [(cx + radius * math.cos(math.radians(22.5 + 45 * i)), cy + radius * math.sin(math.radians(22.5 + 45 * i)))
            for i in range(8)]
    face.polygon(ring, outline=(245, 245, 240, 255), width=7)
    font = ImageFont.truetype(bold, 56)
    l, t, r, b = face.textbbox((0, 0), "STOP", font=font)
    face.text((cx - (r - l) / 2 - l, cy - (b - t) / 2 - t), "STOP", font=font, fill=(245, 245, 240, 255))
    decals.paste(white.crop(BOXES["stop"]), BOXES["stop"][:2])

    natives = []
    decals = decals.resize((DECAL_SIZE[0] // 2, DECAL_SIZE[1] // 2), Image.Resampling.LANCZOS)
    r, g, b, a = decals.split()
    natives.append(native_rgba("ssbus_decals", *decals.size, Image.merge("RGBA", (b, g, r, a)).tobytes(), True))
    write_txd(Path(target), natives)
    if png_dir:
        Path(png_dir).mkdir(parents=True, exist_ok=True)
        decals.save(Path(png_dir) / "ssbus_decals.png")


if __name__ == "__main__":
    bake(*sys.argv[1:3])
