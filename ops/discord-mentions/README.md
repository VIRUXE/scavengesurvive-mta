# Global chat mentions

This patch targets the external Node relay described in the [Discord bridge runbook](../../docs/runbooks/discord-bridge.md).
The game can run without the patch. In that case Discord suggestions are unavailable and the bot keeps all mentions silent.

The relay searches the bound text channel's visible members in the cache populated by `RoleGreeter`.
It replies to `chat.members.lookup` with `chat.members.results`, echoing the request token and up to six matching
usernames. The MTA client receives no Discord IDs. Members who leave or lose access before delivery are skipped.

Only global `chat.message.text` packets with an original line support pings. The first three distinct eligible
`@discord:username` tokens in that line authorize recipients. A translated line can move a mention or drop it,
in which case the relay appends it. The relay neutralizes raw tags and sets
[allowed mentions](https://docs.discord.com/developers/resources/message#allowed-mentions-object) to the resolved IDs
with all automatic parsing disabled. Other packet types keep their existing behavior.

## Install on the relay host

Use the deployed repository root and the relay's existing service account. The service uses Node 24 and discord.js 14.
The patch was tested against `library/handler/ChatMessageHandler.js` with SHA-256
`59b953753a007d87e151be4b49d4a3df924edc4610fb5cb0911edea12a69ea07`.

```sh
set -e
src="$PWD/ops/discord-mentions"
relay=/gta/sa/mta/servers/scavengesurvive/discord-relay
node --test "$src/ChatMentions.test.js"
cd "$relay"
git apply --check "$src/relay.patch"
test ! -e library/ChatMentions.js
install -m 644 "$src/ChatMentions.js" library/ChatMentions.js
git apply "$src/relay.patch"
node --check library/handler/ChatMessageHandler.js
```

At the planned activation time restart `mta-discord-relay.service` as a service administrator. The existing
relay and game socket send greeting messages in the Discord channel on reconnect.

## Roll back

From the relay directory with the same `src` value, run `git apply -R "$src/relay.patch"`, then restart the
service. The unused `library/ChatMentions.js` can then be removed.
