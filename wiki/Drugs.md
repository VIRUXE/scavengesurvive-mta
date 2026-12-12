# Drugs

Drugs come from [Pills](Medical), [Injectors](Medical) and the Doctor's Bag. Each one lasts 5 minutes. Taking the same drug again adds another 5 minutes instead of resetting the timer, so doses stack. Active drugs are listed in yellow in the Health Status panel (open the inventory with `Tab`), they are saved when you log out and carry on counting down when you return, and you are told when one wears off. Dying clears them.

![Pills](images/items/20283_pills.png) ![Injector](images/items/2711_tatoo_needle.png) ![Doctor's Bag](images/items/20297_doctor_bag.png)

## Taking them

Hold the interact key (`F`) with the item in your hands.

- **Pills** take 1 second and always act on you. The type shows in the name: `Pills (Antibiotics)`, `Pills (Painkiller)` or `Pills (LSD)`.
- **Injectors** take 1 second and can be used on yourself or on a player next to you. The type shows in the name: `Injector (Morphine)`, `Injector (Adrenaline)`, `Injector (Heroin)` or `Injector (Empty)`. After use the injector stays in your hands, now empty.
- **Doctor's Bag** gives the drug named in its label, for example `Doctor's Bag (2/3, Morphine)`: two charges left, and each use spends one.

Pills and injectors found in loot are random; ones given by staff or crafted are Antibiotics and Empty.

## Effects

Two drugs at once share one picture. On each part of it the stronger drug wins: Air over the blur and the camera, LSD over the sky.

| Drug | Source | Effect |
|:--|:--|:--|
| Antibiotic | Antibiotics pills, Doctor's Bag | cures a food [infection](Infection) at once (the pills, and a bag of antibiotics). The pills also clear a wound infection half the time. For the five minutes the fever wobble stays off, the screen takes a faint cool cast, and every 30 seconds the drug tries again: a food infection on half of those tries, a wound infection on a quarter |
| Painkill | Painkiller pills, Doctor's Bag | pills restore 10 health. Hides the dark screen of low health, the hunger and thirst picture, the thirst sway and the fever wobble. The limp, a hungry sprint limit and a wandering aim all stay |
| Morphine | Morphine injector, Doctor's Bag | restores 0.5 health on most seconds. You cannot sprint. A warm grade, a blur and a swaying camera. Holds the fever wobble off |
| Adrenaline | Adrenaline injector, Doctor's Bag | restores a little health every second. Hides the dark screen and the hunger picture, and you sprint, jump and stop limping as if you were well. The world looks bright. Injected into an unconscious player, it wakes them (used on yourself, they stay down). When it wears off, about 20 seconds of the reverse: no sprint, a sway, the world drawn in close. Logging out ends that early |
| Heroin | Heroin injector | bleeding takes half the health, and a hit is half as likely to knock you out. You cannot sprint, and it costs about 12 health over the five minutes. Fog closes in nearby and the picture tears in slow wide bands |
| LSD | LSD pills | hunger and thirst drain at half speed, and so does the damage from being hungry or parched. The fever wobble stays off. The sky and the colour of the world pulse, and while you aim the aim wanders. A painkiller leaves that wander in place |
| Air | Empty injector | costs 1 health on half of the seconds, and it can kill you. The camera lurches, the picture breaks into blocks, and the world goes grainy and cold. A body left by it says they injected air |

When the last of LSD or Heroin wears off, the sky goes back to the server's time and weather.

An empty injector injects air. Check the name before using one on someone else.
