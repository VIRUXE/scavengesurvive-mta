# Discord bridge and Rich Presence

**When:** global chat stops reaching Discord `#in-game-chat` (or Discord messages stop showing in game), Rich
Presence shows nothing, or the bridge has to be set up on another host.

**What runs where (prod):**

| Piece | Where | Notes |
| --- | --- | --- |
| `discordchat` (this repo) | `resources/[scavengesurvive]/discordchat` | relays `/g` global chat to `#in-game-chat` and join/quit/kick/ban/nickchange activity to `#join-part` (`1564285345426833608`); every saved `/bug` report goes to `#staff` (`staffChannel`) through `sendStaffLog`; `chat` raises `globalChatSent`, Discord lines arrive through `exports.chat:sendGlobalExternal` as `[Discord] name: text`; a vehicle the refill tick spawns (`vehicleRefillSpawned`) is announced in `general` (setting `generalChannel`) with its city |
| `presence` (this repo) | `resources/[scavengesurvive]/presence` | Rich Presence; `*appId` / `*joinUrl` settings in its `meta.xml` |
| `discord` (third party, MIT) | `$DM/resources/[discord]/discord`, not in git | transport from [botder/mtasa-discord-bot](https://github.com/botder/mtasa-discord-bot); its `discord-events` resource is not installed (it relays every chat mode); `config.xml` holds the channel name and the shared passphrase |
| `ml_sockets.so` 1.4 | `$MTA/x64/modules/`, `<module src="ml_sockets.so"/>` in `mtaserver.conf` | from `nightly.mtasa.com/files/modules/64/`; loads only at server start |
| Node relay | `$MTA/discord-relay`, systemd `mta-discord-relay.service` (user `mta`, `/usr/bin/node`) | `src/` of the same repo; deps via `pnpm install --prod`; `config.json` (mode 600) holds the bot token, guild id and passphrase |

Discord side: application and bot **Scavenge & Survive** (id `1564023462010429470`) in the Developer Portal,
Message Content and Server Members intents on, invited with View Channels + Send Messages + Read Message History. It talks only in
the guild set in `config.json` (it leaves any other) and only in the channel named there.

For global chat autocomplete, apply the [Discord mentions patch](../../ops/discord-mentions/README.md) to the separate relay. The patched handler answers `chat.members.lookup` with usernames visible in the game chat channel. It allows up to three explicit `@discord:username` recipients from the original player message. Plain `@name` and translated text cannot add recipients. The game still offers MTA names when the relay is unavailable.

Local changes to the vendored relay (reapply after an upstream update): the socket server listens on
`127.0.0.1` only (`library/Server.js`); `Bot.sendMessage` passes `allowedMentions: { parse: [] }` so relayed
text sent through that method never pings; `Bot.sendMessageTo` and `Bot.getChannel` resolve channels by ID or name; `PlayerEventHandler` routes
join/quit/kick/ban/nickchange activity to `joinPartChannel` (`1564285345426833608`); `ChatMessageHandler` routes
`staff.log` and messages with `channel` to `staffChannel` (`1563498523507425421`) or the specified channel;
`library/RoleGreeter.js` (started from `app.js` when `config.json` has `roleGreeting`) pings a member in `#br-huehuehue` the first time they get the `br` role, with a pt-BR welcome and how to connect (ids kept in `/var/lib/mta-discord-relay/role-greetings.json`; `Bot.js` adds the `GuildMembers` intent and the `GuildMember` partial); `library/SlashCommands.js` (started from `app.js` when `config.json` has `slashCommands`; guild slash commands `/connect`, `/ip`, `/wiki`, `/site`, `/rules`, `/help` and `/recipe` with pt-BR descriptions, answering in Portuguese in the channel named by `slashCommands.ptChannel` (`br-huehuehue`) and in English elsewhere; registered with `guild.commands.set` on every start, and the bot needs the `applications.commands` scope: error 50001 in the journal means re-invite it with that scope); `library/Recipes.js` answers `/recipe` (autocomplete, an embed, a button per ingredient with a recipe of its own) from `crafting/recipes.json`, which the `crafting` resource (`server/export.lua`) writes in the clone whenever `crafting` or `items` starts, with every text in every game language (`ptbr` in the pt channel); the relay re-reads it when its mtime changes, `slashCommands.recipesFile` overrides the path, and the item pictures are the wiki's `images/items/*.webp`; `library/StaffScreenshot.js` and `library/handler/ScreenshotHandler.js` answer `/screenshot` in the staff channel ([source, patch and install](../../ops/discord-screenshot/README.md)); the bot logs in with the privileged Server Members and Message Content intents, which must both be on in the Developer Portal (`Used disallowed intents` in the journal otherwise); `Bot._channelCreate` no longer deletes every new channel (upstream compared discord.js 14's numeric channel types against `"text"`); `library/BugForum.js` with `library/handler/BugHandler.js` (registered in `PacketManager.js`,
started from `app.js` when `config.json` has `bugForum: { channel, staffRoles, tags }`) mirrors the game's bug tracker
in the `#issues` forum (`1564007426519212142`): the game's `bug.post` makes a forum post and is answered with
`bug.posted { id, thread }` (the Discord member whose name is the reporter's game name, when there is one, is added to
the thread), `bug.status` sets the title and the archived state (an open report's thread is open, a closed one's is
archived) and puts the one status tag, Needs Testing, on a report waiting for a retest, leaving every other tag of the
thread alone (Visual, Mechanics, Map, Vehicles, Items, Building, Interface, Balance, Performance, Idea are set by
hand), `bug.message` adds a line; a member's message in a thread goes to the game as `bug.reply` (`staff` when the
member holds one of `staffRoles`, here Admin and Moderator), Needs Testing put on by hand as `bug.tagged`, and a post a member
opens as `bug.opened`. The bot's role has **Manage Posts** on `#issues` (a channel overwrite), which it needs to tag,
rename and archive posts members made. The game side is `discordchat`'s `sendBugForum` export and
`discordBugPacketReceived` event, handled in `staff/server/bugs.lua`; `bug_reports.discord_thread` holds the thread.

## Check

1. `systemctl status mta-discord-relay` and `journalctl -u mta-discord-relay -n 20`: `Server listening on 8100`,
   `Bot Scavenge & Survive connected`.
2. `$DM/logs/server.log` after a start: `[Discord] Connected to 127.0.0.1`, `Authentication successful`,
   `Channel has been bound`. `Module 'ml_sockets' not found` means the `<module>` line or the file is missing.
3. Type `/g test` in game: the line shows in `#in-game-chat`; a message there shows in game as `[Discord]`.
4. The journal has `BugForum mirroring the game's bug reports in ...`; `BugForum tag on <thread>: Missing Permissions`
   means the bot lost Manage Posts on `#issues`.

## Fix

- Relay down: `systemctl restart mta-discord-relay`; the `discord` resource reconnects by itself (15 s).
- `/recipe` answers *The recipe list is not available right now*: `crafting/recipes.json` is missing or unreadable;
  `rr crafting` writes it again (`ls -l` it in the clone's `resources/[scavengesurvive]/crafting/`).
- `/screenshot` answers *The game server did not answer*: `staff` or `discordchat` is stopped, or the socket is down (see
  the checks above).
- Token revoked or leaked: Developer Portal > Bot > Reset Token (needs the owner's MFA), put it in
  `discord-relay/config.json`, restart the relay.
- Channel renamed: change both `config.json` (`bots[0].channel`) and `[discord]/discord/config.xml`, restart the
  relay and `restart discord`.
- Passphrase: generate one (`openssl rand -hex 24`), set it in both files, restart both.

**Rollback:** stop and disable `mta-discord-relay`, remove `discord` and `discordchat` from the startup list (the
`chat` hooks are harmless without them).
