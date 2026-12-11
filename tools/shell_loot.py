"""Loot points inside the enterable trailers (house_shell models 3167-3175), the log cabin row (17067) and the houses
(house_shell/houses.lua: des_bighus01-03, 3305-3303, the farmhouse des_farmhouse1, 16280, the desert
concrete house conhoos2, 3241, the Fort Carson motel des_nmot_02, 16673, the Las Brujas saloon des_westsaloon_01,
16051, and the Redsands East motel tamomotel1, 7596).

Rooms come from tools/shell_rooms.json (written by Shell.export(): [x0, x1, y0, y1, floor z, ceiling z] per room, in
the model's frame). A point is (x, y, room index); its z is the room's floor + FLOOR_LIFT, so it follows the model.
Points sit at least MARGIN from every wall (loot rolls lay their items in a 0.6 m ring), clear of the door leaf's swing,
and off the wheel humps and the bed plinth; `points()` raises when one drifts out of its room. The converter
tools/convert/shellloot.py turns them into world points for every placement."""
from __future__ import annotations

import json
from pathlib import Path

SIZE, WEIGHT = 2, 20.0
TABLES = ("world_civilian", "world_survivor")
SURVIVOR_ONE_IN = 4  # a point rolls world_survivor when its position hash is divisible by this
FLOOR_LIFT, MARGIN = 0.02, 0.6

ROOMS = json.loads((Path(__file__).resolve().parent / "shell_rooms.json").read_text(encoding="utf-8"))

# model -> (shell, [(x, y, room)])
TRAILERS = {
    3167: ("trailer_large1_01", [(0.0, -3.2, 0), (0.0, 3.4, 0), (2.95, 0.3, 1)]),  # main room, annex with the door
    3168: ("trailer2_01", [(0.2, -2.8, 0), (0.0, 3.4, 1)]),  # lounge, bedroom past the wheel humps
    3169: ("trailer_large2_01", [(-0.2, -3.2, 0), (-0.2, 3.2, 0)]),
    3170: ("trailer_large3_01", [(-0.2, -3.2, 0), (-0.2, 3.2, 0)]),
    3171: ("trailer5_01", [(0.2, 0.9, 0)]),
    3172: ("trailer6_01", [(0.2, -2.8, 0), (0.0, 4.3, 1)]),  # lounge, bedroom (the bed plinth stops short of y 4.3)
    3173: ("trailer_large4_01", [(-0.2, -3.2, 0), (-0.2, 3.2, 0)]),
    3174: ("sm_airstrm_sml_", [(0.2, 0.5, 0)]),
    3175: ("sm_airstrm_med_", [(0.2, -0.6, 0), (0.2, 2.2, 0)]),
}

# Cabin points in a cabin's frame, about its room centre (room 3.0 x 2.0 half sizes 2.8 x 1.8, door slider at -Y).
CABIN_SHELL = "cw2_logcabins"
CABIN_POINTS = [(-1.5, 0.5), (1.5, -0.3)]


def inside(shell: str, room: int, x: float, y: float) -> tuple[float, float, float]:
    """The point as (x, y, z) in the model's frame, or ValueError when it is not MARGIN inside the room."""
    x0, x1, y0, y1, z0, _ = ROOMS[shell][room]
    if not (x0 + MARGIN <= x <= x1 - MARGIN and y0 + MARGIN <= y <= y1 - MARGIN):
        raise ValueError(f"{shell} room {room}: ({x}, {y}) is within {MARGIN} m of a wall")
    return x, y, round(z0 + FLOOR_LIFT, 4)


def trailer_points(model: int) -> list[tuple[float, float, float]]:
    shell, pts = TRAILERS[model]
    return [inside(shell, room, x, y) for x, y, room in pts]


def cabin_points() -> list[tuple[float, float, float]]:
    """Every point of the six cabins in the cabin model's frame."""
    out = []
    for i, (x0, x1, y0, y1, _, _) in enumerate(ROOMS[CABIN_SHELL]):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        out += [inside(CABIN_SHELL, i, round(cx + dx, 4), round(cy + dy, 4)) for dx, dy in CABIN_POINTS]
    return out


# model -> (shell, [(x, y, room)]): des_bighus01's rooms are the living room, kitchen, bedroom and garage, 02's and 03's
# the same three without the garage (01's plan turned a quarter, and mirrored); the points keep clear of the doors' swing
HOUSES = {
    3303: ("des_bighus03", [(-2.5, -4.78, 0), (1.0, -6.58, 0), (4.75, -4.98, 1), (8.2, -4.78, 2), (8.6, -6.8, 2)]),
    3304: ("des_bighus02", [(3.64, -4.49, 0), (1.84, -0.99, 0), (3.44, 2.76, 1), (3.64, 6.21, 2), (1.6, 7.2, 2)]),
    3305: ("des_bighus01", [(-2.5, -2.0, 0), (1.0, -0.2, 0), (4.75, -1.8, 1), (8.2, -2.0, 2), (6.5, 8.0, 3), (2.6, 8.6, 3)]),
    # bedroom, living room, kitchen (the door leaf swings into the living room's west end, x < -1.8)
    3241: ("conhoos2", [(-1.4, -4.6, 0), (1.4, -3.3, 0), (1.4, -0.5, 1), (-0.8, 0.3, 1), (-1.3, 2.3, 2), (1.4, 3.4, 2), (-1.2, 4.8, 2)]),
    # the saloon: the bar room (clear of the two leaves' swing and the stair), the front room upstairs, the loft
    16051: ("des_westsaloon_01", [(2.0, 5.5, 0), (5.0, 0.0, 0), (9.0, 4.5, 0), (12.3, 1.5, 0), (12.0, -1.0, 0), (1.5, 2.5, 1), (3.3, 5.0, 1), (7.5, 3.5, 2), (12.2, 2.0, 2)]),
    # living room, kitchen, bedroom (with the annex), back room
    16280: ("des_farmhouse1", [(-4.3, -4.5, 0), (-7.3, -1.8, 0), (-4.3, 2.0, 1), (-6.8, 0.0, 1), (-10.6, -7.0, 2), (-10.7, -2.2, 2), (-10.7, 0.0, 3)]),
    # the motel: one point at the back of each room (west block ground and upper, north block ground and upper), the office
    16673: (
        "des_nmot_02",
        [(-16.6, 1.82, 0), (-16.6, 5.77, 1), (-16.6, 9.77, 2), (-16.6, 13.77, 3), (-16.6, 17.77, 4), (-16.6, 21.72, 5),
         (-16.6, 1.82, 6), (-16.6, 5.77, 7), (-16.6, 9.77, 8), (-16.6, 13.77, 9), (-16.6, 17.77, 10), (-16.6, 21.72, 11),
         (-0.51, 25.0, 12), (3.44, 25.0, 13), (7.44, 25.0, 14), (11.44, 25.0, 15), (15.44, 25.0, 16), (19.39, 25.0, 17),
         (-0.51, 25.0, 18), (3.44, 25.0, 19), (7.44, 25.0, 20), (11.44, 25.0, 21), (15.44, 25.0, 22), (19.39, 25.0, 23),
         (-5.2, -0.6, 24)],
    ),
    # the Redsands East motel: one point in the middle of each of its 61 rooms (3.6 x 3.8 m, the corner ones 2 m wide),
    # clear of the leaves, which swing in along the front and back walls
    7596: ("tamomotel1", [(round((r[0] + r[1]) / 2, 2), round((r[2] + r[3]) / 2, 2), i) for i, r in enumerate(ROOMS["tamomotel1"])]),
}


def house_points(model: int) -> list[tuple[float, float, float]]:
    shell, pts = HOUSES[model]
    return [inside(shell, room, x, y) for x, y, room in pts]
