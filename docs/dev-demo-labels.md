# Demo labels (`dev` resource)

Numbered tags over things in the world and a card that explains the one you look at, drawn for chosen players only.
First used on prod on 2026-12-28 to show the stages of the Plant Pots. Nothing is installed: the scripts are sent to
the running server through `rcon.ps1` and are gone after a cleanup, a reconnect (client) or a `dev` restart.

![Tags on the pots and one card on the left](images/demo-labels.jpg)

## Parts

| File (`docs/dev-demo-labels/`) | Runs on | Does |
| :--- | :--- | :--- |
| `client.lua` | each viewer | Draws the tags and the card, from the rows it is sent |
| `server.lua` | server (`dev`) | Reads the items from the database every 3 s, sends them to the viewers |
| `guest.lua` | server (`dev`) | Optional: brings another player to the demo and takes them home |
| `pots.sql` | database | Puts eight pots into the eight demo stages |

`server.lua` and `guest.lua` start with the names, ids and coordinates to fill in. They ran with fixed values on the
day; the settings at the top were added for this document and have only been compiled since.

## The look

- **Tag:** a small box 0.75 m over the item, white number on the colour of its state. The tag nearest the middle of
  the screen also shows the title. Items more than 18 m from the camera have none.
- **Card:** one, 300 px wide at 1080p, at the left edge 36% down, for that same item. Cream `238, 229, 205` with
  dark ink `38, 32, 26`, a 4 px strip in the state's colour, then title, live values and why it is so.
- **Colours:** grey nothing there, blue in progress, green ready, red needs attention, gold special case.
- **Text follows the live values:** `describe()` picks title, colour and explanation from the row, so a label never
  goes stale. The countdown is counted from the last start of `items`, whose timer grows the plants.
- Sizes scale with the screen height. The labels hide while the big map is open.

The first layout had all eight cards in a row across the top with lines to the pots. It explains everything at once,
which suits a screenshot, but it covers the screen in play:

![All cards in a row](images/demo-labels-row.jpg)

This is plain dx drawing with English texts in the script. A version for all players would be a real feature: keys in
`data/lang`, the style of `docs/ui-style.md`, and a page as in `docs/web-ui.md`.

## Run it

From the repository root, on prod:

```powershell
$rc = "./server-config/rcon.ps1"; $d = "docs/dev-demo-labels"
& $rc -Prod "clua HostName $(Get-Content -Raw $d/client.lua)"
& $rc -Prod "lua $(Get-Content -Raw $d/server.lua)"
```

1. Find the pots: `SELECT id, x, y, z, data FROM items WHERE type_uname = 'PlantPot' AND x BETWEEN ... AND y BETWEEN ...`.
   Look at `data` first: `pots.sql` overwrites what is planted.
2. Run `pots.sql` with their ids just after a growth step, so the stages last nearly 10 minutes. Steps come every
   10 minutes from the last start of `items`.
3. Fill in `server.lua` and run both commands above. To see changed pots at once, call
   `exports.items:resendWorldItem(id)`; `server.lua` does it when it starts.
4. Check with `& $rc -Prod screenshot HostName 1920 1080`.

For another subject, change the query and row in `server.lua` and `describe()` in `client.lua`.

## Bring a guest

Fill in `guest.lua`, run it with `lua`, then send the guest `client.lua` with `clua`. It answers `not a safe moment`
if they are in a vehicle, in the air, dead, knocked out, cuffed or frozen: try again later.

- They come on foot and are frozen for 2.5 s while the place loads. Their chat is set to Local.
- Any line with the word "back" in it takes them to where they were and restores their chat mode. Accepting every line
  sent the first guest home after 8 seconds for saying "WoW"; accepting only "back" alone ignored "May i get back
  please?".
- They also go home if the host leaves, if `dev` stops, or if they disconnect themselves (before their position is
  saved). If they die there, they are not moved.
- Write the messages in the guest's language (`auth.lang`), signed `[System]`.
- `game_log` keeps `dev.demoGuestBrought` and `dev.demoGuestReturned` with the place they came from.

## Clean up

Let the guest say "back" first, then:

```powershell
& $rc -Prod "clua HostName if potDemoStop then potDemoStop() end"
& $rc -Prod "lua if potDemo then killTimer(potDemo.timer) destroyElement(potDemo.db.conn) potDemo = nil end potDemoViewers = nil"
```

Then empty the pots that still hold a demo plant (`pots.sql` with every value 0), and delete the pictures from
`dev/screenshots/` on the server.
