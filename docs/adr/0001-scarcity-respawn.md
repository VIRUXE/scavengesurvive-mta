# ADR 0001: Scarcity-driven respawn for loot and vehicles

Status: Accepted (2026-10-23, implemented in #67). Supersedes the fixed 30-minute loot re-roll and the one-shot
vehicle roll.

## Context

Upstream re-rolled every loot point and every loot vehicle at each gamemode start and restarted the server every
5 hours (`max-uptime 18000`), so resources refreshed per cycle and were finite inside it. This port keeps the world
in MariaDB across restarts, so that reset never happens. Today loot points re-roll whenever they are empty and 30
minutes have passed (unlimited resources over time), and vehicles are rolled once and only ever disappear
(`vehicles` resource, 416d4f8): the map drifts toward empty. Both contradict a survival economy, where resources
must come back, but slowly, and never beyond what the world can carry.

## Decision

One mechanism for loot items and vehicles: a carrying capacity per category with refill proportional to the
deficit, per-point cooldowns, and placement away from players.

1. **Cap (carrying capacity).** `cap = initial_roll × cap_multiplier` (vehicles default 3.0, so the fleet target is
   three times the first roll; loot default 0.15). Vehicles: the size
   of the first roll over the 2,017 points (about 80, cap about 240). Loot: per zone, the item count the seed produced on its
   first roll. Everything alive counts: world items, items in containers, items players carry, vehicles players
   parked. Hoarding reduces what respawns for everyone.
2. **Refill proportional to the deficit, with a floor.** Every `refill_interval` (5 min): `deficit = cap − alive`;
   `spawns = floor(max(deficit × refill_rate, cap × refill_floor) × interval / 1 h)` with `refill_rate` default 0.10
   (10 % of the deficit per hour, exponential approach, half-life about 7 h) and `refill_floor` default 0.02 (a
   trickle of 2 % of the cap per hour that spawns even when hoarding keeps the deficit small, so a newcomer finds
   something within the hour). The accumulated fractional remainder carries over so small deficits still refill.
   Never above the cap, floor included.
3. **Cooldown on empty, with jitter.** When a point's spawn is consumed (last item picked up, vehicle destroyed or
   driven more than `leave_radius` from its point), the point gets `next_roll_at = now + cooldown × (1 ± jitter)`:
   vehicles 6 h ± 33 %, loot 60 min ± 50 %.
4. **Placement away from players.** A refill picks a random cooled point of the category (and zone, for loot) with
   no player within `min_player_distance` (150 m). Loot keeps lazy materialisation (points roll only inside the
   400 m box around players) but inside that box the 150 m exclusion holds.
5. **Decay frees budget.** World items despawn after `loot.despawn_minutes` (120). Vehicles untouched for
   `vehicles.abandon_days` (3) are removed; wrecks are removed 30 s after exploding (as now). Destroyed, eaten and
   used-up items free their slot immediately.
6. **State in the DB, numbers in settings.** `loot_spawn_state.next_roll_at` already exists; add
   `vehicle_spawn_state(spawn_id, next_roll_at)` and a `world_budget(category, zone, cap, remainder)` row per
   category/zone written on the first roll. Settings: `loot.cap_multiplier`, `loot.refill_rate`, `loot.refill_floor`, `loot.count_carried`, `loot.cooldown_minutes`,
   `loot.cooldown_jitter`, `vehicles.cap_multiplier`, `vehicles.refill_rate`, `vehicles.refill_floor`, `vehicles.cooldown_hours`,
   `vehicles.cooldown_jitter`, `vehicles.abandon_days`, `world.min_player_distance`, `world.refill_interval_s`.

## Consequences

- Resources are finite at any moment and come back only as others are consumed, destroyed or decay; the pace is
  tunable live through settings (lower `cap_multiplier` for a harsher world).
- Restarts no longer matter; there is no need for upstream's 5-hour restart.
- The `loot` roller changes from "re-roll empty points every 30 min" to "spend the budget on cooled points"; the
  `vehicles` resource changes from a one-shot roll to the same refill loop; both need the consumed-point hook.
  `/vehrespawn` stays as the dev reset.
- **Hoarding is deliberate scarcity.** Carried items and parked vehicles count against the cap, so a clan
  stockpile slows respawns for the whole server; the floor keeps the map from looking dead, and a lost base or a
  death returns its stock to the economy through drops and despawn. Counting only world and container items was
  rejected: a pickup would free its slot and resources would become unlimited again, only delayed.
  `loot.count_carried` (default on) exists for a server owner who wants the softer rule. The carried count is one
  aggregate query per zone per interval (`items` joined to `characters` positions).
- Risk: with a low refill rate a looted-out hub stays empty for hours by design; the jitter and the random point
  choice spread refills instead of refilling the hub first. Tune `refill_rate` and `cooldown` on the playtest.

## Implementation (2026-10-23, #67)

- **Arithmetic** in `lib/modules/budget.lua` (busted: `tests/lua/spec/lib_budget_spec.lua`): `cap`, `refill`
  (nothing accrues at capacity, the fraction carries in `remainder`, never above the deficit), `cooldown`,
  `clearOfPlayers` and `pickClear`.
- **Schema** (`sql/schema.sql`): `world_budget(category, zone, cap, remainder, allowance)`,
  `vehicle_spawn_state(spawn_id, next_roll_at)`, `vehicles.left_spawn`, `vehicles.last_used_at` and
  `items.loot_zone`. `loot_roll` (and `item_create`, given a loot point) copies the zone of the loot point into
  `items.loot_zone`, and `item_pickup` leaves it alone, so an item keeps counting against its zone wherever it
  goes. `loot.reroll_minutes` is deleted.
- **Vehicles** (`vehicles/server/main.lua`): the first roll writes `world_budget('vehicles','all')` and cools every
  used point. Every `world.refill_interval_s` the tick removes abandoned vehicles (`left_spawn = 1` and unused for
  `vehicles.abandon_days`), computes `budget.refill` against `COUNT(*) FROM vehicles`, and spawns on random cooled
  points with no vehicle still on them and no player within `world.min_player_distance`, with the per-point chance
  forced to 100 (the type's own chance still applies). The minute flush marks `left_spawn` the first time a vehicle
  is more than `vehicles.leave_radius` from its point and cools the point; an explosion cools it too; entering the
  vehicle or opening its trunk stamps `last_used_at` at most every 5 minutes, so a parked stash truck whose trunk is
  visited stays. Removing a vehicle deletes its trunk container and everything in it (the same cascade a wreck has). `/vehrespawn` clears the spawn state and rolls a
  fresh budget. A world rolled before the budget existed gets `cap = vehicles alive` on the first tick.
- **Loot** (`loot/server/main.lua`): a `world_budget('loot', zone)` row per zone with
  `cap = enabled points × loot.items_per_point × loot.cap_multiplier`, `allowance = cap` on creation (the world
  starts full). The tick adds `budget.refill` to the allowance (clamped to the deficit) with
  `alive = COUNT(items WHERE loot_zone = zone)`, carried items included unless `loot.count_carried = 0`.
  `rollNear` rolls a due, empty point only while the zone has allowance and no player is within
  `world.min_player_distance`; the roll spends its item count and sets `next_roll_at` to now plus
  `loot.cooldown_minutes ± loot.cooldown_jitter`. The `lootAllowances` export reports the cached allowance per zone.
  Since #78 a `rollNear` batch is one `CALL loot_roll(rolls_json, loot.despawn_minutes)`: Lua picks the items and
  trims each roll to the cached allowance, and the procedure, in one transaction, inserts every item (bags and
  safeboxes get their container, the `items` trigger the `world_items_pos` row), spends each zone's allowance by
  the items it created and sets each point's `next_roll_at`. Before, every spawn cost one `item_create` per item
  plus a budget and a cooldown `UPDATE`.
- **Deviations from the decision above.** The loot cap is `points × items_per_point` rather than the count of the
  first roll, so it is deterministic and a settings change applies on the next start. The loot cooldown runs from
  the roll, not from the last pickup (a point rolls again when it is empty and the cooldown has passed). Supply
  drops, weapon caches, crafted and staff-given items have no `loot_zone` and never count.
- **Live check:** smoke step 28 in `docs/mvp-smoke-checklist.md`; settings in `server-config/README.md`.


## Correction (2026-11-03): pace loot instead of banking refill

Loot previously accumulated unused whole-item allowance up to the entire zone deficit. Lazy placement could
then spend hours of allowance in seconds when a player entered an area. At 23:24:38 UTC, a login followed by
repeated movement between San Fierro and the origin activated nearby rolls with a global bank of 17,891
permissions. The incident created 2,671 loot items; 2,668 surviving items were backed up and removed.

Unspent whole-item loot allowance now expires each five-minute refill tick. Only the fractional remainder
carries forward. New zones start with zero allowance; restart loading clamps persisted allowance to at most
one interval without awarding new supply. Loot placement and refill are serialized so a refill cannot
restore permissions reserved by an in-flight placement. The periodic player scan visits each player
sequentially. Failed placements reload the persisted allowance before resuming. Vehicle refill is unchanged.

Regression check: `lua tests/lua/loot_budget_test.lua` from the repository root.


Initial player positions are guarded separately from scarcity pacing. Loot proximity rolls wait at least one
second after spawn and require an initial position away from X/Y origin (including origin-side falling Z).
After initialization, origin is not exempt. Anticheat uses the same initial-position guard with a maximum
ten-second wait; normal movement checks resume even if the player remains at the origin. Respawns reset the
baseline, and quitting clears it. Check with `lua tests/lua/spawn_guard_test.lua`.


## Correction (2026-11-07): a cap the world can reach, scaled by players online

With `cap = points × items_per_point` (22,958 items) and lazy materialisation plus despawn keeping only 300–700
loot items alive, the deficit sat at about 98 % of the cap: every tick granted about 187 items, all spent around
whoever was online, so the budget never refused a roll and only the 30–90 minute point cooldown limited loot.
Prod now runs `loot.cap_multiplier = 0.15` (three times the 0.05 cap) and `loot.cooldown_minutes = 360` (a rolled point waits
3–9 h). The refill tick and the startup clamp scale each zone's cap by
`budget.playerScale(players, loot.player_scale)` = 1 + 0.25 per player with a character after the first (32 players:
8.75×), so a full server refills faster than a solo one while each player's share still shrinks as it fills.


## Correction (2026-11-12): place the refill across the whole zone

Lazy materialisation kept the map empty. Points rolled only inside the 400 m box around a player, at least 150 m
from every player, and the paced allowance (about 20 items per tick for the whole map, at one player) was spent
there or expired. Whatever rolled despawned after `loot.despawn_minutes` (120). Of the 2,518 items rolled from
2026-11-05 to 2026-11-12, 2,487 despawned untouched and 27 were picked up; the staff map showed 22 items on loot
points out of a cap of 3,473. The roller also ignored dimensions: the tutorial puts new players at
(1078, 2139) in a private dimension, and every tutorial rolled the overworld points around that spot (on
2026-11-12 the only player online spawned in San Fierro, and the loot rolled for them landed in Las Venturas).

Now the refill tick hands each zone's allowance straight to `fillWorld`, which draws due points at random from the
whole zone (`ORDER BY RAND()`, a few per item owed, drawing again until the allowance is spent or a draw rolls
nothing) and rolls them through `loot_roll`. The 150 m exclusion holds for players in the overworld only
(interior 0, dimension 0, where every loot point is). The per-player 15 s scan and the `playerZoneEntered` roll are
gone; `rollNear` stays for the dev `/rollloot`. Startup places what `loadAllowances` keeps. `refillNow` places the
whole deficit at once and quietly (no `lootSpawned`, so discordchat posts no item respawns; `loot.refilledManually`
logs the total). `rollWorldNow` places the current allowance.

An item left untouched on the point that rolled it lies `loot.point_despawn_minutes` (1440) before it despawns;
`loot.despawn_minutes` (120) is now only the corpse's. Cap, refill rate, floor, cooldowns and the count of carried
items are unchanged. Modelled at one player with today's stock: the points hold about 240 items after an hour,
1,000 after 6 h and level off between 1,800 and 2,300 after a day; with the 2 h despawn the same fill would level
off at about 400.

## Correction (2026-11-20): rebalance from a week of pickups

A week after the whole-zone fill the world sat at 82 % of its cap (3,199 of 3,883 items), 2,521 of them on 2,199 of
the 11,674 points: one point in five held anything, nearly always a single item. About 2,200 items rolled a day and
players (26 accounts in the week) took 1–5 % of them; the rest despawned after a day. Supply was never the limit,
only how thinly the cap spread. The 252 medical, police and military points held 37 items between them, the same thin
share as any street point.

- **Quantity.** `loot.cap_multiplier` 0.15 → 0.25 (cap about 6,470 at one player): about one point in three holds
  something. Refill rate, floor, cooldown and despawn are unchanged.
- **Distribution.** The refill draws due points weighted by `roll.DRAW_WEIGHTS` instead of uniformly: medical, police
  and military points 20, survivor points 2, the rest 1 (`ORDER BY -LOG(1 - RAND()) / weight`). A special point rolls
  soon after it falls due, so with its own low spawn weight (8–10: about one roll in three leaves anything) it holds
  loot about half the time instead of one time in ten; a looted one still waits out its 3–9 h cooldown.
- **Mix** (`data/generated/loot_tables.lua`, the four `world_*` tables that feed points). Types nobody took in the
  week are cut by a third to a half (plant pots, extinguishers, golf clubs, burger boxes, truck caps, notes, phones,
  satchels and the like); building parts and containers, taken 10–47 % of the time they appeared (panels, gates,
  crate doors, boxes, keypads, grinders, motors), are raised; firearms in `world_civilian` drop by about 40 %, so guns
  come from the police and military points the draw now favours.

## Correction (2026-12-13) — spare wheels and all 17 loot tables

From 6 to 13 December at 17:38 server time, 29,012 distinct items appeared at loot points. Of 854 inflated
wheels, 37 were Offroad. At the end of the week nine Offroad wheels still lay on points. None of the 37 had
entered a player's hands or a container. Count each item id once across `items FOR SYSTEM_TIME ALL`, using
its original `loot_spawn_id` to identify world loot. A pickup clears that field on the current row.

The sum of model spawn chances ignored which models fit each spawn point. Of 1,431 vehicles with a wheel
style in the active fleet, 73 took Offroad wheels and 64 of the fleet's 1,119 missing wheels were Offroad (5.7%).
Truck wheels accounted for 4.5% of missing wheels and 7.3% of wheel rolls. The new fixed shares in
`roll.WHEEL_STYLES` approximate the fleet mix and missing wheels, with at least two per thousand for each
style. Offroad goes from 4% to 6% and Truck from 7.3% to 4%. The same mix applies to trunks. The generic
Wheel weight and rooftop exclusion stay in place.

Civilian and industrial tables gained 4.8% and 5.5% in total weight since 20 November. Players passed over
all 508 rubbish bags, 262 notes and 215 truck caps. They took 25 of 137 keypads, 24 of 81 rusty sheets and
33 of 188 medium and large boxes. Halving the three bag weights and trimming other overlooked items makes
room for repair supplies and backpacks in civilian areas and building materials, storage and equipment at
industrial sites.

Each table keeps its total weight and every previously eligible item. This preserves the expected number
of candidates, though the chance of an empty roll can still change. Zone budgets, cooldowns, crate sizes,
drop timers, server limits and disabled rows stay the same.

- Medical sites favour treatment supplies over notes. Survivor sites favour bags and field supplies.
  Police and military sites give more weight to their specialist gear and less to caps and common tools.
- Fourteen days of container history matched to stocking events showed demand for fuel, batteries, motors
  and backpacks in trunks. The four trunk tables favour vehicle supplies and their own specialist gear.
  Gloveboxes favour small provisions. A Combination Padlock now goes into a trunk under its database key
  `ComboPadlock`. The display name caused four rejected inserts in the last week.
- Food and Medical drops had two Burger rows. A single row remains and food, drinks and medical supplies
  take more of the space previously given to tools. Industrial drops favour keypads, motors and storage.
  The two weapons tables favour replenishment. Ordnance weights keep rare variants scarce.
- Evidence is thin for some pools. The week saw one industrial supply drop, no military or ordnance
  supply drops and no vending refills. The military table also supplied six caches. Where pickups were
  sparse, the pool's purpose guided the changes. Vending favours filling snacks, all one slot each.
