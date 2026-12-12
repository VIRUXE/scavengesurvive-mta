---
name: seal-player-base
description: Close the gaps a world change opened into a player's base by placing defences they own, live on prod. Use this whenever a player (or staff on their behalf) says a new or changed building, house shell, map object, stair, door, room or gallery put their base at risk, made it reachable, let people walk or climb in, or that staff should "protect", "complete" or "close off" a base, even if they never say "defence" or "panel".
---

# Seal a player's base with defences

A world change (a new `house_shell` interior, a `maps/` edit, new stairs) can open a route into a base a player built
before it existed. The fix is not to undo the change: staff place built defences, owned by the player, across every
new opening, on the base's side. It is a prod data fix: no code, wiki or site change, nothing to commit.

## 1. Find the base

```sh
mariadb --defaults-extra-file="$HOME/.ssmta/prod-db.cnf" -e "..."
```

- Account by name: `SELECT id, name, lang FROM accounts WHERE name LIKE '%x%'`. All its characters, dead ones too
  (`characters.account_id`): defences keep the `owner` char id they were built by, so old ones belong to dead
  characters.
- What stands around the reported spot (a box of about 45 m), skipping loot:
  `SELECT id, type_uname, x, y, z, rz, data FROM items WHERE x BETWEEN .. AND y BETWEEN .. AND loot_spawn_id IS NULL
  AND holder_char_id IS NULL ORDER BY z, x`. Built defences carry `data.defence.active = true` and `owner`;
  keypads show `keypad`/`passcode` (never repeat a passcode anywhere). Lying panels (`data` NULL or `[[]]`) are not
  built and block nothing.
- From the built ones, work out the perimeter: gates, walls on rails, which floor (`z` = floor + the type's
  `zOffset`).

## 2. Find the new openings

- What changed there: `git log -- resources/[scavengesurvive]/house_shell/houses.lua maps/data world/` and the
  commit message (the house shell commits describe their rooms, stairs and joined galleries).
- House shells: the placement is in `house_shell/houses.lua` (`placements = { x, y, z, rz }`), hinges in the
  model's frame (`{ x, y, z, rz }`, rotate by the placement's rz and add its position), rooms as
  `[x0, x1, y0, y1, floor_z, top_z]` in `tools/shell_rooms.json`, doorway size and hinge side in
  `tools/house_shells/<name>.py` (e.g. `DOOR_W, DOOR_H` and "every leaf hangs on its left, seen from outside", so
  a doorway runs from the hinge 0.95 m to the outside viewer's right).
- List every route from public space into the perimeter: rooms with doors on both faces, stairs and landings,
  galleries joined round corners, windows, gaps over rails.
- Prod's server collision answers geometry questions (walls, rails, floors, ceilings) with `sageomRaycast(x1, y1,
  z1, x2, y2, z2, 0)` over `pwsh server-config/rcon.ps1 -Prod lua '...'` (returns hit, x, y, z, nx, ny, nz, _,
  model). It holds buildings and map objects, **not** item objects: a ray passes through placed defences, so it
  cannot verify them.
- Look with **Ariane** (below), not an in-game player screenshot. Ask the user before sealing beyond what is
  plainly a new opening.

### Screenshots: Ariane

Ariane is the GTA:SA editor on this PC (`C:\dev\gta\sa\tools\ariane-agent`, game in `D:\Games\gtasa`), driven
by its CLI. It renders the **vanilla** world: a house shell shows its vanilla model (no rooms or cut doorways), but
the walls, rails, galleries and painted doors stand where the shell's do, which is all a panel check needs.

```powershell
cd C:\dev\gta\sa\tools\ariane-agent
.\ariane.ps1 start                                   # launches ariane.exe, waits for its API
.\ariane.ps1 scene <name> <scratchpad>\<name>.ipl    # a scratch scene (never a game file)
.\ariane.ps1 session begin <name>
.\ariane.ps1 place --no-snap <model> x y z <rz>      # -> instance_id
.\ariane.ps1 transform3d <id> x y z <rx> <ry> <rz>   # the defence's pose: CorPanel vertical = 0 90 rz
.\ariane.ps1 camera px py pz tx ty tz <fov>          # eye, target, fov
.\ariane.ps1 capture <scratchpad>\shot.png           # then Read the PNG
.\ariane.ps1 session rollback                        # when done
```

**The port's own model (a house shell, as prod runs it)**: Ariane reads the game folder it starts in, so build a
scratch game folder in the scratchpad and never touch `D:\Games\gtasa`:

1. Copy the files from prod (they can differ from the local clone):
   `ssh nasa 'ls /gta/sa/mta/servers/scavengesurvive/scavengesurvive-mta/resources/\[scavengesurvive\]/house_shell/files/'`,
   then `scp` the `<dff>.dff` and `<txd>.txd` of the row in `houses.lua`.
2. Scratch folder: copy the root files, `data\` and `ariane\`; junction `anim audio movies text SAMP scripts fonts`
   and the folders under `models\`; copy the files of `models\` (about 1.2 GB with gta3.img).
3. Patch the copied `models\gta3.img` (VER2: `"VER2"`, entry count, 32-byte entries `<IHH24s` = offset and size in
   2048-byte sectors, 0, name; there are 3 free directory slots before the first file): append each file
   sector-aligned, point the model's `.dff` entry at it, add the TXD as a new name (`<name>p.txd`), write the count
   and directory back.
4. In the copied IDE (`rg -n "^<model id>," data/maps -g "*.ide"`) change only that model's TXD to the new name: the
   vanilla dictionary is often shared with other models.
5. Stop the Ariane you started, then `. .\ariane.ps1` (env only) and
   `Start-Process <scratch>\ariane.exe -WorkingDirectory <scratch>`; wait for `arianectl ping`.

Collision and door leaves are not loaded (the doorways show open), and port-made defence models (CrateDoor 20302,
ShipDoor 20303, MetPanel 20301) are not in the game, so only vanilla ones such as the CorPanel (2904) can be placed.

Place the existing defences you are working around as well (their model, x, y, z, rx, ry, rz from `items`), then
shoot from the public side, along the gallery and from inside the base.

## 3. Pick the defence and work out its row

From `data/generated/item_types.lua` (`defence = { vertical = {rx, ry, rz}, zOffset, pivot }`, `maxHitpoints`) and
`building/server/defence_collision_models.lua` (bounds):

| type | model | stood vertical | hp | pivot |
|---|---|---|---|---|
| CorPanel | 2904 | 2.63 m wide, 2.46 m tall, at rz 0 spans world x | 6 | none: the default |
| MetPanel | 20301 | 1.56 m wide, 3 m tall | 5 | yes |
| CrateDoor | 20302 | 2.9 m wide, 1.56 m tall | 5 | yes |
| InsulPanel | 19371 | 3.2 m wide, 3.5 m tall | 7 | none |

Only the CorPanel row has been placed and checked this way. The others' sizes come from their COL bounds; check
one in game before relying on which way it spans.

- `z` = floor + `zOffset` (CorPanel 1.21428). Check the top clears the ceiling (ray up).
- Facing: `defences.isBehind` (`building/shared/logic/defences.lua`) lets the owner crowbar it down only from its
  back. Heading 0 faces +y, 90 faces -x. Face the front **away from the base**: wall on the base's north side
  -> rz 0, wall across a gallery with the base to the east -> rz 90.
- Stand it 0.1 to 0.15 m off a wall so a closed door leaf clears it; a span across a gallery reaches from the wall
  to past the rail's outer face, so nobody steps round it on the rail.
- Types with a `pivot` (re-pivoted doors) store the hinge, not the middle: compute the row with `defences.build`.
- Never overlap a gate's swing (motor ShipDoors etc.) or another panel.

## 4. Place them

Through the item manager, never a raw INSERT (it logs `item.created` and refreshes every view):

```sh
pwsh server-config/rcon.ps1 -Prod lua 'return tostring(exports.items:staffCreateItems(nil, {
  {u="CorPanel", n=1, hp=6, k="world", x=..., y=..., z=..., rz=..., i=0, dim=0,
   d={defence={active=true, pose="vertical", rx=0, ry=90, owner=<alive char id>}}},
}, "<token>"))'
```

Read the new ids back (`SELECT ... FROM items WHERE type_uname = .. AND created_at > NOW() - INTERVAL 2 MINUTE`).

## 5. Record and tell

- `INSERT INTO staff_actions (actor_name, action, target_name, target_account_id, details) VALUES ('Ops',
  'defence place', '<name>', <account>, '<what, item ids, owner char>')`.
- Message the player in their `accounts.lang`, signed `[System]`, no English copy: what was closed, that the
  panels are theirs and come down from their side. Offline: tell the user to send it when they join.

## 6. Verify

- The rows: active, vertical, the right owner and hp.
- Ariane shots of the placed rows (same x, y, z, rx, ry, rz): each opening covered, gates clear.
- In game when a player is there, from the public side: try each sealed route (open the room door, walk the gallery). From inside: the
  crowbar works on the panel's back. Gates still swing.
- `game_log` has `item.created` (source staff) for the ids.

Out of scope, ask the user: moving a base, rebuilding a shell to drop a door, sealing more than the change opened.

## Worked example: KaijaLV at the Redsands East motel (2026-12-11)

tamomotel1 (7596) at 2082.711, 2171.602, 14.273, rz 0 got 61 rooms and courtyard stairs (aced5a50). Kaija's base is
the north block's first-floor courtyard gallery (floor z 12.625): keypad ShipDoor gates at its east end, CrateDoors
on the rail. The 9 north rooms each had a street-side door and a courtyard door into his gallery, and the gallery
was open to the west gallery that a new stair reaches.

- Doorways, at y 2189.82 (wall 2189.89), z 13.839, rz 0: CorPanels at x 2066.87, 2074.16, 2082.16, 2090.16,
  2094.87 (ids 356691-356695).
- West end: CorPanel at 2068.6, 2188.75, z 13.839, rz 90 (rail inner face 2187.86, rail top ~14.0, ceiling 15.25)
  (id 358456). All owner char 146.
- Checked in Ariane on prod's tamomotel1 (dff + txd scp'd from nasa into a scratch game folder): from inside a
  north room and from the street side through two rooms, each courtyard doorway is filled by its panel; the five sit flush on the wall over the first-floor door positions with the gallery still
  walkable, and the west one fills the gallery from the wall to the rail, floor to ceiling.
