"""Build the desert cliff dictionaries from the reviewed diffuse tiles."""
from pathlib import Path

from PIL import Image

from tools.make_vending import write_txd
from tools.wheel_hd import native_dxt1

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools/data/cliff_textures"
OUTPUT = ROOT / "resources/[scavengesurvive]/world/files"


def main():
    for name, size in (("des_yelrock", (1024, 512)), ("des_redrockmid", (2048, 1024))):
        with Image.open(SOURCE / f"{name}.png") as image:
            if image.size != size or image.mode != "RGB":
                raise ValueError(f"{name} must be an opaque RGB tile of size {size}")
            write_txd(OUTPUT / f"{name}.txd", [native_dxt1(name, image)])


if __name__ == "__main__":
    main()
