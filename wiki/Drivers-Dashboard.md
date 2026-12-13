# Driver's Dashboard

While you drive a vehicle with an engine and a fuel tank, an instrument cluster sits at the bottom centre of the screen: a dark binnacle holding a speedometer and a rev counter, a fuel gauge and a voltmeter between them, a row of warning lamps under those, and the ignition switch beside it. It is lit from the state of the vehicle you sit in and plays out what happens when you turn the key, so each way a start can fail looks different. Only the driver sees it. The strip on the right edge ([HUD](HUD)) shows only the vehicle's name; damage shows on the car itself, as engine smoke and dents.

<!-- shot:shot-dashboard -->

Each class of vehicle has the instrument cluster it would really have, worn and photographed straight on: vinyl, carbon, walnut, aluminium or painted metal housings, chrome or black bezels, scratched glass over the dials. The printing, the needles, the warning lamps and the digital readouts are drawn live on top of it. Only the look changed; the instruments, lamps and ignition work as described below.

What is described below is the cluster of an ordinary car, van or pickup. Other kinds of vehicle have a dashboard of their own, listed under [Other vehicles](#other-vehicles); the ignition switch, the backlight, the bulb check and the way a start or a stall plays out are the same on all of them. A bicycle has none.

## The dials

- **Speedometer** (left): km/h over a 240 degree scale, numbered every 20 km/h (every 40 on faster vehicles). The scale's end follows the vehicle's top speed, from 120 up to 320 km/h. A green digital readout under the needle shows the speed in figures.
- **Rev counter** (right): 0 to 7 thousand rpm, red from about 6,000. The needle follows the engine you hear, not the gearbox: with the throttle down it climbs for a few seconds, drops back when the engine note changes up and climbs again, at whatever speed you have reached by then; once the note has run through the vehicle's gears it settles at a cruise. Lift off and it falls with your speed; back on the throttle within a second it picks up part-way. It lags behind the engine and falls faster than it climbs. With the engine off it rests at zero.
- **Fuel gauge** (centre left): `E` to `F`, red at the bottom eighth. The needle settles over about a second, like a damped gauge.
- **Voltmeter** (centre right): 8 to 16 V, red under 10.5 V. It shows 14.1 V while the engine runs and charges the battery. With the engine off it reads the battery's resting voltage, 11.6 V empty to 12.7 V full, and it sags while the starter turns. Vehicles without a battery (motorbikes, boats, the open vehicles without doors) read as if theirs were always full.

The markings are lit by the backlight: dark grey until the key is turned to ACC or the engine runs, dimmer in ACC and bright while the engine runs. With the panel dark every needle rests at its stop. With no battery under the bonnet the cluster is dead.

## The lamps

Left to right under the small gauges, each a symbol as on a real dashboard. A lamp is dark grey until it lights.

| Lamp | Colour | Lit when |
|:--|:--|:--|
| battery | red | the charge lamp: the alternator is not charging while the engine runs |
| engine | amber | the vehicle is worn (650 health or less); red when it is wrecked (300 or less) |
| fuel pump | amber | the tank is at 15 % or less; red at 5 % or less or empty |
| headlamp | green | the headlights are on |
| door | green / red | always lit: green when the doors are unlocked, red when they are locked |
| handbrake | red | the handbrake is set ([Vehicles](Vehicles#the-handbrake)); flashes if the vehicle moves with it on. Not on motorbikes, boats or aircraft |

The thresholds are the ones that matter when you drive: under 450 health the engine can cut out at speed, at 300 or less it will not start, under 10 % the battery will not turn it over. See [Vehicles](Vehicles), [Fuel](Fuel) and [Car Batteries & Starters](Car-Batteries-and-Starters).

## The ignition switch

A chrome barrel sits just left of the binnacle. With the key out (`OFF`) it is an empty cylinder with a black keyway; with the key in, its brass bow stands across the barrel and turns with it, and switching off turns it back to `OFF` before it comes out. Three ticks sit around it, `OFF`, `ACC` and `START` from left round to right, as on a real barrel, and the key turns to the one it is in; the lit tick is grey, amber or red to match. The key goes to `START` while the starter turns, then springs back to `ACC` and stays there while the engine runs, the tick turning green. Getting into a car, the key is already where the car's state says it is.

On a vehicle with an ignition lock (see [Repairing & Locks](Repairing-and-Locks)) the barrel also shows how it stands. The brass key is drawn only while you carry that vehicle's key; without it the keyway stays empty, and trying to start makes the barrel shake against the lock while the lamps do their bulb check. A **hotwired** vehicle has no key in it at all: four loose wires hang under the barrel, bare copper at their ends, in colours that are always the same for that vehicle, and they sway as it corners. Holding `Y` swings two of the ends together; they spark with a snap, and only then does the starter turn. When the twist does not catch, the same spark flies, the wires spring apart and the lamps dip and flicker out. A **forced** barrel has a gouged, bent slot, and the blade of your Screwdriver sits in it and turns to `START` while the engine cranks; lock picks show in the keyway the same way for the one start they give. Aircraft, which have no ignition lock, show the key as before.

## Turning the key

The key has two positions before the engine. With the engine off, a tap of `Y` as the driver turns it to **ACC**: the dashboard wakes with the 0.7 second bulb check, and a second tap switches it off again. Holding `Y` for 0.3 seconds goes through ACC and cranks the engine; a start that fails leaves the key in ACC. Pressing `Y` while the engine runs stops it and takes the key fully off. ACC drains the battery slowly (see [Car Batteries & Starters](Car-Batteries-and-Starters)) and stays on when you get out, like the headlights.

Each turn of the key has a sound that goes with what the dashboard shows, heard by the driver: a relay clunk for ACC; a starter whirr that speeds up as the engine catches; weak solenoid chatter on a flat battery; a solid clunk on every try with a dead starter motor; an uneven grinding with a wrecked engine; an even crank that never catches on an empty tank; and a shudder that slows and ends in a clunk when the engine stalls. With no battery there is no sound at all.

Cranking plays the outcome:

- **It starts.** Every lamp lights for 0.7 seconds, the bulb check, the starter turns, the needle catches and settles at idle.
- **No battery.** Nothing happens at all: the dashboard stays dark, and only the action text tells you to fit one.
- **Flat battery** (under 10 %). The backlight flickers, the starter solenoid clicks and the rev needle twitches with each click while the voltmeter sags. The action text reads *The battery is flat* and says how to swap it.
- **Wrecked engine** (300 health or less). The bulbs check, the starter grinds unevenly for 2 seconds and the engine lamp stays lit for 4 seconds.
- **Empty tank.** The bulbs check, the starter turns evenly for 2 seconds and never catches, and the fuel lamp stays lit for 4 seconds.
- **Dead starter motor.** The engine only clicks and the message says so; see [Car Batteries & Starters](Car-Batteries-and-Starters).

The battery is checked first, then damage and fuel, then the starter motor, so a car with a flat battery shows nothing about its other faults until it has a charge.

## Stalling

When the engine dies under you, the rev needle drops, the engine lamp lights for a second and a half (not for an empty tank, which is no fault), and the lamp for the cause flashes red for 4 seconds: the fuel lamp for an empty tank, the engine lamp for damage, a plain stall, or a battery pulled or flattened by an [EMP](Explosives).

## Other vehicles

Each has the ignition switch at its left end and lights up with the key like the car's.

- **Motorbikes**: two chrome pods on a bracket. The speedometer with its digital readout in the large one, the rev counter in the small one, and between them the fuel level as a row of eight LCD bars (the last bar turns red and blinks at 15 % or less) over three lamps: engine, fuel and headlamp. A bike has no door lamp and no voltmeter.
- **Boats**: a navy helm console with a brass rim and white-faced dials. The log on the left reads **knots**, its scale following the boat's top speed; the rev counter is on the right. Between them a compass strip slides under a fixed red line (`N`, `E`, `S`, `W` and the tens of degrees between: `3` is 30 degrees), over the fuel gauge and the engine, fuel and headlamp lamps.
- **Helicopters**: a flat panel. A compass strip runs over five instruments: airspeed in knots (0 to 120, green in the normal range), the artificial horizon (blue sky over brown ground, tilting against your bank and sinking as the nose rises), the altimeter in feet above sea level (the long hand turns once per 1,000 ft, the short one once per 10,000 ft, with the figure in digits), vertical speed in thousands of feet a minute (level at nine o'clock, up for a climb), and rotor speed in percent with a green band from 90 to 110. On the right the fuel gauge sits over a panel of captions: `ENG`, `FUEL`, `LTS` and `DOOR` light like the car's lamps, and `ROTOR` flashes red while the engine runs and the rotor turns under 80 %, too slowly to fly. The armed Hunter has a slightly wider panel: a weapon temperature gauge marked `WPN` sits beside the fuel gauge, and a `WPN OVHT` caption beside `ROTOR` (see [Weapon temperature](#weapon-temperature)).
- **Planes**: the same panel with airspeed to 180 knots, the horizon, the altimeter, a directional gyro (the compass card turns under a fixed aircraft) and vertical speed. On the right the fuel gauge and an engine rev gauge, which rises on the throttle, sit over the captions; `GEAR` is green while the undercarriage is down and dark with it up.
- **Sports cars** (Infernus, Cheetah, Turismo, Banshee, Bullet, Super GT, Comet, ZR-350, Jester, Elegy, Sultan, Uranus, Flash, Euros, Alpha, Phoenix, Buffalo and the Hotring Racers): a low carbon binnacle with a red lip. The rev counter is the large dial in the middle, reading to 9, with the gear in a window on its face (`R` in reverse) and a shift light that flashes red as the needle reaches the red at the top of a gear. The speedometer sits smaller on the left; the fuel gauge, voltmeter and the six lamps are on the right.
- **Classics** (Hermes, Hustler, Broadway, Hotknife, Tornado, Voodoo, Oceanic, Glendale, Savanna, Blade, Remington, Buccaneer, Slamvan, Walton): an oxblood binnacle in a chrome frame with ivory faces. The speedometer is a strip: the scale printed along a long window with a red bar sliding across it. There is no rev counter. A round fuel gauge sits at the left end and a voltmeter at the right, the six lamps under the strip.
- **4x4s** (Mesa, Patriot, Sandking, the Ranchers, Ranger, Bandito, BF Injection, the Monsters, Huntley, Landstalker): a squared cluster with a sand-coloured lip. Between the speedometer and the rev counter sit two inclinometers: the vehicle seen from behind leaning with its roll, and seen from the side tipping with its pitch, each against a scale of 45 degrees either way with the angle in digits. They are pendulums and read with the key out. Fuel and volts are bars under them, over the six lamps.
- **Heavy trucks and buses** (Linerunner, Roadtrain, Flatbed, Yankee, Dumper, Packer, Barracks, DFT-30, Cement Truck, Trashmaster, Petrol tanker, Bus, Coach, School Bus, the Firetrucks, Benson, Mule, Securicar, Enforcer, Tow Truck, Boxville, Dune): a wide flat panel. A large speedometer, a diesel's rev counter reading to 3,000 with a green economy band, the fuel gauge and voltmeter between them, and the six lamps each behind a square window.
- **Plant** (Tractor, Combine, Dozer, Forklift, Mower, Sweeper, Tug, Baggage, Caddy, Kart, Steamroller): a small steel plate under a strip of hazard tape. One dial, the rev counter, with the speed in digits on its face; the fuel level in a sight tube beside it, amber and red when low; four lamps (engine, fuel, headlamp, handbrake). No voltmeter and no door lamp.
- **Armoured vehicles** (Rhino, APC-30, S.W.A.T.): an olive plate riveted along its edges. The hull's heading on a compass strip across the top, the speedometer and rev counter printed in pale green, the fuel gauge between them, and the warnings as captions: `ENG`, `FUEL`, `LTS`, `BATT` and `BRK`. The Rhino adds a gun temperature gauge marked `GUN` beside the fuel gauge and a sixth caption, `OVHT` (see [Weapon temperature](#weapon-temperature)).
- **Scooters** (Faggio, Pizzaboy): one round pod in a mint rim. The speedometer fills it, the fuel level is an arc of six LCD segments round the bottom of the dial (the last one turns red and blinks at 15 % or less) with the fuel lamp above it, and the engine and headlamp lamps sit either side. No rev counter.
- **Quad**: one orange pod, all LCD. The speed in large digits, the revs as an arc of segments over it (the last ones red), the fuel as a row of eight bars under it, and four lamps: engine, fuel, headlamp and handbrake.
- **Hovercraft** (Vortex): a grey console with an orange rim. Its speed reads in km/h, as it crosses land too; on the right the lift fan's speed in percent, green from 60. Between them the compass strip over the fuel gauge and the engine, fuel and headlamp lamps.
- **Jets** (Hydra, Shamal, AT-400, Andromada): the plane's panel in blue-grey, with airspeed to 400 knots and a thrust gauge in percent in place of the engine revs. The armed Hydra has a slightly wider panel: a weapon temperature gauge marked `WPN` is a third small gauge beside fuel and thrust, and a `WPN OVHT` caption sits beside `GEAR` (see [Weapon temperature](#weapon-temperature)).

The flight and compass instruments are mechanical and keep reading with the key off; only their backlight and digits need power.

## Weapon temperature {#weapon-temperature}

The three armed vehicles (the Rhino, the Hunter and the Hydra) read the heat of their weapons on the dashboard itself, where the standalone red bar used to cover it. A small gauge like the fuel gauge runs from `C` (cold) on the left to `H` (hot) on the right, its last fifth marked red; the needle jumps up with every shot and sinks back as the weapon cools. Once the needle is in the red (over 80 % of what the weapon stands) the overheat caption flashes red fast: `OVHT` in the Rhino, `WPN OVHT` in the Hunter and the Hydra. Past the hot end the vehicle blows up, so stop firing while the caption flashes. Like every other instrument the gauge and its caption need the ignition on, and the caption lights with the others in the bulb check. The rules are under [Vehicles](Vehicles#overheating).
