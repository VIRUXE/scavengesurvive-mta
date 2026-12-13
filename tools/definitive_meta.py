"""Adds this server's own parts of the `definitive` resource to the meta.xml definitive-mta writes.

    python -m tools.definitive_meta

`resources/[scavengesurvive]/definitive` holds everything this server takes from GTA San Andreas
Definitive Edition, in one resource. definitive-mta (github.com/VIRUXE/definitive-mta) generates the
data-file part and its meta.xml; the parts written for this server live in subfolders next to it
(`visuals/`). Run this after every regeneration: it lists every file of those subfolders in meta.xml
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
# <file> its own scripts load (shared/logic modules, client modules, shaders).
PARTS = {
    "visuals": {
        "scripts": [("visuals/shared/events.lua", "shared"), ("visuals/client/main.lua", "client")],
    },
}


def block() -> str:
    lines = [f'    <include resource="{name}" />\n' for name in INCLUDES]
    for part, spec in PARTS.items():
        scripts = dict(spec["scripts"])
        for path, kind in spec["scripts"]:
            lines.append(f'    <script src="{path}" type="{kind}" />\n')
        for f in sorted((RESOURCE / part).rglob("*")):
            rel = f.relative_to(RESOURCE).as_posix()
            if f.is_file() and rel not in scripts:
                lines.append(f'    <file src="{rel}" />\n')
    return BEGIN + "".join(lines) + END


def main() -> None:
    meta = RESOURCE / "meta.xml"
    text = meta.read_text(encoding="utf-8")
    text = re.sub(re.escape(BEGIN) + r".*?" + re.escape(END), "", text, flags=re.S)
    if "</meta>" not in text:
        raise SystemExit(f"{meta}: no </meta>")
    text = text.replace("</meta>", block() + "</meta>", 1)
    meta.write_text(text, encoding="utf-8")
    print(f"wrote {meta.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
