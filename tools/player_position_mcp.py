# /// script
# requires-python = ">=3.11"
# dependencies = ["mcp>=1.12,<2"]
# ///
"""Read live player coordinates from this MTA server via its RCON helper."""

import re
import subprocess
from pathlib import Path

from mcp.server.fastmcp import FastMCP

server = FastMCP("Scavenge & Survive")
repo = Path(__file__).resolve().parents[1]
settings = repo.parent / "mods/deathmatch/settings.xml"
player_row = re.compile(r"(.+) char=\S+ zone=.+ pos=([-\d.]+),([-\d.]+),([-\d.]+)")


@server.tool()
def get_player_position(player_name: str) -> dict:
    """Get the current world X, Y and Z for an online player by full name."""
    result = subprocess.run(
        ["pwsh", "-NoProfile", "-File", str(repo / "server-config/rcon.ps1"),
         "-Settings", str(settings), "players"],
        capture_output=True, text=True, timeout=15,
    )
    if result.returncode:
        raise RuntimeError("The live MTA player query failed.")
    for line in result.stdout.splitlines():
        if line == "no players" or not line.strip():
            continue
        match = player_row.fullmatch(line)
        if not match:
            raise RuntimeError("Unexpected response from the live MTA server.")
        name, x, y, z = match.groups()
        if name.casefold() == player_name.strip().casefold():
            return {"online": True, "name": name, "x": float(x), "y": float(y), "z": float(z)}
    return {"online": False, "name": player_name}


if __name__ == "__main__":
    server.run()
