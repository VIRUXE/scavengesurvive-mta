# Toxic Cloud

About once an hour a bank of poison gas forms upwind of somewhere on the map and rides the [wind](World-and-Zones#wind) over it. You can see it coming, and the wind tells you where it is heading. What you do next is up to you: get out of its way, get above it, put a mask on, or shut yourself in somewhere airtight.

![A toxic cloud rolling over Las Venturas towards the Bandits stadium](images/toxic-cloud-horizon.jpg)

## The cloud

- It is a plume, not a disc: a large head about a kilometre across (more over water, up to about 1.3 km) and a tail that trails behind it along the path it has travelled, narrowing to less than half the head's width. The plume is about 1.5 kilometres long in light wind and about 2.4 in a strong one, a good deal more over water. It is yellow-green and stands on the ground. It is visible from kilometres away, and hills and buildings hide it like anything else; so does the fog of a foggy day or a sandstorm.
- It rides the [wind](World-and-Zones#wind): it travels the way the wind blows and bends as the wind turns. Its speed follows the wind's strength, from about 5.5 m/s (20 km/h) in clear weather to 11 m/s (40 km/h) in rain and sandstorms, and a quarter faster over open water. A flag, the trees or the rain leaning one way tell you where the gas is heading.
- It forms about 4.5 kilometres upwind of its target and crosses it. About 3 in 10 clouds aim at an offshore place (the oil rigs, the freighter, the island and the other sea sites), the rest at a point on the mainland. A whole pass takes roughly 15 to 30 minutes, the slowest in calm weather.
- Over any one spot, on the plume's axis, the gas stays above half strength for about 3 to 4.5 minutes, longest in calm weather. Towards the sides, and at the tail, it is thinner and passes sooner.
- A new one forms 45 to 60 minutes after the last one has gone. There is no announcement.
- Players do not see it on the map (`F11`) or the radar; only staff on duty do. Spot it by eye, and by the wind.
- The gas is heavy and hugs the ground. Over land it lies as a layer roughly 50 to 85 metres deep (deeper in strong wind) that fills low ground; over water it is flat and thinner, about 18 to 30 metres. It thins out towards the top of the layer. High ground stands clear of it: above roughly 170 m above sea level there is none, and between about 110 m and 170 m the layer gets thinner. A roof well above its surroundings is clear too, and on an oil rig the lower decks are in the gas while the top deck is clear unless the wind is strong. The rim is thinner than the middle.

Inside it the fog closes in to a few dozen metres and everything takes the gas's colour.

![Inside the cloud: the street disappears a few dozen metres ahead](images/toxic-cloud-inside.jpg)

## Poison

Breathing the gas raises your **Poison** level, shown in red or amber in the Health Status panel of the [inventory](Inventory). With no protection at all, the middle of the cloud adds about 1 % a second.

| Poison | What happens |
|:--|:--|
| from 15 % | You cough, more often the higher it is. Your view takes a green cast and blurs at the edges. |
| from 40 % | You lose health, slowly at first. |
| from 80 % | You lose health fast: at 100 % a healthy character dies in about a minute. |

In clean air it drops by 1 % every ten seconds, so a full dose takes about 17 minutes to clear. It is saved with your character: logging out does not clear it. A body killed by the gas says so when inspected ([Death](Death)).

## Masks

A mask worn on the face ([Masks](Masks)) keeps part of the gas out. None keeps all of it out: a mask buys you time in the cloud, it does not make you immune.

| Mask | Keeps out | In thick gas | Simply worn |
|:--|:--|:--|:--|
| Bandana | 15 % | never wears | never wears |
| [Dust Mask](Dust-Mask) | 40 % | Disposable: about a minute and a half, then it falls apart. | Lasts about 2 hours. |
| [Half Respirator](Half-Respirator) | 65 % | Its filter lasts about 3 and a half minutes. | Its filter lasts about 3 hours. |
| [Gas Mask](Gas-Mask) | 80 % | Its filter lasts about 5 minutes. | Its filter lasts about 4 hours. |

- Even in the middle of the cloud with a fresh filter, poison still builds: about 1 % every ten seconds in a Gas Mask, 1 % every four seconds in a Half Respirator. One pass of the cloud leaves a Gas Mask wearer close to coughing and a Half Respirator wearer close to losing health.
- A mask wears fastest while you breathe gas through it, faster in thicker gas: one pass through the middle of the cloud takes more than half a Gas Mask filter and most of a Half Respirator's. Carry a spare [Filter](Filter).
- It also ages slowly for as long as it is on your face, gas or no gas. Take it off in clean air and put it on when you see the cloud coming.
- What is left shows after its name: `Gas Mask (filter 63%)`.
- With a spent filter a respirator or gas mask keeps out only 10 %, and is harder to breathe through. Hold a [Filter](Filter) and press the interact key (`F`) while you wear the mask to fit a fresh one; the old one is thrown away.
- The mask's own seals wear too, only in gas and far more slowly (about ten filters). A mask with less than half its seal leaks.
- A mask you find has been used: its filter is somewhere between nearly spent and most of the way full, its seal between part worn and new.

### Breathing

The better a mask protects, the harder it is to breathe through, gas or no gas. It limits how long you can sprint before you have to catch your breath:

| Mask | Sprint | Then rest |
|:--|:--|:--|
| Bandana | about 2 minutes | 4 s |
| Dust Mask | 44 s | 5 s |
| Half Respirator | 19 s | 7 s |
| Gas Mask | 12 s | 8 s |
| either, filter spent | 9 to 12 s | 8 to 10 s |

You hear yourself breathe through it, louder and faster the more out of breath you are, with a wheeze once the filter is spent. Players next to you hear a respirator or a gas mask faintly.

## Shelter

Under a roof, what counts is how open the place is to the outside air. The gas inside follows the gas outside through the openings:

- **Airtight** (no way out for the air: a shut room, a sealed base): no gas gets in, however long the cloud sits over it.
- **Leaky** (an open door, a missing wall panel, a broken window): it fills, slowly through a small gap and quickly through a big one, and it empties as slowly once the cloud has passed. Leave while it airs.
- **Open** (a porch, a carport, an open-fronted hangar): hardly better than standing outside.
- **No roof** is the open air, whatever stands around you: the gas sinks into a yard.

You can see it happen: wisps of gas come in through each opening and drift across the floor.

<!-- shot:toxic-cloud-seeping -->

The game's own interiors (the ones you enter through a yellow marker) are sealed.

## Vehicles

A vehicle's cabin counts like a small room:

- **Sound, with every door shut**: it lets in very little. A drive through the cloud costs you a few percent.
- **A damaged door** no longer seals: each one lets in a good deal more.
- **A door open or missing, or the windscreen gone**: the same as standing outside.
- **Bikes, quads, boats and open-topped cars** give no shelter.

## On the HUD

Two bars join thirst, hunger, armour and health, on top of them:

- **Protection** (yellow), while you wear a mask or a cloud is in the air. It is as full as you are protected right now, mask and shelter together, so you can check a room or a car before the cloud arrives. It flashes red while you are breathing gas with less protection than a sound Gas Mask gives.
- **Poison** (purple), while you have any. It fills as the poison builds and empties as it clears, flickers while you are taking more in, and flashes red from 40 %, where it starts to cost health.

## Poison Resistance

Surviving the gas builds a [skill](Skills). Every 10 % of poison you take raises **Poison Resistance** a step, the first steps the biggest, and it cuts the poison you take by up to a quarter at Master. It is lost with the character.

## Staff

`/toxic` tells a staff member (level 4) where the cloud is; `/toxic here` forms one over them, `/toxic cross [site]` sends one across the map or over a named offshore site, `/toxic sites` lists the sites and `/toxic stop` ends it. `/wind` shows the [wind](World-and-Zones#wind) and can pin it for a while. Staff on duty take no poison.

See also [Masks](Masks), [Health](Health), [Skills](Skills) and [World & Zones](World-and-Zones).
