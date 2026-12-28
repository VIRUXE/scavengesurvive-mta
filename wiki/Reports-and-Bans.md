# Reports & Bans

The staff keep the server playable. This page covers how you reach them, what they can do to you, and how to appeal a ban. What the server does by itself is on [Fair Play](Fair-Play).

## The staff

`/admins` lists every staff account, its rank and who is online right now. Ranks, lowest to highest: Game Master, Moderator, Administrator, Lead, Developer.

A staff member **on duty** wears a fixed staff skin, takes no damage from players, cannot shoot, punch or swing a weapon (what they hold stays in their hands and works again off duty) and sees a name tag with name, health and distance over every player. Their own sky is always clear and the clock stays at 12:00, whatever the world's weather and hour. Off duty they play like anyone else.

## Reporting a player

`/report` with nothing after it opens a menu with four choices: a player who is online, a player's name (someone who is offline), the player who last killed you, or the player closest to you. Pick one, then type the reason (up to 128 characters). To skip the menu:

| Command | Reports |
|:--|:--|
| `/report <name> [reason]` | that player, online or not (a partial name is enough for someone online) |
| `/report near [reason]` | the closest player within 100 m (staff on duty do not count) |
| `/report killer [reason]` | whoever last killed you |

Without a reason on the command line a window asks for it. *Report filed. Thank you.* confirms it; the staff see it at once if any are online and in their report list otherwise, together with where you (or the reported player) stood. You cannot report yourself.

## Reporting a bug

`/bug` opens the bug window (`/bug <text>` opens it with the description already filled in). It has three tabs:

- **Report a bug**: pick the kind of bug, say what happened, what you expected, and how to make it happen again. Write in your own language: every report is translated to English for the developers, and their replies are translated back for you.
- **My reports**: every report you filed, its status, and a conversation with the staff about that one bug. A reply or a change of status shows a tip on your screen (and again when you next log in), never a line in the chat. Replying to a closed report opens it again.
- **Known issues**: the bugs the staff already know about. If one of them happens to you, do not report it again: go where it happens and press **This happens to me too**, which adds your details to that issue.

A report carries more than your words. Where you stand, the vehicle you sit in or stand next to, the item in your hands, your ping, FPS and the script errors your game threw in the last minutes are recorded with it, and a screenshot is taken the moment you type `/bug` (untick the box if you do not want it attached). That is why the first rule is to report a bug **where it happens**.

### Writing a good bug report

| | Example |
|:--|:--|
| Hard to fix | *car broken pls fix* |
| Easy to fix | **What happened:** *I put a Car Battery into the Bobcat at the Dillimore gas station and the engine still does not start.* **Expected:** *the engine to start, the battery shows 80%.* **Steps:** *1. Open the hood. 2. Put the battery in. 3. Get in and press the engine key.* Sent while sitting in that Bobcat. |

- One bug per report.
- Say what you did, step by step.
- Stand on the spot, sit in the vehicle or hold the item.
- Cheaters go to `/report`; ideas and ban appeals go to Discord.

You can send one report a minute and five a day.

### Statuses

| Status | Meaning |
|:--|:--|
| **New** | Nobody has looked at it yet. |
| **Confirmed** | The staff reproduced it; it is a real bug. |
| **More information needed** | The staff asked you something: answer in My reports. |
| **Being fixed** | A developer is working on it. |
| **Fixed, please retest** | A fix is live. Try it and say in the report whether it works. |
| **Fixed** | Done. |
| **Will not be fixed**, **Duplicate**, **Not a bug** | Closed, with the reason in the conversation. |

### The Discord forum

A confirmed bug also gets a post in the `#issues` forum of our Discord (the English description and your name, never your position or screenshot), tagged Open, Fixed - please retest or Fixed as its status changes. Messages you write in the game show up in that thread, and what the staff answer there reaches you in the game. A post you open in `#issues` yourself becomes a report too, but without the details the game records, so reporting in game is better.

## What the staff can do

| Action | What you see |
|:--|:--|
| **Message** | ` >  text` lines in chat: a message to you, or an announcement to everyone. |
| **Mute** | *Muted from global chat for N seconds, Reason: ...* (or permanently). While muted you cannot send any chat line or use voice; trying tells you the time left. Mutes are saved on your account, so leaving does not lift them. |
| **Warn** | *You been warned (n/5) for: reason.* The fifth warning is a 24 hour ban. |
| **Kick** | *Kicked, reason: ...* and you are disconnected. You keep your character. |
| **Freeze** | *Frozen by admin* (or *for N seconds*): you cannot move or act until *You are now unfrozen.* |
| **Teleport** | Staff can bring you to them or go to where a report was filed. |
| **Heal** | *You were healed by staff.* |
| **Spectate** | Nothing: an invisible staff member may be watching. If they talk in local chat or local voice, only you hear them. |
| **Take a screenshot** | Nothing: staff can ask for a picture of what your game shows, from the game's Discord staff channel. It holds only the game, never your desktop or other windows, and every request is recorded. |
| **Show you a replay** | A replay of your own character over a time range (for instance to show you how a car went off a runway): a window with play, pause, speed, a timeline, the list of what you did, what you carried, the keys you pressed and the window you had open at each moment, in your language. You see only yourself and your own actions, no other players. Meanwhile your character and the vehicle you sit in are frozen where they are, look see-through to everyone and cannot be hurt or touched by anyone. **Backspace** or **Stop** ends it whenever you like. Afterwards you stay protected for 15 seconds so you can get away; attacking anyone or getting into a vehicle ends that early. |
| **Ban** | *You are banned! Reason: ...*, then you are disconnected. |

## Bans

A ban is recorded against your name, your address and your computer, for a set time or forever. Joining while it stands shows `You are banned (since <date> by <staff>).`, the reason and `Unban: <date>` or `Never`, and disconnects you; see [Account & Login](Account-and-Login).

- A warning ban (*Getting 5 warnings*) runs out by itself after 24 hours.
- A ban aimed at someone who shared your address or computer can catch you by mistake; the join message names the banned account, so note it.

### Appealing

Contact a Moderator or above (see `/admins`, or the community's Discord) with the name you were banned under, the date and the reason shown. The staff check the history behind the ban before deciding: a shared-address catch is lifted and reissued against the right person, a timed ban is explained with its end date. The staff member who issued the ban does not decide alone.
