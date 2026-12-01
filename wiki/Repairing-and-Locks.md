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

- **Tyres**: with the engine off, hold a Tyre Wrench beside a wheel (not at the front or rear) and press `F`. The camera moves to the hub: click a lug nut, or pick one with `A` and `D`, and hold the mouse button to undo it; do all of them and the wheel comes off as a wheel item, flat if the tyre was burst. To fit one, put a wheel on the ground within 3 m of the bare hub, then hold the Tyre Wrench and press `F` again and thread the nuts back on. A car with no wheels left freezes after two seconds.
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

Stand at the driver's door (or the rear for the trunk) and press `F` with the tool in your hands. A 3 second bar runs, then the lock is broken: the vehicle is unlocked, any key made for it stops working, and a keypad on it is removed.

| Tool | Breaks |
|:--|:--|
| ![Crowbar](images/items/18634_gtasacrowbar1.png) Crowbar | A plain lock only. A custom lock *cannot be broken* with it |
| ![Electronic Lockpick](images/items/20281_lockpick.png) Electronic Lockpick | Any lock |

The Electronic Lockpick is made at a [Workbench](Workbench).

### Locksmithing

![Locksmith Kit](images/items/20257_locksmith_kit.png) ![Key](images/items/11746_doorkey1.png) ![Lock and Chain](images/items/20260_lock_chain.png) ![Combination Padlock](images/items/20261_combo_padlock.png)

- **Locksmith Kit**: hold it at the driver's door of an unlocked or plainly locked vehicle that has doors and press `F`. After 3 seconds the kit is used up, the vehicle gets a custom lock and you are handed a **Key** cut to it. A vehicle that already has a custom lock is refused (*already locked*), as are vehicles without doors.
- **Key**: hold the matching key at the driver's door and press `F` to lock or unlock. A key for another vehicle says it doesn't fit, a blank key says it is not cut. Extra copies are made by [Constructing](Constructing) a key copy.
- **Padlock**: combine it with a Locksmith Kit ([Combining](Combining)) to cut it a key: both are kept, the padlock shows as *Padlock (Keyed)* and you get a *Padlock Key*. Doing it again gives the padlock a new lock and a new key; older keys stop fitting.
- **Lock and Chain**: the lock for vehicles with no doors (bikes, quads, boats, open vehicles), which a kit refuses. Combine a **Chain** with a keyed Padlock to make one (a padlock without a key is refused, and once on the chain it can't be re-keyed). Use it at the vehicle like a kit: after 3 seconds it is used up and the vehicle is locked to the padlock's key, which opens and locks it from then on. It does not work on vehicles with doors.
- **Combination Padlock**: comes open, its own four-digit code on its dials. *Use* it to see it up close: Left/Right picks a dial, Up/Down or a digit turns it, `S` spins them all. While it is open, `R` makes the dials the new code and `Space` swings the shackle back and pushes it down to lock it; then turn the dials to hide the code. On a locked one `Space` pushes the shackle: with the code on the dials it springs up and turns out, otherwise it stays shut. Combine an open one with a Chain for a **Combination Lock and Chain**, fitted like a Lock and Chain: getting on the vehicle asks for the code, the right code unlocks it for the ride, and it locks again when the rider gets off. A Crowbar or Lock Breaker breaks it like any lock.
- **Locksmith Kit** itself is made at a [Workbench](Workbench) from a Key and a Motor.

### From inside

Any occupant can lock or unlock a vehicle without a key with `/lock` or the vehicle Sub-mission control (see [Controls](Controls)). The vehicle gets the custom lock if it already has a key, the plain lock if not.

### Caravan doors

The walk-in Airstream trailer has its lock at its door. Keys, kits, chains and break-in tools work within reach of the door, inside or outside. A [Keypad](Keypads) or Advanced Keypad can be fitted to the door (a 6 second job at the door, the item is used up) and then takes a four digit code.

## Armour

While a metal defence is welded onto the Airstream, the Crowbar and the Electronic Lockpick are refused at its door (*The door is armoured, a crowbar will not work*); see [Vehicle Armour](Vehicle-Armour).
