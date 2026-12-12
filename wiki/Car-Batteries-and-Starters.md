# Car Batteries & Starters

![Car Battery](images/items/20208_car_battery.png) ![Starter Motor](images/items/20269_starter_motor.png)

Two parts under the bonnet decide whether an engine turns over: the **battery** and the **starter motor**. Every vehicle with an engine under a bonnet has both (cars, trucks, vans, helicopters and planes); motorbikes, bicycles, boats and the open vehicles without doors (BF Injection, Bandito, Baggage...) have neither and need neither. The items are [Car Battery](Car-Battery) and [Starter Motor](Starter-Motor); the lamps that show their state are on [Driver's Dashboard](Drivers-Dashboard).

## The bonnet

Press `F` at the front of an unlocked vehicle to open or shut the bonnet (a locked one says *The bonnet is locked: unlock the vehicle first*). When several interactions are available, `F` opens a shared action menu. Scroll to choose, click to confirm, or press Escape to close. Nearby ground items and vehicle parts appear together, each labelled with its target; the options update as you move or change what you hold. Everything below is done at the open bonnet. Repairs need it open too; see [Repairing & Locks](Repairing-and-Locks).

## Battery

A vehicle found in the world holds a charge of 15 to 100 %, but about 35 % of them spawn with no battery at all (and about 30 % with no starter motor, rolled separately), so finding one that starts usually means bringing parts. The engine needs at least 10 % to turn over: below that the key gives *The battery is flat*, and a vehicle with no battery does not react, apart from the line that tells you to fit one. The headlights run off the battery too: with the engine off they only come on at 10 % or more, and go out when the charge falls below it.

| Situation | Charge |
|:--|:--|
| Parked, engine off | nothing lost for 24 hours after the engine last ran, then 1 % per hour |
| Headlights on, engine off | 12 % per hour from the first second |
| Key left in ACC, engine off | 3 % per hour from the first second, on top of the headlights |
| Engine running, standing still | gains 2.5 % per minute |
| Engine running, driving (above 5 km/h) | gains 10 % per minute, so an empty battery is full after about ten minutes on the road |

Those rates are for a 60 Ah battery. Batteries come in sizes from 35 to 95 Ah, small ones more often: every rate scales with the size, so a 35 Ah battery drains and charges about 1.7 times as fast in percent and a 95 Ah one about 0.6 times as fast. The size travels with the battery and shows in its name (*Car Battery 45Ah (63%)*).

A battery in the bay is **tight** (bolted, and the car can use it), **loose** (sitting there, and the car will not start until you tighten it) or missing. Nothing from the bay is dropped on the ground.

**Unbolt and tighten:** hold a Ratchet at the open bonnet and press `F`. A menu lists only what applies: *Unbolt battery* when it is tight, *Tighten battery* when it is loose. Each is a 3 second job, shorter with the Repair [skill](Skills). Unbolting leaves the battery in the bay and stops the engine if it was running. A single available action runs directly; multiple actions wait for your selection. With empty hands, the menu also lists the applicable tightening and unbolting jobs, marked *(Ratchet)*. Equip a Ratchet to perform them; selecting one with empty hands tells you *You need a Ratchet*.

**Taking it out:** only a loose battery. With empty hands, tap `F` at the open bonnet and the Car Battery goes into your hands, named with its size and charge (*Car Battery 45Ah (63%)*). A tight battery has to be unbolted first.

**Fitting one:** hold a Car Battery at the open bonnet, press `F`, and select *Fit battery*. It goes into an empty slot loose and your hands are freed. Tighten it from the action menu or the car will not start. A vehicle that already has one refuses it. The battery brings the charge it carries; one found as loot holds 15 to 100 %, and charge is kept while a battery is carried. A flat battery stays flat. Swapping a flat battery for a charged one from another vehicle is the quick way to get a car going.

**EMPs:** an [EMP](Explosives) going off within 12 m switches the engine off and drains the installed battery to 0 %; the headlights go out with it. The car cannot start again until a charged battery is fitted; taking the flat one out and putting it back does not restore it, and the flat charge survives a server restart.

## Starter motor

Every successful engine start wears the starter motor. A fresh one lasts a random 60 to 400 starts; once its life is spent the key only clicks (*The starter motor is dead: unbolt it with a Ratchet in the engine bay and fit a new one*). Battery, fuel and lights are untouched; only the start is gone. About 2 % of vehicles spawn with a dead starter, so a car that will not start with a good battery, fuel and a working engine has probably spent it.

It is tight, loose or missing, the same way as the battery, and the two parts are independent of each other. The engine has to be off.

**Unbolt and tighten:** the same action menu. *Unbolt starter motor* shows when it is tight; *Tighten starter motor* shows when it is loose. Each takes 6 seconds, shorter with the Repair [skill](Skills). Unbolting leaves the motor in the bay.

**Taking it out:** tap `F` with empty hands on a loose motor. It goes into your hands and keeps the starts it had left, including a dead one (0 stays 0).

**Fitting one:** hold a Starter Motor at the open bonnet, press `F`, and select *Fit starter motor*. The starter slot has to be empty; a motor that is still in, tight or loose, has to come out first. The item is used up and the motor sits loose until you tighten it. One that was taken out goes back in with the starts it had left; one found as loot, with no life stored, rolls a fresh 60 to 400. There is no way to see how many starts are left: the first sign is the click.

## Why a car will not start

The checks run in this order; the first that fails is the one you are told about. Every refused turn of the key puts a short red line on screen saying why and what to do, with your own key bindings in it:

1. The ignition: no key (*look in the glovebox, or hold `Y` with a Lock Pick Kit or a Screwdriver in hand*), a forced barrel without a Screwdriver in hand, or hotwired wires that only sparked (*hold `Y` to twist them again*). See [Repairing & Locks](Repairing-and-Locks).
2. No battery (*fit a Car Battery in the engine bay and tighten it with a Ratchet*), a loose battery (*tighten it with a Ratchet*), or a battery under 10 % (*unbolt it with a Ratchet and fit a charged one*).
3. The vehicle is wrecked, 300 health or less (the line names the tool that repairs it), or the tank is empty (*refuel it from a Petrol Can*); see [Vehicles](Vehicles) and [Fuel](Fuel).
4. The starter motor is loose (*tighten it with a Ratchet*), missing (*fit a Starter Motor and tighten it*) or dead (*unbolt it and fit a new one*). A missing one shows the same click on the dashboard as a dead one, but the line tells them apart.

The engine bay is opened with the engine bay key (`E`) at the front of the vehicle. If the engine starts while the bonnet still stands open, a line reminds you to close it from the front, since an open bonnet hides the road ahead.

Every start that gets past the battery, the damage and the fuel costs the starter motor one, even a start made just to check.

See also [Vehicles](Vehicles), [Repairing & Locks](Repairing-and-Locks) and [Explosives](Explosives).
