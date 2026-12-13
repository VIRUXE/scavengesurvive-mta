"""Adds this server's own parts of the `definitive` resource to the meta.xml definitive-mta writes.

    python -m tools.definitive_meta

`resources/[scavengesurvive]/definitive` holds everything this server takes from GTA San Andreas
Definitive Edition, in one resource. definitive-mta (github.com/VIRUXE/definitive-mta) generates the
data-file part and its meta.xml; the parts written for this server live in subfolders next to it
(`visuals/`, `textures/`, `models/`, `props/`). Run this after every regeneration: it lists every file of those subfolders in meta.xml
between two marker comments, replacing what an earlier run put there, and leaves the generated lines
alone.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESOURCE = ROOT / "resources" / "[scavengesurvive]" / "definitive"
BEGIN = "    <!-- server parts: begin (python -m tools.definitive_meta) -->\n"
END = "    <!-- server parts: end -->\n"

# Resources the server's parts read exports or files from.
INCLUDES = ["lib", "world"]

# Each part's files: scripts are loaded by MTA in this order; everything else under the part is a
# <file> its own scripts load (shared/logic modules, client modules, shaders). "exports" lists the
# functions a part's scripts export, as (name, side).
PARTS = {
    "visuals": {
        "scripts": [("visuals/shared/events.lua", "shared"), ("visuals/client/main.lua", "client")],
    },
    # textures/ and models/ are generated on the build machine (definitive-work). Their Lua and the
    # models manifest are committed; their files/ (converted Rockstar textures and models) never are,
    # see the resource's .gitignore. Without files/ the scripts log and carry on, and this tool lists
    # files/ only where it exists, so the meta.xml in git never names them; on the server that has
    # them, run this after copying them in and leave the resulting meta.xml lines uncommitted.
    "textures": {"scripts": [("textures/client/main.lua", "client")]},
    "models": {
        "scripts": [("models/client/main.lua", "client")],
        "exports": [("getDefinitiveModel", "client"), ("getDefinitiveSkins", "client")],
    },
    # props/: DE's street ficus in place of the classic street trees, and the compressor in the Willowfield mod
    # garage (definitive-work/props). Its Lua is committed, its files/ (converted models) never are.
    # Off unless a player switches it on (/deprops): its models are fetched with downloadFile then, not on join.
    "props": {"scripts": [("props/client/main.lua", "client")], "on_demand": "props/files/"},
}

# The oldest MTA client the textures/ and models/ parts run on (engineLoadIMG and its image functions).
IMAGE_CLIENT = "1.6.0-9.21695"

# Files read only by tools on the server side, never sent to clients.
SERVER_ONLY = {"models/manifest.json"}


def block() -> str:
    lines = [f'    <include resource="{name}" />\n' for name in INCLUDES]
    for part, spec in PARTS.items():
        # textures and models are built from the game's own files (never committed): without their files/ the part
        # stays off, so a server switches it on by building it and copying its files/ in
        if not (RESOURCE / part).is_dir() or (part in ("textures", "models", "props") and not (RESOURCE / part / "files").is_dir()):
            continue
        scripts = dict(spec["scripts"])
        for path, kind in spec["scripts"]:
            lines.append(f'    <script src="{path}" type="{kind}" />\n')
        for f in sorted((RESOURCE / part).rglob("*")):
            rel = f.relative_to(RESOURCE).as_posix()
            if f.is_file() and rel not in scripts and rel not in SERVER_ONLY:
                lazy = spec.get("on_demand") and rel.startswith(spec["on_demand"])
                lines.append(f'    <file src="{rel}"{' download="false"' if lazy else ''} />\n')
        for name, side in spec.get("exports", []):
            lines.append(f'    <export function="{name}" type="{side}" />\n')
    return BEGIN + "".join(lines) + END


def main() -> None:
    meta = RESOURCE / "meta.xml"
    text = meta.read_text(encoding="utf-8")
    text = re.sub(re.escape(BEGIN) + r".*?" + re.escape(END), "", text, flags=re.S)
    if "</meta>" not in text:
        raise SystemExit(f"{meta}: no </meta>")
    text = text.replace("</meta>", block() + "</meta>", 1)
    if any((RESOURCE / part / "files").is_dir() for part in ("textures", "models")):
        # Those parts load IMG archives, so clients older than IMAGE_CLIENT are asked to update.
        text = re.sub(r'(<min_mta_version\b[^>]*\bclient=")[^"]*(")', rf"\g<1>{IMAGE_CLIENT}\g<2>", text, count=1)
    meta.write_text(text, encoding="utf-8")
    print(f"wrote {meta.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
