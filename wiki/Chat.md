# Chat

Press `T` (MTA's chat key) to type. The mode you are in decides who reads each line you send; the tabs under the line you are writing show it and change it. Radio mode needs a [radio](Radio) that is switched on and has power. Commands are on [Commands](Commands).

## The chat window

The chat is a stack of paper slips in the top left corner, one per line, each saying who spoke and how the line reached you.

- **Reading.** A new line brings the stack up; after about 14 seconds with nothing new it is put away, and comes back with the next line or when you press `T`.
- **Writing.** `T` opens a slip to write on, with everything said earlier above it (the mouse wheel scrolls back through the last 120 lines). `Enter` sends, `Escape` puts it away. While it is open no key reaches the game. The up and down arrows bring back what you sent before.
- **Where it goes.** The tabs under the slip are the modes: Near, Everyone, your radio's frequency (only while a radio is switched on, or while you are still in radio mode) and, for the staff, Staff. `Tab` goes to the next one, a click picks one.
- **Commands.** Type `/` and the commands you can use are listed with what each does, narrowing as you type; `Tab` or `Enter` takes one. A command that needs something then shows a labelled box for each thing it takes (a player, a frequency, a reason), says what the box is for, and offers the choices there are: the players online by account name, or the words the command accepts as a row of buttons (click one, or walk along them with the arrow keys and take one with `Tab` or `Enter`). `Space` or `Tab` moves to the next box, `Backspace` in an empty box goes back. Staff see their own commands as well, only the ones their level and duty allow.
- **Other languages.** A line written in another language gets its translation underneath a moment later, with the name of the language it came from, written in your language.
- **Typing.** Accents, dead keys and other alphabets are typed as in any text field, and `Ctrl+V` pastes. Input methods that compose characters in a floating window (Chinese, Japanese) do not work in MTA's browser.
- **Without the web chat.** If the game's browser cannot start on your computer, MTA's own chat box stays and shows the same lines as text.

## Modes

Type `@` and part of a name. Global chat lists online players and Discord members together. Use the arrow keys and Tab to choose a row. **MTA** inserts `@name` as plain text. **Discord** inserts `@discord:name` and can notify that member when you send the message. Other channels only suggest players.

| Mode | Switch to it / send one line | Who reads it | Its slip |
|:--|:--|:--|:--|
| Local | `/l`, `/local` | players within 40 m of you | lit paper, marked `Near` with the distance it was said at (`12 m`) |
| Global | `/g`, `/global` | everyone on the server who has not turned global off, and the Discord channel (below) | plain paper, marked `Everyone` |
| Radio | `/r` | everyone within reach of your radio and tuned within 0.05 MHz of its frequency, and people standing near a radio that plays it aloud; the text is garbled when the signal is weak | a dark label tape in plain type, marked with the radio's frequency (`98.12`) |
| Admin | staff only | the staff | stamped `Staff` |

Typing the command alone switches your mode (`You turn your radio on to the global frequency.`); typing it with text sends that one line in that mode without switching. Without a radio that is switched on and has power, `/r` and radio mode are refused with a message; global and local chat are unchanged. Every login starts in global; the frequency lives on the radio, not on your character. When you join the server you are shown the last 6 global lines sent before you arrived (from the game and from Discord) under a *Recent global chat* header; local, radio, admin and `/me` lines are never replayed.

<!-- shot:shot-chat-radio -->

- A local line or `/me` that nobody else is close enough to read carries the note *No one nearby saw your message. /g &lt;message&gt; talks to everyone.*
- `/me <text>` sends an action line, `Name text`, to players within 40 m.
- `/quiet` turns your global receiver off and on. Off hides every global line, including the ones from Discord; you can still send global lines.
- `/freq <87.5-108.0>` tunes the active radio (a carried one must be in your hand), `/radio` opens its panel, `/chatinfo` shows this in game.
- A long line wraps inside its slip (in MTA's own chat box, a line longer than 128 characters continues on a second line).
- Sending three lines within one second mutes you for 30 seconds (*Muted from global chat for 30 seconds for chat flooding*). A mute blocks every mode and your voice; see [Reports & Bans](Reports-and-Bans).

## Voice

Push-to-talk voice (MTA's voice key, set in MTA's settings) follows the same rules: players within 40 m always hear you, and in global or radio mode the players who would read your text hear you as well. While muted, nobody hears you and the game tells you so once.

## Lines from the server

- When you join, you read the orange copyright line and, if the staff have set one, the message of the day on a card of its own at the top of the chat, stamped `Message of the day` (`/motd` shows it again); everyone reads `Name has joined`.
- Every 5 minutes a ` >  ` tip in blue teaches one thing about the game, in your language and naming the keys you have bound; 32 tips take turns. `/tooltips` turns them off along with the help tips ([HUD](HUD)).
- Strips with a dotted edge, in plain type, are the server talking to you: notices, staff messages, command replies. Amber is a warning, red a refusal or harm.
- MTA's own lines (connecting, a changed nick) are only in the `F8` console.
- `[Admin]` lines exist for the staff only; you never see them.

## Discord

The server is linked to a Discord server.

- Your **global** chat lines are relayed to Discord's `#in-game-chat` channel under your name. Local chat, radio chat and `/me` never leave the game.
- Messages typed in that Discord channel appear in game as a global line stamped `Discord`, for everyone whose global receiver is on.
- Joining, leaving, being kicked or banned, and nickname changes are posted to a `#join-part` channel.
- When the world gets a new vehicle, the general channel is told what it is and in which city.

## Discord Rich Presence

With Discord open and Rich Presence allowed in MTA's settings, your Discord status shows the server's name, *Surviving*, how many players are online and how long you have been playing, with a **Join server** button for your friends. Nothing about your character or position is shared.

See also [Radio](Radio), [Commands](Commands) and [Reports & Bans](Reports-and-Bans).
