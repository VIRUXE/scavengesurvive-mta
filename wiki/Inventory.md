# Inventory

Open the inventory with `Tab` (rebindable in MTA's key settings). It is the screen where you manage everything you carry. It only opens when you ask for it (the key, or opening a container): picking something up, putting it away or using it does not open it.

## Layout

Your gear is laid out like a haul on a workbench: every item is its real 3D model lying on a surface, with its name on a paper label. The game stays visible in the middle.

- **Top left, the health card:** a paper body chart. Each wound is circled in red where it is (head, torso, either arm, groin, either leg) with the number of wounds there, and bleeding is written in red across the bottom with its rate. Under the card, `Hunger`, `Thirst` and your chance of being knocked unconscious are strips of ten boxes, green, amber under 50 and red under 20 for hunger and thirst. [Infections](Infection), poison and active [drugs](Drugs) appear as stamps. See [Health](Health) and [Bleeding & Wounds](Bleeding-and-Wounds).
- **Beside the card, what you wear:** one place each for head, face, eyes ([goggles](Goggles)), torso, back and holster. See [Clothes & Hats](Clothes-and-Hats), [Armour](Armour) and [Holster](Holster).
- **Bottom left, Ground:** the items lying within reach (2 m, not behind a wall). The surface is the ground you stand on: grass, sand, tarmac, concrete and so on.
- **Bottom centre, In your hand:** the one item you hold.
- **Right:** your pockets (denim), your worn bag on its own lining, and under them whatever you have open: a vehicle trunk, a glovebox, a box, a locker or a machine, each on its own floor (a pickup shows its ribbed bed, a van its plywood floor, a carton its cardboard). A radio you carry has *Radio settings* and *Turn on* / *Turn off* among its own actions (see [Radio](Radio)).

Each of the pockets, the bag and the open container has a yellow tape beside its name: one stretch per item, as long as the room it takes, and how much is free.

<!-- shot:shot-inventory -->

## Using it

| Do this | To |
|:--|:--|
| Drag an item onto another place | Move it there: pockets, bag, open container, hand, a place on your body, or the ground to drop it (letting go off every surface drops it too). The place lights up white if the item fits and red if it does not |
| Double click an item | Do its first action (usually take it in hand) |
| Right click an item | See all of its actions |
| Hover over an item | Read its details |
| `Esc`, `Tab` or the Close button | Close the inventory |

When the server refuses a move, the reason is written in red on the item itself, for example *Needs 5, only 1 free*.

If the new inventory cannot start on your computer, the old list opens in its place.

## Capacity

Your inventory has **6 slots**. Every item takes as many slots as its size (a size 3 item takes 3 slots); see [Item Sizes](Item-Sizes) and [Item Catalogue](Item-Catalogue). Items too big to put away, such as large crates, can only be carried in your hands, a vehicle or a box.

A worn bag adds its own slots. When your inventory is full, items go into the bag; see [Containers & Bags](Containers-and-Bags) for the sizes.

## Hands

You hold one item at a time. Press `F` to pick up the nearest item within 2 m into your hands; an item behind a wall or a closed door does not count. Then:

| Key | Action |
|:--|:--|
| `F` (hold 500 ms) | Picks up a bag or box lying there with everything in it (a tap opens it instead), or a Sign, a body or a Plant Pot (a tap reads or inspects it instead) |
| `Y` | Put away: into the inventory, then the bag if the inventory is full. A holsterable weapon is holstered, a bag is put on, a parachute goes on your back |
| `N` | Drop the item. With another player within 1.5 m the item is handed to them instead |
| `N` (hold 300 ms) | Unload a firearm and drop its ammunition tin |
| `N` with empty hands | Take off a worn parachute, otherwise your worn bag, into your hands |
| `Y` with empty hands | Draw your holstered weapon |

Dropping or planting a held item checks the space around its model against walls, the ground and vehicles. Other items are no obstacle: a panel can be laid down touching or crossing one already built, so it can be built right beside it, as long as you can see the spot. A long item (a panel, a gate) goes 1 m ahead first, and only further out when that spot is blocked. When there is no clear spot nearby, you keep the item in your hands. On disconnect, the server also keeps it there if it cannot verify a clear spot.

If the item fits in neither the inventory nor the bag you keep it in your hands and are told that extra slots are required.

## Big items

Some items are carried in both hands, with a lifting animation and a carry pose: wheels, the boxes, crates, cartons and bin bags found around the map, metal panels and doors, the BBQ, the Welder, the Generator, the Gas Cylinder, the Plant Pot, the Dice, a Campfire, a body and a few others. They never go into your inventory or a bag (*Too big to put away, it goes in a vehicle or a box*), and you cannot get into a vehicle while holding one. Drop it, hand it over, or put it in a trunk or box by dragging it there, or with `Y` while that container is open.

## Handing items over

With an item in hand and another player within 1.5 m, `N` hands it to them instead of dropping it. Their hands must be empty, and neither of you may be cuffed, knocked out, holding your hands up or on staff duty. You see *You handed it over* and they *You were handed an item*. A bag or box goes over with its contents.

## Inventory actions

Right click an item to get its actions:

- **Equip** takes the item into your hands (they must be empty).
- **Use** uses it where it is, for example to eat food or read a note.
- **Wear** puts on a hat, mask, armour, holsterable weapon or clothes; **Take off** removes a worn one.
- **Combine** is shown when you hold something: see [Combining](Combining).
- **Move to ...** sends the item to the open bag, trunk or container, or back to the pockets. Dragging it there does the same.
- The item in your hand has **Put it away**, **Store in ...** and **Drop**; an item on the ground has **Pick up**, and a box or bag there has **Open**.

## Item names

Some names carry their state: food reads `(Cooked)` or `(Uncooked)`; a drink `Bottle (Water 0.4/0.50)` or `(Empty)`; a firearm its rounds and ammunition, `M9 (10/7, 9mm, Hollow Point)`; a Note its first words or `(Blank)`; a Stun Gun `(Charged)` or `(Uncharged)`; Seeds their count and kind; a Gas Bottle its kilograms; a Car Battery its charge, `Car Battery (82%)`; a Key the vehicle kind it was cut for, `Car Key`, `Boat Key`, `Trailer Key`; a Lock and Chain `(Cut)` or `(Uncut)`; a Code its digit; Clothes the set they hold; Pills and Injectors their drug.

## Items on the ground

![A Hotdog on the ground with its label](images/world-item-hotdog.jpg)

Items lying in the world are shown within 150 m of you. Within 4 m each shows its name as a yellow label (bigger within 3 m), hidden while a wall stands between you and it; a built defence shows its hit points from 10 m, and a Sign's text can be read from 25 m. Picking an item up shows a tip about it for 20 seconds; `/tooltips` turns the tips off and on.

## Dropping everything

`/dropall` drops everything you carry, wear and hold in a ring around you and raises your hands, without killing you; a death drops it the same way, plus a Clothes item and a body. See [Death](Death) and [Surrender & Disarm](Surrender-and-Disarm).

See also [Item Sizes](Item-Sizes), [Containers & Bags](Containers-and-Bags) and [Holster](Holster).
