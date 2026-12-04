"""Build the SF airport jet fuel tanks' sharper stencil texture.

    python -m tools.airport_fuel_texture

The tanks (apfuel1_SFSe 10811, apfuel2_SFSe 10814, airportbits_sfse.txd) show ap_fuel3, a 128x128 steel panel
stencilled "NO SMOKING / AVIATION JET A FUEL" that is barely legible. The source is a 1254x1254 redraw of it
(ChatGPT, same layout) in tools/data/airport_fuel_texture, used as drawn: flipping it shows the text backwards in
game. world/client/textures.lua imports the dictionary; it holds only ap_fuel3, so the tanks' other textures stay
vanilla.
"""
from pathlib import Path

from PIL import Image

from tools.make_vending import write_txd
from tools.wheel_hd import native_dxt1

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools" / "data" / "airport_fuel_texture" / "ap_fuel3.png"
OUTPUT = ROOT / "resources" / "[scavengesurvive]" / "world" / "files" / "airport_fuel.txd"
SIZE = 512


def main():
    with Image.open(SOURCE) as image:
        image = image.convert("RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
        write_txd(OUTPUT, [native_dxt1("ap_fuel3", image)])
    print(f"{OUTPUT.relative_to(ROOT)}: {OUTPUT.stat().st_size:,} bytes, BC1")


if __name__ == "__main__":
    main()
