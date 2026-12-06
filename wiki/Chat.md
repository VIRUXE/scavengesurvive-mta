# Chat

Press `T` (MTA's chat key) to type. The mode you are in decides who reads each line you send. The mode shows under the chat box as soon as you press `T`, and flashes there again whenever it changes. Radio mode needs a [radio](Radio) that is switched on and has power. Commands are on [Commands](Commands).

## Modes

| Mode | Switch to it / send one line | Who reads it | How it looks |
|:--|:--|:--|:--|
| Local | `/l`, `/local` | players within 40 m of you | light blue, `[Local] Name: text` |
| Global | `/g`, `/global` | everyone on the server who has not turned global off, and the Discord channel (below) | white, `[Global] Name: text` |
| Radio | `/r` | everyone within reach of your radio and tuned within 0.05 MHz of its frequency, and people standing near a radio that plays it aloud; the text is garbled when the signal is weak | orange, `[98.12] Name: text` (the radio's frequency) |
| Admin | staff only | the staff | the staff member's rank colour, `[Admin] Name: text` |

Typing the command alone switches your mode (`You turn your radio on to the global frequency.`); typing it with text sends that one line in that mode without switching. Without a radio that is switched on and has power, `/r` and radio mode are refused with a message; global and local chat are unchanged. Every login starts in global; the frequency lives on the radio, not on your character. When you join the server you are shown the last 6 global lines sent before you arrived (from the game and from Discord) under a *Recent global chat* header; local, radio, admin and `/me` lines are never replayed.

<!-- shot:shot-chat-radio -->

- A local line or `/me` that nobody else is close enough to read gets the reply *No one nearby saw your message. /g &lt;message&gt; talks to everyone.*
- `/me <text>` sends an action line, `[Local] Name text`, to players within 40 m.
- `/quiet` turns your global receiver off and on. Off hides every global line, including the ones from Discord; you can still send global lines.
- `/freq <87.5-108.0>` tunes the active radio (a carried one must be in your hand), `/radio` opens its panel, `/chatinfo` shows this in game.
- A line longer than 128 characters continues on a second line.
- Sending three lines within one second mutes you for 30 seconds (*Muted from global chat for 30 seconds for chat flooding*). A mute blocks every mode and your voice; see [Reports & Bans](Reports-and-Bans).

## Voice

Push-to-talk voice (MTA's voice key, set in MTA's settings) follows the same rules: players within 40 m always hear you, and in global or radio mode the players who would read your text hear you as well. While muted, nobody hears you and the game tells you so once.

## Lines from the server

- When you join, you read the orange copyright line and, if the staff have set one, `MoTD: ...` (`/motd` repeats it); everyone reads `Name has joined`.
- Every 5 minutes a ` >  ` tip in blue teaches one thing about the game, in your language and naming the keys you have bound; 32 tips take turns. `/tooltips` turns them off along with the help tips ([HUD](HUD)).
- ` >  ...` lines in yellow or white are the server talking to you: notices, staff messages, command replies.
- `[Admin]` lines exist for the staff only; you never see them.

## Discord

The server is linked to a Discord server.

- Your **global** chat lines are relayed to Discord's `#in-game-chat` channel under your name. Local chat, radio chat and `/me` never leave the game.
- Messages typed in that Discord channel appear in game as a global line, `[Discord] name: text`, for everyone whose global receiver is on.
- Joining, leaving, being kicked or banned, and nickname changes are posted to a `#join-part` channel.
- When the world gets a new vehicle, the general channel is told what it is and in which city.

## Discord Rich Presence

With Discord open and Rich Presence allowed in MTA's settings, your Discord status shows the server's name, *Surviving*, how many players are online and how long you have been playing, with a **Join server** button for your friends. Nothing about your character or position is shared.

See also [Radio](Radio), [Commands](Commands) and [Reports & Bans](Reports-and-Bans).
