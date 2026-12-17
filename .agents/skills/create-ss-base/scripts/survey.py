#!/usr/bin/env python3
"""Export terrain and map context for a potential base into a fresh directory."""

import argparse
import json
import math
import subprocess
import xml.etree.ElementTree as xml
from pathlib import Path

ROOT = Path("/gta/sa")
PORT = Path("resources/[scavengesurvive]/world/geom/port.map")


def default_map():
    for parent in Path(__file__).resolve().parents:
        if (parent / PORT).is_file():
            return parent / PORT
    return ROOT / "mta/servers/scavengesurvive/scavengesurvive-mta" / PORT


def nearby(element, origin, extents):
    attrs = element.attrib
    if not all("pos" + axis in attrs for axis in "XYZ"):
        return False
    reach = float(attrs.get("radius", 0))
    return all(
        abs(float(attrs["pos" + axis]) - center) <= extent + reach
        for axis, center, extent in zip("XYZ", origin, extents)
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("xyz", nargs=3, type=float, metavar="coordinate")
    parser.add_argument("--radius", type=float, default=48, help="XY half-width in metres")
    parser.add_argument("--extent-z", type=float, default=36, help="Vertical half-height in metres")
    parser.add_argument("--margin", type=float, default=120, help="Extra search for distant model origins")
    parser.add_argument("--gta", type=Path, default=ROOT / "gamefiles/GTA San Andreas")
    parser.add_argument("--geom", type=Path, default=ROOT / "sa-geom/target/release/sa-geom")
    parser.add_argument("--port", type=Path, default=default_map())
    args = parser.parse_args()
    extents = (args.radius, args.radius, args.extent_z)
    if not all(map(math.isfinite, [*args.xyz, *extents, args.margin])) or min(extents) <= 0 or args.margin < 0:
        parser.error("Use finite coordinates, positive extents and a nonnegative margin")
    if not args.geom.is_file() or not args.gta.is_dir():
        parser.error("Point --geom at the sa-geom executable and --gta at the game installation")

    output = args.output
    try:
        output.mkdir(parents=True, exist_ok=False)
    except FileExistsError:
        parser.error(f"Choose a fresh directory. {output} already exists.")
    bounds = ["--min", *(p - d for p, d in zip(args.xyz, extents)),
              "--max", *(p + d for p, d in zip(args.xyz, extents))]

    def invoke(command, *params):
        # Keep sa-geom diagnostics visible, especially missing collision models.
        cmd = [args.geom, command, "--gta", args.gta, *bounds, *params]
        result = subprocess.run(list(map(str, cmd)), text=True, stdout=subprocess.PIPE, check=True)
        return result.stdout

    placements = json.loads(invoke("placements", "--margin", args.margin))
    (output / "placements.json").write_text(json.dumps(placements, indent=2) + "\n", encoding="utf-8")
    invoke("export", "--origin", *args.xyz, "--out", output / "vanilla.obj")
    print(f"{len(placements)} stock origins including margin. Local OBJ origin {tuple(args.xyz)}.")
    if args.port.is_file():
        rows = [
            dict(kind=element.tag, **element.attrib)
            for element in xml.parse(args.port).getroot()
            if nearby(element, args.xyz, extents)
        ]
        (output / "port.json").write_text(json.dumps(rows, indent=2) + "\n", encoding="utf-8")
        invoke("export", "--origin", *args.xyz, "--overlay", args.port, "--out", output / "port.obj")
        print(f"{len(rows)} nearby map rows. The overlay excludes dynamically loaded resources.")
    else:
        print(f"Port overlay unavailable at {args.port}. Only the stock game was surveyed.")
    print("No player data queried. Check live claims separately. Large meshes may extend into the site.")


if __name__ == "__main__":
    main()
