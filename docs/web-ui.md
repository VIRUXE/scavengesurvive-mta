# Web interface (Svelte + Three.js)

The interface is being rebuilt as web pages drawn by MTA's built-in browser (CEF), replacing the SA-MP style dx lists
and windows screen by screen. The inventory is the first screen. This page is the reference for how it is built, how to
change it and how to add the next screen.

Status (2026-12-12): the inventory, the chat, the HUD strip and the notes band are written and checked in a desktop
browser. None of them has run in game yet; the list of what still needs checking there is at the end.

## The look: a scavenger's flat lay

The full style guide, with the rules, tokens, parts and picture briefs, is [ui-style.md](ui-style.md). In short:

The inventory shows your gear the way a scavenger sorts a haul: every item is its real 3D model lying on a surface,
seen from above, lit by one lamp that casts its shadow. There is no grid of square slots and no dark glass panel; it is
meant to look like nothing in Rust or DayZ.

- **The surface says where a thing is.** Pockets are denim, the hand and the worn gear a canvas tarp, a bag its own
  lining, a container its own floor, the ground the game's texture for what you stand on.
- **Labels are paper.** Names are handwritten slips, room is a tailor's tape (one yellow stretch per item, as long as
  the room it takes), a refusal is written in red on the item's own label.
- **Health is a casualty card.** A paper body chart with each wound circled in red pencil where it is, bleeding
  written across the bottom, hunger, thirst and the chance of passing out as slips with ten boxes shaded in, and
  infections, poison and drugs as rubber stamps.
- **The world stays in view.** The camera does not move; the game shows through the middle, dimmed.

Interaction: drag to move, double click for an item's first action, right click for all of them, hover for a card
with its details. A moved item hovers where it was dropped until the server answers. Escape, the inventory key or a
plain click on the empty bench (on no surface, slip, item, menu or card) puts it all away; there is no close button.

## Where things live

| Path | What |
| :--- | :--- |
| `web/` | The Svelte 5 + Vite + TypeScript + three.js project. Sources only; nothing here is served to players. |
| `web/src/bridge/protocol.ts` | The contract between Lua and the page. Change it first, then both sides. |
| `web/src/bridge/host.ts`, `mock.ts` | The page's end of the bridge; a stand-in game for the desktop preview. |
| `web/src/inventory/` | The inventory screen (`Inventory.svelte`) and its 3D scene (`scene.ts`). |
| `web/src/hud/`, `web/src/notes/` | The HUD strip (`Hud.svelte`, the held item's one-frame renderer `held.ts`) and the notes band (`Notes.svelte`), each with its `game.ts`, root, mock and preview page (`web/hud.html`, `web/notes.html`). |
| `web/src/design/` | Parts shared by screens: `MeterSlip`, `Stamp`, `TitleSlip`, `PaperTag` (`.svelte`), `motion.ts`, and `tokens.css`. |
| `web/src/assets/` | Pictures built into the page: the body chart, surface tiles, `ground/<kind>.webp`. |
| `resources/[scavengesurvive]/items/web/` | The built page (`index.html`, `app.js`, `app.css`) and `models/` (one GLB per item model + `index.json`). Generated, committed, listed in `items/meta.xml` between the `web:begin` / `web:end` markers. |
| `resources/[scavengesurvive]/hud/web/`, `ui/web/` | The built HUD strip and notes band, as `items/web/` (generated, committed, `web:begin` / `web:end` in each `meta.xml`). No models: the HUD reads the items resource's. |
| `hud/client/main.lua` | The HUD's controller: builds the view every 200 ms, sends it on change, reports `getHudRect`. |
| `hud/shared/logic/bars.lua`, `watch.lua`, `voice.lua` | Pure: meter tones and thresholds, the clock and combat flag, the voice names and stamp text. |
| `ui/client/webnotes.lua` | The notes band's controller, behind `ui`'s unchanged exports. |
| `items/client/webinventory.lua` | The inventory's controller: builds the view, turns drags into server requests. |
| `items/shared/logic/itemview.lua` | Pure: which request a drag means, which toast codes are refusals. |
| `items/shared/logic/surfaces.lua`, `ground.lua` | Pure: which surface a bag or container gets; GTA surface material id to ground kind. |
| `lib/modules/webview.lua` | The browser host any resource loads to get a browser of its own. |
| `lib/server/webview.lua` | Logs each page's browser version and errors (`webview.started`, `webview.errorReported`) and handles `unavailable` (`webview.unavailable`, the kick behind a switch). |
| `tools/ui_models.py` | Exports every item model to GLB. |
| `tools/ui_ground_textures.py` | Exports the game's ground textures. |
| `textures/ui/` | Originals of the generated pictures (git-ignored scratch). |

**One browser per resource.** There is no shared interface resource: the resource that owns a screen ships its page
and creates its browser through `webview`. A full-screen screen is a full-screen texture; a passive page (the chat, the
HUD, the notes) is a texture only as large as its rect. A resource creates its browser at start and never destroys it.

## Working on a page

```
cd web
npm install
npm run dev          # desktop preview with the stand-in game, http://localhost:5174
npm run check        # svelte-check (static checking, like luacheck)
npm run build:game   # builds into items/web/ and rewrites the <file> lines in items/meta.xml
```

The preview's surfaces can be picked in the address bar: `?ground=sand&bag=leather&side=plywood`. `#art` opens the
first art prototype (kept for reference). The stand-in game also plays what Lua draws (the world behind, the dim, the
layer's fade): `I` opens and closes the inventory as the game's inventory key does, `K` closes it at once as a
knock-out does, Escape is the page's own; `window.mockGame` (`open`, `close`, `knockOut`, `isOpen`) does the same from a
script, and in the preview `window.scene.frames` counts the 3D frames drawn, to check nothing is drawn while idle.

Commit `web/` and the rebuilt `items/web/` together: production has no Node and serves what is committed.

Rules the page follows, all of them forced by how MTA embeds the browser:

- **Draw only on change.** Every repaint uploads the whole browser texture to the GPU, so nothing animates while
  idle; the 3D scene renders only while something moves.
- **One script, one stylesheet.** Every file MTA serves is a slow separate request and must be a `<file>` in
  `meta.xml`. Pictures are built into the bundle; only the GLBs are separate files.
- **Target Chromium 109** (the Windows 7/8 build of MTA): no CSS nesting, no popover, no View Transitions.
- **Sizes in `rem`.** `Root.svelte` sets the root font size from the screen height, so one layout fits 1366x768 up to
  4K; on an ultrawide the columns stay together in the middle (`width: min(100vw, 220vh)`).
- **Pointer events only.** No HTML drag and drop, no `title` tooltips, no native `<select>`. A double click is a
  `mousedown` with `detail === 2` (MTA's injected mouse-up always counts one click).
- **Nothing from Lua is taken on trust.** Lua's JSON cannot tell an empty list from an empty table and drops nil:
  `Root.svelte` `tidy()` normalises every message.

## The bridge

Lua to page: `executeBrowserJavascript("window.webui.receive(json)")`, queued until the page says `ready`, one call
per frame. Page to Lua: `mta.triggerEvent("webuiMessageSent", json)`, a client-local event on the browser element.

```lua
local webview = loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
local web = webview.create({
    page = "web/index.html",                       -- a <file> of the calling resource
    onAction = function(screen, action, args) end, -- the player did something on the page
    onClosed = function(screen) end,               -- the player closed it on the page (Escape, the Close button)
    walk = true,                                   -- optional: the player keeps the ped and the camera (below)
})
-- nil when the browser cannot be created
web.open("inventory", view)    web.update("inventory", view)    web.event("inventory", "refuse", { key = k, text = t })
web.close("inventory"[, instant])   web.isOpen("inventory")     web.isAvailable()   web.reload()   web.devTools()
```

The module draws the texture (blend mode `add`, the pixels are premultiplied), dims the world while a screen is
open, shows the cursor, injects the mouse and forwards Escape. A page that does not answer Escape within 600 ms is
closed from Lua, so a crashed page cannot hold the cursor.

### Opening and closing

The layer comes and goes by fading the texture Lua already has, which costs the page no repaint; the page adds one
short motion of its own on open only (the motion is described in [ui-style.md](ui-style.md), "Motion").

- **Open.** `web.open` takes the cursor and the mouse at once and fades the layer and the dim in over `FADE_IN_MS`
  (90 ms, eased out), from wherever the layer is. The page lays its surfaces down (`inventory/arrival.ts`, at most
  about 200 ms) only when the screen's component is mounted, that is on a real open: an `open` or `update` to a screen
  already showing changes what it shows and nothing moves.
- **Close.** `web.close` (or the page's `closed`) gives the cursor, the mouse and Escape back to the game in the same
  call; the layer then fades out over `FADE_OUT_MS` (110 ms, eased in) while it grows 1.5 % (lifted toward the eye),
  and only when it is fully gone does Lua send the page `close`. Until then the page receives nothing and keeps its
  last picture, so it paints nothing while it fades; it unmounts on `close`, when nothing draws it any more. A page
  that closed itself (Escape, a click on the empty bench) sends `closed` and keeps showing until that `close` (or
  gives up after a second).
- **Reopen during the fade.** `web.open` before the fade ended turns it around from where it is and never sends the
  `close`: the page just gets the `open`, still mounted, and does not lay anything down again.
- **Forced close.** `web.close(screen, true)` (knocked out, death, the resource stopping) stops drawing in the same
  frame and sends `close` at once.
- **Less motion.** The page reports `prefers-reduced-motion` in `ready.reducedMotion`; the layer then only fades (no
  lift) and the page lays nothing down.

`FADE_IN_MS` and `FADE_OUT_MS` are the tokens `--motion-show` and `--motion-hide` of `design/tokens.css`, kept equal
by hand.

The 3D things follow their surfaces exactly while those move: the scene calls the arrival's `step()` and `pose()` inside
its own animation frame, before it draws, so the surface's CSS transform and the thing's position belong to the same
frame. The page measures where things lie with each surface's transform taken off and put back in the same task, and
measures again whenever a surface changes size (a `ResizeObserver`: fonts or pictures arriving after the first
measure, a box added), which costs nothing while idle.

Without `walk` the cursor takes the controls (`showCursor(true)`): the ped and the camera stand still, as a
full-screen screen (login, a dialog) wants. With `walk = true` (the inventory, whose middle is left open) the cursor
leaves them to the player (`showCursor(true, false)`):

- Movement keys work as with no screen open: they reach the focused browser and the game's binds alike. Chat input
  and the console still keep keys from the ped, as always.
- Every mouse button and wheel step, and any key bound to `fire`, `aim_weapon`, `action`, `next_weapon`,
  `previous_weapon`, `vehicle_fire` or `vehicle_secondary_fire` (`WALK_BLOCKED`, read with `getBoundKeys` on open),
  only reaches the page: its press is cancelled in `onClientKey`, which keeps it from the game's and scripts' binds but
  not from `onClientClick`. Nothing is toggled, so nothing has to be restored on any kind of close, and the server's
  own `toggleControl` (knock-out, poses) is never undone.
- The camera turns with the cursor, horizontally only (`setPedCameraRotation`; MTA has no setter for the follow
  camera's pitch): a cursor move across the whole screen width turns it `TURN_DEG_PER_SCREEN` (90) degrees, and the
  cursor resting within `EDGE_PX` of the left or right edge keeps turning it at `EDGE_DEG_PER_S`. It does not turn
  while a mouse button is down (a drag), in a vehicle (`TURN_IN_VEHICLE`), while chat input, the console, the menu or
  a CEGUI edit has the input, or while another camera owns the view (`getCameraTarget()` is not the local player:
  a scripted matrix, spectating, the death view, a cutscene). A still mouse never touches the camera.

A resource that uses it declares `webuiMessageSent` (client-local) and `webviewPageReported` in its
`shared/events.lua`.

## The inventory

`inventoryOpened` (unchanged, from the server) goes to `webinventory.lua`, which builds an `InventoryView`
(`protocol.ts`): boxes (`ground`, `hand`, `pockets`, `bag`, `side`, `gear:<slot>`), each with its items and their
actions already translated, the `health` card and the page's fixed texts. A drag arrives as `move { key, to }`, an
action as `act { key, id }`; `itemview.plan` maps it onto the existing server events (take, put away, container
move, wear, unwear, drop, pickup), one request at a time. The next `inventoryOpened` is the answer; a refusing toast
is shown on the item. Nothing new is trusted from the client: every request goes through the handlers the dx list
already used.

The inventory reuses one canvas and WebGL renderer for the life of the page. Closing clears its scene and cancels
pending frames. On a fresh open, `waitForFrame` keeps the previous texture hidden until the page has laid out the
new view and sent `painted { revision }`. Lua then calls `web.reveal()` to start the fade. Reopening during a visible
fade still reverses it immediately. The server checks reach every 500 ms and sends a refresh when a player leaves
a container behind. A refresh alone can never open the inventory.

The dx list in `items/client/inventory.lua` takes over if the browser cannot start or the page stops acknowledging
views for three seconds. In the latter case the list keeps the current container and the page reloads for the next
open. `exports.ui:listIsOpen`,
`listClose` and `inventoryViewText` answer for the web inventory too, so the HUD, the radio, the death screen, staff
spectate and the replay recorder need no changes. The tutorial listens for `webInventoryOpened`,
`webInventoryClosed` and `webInventoryItemActed`.

### Surfaces

Each box may carry `surface`; the page (`CLOTH` in `Inventory.svelte`) maps it to a picture and a tint.

| Box | Surface | Chosen from |
| :--- | :--- | :--- |
| Pockets | `denim` | always |
| Hand, worn gear | `canvas` | always |
| Bag | `ripstop` Backpack, Daypack (and any other bag); `cordura` Large Backpack, Travel Rucksack; `canvas` Medium Bag, Parachute Bag; `leather` Satchel; `satin` Heart Shaped Box | the worn bag's type |
| Glovebox | `glovebox` | the open container is a vehicle's glovebox |
| Vehicle trunk | `bed` open-bed pickups and dumpers; `plywood` other trucks and vans; `carpet` cars; `wood` boats; `steel` helicopters and planes; `leather` motorbikes and bicycles | the vehicle's type |
| World container | `cardboard` cartons and cardboard boxes; `wood` crates, Workbench, Cupboard; `steel` lockers, metal boxes, machines, supply containers; `leather` Suitcase; `canvas` Holdall, tents; a bag on the ground uses its lining | the item's type |
| Ground | `ground:<kind>`: tarmac, concrete, gravel, dirt, mud, grass, sand, rock, wood, metal, carpet, tiles, water, default | the surface material under the player's feet (`processLineOfSight`), grouped by `ground.lua` |

The server says what the open container is in `payload.sideOf = { model, vehicle, seated, uname, supply }`.

MTA reports the kind of surface under the player, not the texture painted there, so the ground shows the game's own
texture for that kind, not necessarily the exact one of that spot.

To add a surface: put a 384 px wrapping tile in `web/src/assets/<name>.webp`, add it to `CLOTH`, return its name from
`surfaces.lua`, rebuild.

## Pictures and models

- **Item models**: `python -m tools.ui_models --gta D:/Games/gtasa` (Blender + DragonFF) writes `items/web/models/m<id>.glb`
  with WebP textures of at most 256 px and `index.json` (item type to model, model sizes). 791 models, 28.5 MB. Run it
  when an item type gets a model that is not there yet, then `npm run build:game` to list the new file.
- **Ground textures**: `python -m tools.ui_ground_textures --gta D:/Games/gtasa` reads them from the game's own TXDs
  (the table of kind to texture is in the tool) into `web/src/assets/ground/`.
- **Generated pictures** (the body chart and the cloth, lining and container floor tiles) were made with ChatGPT's
  image generation from written briefs: a straight top-down photograph, flat even light, uniform tone so it repeats,
  no objects or text. The originals are in `textures/ui/`; a tile is the centre of the picture at 384 px with its
  edges blended to wrap.

The GLBs and ground textures are Rockstar's assets converted for the page, shipped to players like the item pictures
already are.

## Adding the next screen

1. Add its messages to `protocol.ts` (`screen: "<name>"`, its view type, its actions).
2. Build it under `web/src/<name>/` against the mock; mount it in `Root.svelte` by screen name.
3. In the resource that owns it: a controller that builds the view and handles `onAction`, a page of its own
   (its own Vite entry and `web/` folder in that resource) or, if it lives in `items`, the same page.
4. Player texts stay in Lua (`lang.text`), sent in the view; the page holds no translations. The texts the page writes
   itself (fixed labels, hints) are asked for by their dotted key (`items.box.dragHint`, the key in
   `data/lang/en.json`, see "Texts of the page" below): add the key to en.json, to the page's `*_TEXTS` list and to the
   Lua list of the same keys.
5. `exports.ui:listIsOpen` must answer for it if it takes the cursor.

### Texts of the page

Every page asks for its own fixed texts by the dotted keys of `data/lang/en.json`, never by an English word: the list is
`UI_TEXTS` (`bridge/protocol.ts`, the inventory), `CHAT_TEXTS` (`chat/types.ts`), `HUD_TEXTS` (`hud/types.ts`) and
`NOTES_TEXTS` (`notes/types.ts`), the last two empty today. Lua keeps the same list of keys (`UI_KEYS` in
`items/client/webinventory.lua`, `PAGE_TEXTS` in `chat/client/webchat.lua`, `HUD_TEXTS` in `hud/client/main.lua`) and
sends `texts[key] = lang.text(key)` in the view; the page calls `t("items.box.dragHint")`, and a key it was not sent
shows as the key itself. A `{curly}` part of the text (`{free} free of {room}` in en.json) is filled in by the page
(`t(key, { free, room })`), so keep it in every translation. The stand-in game (`bridge/mock.ts`, `chat/mockchat.ts`)
sends the English of en.json for each key. `python -m tools.lang_qa` scans Lua only: a key the page uses must be checked
against en.json by hand.

## HUD

`hud` owns one passive page, a strip down the right edge of the screen: 26 rem wide (`WIDTH_REM`, at the page's unit,
see below), the screen's full height, created as the chat's is (`webview.create({ page = "web/index.html", passive =
true, rect = rect, onAction = onAction })`) and opened once, never closed. Passive means a page's whole texture is
copied on every repaint, which is why the strip is not full screen and why nothing on it animates while idle. Lua is the
source of truth: the layer is faded with `web.show` (90 ms in, 110 ms out) and is shown only while the player is
spawned, alive, not hidden (`exports.hud:setHidden`) and the page is open. Until the page is ready the strip shows
nothing, and GTA's stock components stay hidden.

**What it shows.** The clock (plain figures on paper at the top, ringed in red pencil while in combat); the area name (a slip laid down for
about four seconds when `getZoneName` changes, never inside an interior, never in the tutorial room, see
`setAreaNameHidden`); the held item (its 3D model on a scrap of tarp, with a name slip and "clip / reserve" ammo in plain
type for a firearm that takes a calibre, not for a sprayer); the meters (health, armour while a vest is worn, food,
water, breath only while the lungs are not full, protection while a mask is worn or a cloud is in the air, poison while
there is any), each a ten-box slip; stamps ("Breathing gas" while gas gets in, "Bleeding"); the key tags (the lines of
`keyactions.lua` plus the interact and engine bay lines); the voice list and the "transmitting" stamp with the channel;
a "+skill" slip for 5 s when a skill is gained; the learned skills as small slips at the foot (at most 10, hidden while
the cursor, a list, the tutorial checklist, the help tip or a defence being set covers the corner); the driven vehicle's
name as a title slip; the website URL in chalk at the foot. The compass bearing of the old watch is gone.

**Rects and unit.** `rect()` in `main.lua` is `x = screen width - width, y = 0, width, screen height` with
`width = min(screen width, 26 rem)`. Every size in the page is in `rem`; Lua sends the root font size over 16 px as
`unit` (`max(0.82, min(3, min(height / 1080, width / 1700)))`, the chat's formula), because the page cannot see the
whole screen from inside its own strip. The `ui` band uses the same formula.

**The view and the 200 ms tick.** `TICK_MS = 200`. Each tick `buildView()` builds the whole `HudView`
(`web/src/hud/types.ts`: `unit`, `held`, `meters`, `stamps`, `clock`, `combat`, `keys`, `voice`, `skills`, `vehicle`,
`url`, `texts`), encodes it with `toJSON` and calls `web.open("hud", view)` the first time (once the page is available)
and `web.update("hud", view)` only when the JSON differs from the last one sent. Values are rounded in Lua (meters to
whole numbers) so the view changes only when something visible would. A language change forgets the last JSON so every
text is sent again. The tick also runs `applyVisibility()` and the area check.

**Tones are Lua's.** `hud/shared/logic/bars.lua` owns every threshold and sends `tone` (`ok`, `warn`, `bad`) with each
meter and stamp; the page shades by it and compares nothing with a number of its own. Nothing blinks: what the dx bars
made flash is the `bad` tone. Health is warn below 60 and bad below 40, food and water warn below 30 and bad below 20,
breath warn below 50 and bad below 25, protection is bad while gas gets in, poison is bad from 40 up.

**Events.** Lua to page: `open` / `update` (the view), and the one-offs `skill { name }` and `area { name }` on screen
`hud`, which the page times itself. Page to Lua: `ready` (as every page) and the layout report below. The page never
sends an action. Declared in `hud/shared/events.lua`: `webuiMessageSent` (client-local) and `webviewPageReported`.

**The layout report and `exports.hud:getHudRect(part)`.** The page measures where its held item, meters and key tags
lie (at most once a frame, `requestAnimationFrame`, only when they changed) and sends `action: "layout"` with
`{ held, meters, keys }`, each a rect in CSS pixels from the strip's top left (which are screen pixels, the browser being
as large as its rect). `getHudRect(part)` adds the strip's own `x, y` and returns `x, y, w, h` in screen pixels;
without a part it returns the strip itself, and `false` while the HUD is not showing or the page has not said where the
part is. The tutorial's pointer boxes use it in place of the old watch and key list coordinates.

**What stays dx, and why.** Everything per frame or in world space: the low-health darkness rectangle, the driver's
dashboard (`hud/client/dashboard.lua`), the overhead voice icons, the outlines (`outline.draw`) of what the key actions
would work on, GTA's crosshair (the one stock component left on), and the on-foot radio face. A web page repaints the
whole texture on every change, which is the wrong cost for something that changes every frame, and a page cannot
draw into the world. `onClientRender` in `hud/client/main.lua` keeps only those.

**The held item's model.** `held.ts` renders one WebGL frame when the held item changes and none otherwise (the canvas
is then just a picture). The GLBs are not shipped a second time: the page reads them from the items resource at
`http://mta/items/web/models/` (`setModelBase` in `web/src/models.ts`; `models/` beside the page in the desktop
preview). Without WebGL, or when the model does not load, the name slip stands alone.

**Staff.** Staff on duty see no meters, stamps, clock or skills of their own (their stats are frozen); their hand, keys
and vehicle stay. While spectating they see the spectated player's set instead: the staff server polls the target
(`spectateStats` in `staff/server/duty.lua`: hp, food, thirst, toxic, bleeding, combat, held item with its rounds,
protection and gas), sends `spectateStatsChanged` to the watcher only when it changed, and the staff client hands it to
`exports.hud:setSpectateStats(target, stats)`. Breath is the target's client's alone and is not shown. The spectator's
own key tags and skills are left out, and until the first stats arrive only health and armour (read from the target's
element data) show.

**The browser gate.** The game needs MTA's built-in browser; there is no dx fallback for the HUD. `lib/modules/webview.lua`
reports `webviewPageReported(resource, "unavailable", reason)` once per page when `createBrowser` fails (`create`), when no
browser has been created `UNAVAILABLE_MS` (60 s) after the page was asked for (`nobrowser`), or when the created
browser's page is not ready in `UNAVAILABLE_MS` (`timeout`, with the last main-page load failure appended). The page is
loaded once more at `RELOAD_MS` (20 s). A deadline that falls while the main menu is up or the game is minimised waits
again by its own length, at most `MAX_REARMS` (3) times. A page that was ready once never gives up later. On the server
(`lib/server/webview.lua`) the report is logged as `webview.unavailable` (`ok = false`, `code = WEBVIEW_UNAVAILABLE`, the
resource, the reason); the kick (`kickPlayer`, no ban row, the text in the player's language through `lang.textFor`) is
behind `KICK_UNAVAILABLE`, which is `false` for the first rollout: set it to `true` once `game_log` shows `webview.started`
for `hud` and `ui` from the players online and no `webview.unavailable`. MTA cuts a kick reason at 64 characters, so the
text and every translation of it (`KICK_TEXT`) must stay at or under 64 bytes; a longer translation falls back to English.

## Notes

`ui` owns a second passive page, a band at the bottom centre of the screen: 40 x 24 rem, its bottom edge at 85 % of the
screen height (`ui/client/webnotes.lua`, built from `web/src/notes` into `ui/web/`). It shows the action text, the help
tip and the progress strip. Lua keeps what is on show and sends it as events; the page times each note by its `ms` and Lua
does not send a hide when a timed one runs out. A new note of a kind replaces the one showing. `webnotes.lua` sends them
again when the page becomes available after they were asked for, and `tipIsShown` is answered from the same times.

The exports keep their names and arguments (`toast`, `actionTextShow` / `Hide`, `tipShow` / `Hide`, `tipIsShown`,
`progressStart` / `Cancel`), so their call sites did not change. Events on screen `notes`: `text`, `textHidden`, `tip`,
`tipHidden`, `progress`, `progressCancelled`; `open` / `update` carry only `unit`, `texts` and `lift`.

- **The action text has two layers.** A timed text (`ms` above 0, a toast) shows over the base texts (`ms` 0: a hint that
  lasts while a mode does), one base per calling resource (the `owner`). When the timed text has run out, the newest base
  still set shows again. `actionTextHide` clears the caller's base, and its timed text when that is the one showing; a
  stopped resource's base goes with it. An optional tone `"bad"` writes it in red (a refusal).
- **The help tip** is a larger note with a footer line in soft ink. **The progress strip** runs its pencil shading for the
  known duration as one CSS transition (the band is small, so the repaints while it runs are cheap); `progressCancel` takes
  it away, and a label is shown when the caller gives one.
- **Lift.** The driver's dashboard is dx and tall, so the band is raised by `lift` rem (0.1 rem steps, at most 8) read from
  `exports.hud:bottomSafeY()` (a 640 x 480 canvas value; 480 while hud is not running) and sent with `update` when it
  changes. Checked every 250 ms.
- **One-line hints of other resources** now go through the action text: goggles "Battery N%" (`items/client/goggles.lua`),
  the armour placing hint (`vehicles/client/carmour.lua`, red when the spot is refused), the lug nut count
  (`vehicles/client/lugnuts.lua`), the padlock key help (`items/client/combo.lua`). A line break in a text starts a new line.

## Not yet verified in game

Everything on the Lua side, and in particular: the open and close fades (their timing against the page's lay-down,
the 1.5 % lift, a reopen in the middle of a fade, that a knock-out leaves nothing drawn); whether a frame of the last
closed inventory shows for an instant at the start of the next open's fade (MTA may update the texture only while it
is drawn); a click on the empty bench closing it; the `add` blend against light and dark scenes; WebGL speed in MTA's
browser at 1080p and 4K; the stall on the first `createBrowser` of a session (Windows 11); whether the page shows in
`takePlayerScreenShot` (MTA clears browser textures for screenshots); a second Escape in a row (MTA lets a script
cancel Escape once); that the surface material ids from `processLineOfSight` follow `surfinfo.dat` order; the
tutorial's steps with the web inventory; walking with it open (that the camera turns the way the cursor goes,
`CAMERA_RIGHT`, and that a click never fires or punches).

The HUD strip and the notes band have not run in game at all. The specific risks:

- **The cross-resource model fetch.** Whether MTA's browser lets the HUD page read `http://mta/items/web/models/index.json`
  and the GLBs of another resource (and whether those files are downloaded to the client before the HUD asks). If it
  refuses, the held item shows its name slip alone; the fallback planned is the pictures `python -m tools.recipe_icons`
  already makes.
- **One WebGL frame on a passive texture.** That a single frame rendered when the item changes is actually uploaded to
  the passive page's texture (the renderer draws and the page then repaints nothing), that WebGL starts at all in a
  strip this size, and what it costs at 4K.
- **Breath from `getPedOxygenLevel`.** The scale of the value: `breathValue()` learns the full level as the level the
  lungs settle at on dry land (GTA's 1000 grows with the stamina stats), and that has not been seen against real swimming,
  diving or a drowning ped. The breath slip appears only below full.
- **The gate's timings.** `UNAVAILABLE_MS` 60 s, `RELOAD_MS` 20 s and three re-arms against a slow first
  `createBrowser` (the Windows 11 stall), a client loading from the main menu, and a minimised game; the kick stays off
  (`KICK_UNAVAILABLE = false`) until `game_log` shows nobody reported.
- **Smaller things.** The strip's and the band's passive rects at 1366x768 and 3840x2160 and on an ultrawide; the 90 ms /
  110 ms fades of a passive page; the `lift` against each dashboard; the layout report's rects against the tutorial's
  pointer boxes; that `takePlayerScreenShot` shows the strip; spectating another player (the stats poll, the breath
  left out); the tones' thresholds read against the real drain rates; the area slip on every zone border.

## Chat

`chat/client/webchat.lua` creates a passive corner webview. Keep native chat available until the page reports ready. Only take keyboard focus while composing. The input event supplies online account names for parameter and @ completion. In global chat, the page sends a debounced `members` action with the prefix after `@`. Only a matching `members` reply can populate Discord rows. Selecting one inserts `@discord:username` so a matching game account stays distinct. Build `web/src/chat` with `npm run build:game` from `web/` and ship `chat/web/` with the resource.
