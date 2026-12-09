"""Re-drops loose world items whose stored lean is out of date, with the live server's own drop logic.

    python -m tools.resettle_leaning [--apply] [--backup FILE]

Items dropped before the current settle (loot/shared/logic/roll.lua roll.settle) can be stored leaning on a slope that
is not there or hanging on another item's edge (a Corrugated Metal propped 15 degrees on a Wood Ramp, 2026-12-09). This
re-drops every tilted loose item in the main world in place: same x, y and heading, a new z and ground normal from
exports.loot:restPose on the ground the server's world measures (lib geom.lua), resting on what lies under it.

- Piles: loose items within PILE_RADIUS of each other (and within 2 m in height) form one pile; only piles holding a
  tilted item are touched. In a pile the tilted items are re-dropped bottom first, each resting on the untilted items
  lying under it (they stay as they lie) and on the tilted ones already re-dropped.
- Left alone: Burnt Logs (a campfire's remains lie on one spot on purpose), standing defences (neither moved nor a
  support, as for a hand drop), whole piles within 3 m of a lying defence (it may be the floor they lie on), items
  without rest data or ground under them, and any that would drop over BIG_DROP (something the server's world lacks
  holds them up).

It runs the settling inside the server through the dev resource's HTTP rcon (credentials *dev.http_user/http_pass in
mods/deathmatch/settings.xml) and talks to the DB with the mariadb CLI (/root/.my.cnf). Without --apply it only reports.
--apply writes a backup of the old rows (id, z, ground_nx, ground_ny) first, updates the rows that move (guarded on the
old z, so an item picked up meanwhile is skipped) and re-sends them to every client (exports.items:resendWorldItem).
"""

import argparse
import collections
import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SETTINGS = ROOT.parent / "mods" / "deathmatch" / "settings.xml"
RCON = "http://127.0.0.1:22005/dev/call/rcon"
DB = "scavengesurvive"
PILE_RADIUS = 3.5
BIG_DROP = 0.6
SKIP_TYPES = {"BurntLog"}

HELPER = r"""
RESETTLE_GEOM = RESETTLE_GEOM or assert(loadstring(exports.lib:getModule("geom"), "=lib/geom.lua"))()
function RESETTLE(pile)
    local geom = RESETTLE_GEOM
    if not geom.ready() then return "geom not ready" end
    table.sort(pile, function(a, b) return a.z < b.z end)
    local out = {}
    for _, r in ipairs(pile) do
        local note
        if r.t then
            local gz, nx, ny = geom.below(r.x, r.y, r.z, 0.6, 3)
            if not exports.loot:restData(r.u) then
                note = "norest"
            elseif not gz then
                note = "noground"
            else
                local lying = {}
                for _, o in ipairs(pile) do
                    local under = o.t and o.settled or (not o.t and o.z < r.z + 0.05)
                    if o ~= r and under and (o.x - r.x) ^ 2 + (o.y - r.y) ^ 2 < 36 then
                        lying[#lying + 1] = { type_uname = o.u, x = o.x, y = o.y, z = o.z, rz = o.rz,
                            ground_nx = o.nx, ground_ny = o.ny }
                    end
                end
                local z, rnx, rny = exports.loot:restPose(r.u, r.x, r.y, gz, nx, ny, r.rz, lying, false)
                if not z then
                    note = "nopose"
                elseif r.z - z > BIG_DROP then
                    note = "bigdrop"
                else
                    out[#out + 1] = { id = r.id, z = z, nx = rnx or false, ny = rny or false,
                        oz = r.z, onx = r.nx, ony = r.ny }
                    r.z, r.nx, r.ny = z, rnx or 0, rny or 0
                end
            end
            if note then out[#out + 1] = { id = r.id, note = note } end
        end
        r.settled = true
    end
    return toJSON(out, true)
end
return "loaded"
""".replace("BIG_DROP", repr(BIG_DROP))


def rcon_credentials():
    text = SETTINGS.read_text()
    user = re.search(r'\*dev\.http_user"\s+value="([^"]+)"', text).group(1)
    password = re.search(r'\*dev\.http_pass"\s+value="([^"]+)"', text).group(1)
    return user, password


def rcon(creds, command):
    res = subprocess.run(
        ["curl", "-s", "-u", f"{creds[0]}:{creds[1]}", "-H", "Content-Type: application/json",
         "--data-binary", "@-", RCON],
        input=json.dumps([command]), capture_output=True, text=True, check=True,
    )
    return json.loads(res.stdout)[0]


def sql(query, stdin=None):
    return subprocess.run(["mariadb", "-N", "-B", DB] + ([] if stdin else ["-e", query]),
                          input=stdin, capture_output=True, text=True, check=True).stdout


def load_rows():
    out = sql(
        "SELECT id, type_uname, x, y, z, IFNULL(rz, 0), IFNULL(ground_nx, 0), IFNULL(ground_ny, 0),"
        " IFNULL(data LIKE '%\"defence\"%', 0), IFNULL(data LIKE '%\"pose\":\"vertical\"%', 0)"
        " FROM items WHERE x IS NOT NULL AND IFNULL(interior, 0) = 0 AND IFNULL(dimension, 0) = 0"
    )
    rows, lying_defences = [], []
    for line in out.splitlines():
        i, u, x, y, z, rz, nx, ny, d, v = line.split("\t")
        r = dict(id=int(i), u=u, x=float(x), y=float(y), z=float(z), rz=float(rz), nx=float(nx), ny=float(ny))
        if d == "1":
            if v != "1":
                lying_defences.append(r)
            continue  # a standing defence is neither moved nor a support
        rows.append(r)
    return rows, lying_defences


def piles_of(rows, lying_defences):
    cell = lambda r: (int(r["x"] // PILE_RADIUS), int(r["y"] // PILE_RADIUS))
    grid = collections.defaultdict(list)
    for k, r in enumerate(rows):
        grid[cell(r)].append(k)
    parent = list(range(len(rows)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for k, r in enumerate(rows):
        gx, gy = cell(r)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for j in grid[(gx + dx, gy + dy)]:
                    o = rows[j]
                    if j > k and (o["x"] - r["x"]) ** 2 + (o["y"] - r["y"]) ** 2 < PILE_RADIUS ** 2 \
                            and abs(o["z"] - r["z"]) < 2:
                        parent[find(j)] = find(k)
    dgrid = collections.defaultdict(list)
    for d in lying_defences:
        dgrid[cell(d)].append(d)

    def near_defence(r):
        gx, gy = cell(r)
        return any((d["x"] - r["x"]) ** 2 + (d["y"] - r["y"]) ** 2 < 9
                   for dx in (-1, 0, 1) for dy in (-1, 0, 1) for d in dgrid[(gx + dx, gy + dy)])

    groups = collections.defaultdict(list)
    for k, r in enumerate(rows):
        groups[find(k)].append(r)
    piles, skipped = [], 0
    for members in groups.values():
        for r in members:
            r["t"] = bool((r["nx"] or r["ny"]) and r["u"] not in SKIP_TYPES)
        if not any(r["t"] for r in members):
            continue
        if any(near_defence(r) for r in members):
            skipped += 1
            continue
        piles.append(members)
    return piles, skipped


def lua_value(v):
    return json.dumps(v) if isinstance(v, (str, bool)) else repr(v)


def tilt_between(a, b):
    za = math.sqrt(max(0.0, 1 - a[0] ** 2 - a[1] ** 2))
    zb = math.sqrt(max(0.0, 1 - b[0] ** 2 - b[1] ** 2))
    return math.degrees(math.acos(max(-1.0, min(1.0, a[0] * b[0] + a[1] * b[1] + za * zb))))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--apply", action="store_true", help="write the new poses and re-send the items")
    ap.add_argument("--backup", type=Path, default=Path("resettle_backup.tsv"), help="old rows, written on --apply")
    args = ap.parse_args()

    creds = rcon_credentials()
    rows, lying_defences = load_rows()
    piles, skipped = piles_of(rows, lying_defences)
    print(f"{len(rows)} loose items, {len(piles)} piles with a tilted item, {skipped} piles by a lying defence left")

    loaded = rcon(creds, "lua " + HELPER)
    if not loaded["ok"]:
        sys.exit(f"helper: {loaded['output']}")
    results = []
    try:
        for pile in piles:
            keys = ("id", "u", "x", "y", "z", "rz", "nx", "ny", "t")
            lua = "return RESETTLE({" + ",".join(
                "{" + ",".join(f"{k}={lua_value(r[k])}" for k in keys) + "}" for r in pile) + "})"
            res = rcon(creds, "lua " + lua)
            text = res["output"][0] if res["output"] else ""
            if not res["ok"] or not text.startswith("[1] ["):
                sys.exit(f"pile {[r['id'] for r in pile]}: {text[:300]}")
            results += json.loads(text[4:])[0]
    finally:
        rcon(creds, "lua RESETTLE = nil RESETTLE_GEOM = nil return true")

    notes = collections.Counter(r["note"] for r in results if "note" in r)
    changes = [r for r in results if "note" not in r and (
        abs(r["z"] - r["oz"]) > 0.02
        or tilt_between((r["onx"], r["ony"]), (r["nx"] or 0, r["ny"] or 0)) > 1.5)]
    print(f"{len(changes)} items move; left: {dict(notes) or 'none'}")
    if not changes:
        return
    tilt = lambda nx, ny: math.degrees(math.asin(min(1.0, math.hypot(nx or 0, ny or 0))))
    for limit in (10, 30):
        before = sum(tilt(r["onx"], r["ony"]) > limit for r in changes)
        after = sum(tilt(r["nx"], r["ny"]) > limit for r in changes)
        print(f"  tilted over {limit} degrees: {before} -> {after}")
    dz = [r["z"] - r["oz"] for r in changes]
    print(f"  height change {min(dz):+.2f} .. {max(dz):+.2f} m, {sum(r['nx'] is False for r in changes)} now flat")
    if not args.apply:
        print("dry run: --apply to write them")
        return

    ids = ",".join(str(r["id"]) for r in changes)
    args.backup.write_text(sql(f"SELECT id, z, ground_nx, ground_ny FROM items WHERE id IN ({ids})"))
    print(f"old rows in {args.backup}")
    nul = lambda v: "NULL" if v is False else repr(v)
    sql(None, stdin="\n".join(
        f"UPDATE items SET z = {r['z']!r}, ground_nx = {nul(r['nx'])}, ground_ny = {nul(r['ny'])}"
        f" WHERE id = {r['id']} AND x IS NOT NULL AND ABS(z - ({r['oz']!r})) < 0.0005;" for r in changes))
    for i in range(0, len(changes), 200):
        batch = ",".join(str(r["id"]) for r in changes[i:i + 200])
        rcon(creds, f"lua for _, id in ipairs({{{batch}}}) do exports.items:resendWorldItem(id) end return true")
    print("applied and re-sent")


if __name__ == "__main__":
    main()
