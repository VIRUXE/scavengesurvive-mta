# Radio

![Radio](images/items/2966_mobile1993b.png)

Radio chat (`/r`), radio voice and the broadcast stations need a **radio**: a device you carry, place or sit in, switched on and with power. Nobody has a free built-in radio any more. The frequency is set on the device and stays with it, not with your character. Local (`/l`) and global (`/g`) chat need no radio.

Without a working radio, `/r`, radio mode and radio voice are refused with a message saying so. Who reads each chat mode and how the lines look are on [Chat](Chat); the commands on [Commands](Commands).

## Devices

| Device | Sends | Reach | Power | Notes |
|:--|:--|--:|:--|:--|
| Radio (handheld) | yes | 800 m | [Tool Battery](Tool-Battery), 120 minutes switched on | Plays stations; speaker or earpiece. |
| Field Radio | yes | 3,000 m | Tool Battery, 180 minutes | Plays stations; speaker or earpiece. |
| Satellite Phone | yes | unlimited, no mast needed | Tool Battery, 45 minutes | Only works outdoors under open sky. Very rare: at most one on the server from loot. |
| Boombox | no, receives only | heard 45 m around | Tool Battery, 90 minutes | Plays stations aloud for everyone near. |
| Radio Set | yes | 5,000 m | A fuelled running [Generator](Generator) within 8 m, or a building with the mains on | Placed. Two-way or Broadcast mode. |
| Antenna Mast | none | none | none | Placed within 6 m of a Radio Set: the set reaches half as far again (x1.5). |

The minutes are for a full Tool Battery; a radio that is switched off uses none.

## Power

A carried radio runs on a [Tool Battery](Tool-Battery) fitted in it. Fit or take out the battery from the radio panel (*Put battery in* / *Take battery out*) with a battery in your hands or inventory. A radio that is switched on without power has a blank display, and the panel says why in red. A Radio Set has no battery: it needs a fuelled running Generator within 8 m, or a building whose mains are on.

## Reach and signal

Signal quality falls with distance, from 1 at the transmitter to 0 at the edge of its reach. Below 0.3, text arrives garbled (letters replaced by dots) and voice is quieter, with static. Two radios hear each other when their frequencies are less than 0.05 MHz apart.

A radio that is on is heard by people standing near it through its speaker, lines and voice alike. Earpiece mode on the handheld Radio and the Field Radio keeps it private.

### Masts

Eight world masts repeat any transmission they hear, each with 3,500 m of reach, but only while their power site is lit. A site is lit by plugging a fuelled Generator into its mains box.

| Mast | Mains box |
|:--|:--|
| Los Santos airport radar | LS airport fuel pump |
| Mulholland radar mast | East Los Santos project car park |
| San Fierro airport radar | SF airport fuel pump |
| Missionary Hill transmitter | SF airport fuel pump |
| Downtown San Fierro roof mast | SF airport fuel pump |
| The Big Ear | Fort Carson drive-in |
| Area 69 radar | Verdant Meadows fuel pump |
| Las Venturas airport radar | LV airport fuel pump |

With none lit, a radio carries only its own reach.

## Stations

Six fixed frequencies carry broadcast stations. A station is on air only while its transmitter's power site is lit, except the emergency loop. Stations play on devices marked "plays stations" above. Their frequencies are reserved: nobody can broadcast on them.

| Frequency | Station | On air while lit |
|--:|:--|:--|
| 88.3 | Emergency Broadcast (civil defence films) | always |
| 91.7 | Capitol Wire | LS airport |
| 95.2 | Static Orbit | Area 69 (Verdant Meadows pump) |
| 101.4 | Jazz Age Ballroom | LV airport |
| 104.6 | Blue Parlor Radio | Missionary Hill (SF airport pump) |
| 107.2 | Midnight Readings | the Big Ear (Fort Carson drive-in) |

All the audio is public domain or CC0. The audio files are not on the server yet, so the stations are silent for now; the transmitters, tuning and seek already work.

## Vehicle radios

Vehicles have a radio built in, no item needed. It works with the key in ACC or the engine running and a battery in the bay, and adds to the battery drain while it is on. The kind depends on the dashboard design (see [Vehicles](Vehicles)):

| Vehicles | Radio | Reach |
|:--|:--|--:|
| Classic, standard and sports cars | Car radio, receives only (stations and listening in on a frequency) | none |
| Off-road, trucks, plant | CB radio, two-way, also plays stations | 2,500 m |
| Boats, hovercraft | Marine radio, two-way, also plays stations | 2,500 m |
| Helicopters, planes, jets, tank | Comms, two-way, no stations | 4,000 m, and further with altitude |
| Police, ambulance, fire and army vehicles | Dispatch radio, two-way, no stations | 3,000 m |
| Motorbikes, scooters, quads | none: carry a handheld | none |

The dispatch radio is on the Police 1 to 3, Ranger, Enforcer, FBI Truck, FBI Rancher, HPV1000, Ambulance, Firetruck, Barracks, Patriot, SWAT, Coastguard, Predator and Police Maverick. Drivers see the radio on the dashboard.

## Radio Set and Broadcast

The Radio Set is placed in the world. In two-way mode it works like any radio with a long reach. In **Broadcast** mode your voice and radio lines go one way to everyone tuned to its frequency; only one broadcaster can use a frequency, and the station frequencies are refused. Put an **Antenna Mast** within 6 m to stretch its reach by half.

## Opening the panel

Press `R` or type `/radio` to open the panel of your **active** radio (with a reloadable firearm in hand, hold `R` for a moment; a tap reloads). Close it with Escape or the Close button.

With several radios switched on, the active one is **the one you switched on first**: it is the radio you talk on and the one shown on the HUD, wherever you carry it (hand, pocket or bag). The others only listen, each on its own frequency, and their panel says so. Switch the first one off and the next one you switched on takes over; if it cannot send (a Boombox, a flat battery) the next one that can is used. A line that reaches two of your radios is heard once, at the better signal. With no radio switched on, `R` opens the vehicle's radio when you are seated in one that has it, otherwise the one you opened last.

Your radios are any radio on you (hands, pockets, bag), the vehicle's, and a placed set or radio within arm's reach. With several, left and right switch between them in the panel. You can also use a radio you hold, pick *Radio settings* or *Turn on* / *Turn off* on its row in the [inventory](Inventory), or choose *Use radio* in the interaction menu of a placed one.

<!-- shot:shot-radio-panel -->

The panel sets:

- **Power**: on or off.
- **Frequency** from 87.5 to 108.0: the knob steps 0.5, the mouse wheel over it fine-tunes by 0.01, or click the frequency to type one.
- Three **memory** buttons: hold one to store the frequency, press it to recall.
- **Seek** to the next station on air.
- **Volume** from 0 to 10.
- **Speaker or earpiece** (handheld Radio and Field Radio).
- **Two-way or Broadcast** (Radio Set).
- **Battery** in or out.

Settings are saved on the device. A carried radio can only be tuned while you **hold it in your hand**: in a pocket, in a bag, worn, or lying on the ground within reach it can still be switched on and off, and have its volume, earpiece, battery and memory-store changed, but the knob, fine tuning, typing, seek, memory recall and `/freq` are refused with *Hold the radio in your hand to tune it*. A Radio Set and vehicle radios are tuned as they are.

While one of your radios is on, the HUD shows its face at the bottom left of the screen, and each kind of radio has its own: the handheld is a rubber walkie-talkie with a green display, the Field Radio an olive army set with a drum counter and a needle meter, the Satellite Phone a brick phone with an amber display and keypad, the Boombox has its two speakers and cassette door, the Radio Set a wooden case with a lit dial, and a passenger sees the vehicle's dashboard deck. Every face shows the frequency, the station name or TWO-WAY, the signal, the battery on battery sets and a transmit light.

## Commands

| Command | What it does |
|:--|:--|
| `/radio` | Opens the panel of your active radio. |
| `/radio on`, `/radio off` | Switches the active radio on or off. |
| `/freq <87.5-108.0>` | Tunes the active radio; a carried radio must be in your hand. |
| `/r [text]` | Radio chat; see [Chat](Chat). |

## Making the Radio Set and Antenna Mast

Both are made on the ground: hold the tool, drop the ingredients close together, stand next to them and hold `F` for about 25 seconds. The in-game `/recipes` window lists them.

| Item | Tool | Ingredients |
|:--|:--|:--|
| Radio Set | [Screwdriver](Screwdriver) | [Small Amp](Small-Amp), [Receiver](Receiver), [Power Supply](Power-Supply), [Fuse Box](Fuse-Box) |
| Antenna Mast | [Hammer](Hammer) | [Metal Frame](Metal-Frame), 2 [Refined Metal](Refined-Metal), 2 [Scrap Metal](Scrap-Metal) |

## Where to find them

Each number is the chance, in percent, of a loot roll in that table.

| Item | Found in |
|:--|:--|
| Radio | police 12, civilian 4, industrial 3, survivor 3 (world loot) |
| Field Radio | military 3 (world) and 2 (vehicles), police 2 (world) |
| Boombox | civilian 3 and survivor 2 (world), civilian 1.5 (vehicles) |
| Satellite Phone | military 0.1 (world and vehicles), police 0.05 (world); never more than one on the server |
| Small Amp | civilian 3 and industrial 3 (world), civilian 1 (vehicles) |
| Receiver | also world civilian 1 |
| Tool Battery | also world civilian 2, police 3 |

See also [Chat](Chat), [Voice](Voice), [Commands](Commands) and [Controls](Controls).
