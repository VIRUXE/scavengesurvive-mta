# Repairing & Locks

Tools you hold are used at a vehicle by standing next to it and pressing the interact key (`F`). Where you stand matters: the front is the bonnet (repairs), the driver's side (left) is the door lock, and the rear is the trunk. See [Vehicles](Vehicles) for the rest and [Tools](Tools) for the tools themselves.

## Repairing

![Spanner](images/items/19627_wrench1.png) ![Screwdriver](images/items/18644_screwdriver1.png) ![Hammer](images/items/18635_gtasahammer1.png) ![Ratchet](images/items/20236_ratchet.png)

Stand at the front of the vehicle with the right tool in your hands and press `F`. The bonnet has to be open already (empty hands, a tap of `F`); a vehicle whose engine has no bonnet that opens (Hotknife, Bullet, Bus, Coach, Camper, Tug, Sweeper, the fire trucks...) is repaired straight away. After 3 seconds (shorter with the Repair [skill](Skills)) the vehicle gains 150 health, up to a field-repair limit of 990 out of 1000. The tool you need depends on how damaged it is, and it changes as it heals, so you repair in stages:

| Vehicle health | Tool |
|:--|:--|
| under 450 (very broken) | Spanner |
| 450 to 649 | Screwdriver |
| 650 to 799 | Hammer |
| 800 to 989 | Ratchet |
| 990 and over | fully repaired |

The wrong tool says *You need another tool*. When you get into the driver's seat a tip tells you how broken the vehicle is. Under 450 health the engine can cut out at speed, and under 300 it will not run at all.

- **Tyres**: with the engine off, hold a Tyre Wrench beside a wheel (not at the front or rear) and press `F`. The camera moves to the hub: click a lug nut, or pick one with `A` and `D`, and hold the mouse button to undo it; do all of them and the wheel comes off as a wheel item, flat if the tyre was burst. To fit one, put a wheel on the ground within 3 m of the bare hub, then hold the Tyre Wrench and press `F` again and thread the nuts back on. A car with no wheels left drops onto its hubs and freezes there.
  A vehicle only takes the wheel of its own style, and there are fifteen. Ten are shared by many vehicles: Saloon, Classic, Sport, Small Car, Alloy, Light Van, Light Truck, Offroad, Truck and Steel Rim. Five belong to a few vehicles each: the Heavy Plant Wheel (Dumper, Dozer), the Monster Truck Wheel (the three monster trucks), the Tractor Wheel (Tractor, Combine Harvester), the Kart Wheel (Kart) and the Racing Wheel (the Hotring Racers). A Truck Wheel does not go on an Infernus, nor a Sport Wheel on a Dumper. The Wheel column of the table in [Vehicles](Vehicles) names the wheel each car, truck and trailer takes, each wheel's page lists the vehicles it fits, and in game the vehicle tells you (*This vehicle takes a Saloon Wheel*) when you try it with the wrong wheel or with none nearby. Wheels found as loot come in all fifteen styles, the common cars' wheels most often and the five special ones rarely.
  Vehicle wheels retain their original designs with HD tyre, rim and brake textures at four times the original resolution. This also covers bicycles, motorbikes, trucks, trailers, aircraft landing gear and all 17 upgrade wheels. The wheel items use the same shared tyre artwork.
- **Headlights**: hold a Headlight at the front. A broken light is replaced and the item is used up.
- **Battery and starter motor**: with empty hands a tap of `F` at the front opens the bonnet, or lifts a loose battery or a loose starter motor into your hands. A Battery or Starter Motor in hand goes into its empty slot loose with a tap. Hold `F` with a Ratchet at the open bonnet for a menu: repair the engine, or tighten or unbolt those parts. See [Car Batteries & Starters](Car-Batteries-and-Starters).

## Locks

A vehicle is in one of three states:

| State | Meaning |
|:--|:--|
| Unlocked | Anyone can get in and open the trunk |
| Locked | A plain lock, set when the vehicle spawned damaged or when someone locks it from inside. *Door locked, use a Crowbar* |
| Custom lock | Locked with a Locksmith Kit or a Lock and Chain. *Door locked with custom lock* |

A locked vehicle cannot be entered and its trunk will not open.

A lock only covers what is still there. A car or truck that has lost a side door (knocked off in a crash or taken off with a Ratchet, see [Vehicle Salvage Parts](Vehicle-Salvage-Parts)) can still be locked and stays locked, but the gap is fair game: anyone can get in through it, and drag out whoever sits in the seat by it. The other doors and the bonnet stay locked. In the same way, a vehicle whose trunk lid or tailgate has come off has its trunk open to anyone. A trunk that never had a lid (a bus's side lockers, the Infernus's front trunk, the back of a box van or a fire truck's lockers) stays behind the lock. Once every door and the trunk lid are gone there is nothing left to lock, and the lock is refused. Putting a part back on closes the gap.

### Breaking in

There are two ways into a locked vehicle without its key: pick the lock, which leaves it whole, or force it with a Screwdriver, which ruins it. Stand at the driver's door (or the rear for the trunk) and press `F` with the tool in your hands. Both are done by hand, on a close-up of the lock, and both stop if you walk off, put the tool away or a wall comes between you and the lock.

| Tool | What it does |
|:--|:--|
| ![Manual Lock Pick Kit](images/items/20257_locksmith_kit.png) Manual Lock Pick Kit | Picks any keyed lock. Its picks wear and can snap |
| ![Electronic Lock Pick Kit](images/items/20281_lockpick.png) Electronic Lock Pick Kit | Picks any lock with help, and is the only tool for a keypad door. Five charges, one per lock tried; a Tool Battery charges it again |
| ![Screwdriver](images/items/18644_screwdriver1.png) Screwdriver | Forces a door lock or a trunk lock. That lock never works again |

A Crowbar no longer opens vehicle locks.

#### Picking a lock

A lock is a row of pins. The mouse wheel (or `W`/`S`) turns the tension wrench, the mouse (or `A`/`D`) moves the pick from pin to pin, and holding the mouse button lifts the pin under it.

- With too little tension every pin is springy and nothing holds. With the right tension exactly one pin **binds**: it lifts slowly instead of springing.
- Lift the binding pin until it **clicks**, and let go on the click. It stays up, the plug turns a little and the next pin binds. Lifted past the click the pin is **overset** and jams: ease the tension off to free it.
- Ease off too far and the pins you have set fall back, one after another.
- With too much tension several pins bind at once, the lock creaks and the pick wears; much too much and the pick snaps.
- Better locks have **spool pins**: a duller, deeper click with the pin stuck short of its place. Ease the tension to the very bottom of where pins still bind and lift through it.

Nothing on screen shows where a pin sets: you pick by ear and by how the pin moves. A lock is the same lock every time, so one you have opened before is one you know, until it is keyed anew.

| Lock | Pins | Notes |
|:--|:--|:--|
| Factory lock (plain lock) | 3 | Forgiving. The wrench tells you *Too loose*, *Holding* or *Too tight* |
| Padlock of a Lock and Chain, keyed or combination | 4 | Also tells you how the wrench sits. The chain comes off for the ride; its key or code still works |
| Locksmith Kit lock | 5 | Tighter, one spool pin |

A picked lock is left as its key leaves it: open and whole. Keys cut for it still fit, and it can be locked again. Each success teaches [Lockpicking](Skills); a pick that snaps takes a third of the kit with it, and a kit lasts about a hundred pins set.

The Electronic Lock Pick Kit plays the same lock for you in part: it holds the tension, lights the binding pin and never snaps. It holds five charges, and every lock tried costs one, opened or not; its name shows what is left, as in *Electronic Lock Pick Kit (3/5)*. A flat kit charges again from a [Tool Battery](Tool-Battery): with the kit in hand, press `F` at the battery lying on the ground. The battery is used up and gives its share of a full kit (a full battery fills it, one at a third gives two charges); a kit that is already full refuses it.

The Manual Lock Pick Kit is found as loot and filed out of Refined Metal at a [Workbench](Workbench) with a Hammer; the Electronic one is made at a Workbench.

#### Forcing a lock

A Screwdriver is driven into the keyway and twisted until the lock gives. First **drive** it in: a marker runs to and fro along a bar, and a blow (click) lands as hard as the marker is near the middle; a blow at either end glances off. Then **twist**: holding the button winds force on, letting go eases it, and the lock gives while the needle stays inside a band that wanders. Well above the band the blade cams out, which loses ground.

It is loud: every blow carries about 60 m. Every slip wears the Screwdriver's tip, and one Screwdriver forces about ten locks.

- A forced **door lock** leaves the vehicle open for good. It cannot be locked with a key or from inside, and a Locksmith Kit cannot give it a new lock.
- The **trunk** has its own lock. Forced, the trunk opens and stays open to anyone, while the doors stay locked.
- A keypad door and a Lock and Chain give a Screwdriver nothing to turn (a Lock Pick Kit opens the chain's padlock; only the Electronic one opens a keypad door). An armoured door cannot be reached.

### Ignition and hotwiring

Every vehicle with an engine and an ignition lock has a key: cars, trucks, vans, motorbikes, quads and boats. Pushbikes, aircraft and trailers have none and start as before. The key that works the doors is the key that starts the engine, and it only has to be carried, not held.

About one freshly spawned vehicle in eight with a glovebox has its key in it. Vehicles that players had already driven away from where they were found when ignitions arrived count as hotwired; every other vehicle needs its key.

Without the key, hold the engine key (`Y`) from the driver's seat with a tool in hand:

| In hand | What happens | Afterwards |
|:--|:--|:--|
| Manual or Electronic Lock Pick Kit | The ignition barrel is picked like a door lock | Starts once. The barrel is untouched and the key still works |
| Screwdriver: *trace the wires* | The column cover comes off and you hotwire the loom | **Hotwired**: the wires are twisted on every start, which sometimes only sparks. A key does nothing until the wiring is put back |
| Screwdriver: *force the barrel* | The barrel is forced, as a door lock is | **Forced**: any Screwdriver in hand starts it from now on, and no key ever will |
| Nothing (motorbikes, quads) | The loom behind the headlamp is in reach: hotwire it bare-handed | Hotwired |

**Hotwiring.** Bare wire ends hang from the loom. Click one end, then another, to touch them together. Somewhere among them are the battery, ignition and starter wires (a truck also has a relay that must be live first):

- battery + ignition: the dash lights and the pair stays twisted;
- then the starter wire to the live bundle: the engine cranks, and the vehicle is hotwired;
- battery + starter too early: the starter whirrs and nothing fires, which at least tells you which wire it is;
- battery + a ground wire: a short. It drains the battery, and the third one blows a fuse that kills the loom for five minutes;
- a sports car has an immobiliser wire among the decoys.

A vehicle's wires are the same wires every time. With [Hotwiring](Skills) at Intermediate the insulation colours show, and from Experienced dead ends are greyed out.

| Vehicle | Barrel | Loom |
|:--|:--|:--|
| Motorbike, quad | 3 pins | 3 wires, no decoys |
| Old cars and pickups, boats | 4 pins | 3 wires + 2 decoys |
| Ordinary cars | 5 pins, 1 spool | 3 wires + 4 decoys |
| Trucks and vans | 5 pins, 1 spool | 4 wires + 4 decoys |
| Sports cars | 6 pins, 2 spools | 4 wires + 6 decoys, immobiliser |

**Putting the wiring back.** In a hotwired vehicle, hold `Y` with a Screwdriver in hand and choose *Put the wiring back*: pull the twisted wires apart in the right order (starter first, battery last; out of turn it shorts). The ignition is whole again and a key works.

### Car alarms

Some vehicles were built with an alarm, and it still works while the battery is connected and has charge. Old cars and pickups, motorbikes, quads and boats have none; about a quarter of trucks and vans do, four ordinary cars in ten, and nine sports cars in ten. Which ones is fixed per vehicle, so a car that stayed quiet once always will.

| What you did | Chance it goes off |
|:--|:--|
| A pick snapped in the lock | 35% |
| A door, trunk or ignition lock forced with a Screwdriver | 60% |
| A short while hotwiring | 15% each |
| The immobiliser wire touched (sports cars) | always |

The siren carries about 150 m and the lights flash for 25 seconds. Only the vehicle's own key quiets it early, at the door or in the ignition; a forced or hotwired start leaves it ringing.

### Locksmithing

![Locksmith Kit](images/items/20257_locksmith_kit.png) ![Key](images/items/11746_doorkey1.png) ![Lock and Chain](images/items/20260_lock_chain.png) ![Combination Padlock](images/items/20261_combo_padlock.png)

- **Locksmith Kit**: hold it at the driver's door of a vehicle that has doors and press `F`. After 3 seconds the kit is used up, the vehicle gets a custom lock and you are handed a **Key** cut to it: one key for the doors and the ignition. Any key cut for it before stops fitting. A vehicle with a keypad or without doors is refused, and so is one whose door lock has been forced. A hotwired vehicle can be keyed, but its key will not start it until the wiring is put back. The kit also works from the driver's seat, on the ignition barrel: hold it and hold `Y` for the same new key, unless the barrel has been forced.
- **Key**: hold the matching key at the driver's door and press `F` to lock or unlock. A key for another vehicle says it doesn't fit, a blank key says it is not cut. Extra copies are made by [Constructing](Constructing) a key copy. Choose *Rename* on a key in your inventory to name it (shown after its kind, e.g. *Car Key (Home)*; a blank name clears it). A copy starts unnamed.
- **Padlock**: combine it with a Locksmith Kit ([Combining](Combining)), or lay the two alone in a [Workbench](Workbench) and work it with a tool, to cut it a key: both are kept, the padlock shows as *Padlock (Keyed)* and you get a *Padlock Key*. Doing it again gives the padlock a new lock and a new key; older keys stop fitting.
- **Lock and Chain**: the lock for vehicles with no doors (bikes, quads, boats, open vehicles), which a kit refuses. Combine a **Chain** with a keyed Padlock to make one (a padlock without a key is refused, and once on the chain it can't be re-keyed). Use it at the vehicle like a kit: after 3 seconds it is used up and the vehicle is locked to the padlock's key, which opens and locks it from then on. It does not work on vehicles with doors.
- **Combination Padlock**: comes open, its own four-digit code on its dials. *Use* it to see it up close: Left/Right picks a dial, Up/Down or a digit turns it, `S` spins them all. While it is open, `R` makes the dials the new code and `Space` swings the shackle back and pushes it down to lock it; then turn the dials to hide the code. On a locked one `Space` pushes the shackle: with the code on the dials it springs up and turns out, otherwise it stays shut. Combine an open one with a Chain for a **Combination Lock and Chain**, fitted like a Lock and Chain: getting on the vehicle asks for the code, the right code unlocks it for the ride, and it locks again when the rider gets off. 
- **Locksmith Kit** itself is made at a [Workbench](Workbench) from a Key and a Motor.

### From inside

Any occupant can lock or unlock a vehicle without a key with `/lock` or the vehicle Sub-mission control (see [Controls](Controls)). The vehicle gets the custom lock if a Locksmith Kit fitted one, the plain lock if not. A vehicle whose door lock has been forced does not lock at all.

### Caravan doors

The walk-in Airstream trailer has its lock at its door. Keys, kits, chains, lock pick kits and the Screwdriver work within reach of the door, inside or outside. A [Keypad](Keypads) or Advanced Keypad can be fitted to the door (a 6 second job at the door, the item is used up) and then takes a four digit code.

## Armour

While a metal defence is welded onto the Airstream, the lock pick kits and the Screwdriver are refused at its door (*The door is armoured: its lock cannot be reached*); see [Vehicle Armour](Vehicle-Armour).
