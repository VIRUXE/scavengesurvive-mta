# Vehicles

![Common vehicles: Sentinel, Bobcat, Rumpo, Sanchez, Moonbeam and Yosemite](images/scenes/vehicles.png)

![Bobcat](images/vehicles/422_bobcat.png)

Cars, trucks, bikes, boats and a few aircraft are scattered around the map. They are the fastest way to travel and their trunks carry a lot, but they need [fuel](Fuel), can be damaged and [repaired](Repairing-and-Locks), and may be locked.

The Marquis sailing yacht has a walk-in cabin below the cockpit, behind a door with a four-pane window. Its four deckhouse windows are real glass, so you can look out at the water from the saloon, which is lined with white painted boards over mahogany. On deck you can see the plank seams and hull lettering. Below deck, the mahogany joinery, striped berth mattress and four-ring galley stove have been repainted at four times their original width and height.

The Hunter attack helicopter's armour, cockpit and rocket pods and its canopy frames have been repainted at four times their original width and height: you can see the panel seams, rivets and fasteners on the olive paint, the launch tubes in the rocket pods and the gauges in the cockpit.

## Driving

`Y` starts or stops the engine (driver only), `N` switches the lights, `R` opens the [radio](Radio), `/lock` or GTA's sub-mission control locks the doors from inside, and the vehicle secondary fire key (`LCtrl` / `Num 0`) hitches a trailer; all of them follow your bindings, see [Controls](Controls). You cannot get in while carrying a bulky item (a wheel, a panel, a box) or while you are busy repairing or refuelling.

The engine will not start with an empty tank, with a flat or missing battery (below), or when the vehicle is badly broken (health under 300). Whenever it refuses, a short red line on screen says why and what to do: no key, a loose or flat battery, an empty tank, a wrecked engine and the tool that repairs it, a dead starter motor (the full list is on [Car Batteries & Starters](Car-Batteries-and-Starters#why-a-car-will-not-start)). Below 450 health the engine can cut out while you drive faster than 30 km/h, more often the worse the damage. A helicopter or plane in the air never stalls from damage: it smokes but keeps flying, and only once it is down on the ground or water does the damage cut its engine. With the engine running the tank slowly drains, quicker at speed and at each type's own consumption; an empty tank stops the engine. A boat with its engine off cannot be reversed either: the reverse control does nothing until the engine runs. When you get in as the driver a tip tells you how broken the vehicle is and which tool repairs it.

Four pages go deeper: [Driver's Dashboard](Drivers-Dashboard) for the warning lamps, rev counter and voltmeter the driver sees, [Car Batteries & Starters](Car-Batteries-and-Starters) for what keeps the engine turning over, [Vehicle Salvage Parts](Vehicle-Salvage-Parts) for the doors, hood, trunk and bumpers that come off every car and go back on, and [Trailers & Towing](Trailers-and-Towing) for the hitch and the Airstream.

## Battery

![Car Battery](images/items/20208_car_battery.png)

Every vehicle with an engine under a bonnet has a battery: cars, trucks, vans, helicopters and planes. Motorbikes, bicycles, boats and the open vehicles without doors (BF Injection, Bandito, Baggage...) have none and need none.

- A vehicle found in the world holds a charge of 15 to 100 %. Below 10 % the engine will not turn over (*The battery is flat*), and a vehicle with no battery does not start at all.
- **Parked**: nothing is lost for 24 hours after the engine last ran; after that the charge drops 1 % per hour.
- **Running**: the engine charges the battery, 10 % per minute while driving (above 5 km/h) and a quarter of that while idling, so an empty battery is full after about ten minutes on the road.
- **Headlights** left on with the engine off drain 12 % per hour from the first second; below 10 % they go out. With the engine off the lights only come on with a battery of 10 % or more.

The **bonnet** of an unlocked vehicle opens and shuts with a tap of `F` at the front with empty hands (a locked vehicle says *The bonnet is locked: unlock the vehicle first*). With the bonnet open:

- a tap of `F` with empty hands lifts a **loose** battery into your hands (labelled with its charge, *Car Battery (63%)*), or a loose starter motor. A tight part stays in the bay until it is unbolted.
- a tap of `F` with a Car Battery in hand puts it into an empty slot loose. The same tap with a Starter Motor puts that in loose.
- press `F` with a **Ratchet** for the available actions: repair the engine when that tool's band applies, unbolt a tight battery or tighten a loose one, and the same for the starter motor. When several actions are available, a shared menu includes nearby ground items and vehicle actions. Scroll to choose and click to confirm; Escape closes it. The engine will not start until a loose part is tightened.

A Car Battery (size 2) keeps its charge while carried; one found as loot holds 15 to 100 %, and a flat one stays flat. Swapping a flat battery for a charged one from another vehicle is the quick way to get a car going. See [Car Batteries & Starters](Car-Batteries-and-Starters).

## EMPs and car batteries

An [EMP](Explosives) switches engines off within 12 m. Its new battery effect also drains an installed Car Battery to 0% and turns the headlights off. The car cannot restart until you fit a charged replacement; taking the flat battery out and reinstalling it does not restore its charge. The flat charge survives a normal server restart.

## Types and spawning

Every vehicle belongs to a **group** (Civilian, Industrial, Medical, Military, Police or Unique), a **type** (car, truck, motorbike, pushbike, helicopter, plane or boat) and a size (small, medium or large). Spawn points are tied to a group and to the types and sizes allowed there. Each type has its own **spawn chance**: the percentage that a given vehicle is allowed when a spawn point picks it. Rare types such as the Rhino are almost never seen. The showroom floors of the Doherty car dealership in San Fierro only ever hold ordinary civilian cars.

- Each spawn point has a chance to hold a vehicle (12 % by default, three times the original 4 %).
- Nearly every vehicle is found damaged (health mostly 300 to 500 out of 1000), with panels, doors, lights and tyres broken at random.
- Many are stripped: about 40 % of cars and trucks are missing one to four wheels, about 35 % of vehicles have no battery and about 30 % no starter motor (see [Car Batteries & Starters](Car-Batteries-and-Starters)).
- Nearly every tank is almost empty; about one vehicle in ten holds more than a litre or so.
- A vehicle with a damaged door and a tank is locked half of the time.
- A vehicle driven away from its spawn point and then not used for 3 days is removed with its trunk unless it has a custom lock, forced or not (`/lock` alone does not save it), a wreck is gone 30 seconds after it blows up, and new vehicles come back slowly through the scarcity system, never within 150 m of a player; see [Loot & Respawn](Loot-and-Respawn).

## Trunk

Walk to the rear of an unlocked vehicle and press `F` to open the trunk. It works like a [container](Containers-and-Bags): the number of slots in the table below is counted in item sizes ([Item Sizes](Item-Sizes)). A locked trunk can be broken open, see [Repairing & Locks](Repairing-and-Locks). A trunk of 0 slots means the vehicle has none.

An opened trunk stays open: press `F` at the rear again with empty hands to shut it. It will not shut while someone is still looking in it, and you are told so.

## Glovebox

Cars, cab trucks and aircraft have a glovebox in the dash. Sit in the driver's or front passenger's seat and press `G` to open it (`G` rather than `E`, which is the rudder in a plane or helicopter); getting out shuts it. It is a small [container](Containers-and-Bags) of 4 slots that takes only items of size 1 (pills, notes, a phone, a knife, a pistol), so anything bigger is refused. The vehicle's lock does not matter, you are already inside. A freshly spawned vehicle may have up to two small items in it. Bikes, boats, tanks, trailers and the Airstream have none.

## Trailers

A vehicle with a hitch can tow a trailer of the same size class. Only a few have one of their own (the Utility tows its Trailer, the Tractor the Airstream, the Tug and the Baggage the airport carts, the Linerunner and Petrol the Articulated trailer); every other car or pickup needs a [Tow Bar](Tow-Bar) bolted to its rear, which gives it the small hitch for the Trailer and Airstream. Back up next to the trailer and press the secondary fire key; press it again to drop it. While you drive a vehicle with a hitch the key list shows `Hitch trailer` when a free trailer is in reach (the two vehicles' lengths plus a metre, centre to centre) and `Unhitch trailer` while towing; only the driver can hitch. A trailer torn off in a crash stays off until you hitch it again, but a trailer that comes loose from an empty truck is hooked back on by itself.

The Airstream is a walk-in caravan with a door and a lock, room for cargo that rides along, two gas bottle mounts and a shell that takes [Vehicle Armour](Vehicle-Armour), which slows the towing vehicle. It is described on [Houses & Trailers](Houses-and-Trailers), together with the trailers standing around the map that can be entered but not towed.

The Bobcat Camper is a Bobcat carrying an old slide-in camper you can walk into: a room tall enough to stand in, a rear door with a lock, and room for cargo that rides along while it is driven. It is rare (spawn chance 8) and has no trunk and no tailgate. It is described on [Houses & Trailers](Houses-and-Trailers#the-bobcat-camper).

An aeroplane or helicopter left empty high in the air over land, with no player near enough to see it, does not hang there: within about twenty seconds it comes down where it was as a wreck that will not start until it is repaired. Over water and around the ocean rigs it is left alone.

## Pushing

Running or walking into a parked vehicle does not move it, unless it is afloat: a boat or seaplane on the water still drifts when you shove it from the shore or swim into it. To move one without driving it, stand at its front or rear with empty hands and pick `Push` from the interaction list (`F`), then walk into it: you put both hands on it and it rolls straight along its length, forwards from the rear or backwards from the front, while you keep walking. You can push only an empty car, quad, trailer or light plane that nobody else is pushing, and only up to a weight your [Strength](Skills) allows: 3000 kg untrained, rising evenly to 10,000 kg at full Strength (6500 kg at 0.5), so heavy trucks need a strong player (one too heavy for you is listed as `Push · … · too heavy`, and picking it says so); bikes, boats and helicopters do not move by hand. `Stop pushing` in the same list, walking off its end or round its side, jumping, aiming or someone getting in ends it. An empty car, quad or trailer left on a slope holds as if its handbrake were on (see [The handbrake](#the-handbrake)); hit hard enough it still rolls, and stops again once it has slowed to walking pace.

The speed is `(0.8 + Strength) x (0.4 + 0.6 x health / 100)` metres a second, times a weight factor of `√(1400 / mass)` kept between 0.35 and 1.3: an untrained player in full health moves a 1400 kg car at 0.8 m/s, a Master at 1.8 m/s, and a badly hurt one at under half that. A push that moved the vehicle at least 3 m trains [Strength](Skills), a full gain from 15 m on.

## The handbrake {#the-handbrake}

As the driver of a car, truck or quad, tap the handbrake key (`Space`, GTA's own control) while the vehicle stands still to set or release its handbrake; a toast says which, and holding the key or tapping it at speed is GTA's ordinary handbrake as ever. The state belongs to the vehicle: it stays when you get out and is saved with it, and the red `BRK` lamp on the [dashboard](Drivers-Dashboard) shows it while it is set (flashing if you drive off with it on, when the locked rear wheels drag). Like every lamp it is lit only while the dashboard has power (key in ACC or engine running); with the key out the toast is how you know.

- **Set**: the vehicle does not roll, whoever syncs it, and holds against anything slower than a jog; hit harder it slides and stops quickly. A hand push is refused (`Push` is listed with `handbrake on`), and a rope or tow truck still pulls it, but it drags.
- **Released**: the vehicle rolls freely down a slope, as GTA has it.
- **Never touched**: a vehicle nobody has set or released keeps the automatic hold of an empty vehicle left on its wheels, so it does not creep.

## Lost vehicles {#lost-vehicles}

When a vehicle that someone holds a [Key](Key) for blows up or sinks, a see-through ghost of it stays where it was lost. A label over it gives the vehicle's name and what happened: *Destroyed in an explosion 3 h ago*, or *Sunk 2 d ago* (a sunk one floats on the water above the wreck). The ghost cannot be touched, entered or used, and you walk straight through it.

A blown-up vehicle's label names the player who caused it, *Destroyed in an explosion caused by Name 3 h ago*, when a player did: whoever shot, rammed or set it alight last, or threw what blew it up. When another vehicle's explosion close by set it off, it reads *Destroyed in a chain explosion*, still naming the player who started the chain: a car shot until it burns and blows up takes the cars parked next to it with it, and all of them carry that player's name.

Only the key's owner sees it: whoever carries the key (in their inventory, in their hands or in a bag they wear), or, for a key nobody carries, whoever left it where it is: on the ground, in a box or in another vehicle's trunk. They see it for one session: straight away if they are playing when it goes, otherwise at their next login. Dying and respawning in that session keeps it, and after the next login it is gone. A vehicle no key was ever cut for leaves no ghost. Staff on duty see every ghost of the last 30 days, with the last driver, the key holders, the players who were nearby and the cause (the player, the weapon and the vehicle whose explosion set it off).

## Overheating

The weapons of the Rhino, the Hunter and the Hydra overheat. Their [dashboard](Drivers-Dashboard#weapon-temperature) carries a weapon temperature gauge and an overheat caption while you drive one. With the engine running every main shot (the Rhino's cannon, the Hunter's rockets, the Hydra's missiles) adds 20 heat, holding the Hunter's machine gun adds 10 a second, and otherwise heat falls by 10 a second. Above 32 (the red end of the gauge) the caption flashes red; above 40 an explosion goes off on the vehicle and the heat starts again from zero, so fire in short bursts.

## All vehicles

Fuel tank is in litres, trunk in slots, spawn chance in percent.

<!-- table:vehicles -->
|  | Vehicle | Type | Group | Wheel | Fuel tank | Trunk slots | Spawn chance |
|:--|:--|:--|:--|:--|--:|--:|--:|
| ![](images/vehicles/472_coastg.png) | Coastguard | boat | Civilian |  | 120 L | 24 | 7 |
| ![](images/vehicles/473_dinghy.png) | Dinghy | boat | Civilian |  | 81 L | 10 | 64 |
|  | Jetmax | boat | Civilian |  | 70 L | 14 | 8 |
| ![](images/vehicles/595_launch.png) | Launch | boat | Civilian |  | 213 L | 26 | 7 |
| ![](images/vehicles/484_marquis.png) | Marquis | boat | Civilian |  | 900 L | 100 | 50 |
|  | Predator | boat | Civilian |  | 120 L | 20 | 6 |
| ![](images/vehicles/453_reefer.png) | Reefer | boat | Civilian |  | 245 L | 48 | 60 |
|  | Speeder | boat | Civilian |  | 70 L | 16 | 8 |
| ![](images/vehicles/446_squalo.png) | Squalo | boat | Civilian |  | 50 L | 28 | 20 |
| ![](images/vehicles/454_tropic.png) | Tropic | boat | Civilian |  | 260 L | 44 | 55 |
| ![](images/vehicles/539_vortex.png) | Vortex | boat | Civilian |  | 45 L | 4 | 1.5 |
|  | Admiral | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 60 L | 40 | 22 |
|  | Alpha | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 20 | 4 |
| ![](images/vehicles/485_baggage.png) | Baggage | car | Industrial | [Small Car Wheel](Small-Car-Wheel) | 14.5 L | 8 | 35.5 |
|  | Banshee | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 20 | 5 |
|  | Blade | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 28 | 10 |
| ![](images/vehicles/496_blistac.png) | Blista Compact | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 40 L | 38 | 68 |
| ![](images/vehicles/504_bloodra.png) | Bloodring Banger | car | Unique | [Classic Wheel](Classic-Wheel) | 65 L | 32 | 0.5 |
|  | Bravura | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 50 L | 34 | 36 |
|  | Broadway | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 28 | 8 |
|  | Buccaneer | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 30 | 12 |
|  | Buffalo | car | Civilian | [Sport Wheel](Sport-Wheel) | 60 L | 30 | 6 |
|  | Bullet | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 16 | 2 |
|  | Cabbie | car | Civilian | [Classic Wheel](Classic-Wheel) | 52 L | 34 | 22 |
|  | Caddy | car | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 12 L | 4 | 8 |
|  | Cadrona | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 50 L | 32 | 30 |
|  | Cheetah | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 16 | 2 |
| ![](images/vehicles/542_clover.png) | Clover | car | Civilian | [Classic Wheel](Classic-Wheel) | 62 L | 34 | 75 |
|  | Club | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 48 L | 22 | 8 |
| ![](images/vehicles/480_comet.png) | Comet | car | Civilian | [Sport Wheel](Sport-Wheel) | 50 L | 20 | 5 |
| ![](images/vehicles/573_duneride.png) | Doomride | car | Unique | [Truck Wheel](Truck-Wheel) | 180 L | 80 | 0.5 |
|  | Elegant | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 60 L | 40 | 22 |
|  | Elegy | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 24 | 5 |
|  | Emperor | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 36 | 32 |
|  | Esperanto | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 34 | 28 |
|  | Euros | car | Civilian | [Sport Wheel](Sport-Wheel) | 52 L | 22 | 5 |
|  | Feltzer | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 22 | 5 |
|  | Flash | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 50 L | 22 | 6 |
|  | Fortune | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 52 L | 30 | 24 |
|  | Glendale | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 36 | 34 |
|  | Glendale Damaged | car | Civilian | [Classic Wheel](Classic-Wheel) | 50 L | 32 | 20 |
|  | Greenwood | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 36 | 28 |
|  | Hermes | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 30 | 12 |
|  | Hotknife | car | Civilian | [Classic Wheel](Classic-Wheel) | 50 L | 16 | 2 |
|  | Hotring Racer | car | Unique | [Racing Wheel](Racing-Wheel) | 50 L | 8 | 1.5 |
|  | Hotring Racer A | car | Unique | [Racing Wheel](Racing-Wheel) | 50 L | 8 | 1.5 |
|  | Hotring Racer B | car | Unique | [Racing Wheel](Racing-Wheel) | 50 L | 8 | 1.5 |
|  | Hustler | car | Civilian | [Classic Wheel](Classic-Wheel) | 50 L | 24 | 6 |
|  | Infernus | car | Civilian | [Sport Wheel](Sport-Wheel) | 60 L | 18 | 2 |
|  | Intruder | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 36 | 26 |
|  | Jester | car | Civilian | [Sport Wheel](Sport-Wheel) | 52 L | 22 | 5 |
|  | Kart | car | Civilian | [Kart Wheel](Kart-Wheel) | 8 L | 0 | 2 |
|  | Majestic | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 32 | 12 |
|  | Manana | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 48 L | 32 | 40 |
|  | Merit | car | Civilian | [Alloy Wheel](Alloy-Wheel) | 58 L | 38 | 22 |
| ![](images/vehicles/418_moonbeam.png) | Moonbeam | car | Civilian | [Light Van Wheel](Light-Van-Wheel) | 60 L | 65 | 30 |
|  | Mower | car | Civilian | [Steel Rim Wheel](Steel-Rim-Wheel) | 8 L | 0 | 4 |
|  | Nebula | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 34 | 26 |
|  | Oceanic | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 32 | 26 |
|  | Perennial | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 55 L | 40 | 40 |
|  | Phoenix | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 22 | 5 |
| ![](images/vehicles/596_copcarla.png) | Police Car | car | Police | [Saloon Wheel](Saloon-Wheel) | 78 L | 42 | 80 |
| ![](images/vehicles/597_copcarsf.png) | Police Car | car | Police | [Saloon Wheel](Saloon-Wheel) | 70 L | 42 | 80 |
| ![](images/vehicles/598_copcarvg.png) | Police Car | car | Police | [Saloon Wheel](Saloon-Wheel) | 75 L | 42 | 80 |
|  | Premier | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 58 L | 38 | 26 |
|  | Previon | car | Civilian | [Small Car Wheel](Small-Car-Wheel) | 55 L | 34 | 8 |
|  | Primo | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 52 L | 34 | 30 |
|  | RC Bandit | car | Civilian |  | 4 L | 0 | 0 |
|  | RC Cam | car | Civilian |  | 4 L | 0 | 0 |
|  | RC Tiger | car | Civilian |  | 4 L | 0 | 0 |
| ![](images/vehicles/479_regina.png) | Regina | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 74 L | 48 | 75 |
|  | Remington | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 28 | 10 |
|  | Romero | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 36 | 6 |
| ![](images/vehicles/475_sabre.png) | Sabre | car | Civilian | [Classic Wheel](Classic-Wheel) | 60 L | 24 | 12 |
|  | Savanna | car | Civilian | [Classic Wheel](Classic-Wheel) | 58 L | 32 | 10 |
| ![](images/vehicles/475_sabre.png) | Scimitar | car | Unique | [Classic Wheel](Classic-Wheel) | 56 L | 24 | 3.3 |
| ![](images/vehicles/405_sentinel.png) | Sentinel | car | Civilian | [Alloy Wheel](Alloy-Wheel) | 58.8 L | 42 | 78 |
|  | Solair | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 60 L | 42 | 30 |
|  | Stafford | car | Civilian | [Alloy Wheel](Alloy-Wheel) | 60 L | 38 | 8 |
|  | Stallion | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 28 | 12 |
|  | Stratum | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 36 | 18 |
|  | Stretch | car | Civilian | [Alloy Wheel](Alloy-Wheel) | 70 L | 30 | 3 |
| ![](images/vehicles/560_sultan.png) | Sultan | car | Civilian | [Sport Wheel](Sport-Wheel) | 65 L | 40 | 6 |
|  | Sunrise | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 34 | 24 |
|  | Super GT | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 16 | 2 |
|  | Tahoma | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 34 | 22 |
| ![](images/vehicles/549_tampa.png) | Tampa | car | Civilian | [Classic Wheel](Classic-Wheel) | 58 L | 38 | 64 |
|  | Taxi | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 36 | 18 |
|  | Tornado | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 28 | 10 |
|  | Turismo | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 16 | 2 |
|  | Uranus | car | Civilian | [Sport Wheel](Sport-Wheel) | 52 L | 24 | 6 |
|  | Vincent | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 55 L | 36 | 26 |
|  | Virgo | car | Civilian | [Classic Wheel](Classic-Wheel) | 55 L | 32 | 24 |
|  | Voodoo | car | Civilian | [Classic Wheel](Classic-Wheel) | 58 L | 30 | 14 |
|  | Washington | car | Civilian | [Alloy Wheel](Alloy-Wheel) | 60 L | 40 | 24 |
|  | Willard | car | Civilian | [Saloon Wheel](Saloon-Wheel) | 52 L | 34 | 28 |
|  | Windsor | car | Civilian | [Classic Wheel](Classic-Wheel) | 58 L | 34 | 8 |
|  | ZR-350 | car | Civilian | [Sport Wheel](Sport-Wheel) | 55 L | 22 | 5 |
|  | Cargobob | helicopter | Civilian |  | 480 L | 36 | 1.5 |
|  | Hunter | helicopter | Civilian |  | 280 L | 0 | 0.8 |
|  | Leviathan | helicopter | Civilian |  | 500 L | 40 | 1.5 |
| ![](images/vehicles/487_maverick.png) | Maverick | helicopter | Civilian |  | 240 L | 32 | 2.5 |
|  | News Chopper | helicopter | Civilian |  | 160 L | 12 | 3 |
|  | Police Maverick | helicopter | Civilian |  | 180 L | 16 | 1 |
|  | RC Goblin | helicopter | Civilian |  | 4 L | 0 | 0 |
|  | RC Raider | helicopter | Civilian |  | 4 L | 0 | 0 |
|  | Raindance | helicopter | Civilian |  | 420 L | 30 | 1 |
| ![](images/vehicles/447_seaspar.png) | Seasparrow | helicopter | Civilian |  | 96 L | 0 | 1 |
|  | Sparrow | helicopter | Civilian |  | 70 L | 0 | 3 |
|  | BF-400 | motorbike | Civilian |  | 12 L | 4 | 6 |
|  | FCR-900 | motorbike | Civilian |  | 16 L | 4 | 4 |
| ![](images/vehicles/462_faggio.png) | Faggio | motorbike | Civilian |  | 8 L | 10 | 45 |
| ![](images/vehicles/463_freeway.png) | Freeway | motorbike | Civilian |  | 19 L | 15 | 8 |
| ![](images/vehicles/523_copbike.png) | HPV1000 | motorbike | Police |  | 60 L | 15 | 45 |
|  | NRG-500 | motorbike | Civilian |  | 14 L | 4 | 3 |
|  | PCJ-600 | motorbike | Civilian |  | 14 L | 6 | 6 |
|  | Pizzaboy | motorbike | Civilian |  | 8 L | 4 | 12 |
|  | Quad | motorbike | Civilian |  | 14 L | 6 | 8 |
| ![](images/vehicles/468_sanchez.png) | Sanchez | motorbike | Civilian |  | 10 L | 8 | 15 |
| ![](images/vehicles/586_wayfarer.png) | Wayfarer | motorbike | Civilian |  | 47 L | 15 | 10 |
|  | AT-400 | plane | Civilian |  | 1200 L | 60 | 1.5 |
|  | Andromada | plane | Civilian |  | 1400 L | 80 | 1 |
|  | Beagle | plane | Civilian |  | 160 L | 24 | 4 |
|  | Cropduster | plane | Civilian |  | 70 L | 0 | 4 |
|  | Dodo | plane | Civilian |  | 90 L | 16 | 4 |
|  | Hydra | plane | Civilian |  | 220 L | 0 | 0.6 |
|  | Nevada | plane | Civilian |  | 400 L | 48 | 3 |
|  | RC Baron | plane | Civilian |  | 4 L | 0 | 0 |
| ![](images/vehicles/476_rustler.png) | Rustler | plane | Civilian |  | 88 L | 0 | 2 |
|  | Shamal | plane | Civilian |  | 700 L | 40 | 2 |
|  | Skimmer | plane | Civilian |  | 80 L | 0 | 4 |
|  | Stuntplane | plane | Civilian |  | 60 L | 0 | 3 |
|  | BMX | pushbike | Civilian |  | 0 L | 1 | 10 |
|  | Bike | pushbike | Civilian |  | 0 L | 1 | 12 |
| ![](images/vehicles/510_mtbike.png) | Mountain Bike | pushbike | Civilian |  | 0 L | 2 | 8 |
| ![](images/vehicles/578_dft30.png) | APC-30 | truck | Unique | [Truck Wheel](Truck-Wheel) | 60 L | 0 | 0.3 |
|  | Airstream | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 0 L | 0 | 3 |
| ![](images/vehicles/416_ambulan.png) | Ambulance | truck | Medical | [Light Van Wheel](Light-Van-Wheel) | 80 L | 70 | 30 |
| ![](images/vehicles/591_artict3.png) | Articulated | truck | Industrial | [Truck Wheel](Truck-Wheel) | 0 L | 100 | 1 |
|  | Articulated Trailer | truck | Industrial | [Truck Wheel](Truck-Wheel) | 0 L | 100 | 4 |
|  | Articulated Trailer 2 | truck | Industrial | [Truck Wheel](Truck-Wheel) | 0 L | 100 | 3 |
| ![](images/vehicles/424_bfinject.png) | BF Injection | truck | Civilian | [Offroad Wheel](Offroad-Wheel) | 40 L | 24 | 15 |
|  | Baggage Box A | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 0 L | 20 | 8 |
|  | Baggage Box B | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 0 L | 20 | 6 |
| ![](images/vehicles/568_bandito.png) | Bandito | truck | Unique | [Offroad Wheel](Offroad-Wheel) | 48 L | 15 | 0.3 |
| ![](images/vehicles/433_barracks.png) | Barracks | truck | Military | [Truck Wheel](Truck-Wheel) | 200 L | 100 | 3 |
|  | Benson | truck | Industrial | [Light Truck Wheel](Light-Truck-Wheel) | 100 L | 80 | 10 |
|  | Berkley RC Van | truck | Unique | [Light Van Wheel](Light-Van-Wheel) | 50 L | 28 | 2 |
| ![](images/vehicles/422_bobcat.png) | Bobcat | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 40 | 76 |
|  | Bobcat Camper | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 0 | 8 |
|  | BoxBurg | truck | Industrial | [Light Van Wheel](Light-Van-Wheel) | 70 L | 60 | 8 |
| ![](images/vehicles/498_boxville.png) | Boxville | truck | Industrial | [Light Van Wheel](Light-Van-Wheel) | 75 L | 70 | 55 |
|  | Burrito | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 65 L | 60 | 26 |
|  | Bus | truck | Civilian | [Truck Wheel](Truck-Wheel) | 150 L | 40 | 6 |
|  | Camper | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 80 L | 70 | 6 |
|  | Cement Truck | truck | Industrial | [Truck Wheel](Truck-Wheel) | 120 L | 10 | 5 |
|  | Coach | truck | Civilian | [Truck Wheel](Truck-Wheel) | 160 L | 36 | 5 |
|  | Combine | truck | Industrial | [Tractor Wheel](Tractor-Wheel) | 80 L | 20 | 2 |
| ![](images/vehicles/578_dft30.png) | DFT-30 | truck | Industrial | [Truck Wheel](Truck-Wheel) | 60 L | 0 | 35 |
|  | Dozer | truck | Industrial | [Heavy Plant Wheel](Heavy-Plant-Wheel) | 40 L | 0 | 2 |
|  | Dumper | truck | Industrial | [Heavy Plant Wheel](Heavy-Plant-Wheel) | 200 L | 20 | 4 |
| ![](images/vehicles/573_duneride.png) | Duneride | truck | Civilian | [Truck Wheel](Truck-Wheel) | 180 L | 85 | 10 |
| ![](images/vehicles/427_enforcer.png) | Enforcer | truck | Police | [Truck Wheel](Truck-Wheel) | 90 L | 64 | 10 |
|  | FBI Rancher | truck | Police | [Light Truck Wheel](Light-Truck-Wheel) | 100 L | 48 | 6 |
| ![](images/vehicles/528_fbitruck.png) | FBI Truck | truck | Police | [Truck Wheel](Truck-Wheel) | 80 L | 45 | 3 |
| ![](images/vehicles/407_firetruk.png) | Firetruck | truck | Medical | [Truck Wheel](Truck-Wheel) | 115 L | 65 | 0.5 |
|  | Firetruck LA | truck | Medical | [Truck Wheel](Truck-Wheel) | 115 L | 60 | 2 |
| ![](images/vehicles/455_flatbed.png) | Flatbed | truck | Industrial | [Truck Wheel](Truck-Wheel) | 70 L | 100 | 15 |
|  | Forklift | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 12 L | 0 | 8 |
|  | Hotdog | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 50 L | 24 | 3 |
| ![](images/vehicles/579_huntley.png) | Huntley | truck | Civilian | [Alloy Wheel](Alloy-Wheel) | 70 L | 50 | 57 |
| ![](images/vehicles/508_journey.png) | Journey | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 60 L | 76 | 10 |
|  | Landstalker | truck | Civilian | [Alloy Wheel](Alloy-Wheel) | 80 L | 48 | 30 |
| ![](images/vehicles/403_linerun.png) | Linerunner | truck | Industrial | [Truck Wheel](Truck-Wheel) | 120 L | 12 | 5 |
| ![](images/vehicles/500_mesa.png) | Mesa | truck | Civilian | [Offroad Wheel](Offroad-Wheel) | 77 L | 48 | 70 |
|  | Monster | truck | Unique | [Monster Truck Wheel](Monster-Truck-Wheel) | 90 L | 12 | 2 |
|  | Monster A | truck | Unique | [Monster Truck Wheel](Monster-Truck-Wheel) | 90 L | 8 | 1.5 |
|  | Monster B | truck | Unique | [Monster Truck Wheel](Monster-Truck-Wheel) | 90 L | 44 | 1.5 |
|  | Mr Whoopee | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 50 L | 30 | 3 |
|  | Mule | truck | Industrial | [Light Truck Wheel](Light-Truck-Wheel) | 80 L | 70 | 22 |
|  | Newsvan | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 60 L | 40 | 6 |
|  | Packer | truck | Industrial | [Truck Wheel](Truck-Wheel) | 140 L | 16 | 6 |
| ![](images/vehicles/470_patriot.png) | Patriot | truck | Military | [Offroad Wheel](Offroad-Wheel) | 94 L | 50 | 22 |
|  | Petrol | truck | Industrial | [Truck Wheel](Truck-Wheel) | 200 L | 12 | 6 |
|  | Petrol Trailer | truck | Industrial | [Truck Wheel](Truck-Wheel) | 0 L | 40 | 4 |
|  | Picador | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 40 | 22 |
|  | Pony | truck | Civilian | [Light Van Wheel](Light-Van-Wheel) | 60 L | 55 | 28 |
| ![](images/vehicles/489_rancher.png) | Rancher | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 110 L | 52 | 44 |
|  | Rancher Lure | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 90 L | 46 | 20 |
| ![](images/vehicles/599_copcarru.png) | Ranger | truck | Police | [Light Truck Wheel](Light-Truck-Wheel) | 110 L | 48 | 30 |
| ![](images/vehicles/432_rhino.png) | Rhino | truck | Military | [Truck Wheel](Truck-Wheel) | 1900 L | 0 | 1 |
| ![](images/vehicles/515_rdtrain.png) | Roadpain | truck | Unique | [Truck Wheel](Truck-Wheel) | 210 L | 0 | 1.4 |
| ![](images/vehicles/440_rumpo.png) | Rumpo | truck | Industrial | [Light Van Wheel](Light-Van-Wheel) | 55 L | 80 | 45 |
|  | S.W.A.T. | truck | Police | [Truck Wheel](Truck-Wheel) | 100 L | 50 | 3 |
| ![](images/vehicles/543_sadler.png) | Sadler | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 40 | 34 |
|  | Sadler Damaged | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 55 L | 36 | 20 |
| ![](images/vehicles/495_sandking.png) | Sandking | truck | Unique | [Offroad Wheel](Offroad-Wheel) | 120 L | 46 | 3.5 |
|  | School Bus | truck | Civilian | [Truck Wheel](Truck-Wheel) | 150 L | 40 | 0 |
|  | Securicar | truck | Industrial | [Truck Wheel](Truck-Wheel) | 70 L | 50 | 6 |
|  | Slamvan | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 36 | 6 |
| ![](images/vehicles/578_dft30.png) | Steamroller | truck | Unique | [Truck Wheel](Truck-Wheel) | 60 L | 0 | 0.3 |
|  | Sweeper | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 20 L | 4 | 6 |
|  | Tow Truck | truck | Industrial | [Light Truck Wheel](Light-Truck-Wheel) | 70 L | 20 | 8 |
|  | Tractor | truck | Industrial | [Tractor Wheel](Tractor-Wheel) | 40 L | 8 | 6 |
| ![](images/vehicles/611_utiltr1.png) | Trailer | truck | Industrial | [Truck Wheel](Truck-Wheel) | 0 L | 50 | 20 |
|  | Trashmaster | truck | Industrial | [Truck Wheel](Truck-Wheel) | 110 L | 40 | 8 |
| ![](images/vehicles/403_linerun.png) | Truckfort | truck | Unique | [Truck Wheel](Truck-Wheel) | 265 L | 76 | 1.1 |
| ![](images/vehicles/583_tug.png) | Tug | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 10 L | 8 | 10 |
|  | Tug Stairs | truck | Industrial | [Steel Rim Wheel](Steel-Rim-Wheel) | 0 L | 8 | 4 |
|  | Utility | truck | Industrial | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 40 | 16 |
| ![](images/vehicles/478_walton.png) | Walton | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 46 | 40 |
| ![](images/vehicles/456_yankee.png) | Yankee | truck | Industrial | [Truck Wheel](Truck-Wheel) | 60 L | 80 | 40 |
| ![](images/vehicles/554_yosemite.png) | Yosemite | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 60 L | 44 | 70 |
|  | Yosemite Dually | truck | Civilian | [Light Truck Wheel](Light-Truck-Wheel) | 80 L | 44 | 8 |
<!-- /table:vehicles -->

## Map

Every vehicle spawn point, coloured by group.

<a href="images/map/vehicles.png" target="_blank" rel="noopener noreferrer" title="View full-size map; Ctrl/Cmd-click or middle-click to open in a new tab"><img src="images/map/vehicles.png" alt="Map"></a>
