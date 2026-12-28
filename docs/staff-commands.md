# Staff commands (resource `staff`, Milestone M7)

Levels come from `accounts.admin_level` (set with `/setadmin`, or by hand: `UPDATE accounts SET admin_level = 4 WHERE
name = 'You'`; the player relogs or a level-4 staff runs `/setadmin`). The server console counts as level 5 for every
command that does not need a connected player. Every action writes a row to `staff_actions` (actor, action, target,
details); bans and warnings write theirs inside the `staff_ban` / `staff_warn` procedures.

| Level | Upstream name | Commands |
| --- | --- | --- |
| 1 | Game Master | `/a`, `/mute`, `/unmute`, `/warn`, `/kick`, `/idlekick`, `/announce` (upstream `/msg`), `/tell <player> <message>` (port-only, partial names), `/clearchat`, `/aliases`, `/serial`, `/history`, `/reports`, `/acmds`, `/item <id>`, `/items [player]`, `/itemfind <type> [where]`, `/itemhist <id\|player\|c:ID>`, `/itemstats [type]` (port-only, read-only item lookups, see Item manager below) |
| 2 | Moderator | `/duty`, `/goto`, `/get`, `/gotopos`, `/tp`, `/takeback`, `/freeze`, `/unfreeze`, `/ban`, `/unban`, `/banlist`, `/banned`, `/spec`, `/free`, `/nametags`, `/profile`, `/setmotd`, `/deletereports`, `/field`, `/gender`, `/replay` |
| 3 | Administrator | `/di <radius>` (port-only: delete loose world items around you; needs duty below Developer, writes a `delete_items` row in `staff_actions`), `/additem [item] [options]` (alias `/spawnitem`, port-only: create items, alone it opens the Items window; moved here from `dev`, needs duty below Lead, see Item manager below), `/kit <name\|list>` (give or list a kit), `/itemgoto <id>`, `/itemdel <id> [all]`, `/itemhp <id> <hp>` and `/itemmove <id> <dest>` (port-only: go to, delete, set the condition of or move one item; each needs duty below Lead), `/whitelist`, `/ip`, `/setactive`, `/resetpassword`, `/adminlist`, `/heal [player]` (port-only: full hp, bleeding stopped, every wound and the wound infection removed, a knockout ended), `/hunger <0-100> [player]` and `/thirst <0-100> [player]` (port-only: set the food or thirst bar, 100 is full; lowering it on an on-duty player is refused), `/delveh [vehicle id]` (alias `/dv`, port-only: delete a vehicle and its trunk by id, the one you sit in or the nearest within 10 m; the only way a sunk vehicle goes), `/veh` alone (alias `/vehicle`: the vehicle manager window, see below), `/veh <name|model>` (spawn a vehicle in front of you, or in front of the player you spectate) and `/veh <get|goto|enter|owner|delete|respawn|reset|lock|unlock|removekey|destroy> [vehicle id]` (upstream `/vehicle`; the vehicle by id, the one you sit in or the nearest within 10 m; every action but `owner` and `history` needs duty below Lead (spawning does not); `owner` shows the vehicle's state, `reset` is `respawn`, and respawn refuses while an off-duty player stands by it), plus the port's own `/veh <history|unlockall|eject|flip|repair|refuel|engine|freeze|starter|trunk|glovebox> [vehicle id]`, `/veh <health|fuel> <n> [vehicle id]`, `/veh battery <charge|flat> [vehicle id]` and `/veh colour <a> <b> [vehicle id]` (`/veh help` lists them) |
| 4 | Lead | `/players`, `/setadmin`, `/restart`, `/sc [type]` (supply crate here), `/wc` (weapons cache here), `/toxic` (where the toxic cloud is), `/toxic here` (form one over you), `/toxic cross [site]` (send one across the map, or over a named offshore site), `/toxic sites` (list the offshore sites), `/toxic stop` (end it), `/wind [heading strength [minutes] | auto]` (show the wind; pin it, heading 0-360 it blows towards, strength 0-1.5, 30 minutes unless given; `auto` lets it drift again), `/kit save <name> <items>`, `/kit snap <name> [player]` and `/kit del <name>` (write kits; the item commands above also lift their limits at this level, see Item manager) |
| 5 | Developer | everything above, `/setskill <skill> <0-1> [player]`, `/knockout <ms> [player]` (0 wakes up); the debug toggles live in the `dev` resource (`/sethp`, `/setfood`, `/setbleed`, `/weather` (a window: weather, who, for how long), `/spawnveh`, `/rr`, `/move`, `/fly`) |
| 0 | Player | `/report [name|near|killer] [reason]`, `/bug [description]` (the bug window; level 1+ get its Triage tab, and `/bug <id> <status> [duplicate of]`, `/bug <id> translate`) |

Durations (`/mute`, `/ban`): a bare number is seconds; `10m`, `2h`, `3d`, `2w`, `1mo` and the full words work;
`forever`, `perm`, `0` or `-1` mean no expiry. Player arguments accept a unique prefix or substring of the name
(case-insensitive); exact names win. The word `me` (any case) is accepted as a player argument and means the caller; commands that refuse self-targeting still refuse it.

## Staff panel and dialogs (CEGUI)

Every staff command can also be run from the **staff panel**: `P` (the `staffpanel` command bind, rebindable in
MTA's settings) or `/staffpanel` opens a CEGUI window listing the commands the player's level allows, with a form
built from each command's usage line (`client/panel.lua`): `<...>` is a text field, a bare `a|b|c` is a drop-down,
`<player...>` is a text field with a picker of the players online, `[...]` is optional. **Run** sends the line
through `staffCommandIssued`, which applies the same level gate as chat (`dispatch` in `server/main.lua`), so the
panel adds no permissions; the replies arrive in the chat box and are echoed in the panel's output box. The list,
message and input dialogs the commands open (`/banlist`, `/reports`, `/ban <name>`, `/report`, …) are
CEGUI windows too (`client/dialogs.lua`): a grid list with two buttons, a row's actions in the same window, Enter
and Escape for the two buttons. Players (level 0) get nothing from the key, as they get nothing from `/acmds`.

`/acmds` has its own window (`client/commands.lua`): the commands of the player's level grouped under a section
row per level, usage and description in columns, and a filter box that matches name, usage and description.
Double-clicking a command (or **Open in panel**) opens the staff panel on that command's form.

## Commands in the chat

The web chat (resource `chat`) autocompletes slash commands and lays out each one's parameters from its usage line.
It offers a player only what they can use right now: `exports.staff:getChatCommands(player)` returns, in registration
order, every staff command their level reaches (level 0 ones such as `/report` and `/bug` included; no account means
level 0) as `{ name, aliases, usage, help }`. A command whose main use needs duty carries `duty = { exemptFrom = n }`
in its registration (`/goto`, `/get`, `/takeback`, `/gotopos`, `/tp`, `/di` and `/esp` from level 5, the
`/itemgoto`, `/itemdel`, `/itemhp`, `/itemmove` item actions from level 4, `/spawncheck` with no exemption) and is left
out off duty below that level. The mark only informs the list; each handler keeps its own duty check, and a command
where only some forms need duty (`/spec`, `/veh`, `/additem`, `/kit`, `/replay`) is not marked. The server-local event
`staffAccessChanged` (source = the player) tells chat to ask again: on duty, off duty (also the restart handoff's
restore and `/setadmin` taking a member off duty) and `/setadmin` changing an online player's level.

Typed commands no longer pass through MTA's console path: chat sends every name for which
`exports.staff:hasCommand(name)` is true to `exports.staff:runCommand(player, name, argsText)`, which runs the same
`dispatch` as everything else (level gate with `CMDERROR4`, player-only and database checks). `/clearchat` clears
MTA's chat box and raises the server-local `chatClearRequested` on root, which chat handles to clear its clients'
boxes.

## Vehicle manager (`/veh`)

`/veh` with no arguments opens a CEGUI window (`client/vehicles.lua`, server half in `server/vehicles.lua`) that
replaces typing upstream's `/vehicle` subcommands. Level 3 like the command; the server checks level and duty on
every request, the window itself grants nothing. It asks for the fleet again every 5 s while open, and the answer to
each action shows on its status line as well as in chat.

- **Fleet**: every world vehicle (id, type, health, fuel, lock, driver, distance, flags), filtered by text, category
  and state (occupied, locked, wrecked, sunk, off its spawn point, spawned by staff, never used, flat battery, out
  of fuel) and sorted by distance, id, type, health or fuel. It opens with the vehicle you sit in or the nearest
  one selected. The selected vehicle's details: health, fuel, lock, whether a key or keypad is fitted (never the
  codes), engine, battery and starter motor, body damage, armour, tow bar, colours, trunk and glovebox item counts,
  spawn point, created and last used, position, and the last 30 enter/exit events (`vehicle_events`), which is the
  port's answer to upstream's `owner`.
- Buttons, each a `/veh` subcommand: go to, bring, enter (first free seat or a chosen one), eject all, flip upright,
  to spawn point, spectate driver (`/spec`), lock, unlock, remove key, remove locks (key, chain and keypad), engine
  on/off, freeze/release, repair fully (not a wreck), fill tank, charge or flatten battery, new starter, mark on map
  (a blip that stays after the window closes), set health, set fuel, paint (two palette ids), history, open trunk
  (from within 12 m), open glovebox (from a seat of that vehicle), set on fire and delete. Several rows can be
  selected (Ctrl or Shift): every action but go to, bring, enter, spectate, engine, history, trunk and glovebox
  then runs on all of them (at most 60) and is logged once with the count. Set on fire and delete ask first.
- **Spawn**: every vehicle type (name, type name, model, category, size, tank, trunk) with a filter, and options for
  fuel (% of the tank), health, colours, locked, how many (1 to 5, in a row to the right) and "put me in the driver
  seat". Same rules as `/veh <name|model>`: 5 m in front of you, not in interiors, no spawn point.
- **World**: the fleet's counts (against the cap, by state, by category), mark the Fleet list on the map, fill to
  cap (Lead), delete all wrecks, delete all sunk vehicles (occupied ones are left), and respawn the whole fleet
  (Developer, typed confirmation). Each asks first and needs duty below Lead.

Every action logs `staff.actionTaken` and a `staff_actions` row as `veh <sub>`; repairs, battery charges, starter
renewals and lock removals also log their own `vehicle.*` event in the `vehicles` resource.

## Item manager (`/additem`, `/item*`, `/kit`)

`/additem` with no arguments (also `/spawnitem`; `/items`, `/itemstats` and `/kit` alone open its Inspector, Economy
and Kits tabs, `/itemhist <key>` History) opens the Items window (`client/items.lua`, `items_inspect.lua`, `items_more.lua`; server halves `server/items.lua`,
`items_inspect.lua`, `kits.lua`). It is the item counterpart of the vehicle manager: the server checks level and duty
on every request and the window grants nothing; the answer to each action shows on its status line and in chat.
Reading is level 1; creating, changing, moving and deleting need level 3 **and duty** (Lead and above are exempt, as in
`/veh`). `/additem` used to live in the `dev` resource (level 5, setting `*dev.item_spawners`); that setting and its
exceptions are gone, the command is `staff`'s and the same levels apply to everyone.

- **Types** (spawn form): every item type with a spec sheet (where it drops, what makes and uses it, live counts), a
  filter, and the options below as fields: how many, condition, contents fields, Full / Empty presets, random loot
  data, the destination and a recipient. **Spawn** runs it, **Copy command** gives the same thing as an `/additem` line.
- **Inspector** (level 1 reads): look items up by id, player, `c:ID` (container), `v:ID` (vehicle), `t:Type` or `near`
  (30 m), list them in a grid (200 rows, 60 selected at most), and read one item's details, contents and where it is
  (in a hand, worn, in a bag, box, vehicle or supply crate, or on the ground). Actions, on one or several rows:
  set hp, change contents fields, raw data (level 5, asks first), move (my feet, my hands, my inventory, a container
  id, a player's inventory), delete (optionally with what is in it), go to the item (or to the player, vehicle or box
  holding it) and open its container. What a character holds only changes if you outrank that character's account;
  those rows are left alone and counted in the answer.
- **History** (level 1): an item's, a player's character's or a container's timeline, merged from the versioned `items`
  table (`FOR SYSTEM_TIME ALL`, 14 days, pruned by `ev_item_history`) and the `game_log` lines that mention it.
- **Kits**: named lists of items in the `staff_item_kits` table (at most 40 items, 24-character names). Level 3 lists
  and gives one (`/kit <name> [@player >dest x2]`); level 4 saves one from an `/additem` expression
  (`/kit save <name> <items + items>`), from a player's loadout (`/kit snap <name> [player]`) or deletes it. A kit
  that holds an explosive or a loot-limited type has `min_level` 4, else 3.
- **Economy** (level 1): every item type counted by place (world, loot, inventory, bag, box, vehicle, supply, carried)
  against its server loot limit, with a compare-with-24-h-ago box and an over-limit filter. `/itemstats <type>` prints
  one type's counts in chat.

**The `/additem` line.** Words are the item name (or a numeric id), then tokens; segments are joined by a lone `+`
(at most 8). A name that matches several types opens a chooser list (best first) instead of guessing; a name that
matches none names the three nearest. Closing the list cancels the command.

| Token | Meaning |
| --- | --- |
| `x5` | quantity of this segment |
| `hp:3`, `hp:50%` | condition, in points or per cent of the type's maximum (kept between 1 and the maximum) |
| `key=value` | a contents field of the type (e.g. a liquid and an amount), checked against the type; `=full` / `=empty` presets |
| `?`, `?<loot table>` | random contents the way loot rolls them (the named table, or the staff default) |
| `despawn:30m` | the world item despawns after that long (`30s`, `30m`, `2h`, `1d`; world only, 30 days at most) |
| `data:{json}` | raw data (level 5, 1024 bytes at most, JSON object or array) |
| `!kit` | a kit instead of an item name |
| `@name`, `@me`, `@spec` | recipient: a player (partial name, must be unique), yourself, or the player you spectate |
| `>world` (default), `>hands`, `>inv`, `>bag`, `>open`, `>trunk[:id]`, `>glove[:id]`, `>c:ID` | destination: the ground in front of the recipient, a hand, the inventory, the worn bag, the side container you have open, a vehicle's trunk or glovebox (the one you stand at, or by id), a container by id |

The old form (`/additem <item> <dDiIfFsSbB specifiers> <values>`) still works as in `dev`.

- **Spectating**: with no recipient given, items (and `/veh <name>` spawns) go to the player you watch, never to your
  parked body; `@me` still means you and `@spec` fails when you are not spectating.
- **Limits** (per command): level 3 10 items, level 4 50, level 5 200; at most 30 world items, one item in the hands;
  below level 5 at most 300 items a minute. More than 25 items asks for a confirmation first. A command that creates
  fewer than asked says how many and why it stopped.
- **Level 4 for** explosive types and types with a server loot limit (`catalog.restricted`); `data:` needs level 5.
- **Refused as live state** (`LIVE_STATE`, `items/server/staff.lua`): things another resource keeps in memory cannot be
  changed under it. An explosive cannot be created `armed`, have its data edited or move out of the world (or armed);
  a running Generator, a plugged Extension Cord, a lit Flood Light, a cooking machine, a Snack Machine, a Plot Pole
  (world to world), an item riding in a walk-in trailer's cargo and a built defence (it moves within the world only)
  cannot be moved; a cooking machine and a Snack Machine cannot have their data edited. Deleting is always allowed.
- **Confirmations**: deleting several items, or an item with its contents, asks for `DELETE` to be typed; one item is a
  yes/no box. Raw data asks first.
- **Logging**: every action writes a `staff_actions` row (`item_spawn`, `kit_give`, `item_edit`, `item_move`, `item_delete`,
  `item_goto`, `item_open`) and a `staff.actionTaken` event in `game_log` carrying the item id; a refusal logs only the
  `game_log` event, with `ok = false` and its code. Below level 5 a spawn posts a line to the staff Discord channel as
  `/additem` did.
- Chat shortcuts: `/item <id>` prints one item and opens the Inspector, `/items [player]` the Inspector on what a
  player holds, `/itemfind <type> [where]` lists a type (200 at most; where = world, loot, inv, bag, box, veh, supply,
  carried), `/itemhist <id|player|c:ID>` opens History, `/itemstats [type]` Economy.

## Bug tracker (`/bug`)

One window for everybody (`staff/client/bugs.lua`); the server sends the Triage tab's data to level 1+ only and checks
the level again on every action.

- **Report**: kind of bug (item, vehicle, world, combat, building, interface, crash, other) with a hint per kind, three
  fields (what happened, 20 to 600 characters; expected; steps) and the screenshot tick box. The first time (no report
  yet) a short guide is shown first; a report without steps gets one nudge before it is sent. Limits: one a minute,
  five a day (not for level 3+), one message per 5 s.
- **Snapshot** (server-side, `context` JSON): position, interior, dimension, zone, character, alive time, health, the
  vehicle sat in or within 8 m, the held item, ping, client version, FPS and resolution, and the reporter's last
  `client.scriptError` rows. The screenshot is taken when `/bug` is typed (before the window opens) and kept as
  `staff/bugshots/<id>.jpg` only when the report is sent with the box ticked; shots of reports closed for 30 days are
  deleted.
- **Translation**: `chat`'s `translateText` export (the only `fetchRemote` caller) puts every report and player message
  into English (`text_en`, `body_en`), staff replies into the reporter's language (`body_reporter`) and a known issue's
  title into every language. With the translator down the original is shown and Translate retries.
- **My reports**: the reporter's reports with status and the report's own conversation. A staff reply or status change
  shows a tip (also 20 s after the next login while unread), never a chat line. A reply to a closed report reopens it.
- **Known issues**: reports staff gave a title. "This happens to me too" stores that player's snapshot in
  `bug_affected` and raises the count instead of filing a duplicate.
- **Triage** (level 1+): filters and search, the English text (Original flips it), the snapshot, the conversation,
  reply or internal note, canned questions, status (New, Confirmed, More information needed, Being fixed, Fixed please
  retest, Fixed, Will not be fixed, Duplicate of #, Not a bug), Assign to me, Known issue, Go to (on duty),
  Screenshot, Activity (the reporter's `game_log` around the report), Translate. Every action is a `staff_actions`
  row (`bug_status`, `bug_assign`, `bug_known`, `bug_goto`).
- **Discord**: `#staff` gets every new report, status change and reply. A report that reaches Confirmed, Being fixed,
  Fixed please retest or Fixed gets a post in the public `#issues` forum (English description and reporter name only),
  whose title and state follow the report: the thread is open while the report is, archived once it is closed, and
  carries the Needs Testing tag while it waits for a retest (the other tags, Visual, Mechanics and so on, are set by
  hand and kept). The reporter's Discord member, matched by name, is added to the thread. Player and staff replies are
  mirrored into the thread; a message there from an Admin or Moderator becomes a staff reply to the reporter, anyone
  else's an internal note; Needs Testing put on by hand sets Fixed please retest; a post a member opens there becomes
  a report. The 43 posts the forum held on
  2026-12-10 were imported with their conversations (`docs/runbooks/discord-bridge.md`).
- Tables `bug_reports`, `bug_messages`, `bug_affected`; procedures `bug_file`, `bug_message_add`, `bug_status_set`,
  `bug_me_too`. Log kinds `staff.bugReported`, `staff.bugReplied`, `staff.bugJoined`, `staff.bugShotsPruned`.

## Screenshots from Discord (`/screenshot <player>`)

A slash command of the Discord bot, answered only in the staff channel and only to members with the Admin or Moderator
role; the name autocompletes from the players online. The relay asks the game (`staff/server/discordshots.lua`), which
takes a 1280x720 picture and leaves it in `staff/discordshots/` for a minute, where the relay reads it. It shows the
game and its HUD, without the chat box or anything drawn over MTA's own windows. A player who has the game minimised or
screenshots turned off in MTA's settings gives a message instead. Every request for an online player is a
`staff_actions` row (`discord_screenshot`, the Discord username as actor, the Discord id and the outcome in the
details). Discord members are not linked to accounts, so staff levels are not compared: staff can capture staff.

## Rules carried over from upstream

- A staff member may act only on players of a **lower** level, or on themselves (`level1.pwn` "return 3").
- `/kick` by someone who is not the highest level online becomes a **request** sent to the highest staff online.
- `staff.max_warnings` (5) warnings = a `staff.warn_ban_hours` (24 h) ban; the counter restarts afterwards.
- `/takeback [player]` undoes your last `/goto`, `/get` or `/gotopos` (or the last one for that player), up to 20 kept per staff member until they leave.
  A pilot teleported out of an aircraft in flight (on foot, or seated elsewhere) leaves it frozen in the air
  (`vehicle.airHeld` in `game_log`) instead of letting it fall; `/takeback` seats them in the driver seat again, the
  engine comes back on and the aircraft is released 10 s later (`vehicles/server/airhold.lua`).
- `/get` while you are in the air (flying on duty, a helicopter) puts the player, or the car they drive when it goes
  along, on the ground (or water) under you instead of dropping them from your height (port addition; main world only,
  needs the server's collision world).
- `/goto`, `/get`, `/gotopos`, `/tp`, `/spec` need **duty** unless the actor is level 5. `/bring` is an alias of `/get`
  (port addition).
- `/tp` (port addition) goes to named places: `/tp` alone opens a list with a search box, `/tp <name>` matches a place by
  exact name, prefix or substring (an ambiguous or unknown name opens the list with the text in the search box),
  `/tp <x> <y> <z>` is `/gotopos`. Places come from three sources: landmarks (`staff/shared/data/places.lua`, edited by
  hand), game spots read from other resources (power sites, puzzle fixtures, ladder bases, zipline starts) and places
  staff saved with `/tp save <name>` (where you stand, shared by every staff member, table `staff_places`). `/tp del
  <name>` (or Delete in the list) removes a saved place: its creator, or level 4 and above. Every jump is kept for
  `/takeback` and logged as `tp`, `tpsave` or `tpdel` in `staff_actions`.
- Bans record name, IP **and serial** (upstream had no serial field; ADR 0007). `auth` refuses a joining player whose
  name, IP or serial matches an active ban, prints the date / reason / unban lines and kicks after one second.
  Timed bans expire through the `ev_expire_bans` scheduler event and are also filtered by expiry in every query.
- Whitelist (`/whitelist on|off`, setting `server.whitelist`): when on, a logged-in account that is not in the
  `whitelist` table and has level 0 is kicked after the login succeeds. Staff accounts always pass.
- Whitelist auto mode (`/whitelist auto` toggles it, setting `server.whitelist_auto`, upstream `wl_Auto`): `auth`
  turns the whitelist off while a level 2+ account is logged in and on again when the last one leaves; those flips
  are not written back to `server.whitelist`, so a restart recomputes them. Upstream's countdown kick for players
  already on when the whitelist turns on is not ported.
- Auto-login (setting `player.auto_ip_login`, off by default, upstream `player/auto-ip-login`): an account whose last
  login came from the same IP **and** serial skips the password dialog. Upstream matched the IP alone.
- Mutes cancel `onPlayerChat` and persist on the account (`accounts.muted`, `mute_until`), so a relog does not
  lift them.
- `/duty` swaps to the upstream duty skin (217 male / 211 female), turns name tags on and sets element data
  `staff.duty`; `weapons` ignores player hits on a victim or from an attacker with that flag. `items` gives no GTA
  weapon for the held item while the flag is on (the item stays in hand and is armed again when duty ends), and the
  staff client swallows the fire keys on foot, so staff on duty neither shoot nor punch. The same client holds a clear sky (`dutyWeatherChanged`, which also carries the duty flag and the world clock) and the clock at 12:00 while on duty and not spectating; going off duty sets the world clock back at once. `character` fills hp to 100 and stops the
  bleeding for the whole duty, keeps the character's own hp and bleed (what every save writes meanwhile, so a quit on
  duty heals nothing) and puts them back when duty ends.
- Level 4 and above, on duty or not, get a chat line when any player leaves (`Name has left (Quit)`, or the kick/ban
  reason): the port's counterpart of the join line everyone sees.
- `/spec` parks the watcher frozen, invisible and without collisions where they stood, follows the target's
  dimension and interior, and the arrow keys cycle through players; `/free` or `/spec off` returns them. While
  spectating, local chat, `/me` and the local part of voice reach the watched player only (`exports.staff:getSpectateTarget`).
- `/replay <player|#charId> <from> [<to>|<length>]` rebuilds what one player did in a time range, for the viewer
  only (resource `replay`, design `docs/superpowers/specs/2026-11-23-replay-design.md`). Times are `2026-11-18 19:15`,
  `19:15` (today), `-2h` (ago) or a length like `30m`. The viewer's live world items, vehicles and players are hidden on
  their screen only, and the items, defences and containers are rebuilt as they stood at each second from the `items`
  history (14 days); the player plays as a ghost from the 5 Hz recorder (`replay_chunk`, 14 days) or, before it existed
  or where it has a gap, from the 2 s `character_track` trail (marked sparse). Other characters near the trail play as
  grey ghosts. Events come from `game_log` (and, before it began, from `replay_event`) through `replay_log_events`.
  A CEGUI window holds play/pause, speed, cameras, skip-idle, go-to-time and the event list; the timeline bar under it
  scrubs. A second window, at the right, lists what the followed character carried at that moment (hands, holster,
  worn gear, bag and pockets, with what was inside a worn bag or held box, and each gun's magazine + reserve or a
  stack's count), rebuilt from the `items` history by `replay_carried`. Over the scene: the keys the followed
  character pressed (moving, sprint, jump, crouch, fire, aim, interact, inventory, reload, vehicle controls, ...) as
  labels above the timeline, the HUD key prompts they saw at the top right, and the window they had open (an item
  list, a dialog, the keypad) in a box at the centre, as they saw it in their language; recorded from 2026-12-11 on,
  nothing while they typed (chat, a dialog's text box, keypad digits are never kept). Keys: Space, `[` `]`, arrows (Shift 10 s), PgUp/PgDn events, C camera, Tab cursor. `/replay stop` ends it and
  puts the viewer back; `/replay list <player>` shows the recorded ranges. A staff account above the viewer's level
  is never sent; passcodes and keypad codes are stripped.
- `/replay show <player> <from> [<to>|<length>]` (same level, duty and time syntax) plays an online player a replay
  of **their own current character** (to show them a mistake), in their language; `/replay show <player> stop` ends
  it, and the player ends it themselves with Backspace or Stop. A player view shows nothing of anyone else: no other
  characters, no rebuilt world items, only the subject's own events (no staff lines, no one else's chat), no free
  camera (follow/top/side stay on the subject) and no subject switch. Meanwhile the player's character and the vehicle
  they sit in (driving or as a passenger) are held: frozen, damage-proof, see-through to everyone and colliding with
  no one (`replay.shield` element data), nobody can enter, jack or work on the vehicle (every `vehicles` request on it
  is dropped) or give to, cuff, disarm or treat the player; a ground vehicle's engine is off, an aircraft in the air
  is held where it is with its engine running and no fuel burns. When it ends they keep that protection, unfrozen,
  for `*replay.grace_s` seconds (15; an aircraft gets the restart handoff's 10 s rotor spin-up first, then its speed
  back), so they can get away from anyone waiting; firing, hitting anyone or getting into a vehicle ends it early.
  A quit ends everything at once (an aircraft in the air goes into the `/goto` air hold until a pilot is back).
  Logged as `replay_show` / `replay_show_stop` in `staff_actions` and `replay.*` kinds in `game_log`.
- `/field add <name> <x1 y1 x2 y2 x3 y3 x4 y4 minZ maxZ>` draws a detection field (upstream `detfield*.pwn`): the
  `anticheat` resource logs each player's entry once (`anticheat_field_logs`, server log) and never punishes;
  `/field list`, `/field log <name>` (last 10 entries) and `/field remove <name>`. Adds and removes are
  `field_add` / `field_remove` rows in `staff_actions`. See `docs/anticheat.md` for what the fields are for.

## Intentional deviations

| Upstream | Port | Why |
| --- | --- | --- |
| `/ban [name]` bans the name as "Pending", then two input dialogs (reason, duration) | `/ban <name>` freezes an online target, opens the same two dialogs and bans once both are answered (Cancel, or the staff member leaving, unfreezes them); `/ban <name> <duration> <reason>` skips them | the target is stopped at once but Cancel leaves no half-made permanent ban behind; IP and serial are taken when the command is typed, so a target who quits meanwhile is still banned; durations take the port's units (`30m`, `3 days`, `forever`) |
| `/report` menu with 4 modes and an input dialog | the same dialog chain, plus `/report <name\|near\|killer> [reason]` to skip the menu | port addition; `near` = closest player within 100 m not on duty, `killer` = the last player who killed you (upstream fell back to the last player who hit you) |
| `/bug` opens an input dialog for one 128-character line; `/issues` lists every report to everybody and staff can only delete | `/bug` is a tracker (see Bug tracker below): guided form, snapshot, screenshot, translation, a conversation per report, statuses, known issues, the Discord forum. `/issues` is gone (its list is the Known issues tab) and nothing is deleted | a one-line report without context could rarely be acted on, and the reporter never heard back |
| Duty logs the character out of the world (`Logout`) | character stays loaded, duty = damage immunity + skin + tags | `character` has no suspend/resume export yet; follow-up when that resource is reworked |
| `/country`, `/allcountry` (GeoIP) | not ported | no GeoIP service; `/ip` shows IP and serial |
| `/delete` (drop account) | not ported; `/setactive <name> 0` blocks the login instead | accounts are system-versioned; deletion is a DBA job |
| `/setpinglimit`, `/dbl`, `/gmx`, `/loadfs`, `/reloadfs`, `/unloadfs`, `/hud`, `/gamename`, `/hostname`, `/mapname` | not ported | SA-MP server internals; MTA has `mtaserver.conf`, `/restart <resource>` covers the resource case |
| `/aliases [i/p/h/a]` (same IP, password, gpci hash, all) | `/aliases <name> [i\|s]`: every name seen in `connection_log` with the same IP **or** serial by default, `i` = IP only, `s` = serial only (`h` accepted as `s`, `a` = both); the mode is logged in `staff_actions.details` | SA-MP's `gpci` becomes MTA's `getPlayerSerial` (32 hex chars, per machine, logged on every login and kept as `accounts.last_serial`); the password mode `p` is dropped because bcrypt hashes are salted, so "same password" cannot be looked up |
| Post-login alias check (`CheckForExtraAccounts`): `Aliases: (n) a, b` to staff of the highest alias's level, red warning to level 1+ when one is banned, kick with no staff online | Same on `playerAuthenticated` in `staff` (`moderation.checkAliases`, decision in `logic.aliasReport`): names from `connection_log` with the player's IP **or** serial, six listed, count of all | Matches by IP or serial, not password (salted bcrypt). Upstream only looked for a banned alias with two or more aliases; the port checks any count. This also catches a name banned while offline, whose `bans` row has no IP or serial for the join check |
| Player-list gpci views (accounts by hash, hashes by name) | `/serial <serial>` (level 1) lists the names seen with a raw serial in `connection_log`, hiding accounts that outrank the caller; `/history <name> [n]` lists a name's serials and IPs per login | the serial replaces the gpci hash; both lookups are logged in `staff_actions` |
| Reports listed with red (banned) / yellow (unread) rows | `[banned]` / `[new]` markers | the dx list draws no colour codes |
| Mutes end on disconnect | mutes persist on the account | upstream's own comment says they should save; the file-based save never did |
| Detection fields: a dialog editor (`/detfield`) with drawing, renaming, per-entry deletion and per-field player exceptions | `/field add\|list\|log\|remove` (level 2, logged, a form in the staff panel), no exceptions | the panel's form replaces the editor; fields only log, so an exception would only save a staff member a log line; decision recorded in `docs/anticheat.md` |

## Where things are

- `resources/[scavengesurvive]/staff/shared/logic/staff.lua`: levels, registry, durations, lookup, list rows
  (busted: `tests/lua/spec/staff_logic_spec.lua`).
- `client/panel.lua` (the CEGUI staff panel, `P`), `client/dialogs.lua` (the CEGUI list and input dialogs),
  `client/main.lua` (cursor and input mode, spectate banner, name tags).
- `server/main.lua`: level gate, action log, mutes, MOTD, list-dialog plumbing; `server/moderation.lua`,
  `bans.lua`, `reports.lua`, `bugs.lua` (the bug tracker, with `shared/logic/bugs.lua` and `client/bugs.lua`), `duty.lua`, `fields.lua`: the commands (`fields.lua` writes `anticheat_fields` and
  calls `exports.anticheat:refreshFields()`; the sweep itself is `anticheat/server/fields.lua`).
- `resources/[scavengesurvive]/auth/shared/logic/access.lua`: ban query and whitelist decision (busted:
  `tests/lua/spec/auth_access_spec.lua`); `auth/server/main.lua` applies them on join and login.
- `sql/schema.sql` (`bans`, `whitelist`, `reports`, `bug_reports`, `staff_actions`, `accounts.warnings/muted/mute_until`), procedures `staff_ban`, `staff_unban`, `staff_warn` and event `ev_expire_bans` in `sql/schema.sql`
  (pytest: `tests/sql/test_staff.py`).
- ACL: `function.kickPlayer`, `function.restartResource` and `function.takePlayerScreenShot` (the bug report's screenshot) on the `ScavengeSurvive` ACL (`server-config/run-local.ps1`).

## Names MTA owns: `/kick`, `/ban`, `/mute`, `/unmute`, `/restart`

These five are MTA server console commands too, or names the stock Default ACL denies to every player as
`command.<name>`. A player typing one reaches the server's hardcoded handler first (gated by that right, "ACL:
Access denied" otherwise) and a script handler never runs. So `staff/client/main.lua` registers them client-side
and forwards the arguments through `staffCommandIssued`; the server dispatches to the same registry entry after
the level gate, and cancels `onPlayerCommand` for those names so MTA neither runs its own kick/ban nor prints
the denial. The set is `logic.CHAT_BRIDGED` (`shared/logic/staff.lua`); a new command with one of MTA's
names goes there. `executeCommandHandler` applies the same ACL check, so `rcon.ps1 cmd <player> kick …` falls
back to `exports.staff:runCommand(player, name, args)` (live run: `docs/reviews/2026-10-23-m7-live.md`). The web
chat sends them (and every other staff command) to that export directly, so none of this applies to what is typed
there; the client-side forwarding and the `onPlayerCommand` cancel remain for the F8 console.
