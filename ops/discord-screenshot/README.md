# /screenshot in the Discord staff channel

The relay's half of the staff command (the game's is `staff/server/discordshots.lua`, behaviour in
[staff commands](../../docs/staff-commands.md)). It targets the external Node relay of the
[Discord bridge runbook](../../docs/runbooks/discord-bridge.md).

The staff channel is the relay's `staffChannel`; the roles are `bugForum.staffRoles` in its `config.json`. The picture
is read from `staff/discordshots/` in the clone, not sent through the socket: the relay does not put a line split over
several TCP reads back together.

The command is listed for every member, because the staff roles hold no Discord permission it could be tied to; anyone
else is refused. To hide it, limit it in Server Settings > Integrations > Scavenge & Survive.

## Install on the relay host

From the clone's root, then restart `mta-discord-relay.service`:

```sh
set -e
src="$PWD/ops/discord-screenshot"
cd /gta/sa/mta/servers/scavengesurvive/discord-relay
git apply --check "$src/relay.patch"
install -m 644 "$src/StaffScreenshot.js" library/StaffScreenshot.js
install -m 644 "$src/ScreenshotHandler.js" library/handler/ScreenshotHandler.js
git apply "$src/relay.patch"
```

## Roll back

`git apply -R "$src/relay.patch"` in the relay directory, then restart the service.
