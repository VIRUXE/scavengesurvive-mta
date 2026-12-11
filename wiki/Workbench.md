# Workbench

![The Workbench with a Wrench, Hammer, Screwdriver, Welder, Scrap Metal and Refined Metal](images/scenes/workbench.png)

![Workbench](images/items/936_cj_df_worktop_2.png)

A workbench is a work table with a 16-slot container. It is where the complex items are made: electronics, motors, bomb parts, locksmith gear and metal panels. Simple recipes are done by [Combining](Combining), and big built items by [Constructing](Constructing).

## Using a workbench

1. Put the ingredients inside the workbench (it opens like a box, see [Containers & Bags](Containers-and-Bags)). It must hold exactly the ingredients of one recipe and nothing else; any stray item means no recipe matches.
2. Equip the tool the recipe asks for ([Screwdriver](Tools) or [Hammer](Tools)).
3. Stand at the workbench and press the interact key (`F`), or type `/craft`. If the contents match no recipe, you are told so and the workbench opens.
4. You turn to the bench and work for 3.6 seconds per ingredient (shortened by [skill](Skills)). Taking an item out of the bench while you work cancels the craft.
5. The ingredients are used up and the result lies on top of the workbench.

<!-- shot:shot-crafting-window -->

Making things trains the skill named after the result.

The two-item [Combining](Combining) recipes work here too, with any building tool in hand: their kept items (a Knife, a Locksmith Kit, a re-keyed Padlock) stay in the bench and only the result lies on top.

## Finding and building one

Eleven workbenches stand at fixed places, most of them in the countryside; they cannot be picked up or carried (holding the interact key only opens them); if one is taken down it is put back when the server restarts. A workbench you build yourself can still be lifted. The list and the map are on [World & Zones](World-and-Zones#fixed-items). You can build your own with a Hammer from 2 Refined Metal and 4 Wood Logs, see [Constructing](Constructing) (the logs come from [trees](Trees-and-Wood)). Hold a Crowbar to take one down.

## Recipes

All ingredients are used up. The tool is held, not consumed.

### Electronics and parts

| Result | Tool | Ingredients |
|:--|:--|:--|
| Power Supply | Screwdriver | Car Battery, Fuse Box |
| Motor | Screwdriver | Power Supply, Timer Device |
| Starter Motor | Screwdriver | Fluctuator Unit, Motor |
| Fluctuator Unit | Screwdriver | Receiver, Stun Gun |
| Storage Unit | Screwdriver | Hard Drive, Timer Device |
| I/O Unit | Screwdriver | Keypad, Mobile Phone |
| Flux Capacitor | Screwdriver | Fluctuator Unit, Power Supply |
| Data Interface | Screwdriver | I/O Unit, Storage Unit |
| Hack Interface | Screwdriver | Data Interface, Flux Capacitor |
| Advanced Keypad | Screwdriver | I/O Unit, Power Supply |
| Locator | Screwdriver | Data Interface, Mobile Phone, Power Supply, Receiver |

### Metalwork

| Result | Tool | Ingredients |
|:--|:--|:--|
| Metal Panel | Hammer | 4x Refined Metal |
| Gas Cylinder | Hammer | Metal Panel, 2x Refined Metal |

### Locksmith

| Result | Tool | Ingredients |
|:--|:--|:--|
| Locksmith Kit | Screwdriver | Key, Motor |
| Electronic Lockpick | Screwdriver | Flux Capacitor, Locksmith Kit, Power Supply, 2x Refined Metal |

See [Repairing & Locks](Repairing-and-Locks) for what these do.

### Explosives

The bombs are made in two steps: first a charge (TNT, IED or EMP), then a trigger. See [Explosives](Explosives) for what they do.

| Result | Tool | Ingredients |
|:--|:--|:--|
| IED | Screwdriver | Fireworks, Power Supply |
| Timed TNT | Screwdriver | TNT, Timer Device |
| Trip Mine TNT | Screwdriver | TNT, Accelerometer |
| Proximity TNT | Screwdriver | TNT, Motion Sensor |
| Phone Remote TNT | Screwdriver | TNT, Mobile Phone |
| Timed IED | Screwdriver | IED, Timer Device |
| Trip Mine IED | Screwdriver | IED, Accelerometer |
| Proximity IED | Screwdriver | IED, Motion Sensor |
| Phone Remote IED | Screwdriver | IED, Mobile Phone |
| Timed EMP | Screwdriver | Fluctuator Unit, Timer Device |
| Trip Mine EMP | Screwdriver | Fluctuator Unit, Accelerometer |
| Proximity EMP | Screwdriver | Fluctuator Unit, Motion Sensor |
| Phone Remote EMP | Screwdriver | Fluctuator Unit, Mobile Phone |
