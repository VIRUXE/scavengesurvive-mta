# HUD

The screen shows only what your character would know: there is no map, no money, no wanted level and no GTA clock. The HUD appears once your character has spawned and is hidden on the death screen.

**MTA's built-in browser is required.** The HUD is drawn by two small web pages inside the game, so the game needs MTA's browser switched on (the Web Browser tab of MTA's Settings). A client whose browser cannot start does not play: the server notes it, and once the server enforces the check it removes the player with a message saying to enable the browser.

<!-- shot:shot-hero-gameplay -->

<!-- shot:shot-hud-strip -->

## The strip on the right edge

Everything the HUD tells you about yourself is laid on a strip down the right edge of the screen, as paper slips, tags and scraps of cloth on the world. Nothing in it blinks: a low value is shown by its colour, amber when it is getting low and red when it needs acting on now. From the top:

- **Clock**: the in-game time, 24-hour, as `HH:MM`, on a paper slip. A red pencil ring is drawn round it while your combat window is open after another player wounds you; see [Combat Log](Combat-Log). The compass bearing the old [watch](Watch) showed is gone.
- **Area name**: a slip laid down for a few seconds when you walk into a new district, then taken up. Not shown inside buildings.
- **Held item**: the model of what you hold, lying on a scrap of tarp, with its name under it. A loaded firearm also shows `magazine / reserve` (for example `10 / 0`); see [Firearms](Firearms).
- **Meters**: small slips with ten boxes shaded in. The fewer boxes, the less you have. Each is shaded green when fine, amber when low and red when critical:
  - **Health**, amber below 60 and red below 40, where the screen starts to darken ([Health](Health)).
  - **Vest**, only while you wear one. It follows the vest's points (full from 100 up) and drops with every chest hit; the exact number stays in the inventory's `TORSO` tile. See [Armour](Armour).
  - **Food** and **Water**, amber below 30 and red below 20, where it costs health ([Food & Drink](Food-and-Drink)).
  - **Breath**, only while your lungs are not full (swimming or diving), amber below 50 and red below 25.
  - **Protection** and **Poison**, for the [Toxic Cloud](Toxic-Cloud): how protected you are (mask and shelter) while a mask is worn or a cloud is on the map, red while gas is getting in, and your poison level while you have any.
- **Stamps**: a rubber stamp for a condition in effect: `Breathing gas` while gas gets past your protection, `Bleeding` while you bleed ([Bleeding & Wounds](Bleeding-and-Wounds)).
- **Key list**: paper tags, the key in plain type and the action in handwriting; see below.
- **Voice**: the names of the players you hear talking and, while you talk, a stamp with your channel; see [Voice](Voice).
- **Skills**: a `+Repair` slip for 5 seconds after an action trains a [skill](Skills), and under it one small slip per skill with its bar (the ten highest when you have more). They are put away while a window with the mouse is open, a help tip covers the corner, or you are placing a defence.
- **Vehicle name**: while you drive, the vehicle's name on a title slip. The doors, engine, fuel and speed are on the [Driver's Dashboard](Drivers-Dashboard) at the bottom centre; damage shows on the vehicle itself, as engine smoke and body damage. See [Vehicles](Vehicles), [Fuel](Fuel) and [Repairing & Locks](Repairing-and-Locks).
- The **website** address `scavengesurvive-reborn.com` appears beside the SS emblem at the bottom right.

GTA's own radar, money, clock, wanted stars, health and armour bars, weapon icon, area name and breath meter are hidden; only the **crosshair** stays while aiming. Other players have no name tag and no health bar over their heads: you only know who someone is by what they tell you. (Staff on duty see their own tags, see [Reports & Bans](Reports-and-Bans).) Staff on duty see no meters of their own; while spectating a player they see that player's.

## Key list

The tags on the strip list what your keys do right now: the key in plain type, the action in handwriting. It follows the keys you have bound (see [Controls](Controls)) and changes with what you hold and what is near you, for example:

| Situation | Lines |
|:--|:--|
| Empty hands | `Tab Open inventory`; `Y Draw weapon` with a holstered weapon; `N Remove bag` with a bag on; `F Remove handcuffs` next to a cuffed player |
| Holding a firearm | `Y Holster weapon` (or `Put away`), `R Reload`, `N (Hold) Unload`, `N Drop item` or `N Give item` (a player within 1.5 m), `Tab Open inventory` |
| Holding anything else | `Y Put away`, `N Drop item` / `N Give item`, `Tab Open inventory`, plus the item's use: `F Eat`, `F Cook` (by a campfire), `F Drink`, `F Open satchel`, `Y Wear`, `F Wear clothes`, `F Wear armour`, `F Take Pills`, `F Read note`, `F Locate phone`, `F Cast line`, `F Place shield`, `F Deconstruct` (Crowbar; `F Open · <box>` at a box) |
| Near things | `F Open` / `F (Hold) Pick up` at a bag or box on the ground; `F Access machine` / `F (Hold) Machine menu`; `E Open door`, `Close door` or `Door locked` at a walk-in vehicle door; `F Climb ladder`, `Grab zipline`, `Let go`; `F Open supply crate` / `Open weapon cache`; the label of a button (`E` for one that works a door or gate); the [armour](Vehicle-Armour) lines (`Attach to trailer`, `Take torch`, `Weld panel`, `Grind panel off`...) |
| Driving | `R Open radio` (`(Hold) Open radio` with a firearm in hand) and `Hitch trailer` / `Unhitch trailer` on the hitch key when a trailer is in reach or towed |

The list is hidden while a dialog is open and while you are knocked out.

## Bottom centre: notes

A second small web page sits at the bottom centre of the screen, above the [Driver's Dashboard](Drivers-Dashboard) while you drive. It holds three kinds of paper note:

- **Action text**: one paper note, replaced by each new message and gone after 3 seconds: `Equipped`, `Trunk locked`, `Extra 2 slots required`, `Engine stalled`, `Wounded: head  -12 hp  (bleeding)`, `Healed 2 wounds`... A refusal is written in red. Hints that last while something is going on (the goggles' `Battery 40%`, placing vehicle armour, counting lug nuts, the padlock keys) use the same note.
- **Progress strip**: a printed strip of boxes that pencil shading fills while a held action runs (repairing, refuelling, a treatment, welding, casting a line...), with a label when there is one. It is cancelled when you move or let go of the key. The same strip reads out a knockout while you are unconscious.
- **Help tips**: a larger note with a tip for what you are doing, sometimes with a line in soft ink under it. The tip on getting into a damaged vehicle stays 20 seconds. `/tooltips` turns them off and on, together with the tips in chat ([Chat](Chat)); the choice is saved on your account.

## Elsewhere on the screen

- **Radio readout**: while one of your radios is on, a small readout shows its frequency, signal and battery at the bottom left ([Radio](Radio)). It, the driver's dashboard and the darkness below are drawn straight on the screen, not on the strip.
- **Weapon temperature**: no bar of its own; an armed vehicle shows it as a gauge and a warning caption on the [driver's dashboard](Drivers-Dashboard#weapon-temperature).
- **Darkness**: the screen darkens more and more below 40 health. Painkillers and Adrenaline hide it, see [Drugs](Drugs).
- **Whitelist countdown**: `Not whitelisted / Time remaining mm:ss` at the top of the screen when the server's whitelist turns on and you are not on it, see [Account & Login](Account-and-Login).
- **Death screen**: see [Death](Death).

## Windows

- **List dialogs** (the inventory, bags, trunks, the report menu...): a title with `(used/size)` for containers, rows with the selected one in red, a scrollbar and two buttons. `Enter` presses the left button, `Escape` the right one. See [Inventory](Inventory).
- **Message and input boxes** (login, the welcome text, notes, the frequency entry, a body's coroner line): `Enter` and `Escape` are the two buttons; `Ctrl+V` pastes into a field.
- **Information windows** (`/help`, `/rules`, `/admins`, `/credits`, `/chatinfo`, `/mstats`): close with the Close button, `Escape` or `Enter`.
- The **radio panel** ([Radio](Radio)), the **keypad** ([Keypads](Keypads)) and the **tweak pad** for placed items ([Constructing](Constructing)) have their own pages.
- The **chat box** in the top left corner is MTA's; see [Chat](Chat).
