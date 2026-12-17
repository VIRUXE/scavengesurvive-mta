---
name: create-ss-base
description: Scout, build or revise a realistic player base shell for Scavenge & Survive on GTA San Andreas MTA. Use for open location searches, exact coordinates, Blender models, playable interiors and updates to existing shells. For repairing a specific player's exposed base see the project's seal-player-base skill.
---

# Scavenge & Survive base sites

Work from the requested scope. A shortlist needs pictures and reasons. A full playable shell needs an editable model, visible geometry, working collision and loading code. Keep deployment, claims and posting within the current request.

## Choose the place before designing

**Location supplied** — use the given coordinates, building or landmark. Record whether the supplied point is a player position, floor level or model pivot. Verify the approach and footprint there, then design around it. If the spot clashes with a player base or cannot support the brief, explain the conflict before moving it.

**Location open** — scout several genuinely different sites. Compare approach, defence, available floor, setting and conflict risk. Choose the strongest site and explain why. If the request is only to scout, stop at the recommendation.

**Existing shell** — identify the running resource, source model, transform, collision and current downloadable files. Capture the fault from the player’s direction before editing. Preserve the location, existing builds and unrelated spawns. Repeat the same camera and gameplay checks after export.

## Check the surroundings

- Read the repository instructions, existing map and house resources, world overlay, build rules and relevant wiki. On this host the server root is /gta/sa/mta/servers/scavengesurvive and the checkout is its scavengesurvive-mta directory. The live server links into this clone. Use a fresh artifacts directory outside the checkout. Follow AGENTS.md for RCON.
- Compare credible locations in Ariane from the approach, standing eye level and above. For provided coordinates inspect the site directly. Include the setting, believable original use, player access while carrying supplies, raid exposure, possible build area and conflicts. Check earlier base work to avoid repeating a theme. Read [fieldwork](references/fieldwork.md) for local commands.
- Use scripts/survey.py for nearby vanilla placements, local terrain collision and the port's static rows. Look beyond origins for large meshes. Check current player structures, claims, loot, spawns, toxic areas, routes, doors and map changes separately. Report any missing checks. Avoid exposing private location data, owners or codes. Prefer an unoccupied site over breaking someone else's build.
- Flag an existing public spawn during selection if it could reveal the site or supply players. Give its type and distance from the nearest usable entrance, landing or dock. Distinguish a configured spawn from a currently parked vehicle. Leave either in place unless asked to change it.

## Make it look real

- Start from the structure's purpose before the outbreak. Who operated it, how did they enter, what equipment did they service, where does each load transfer? Name it geographically. Avoid invented apocalyptic nicknames, logos, promotional lettering and survivor branding. Use sparse original operational labels only where a worker would need one.
- Aim for the most plausible scale, construction, lighting and wear the game can support. Put stains beneath leaks, rust at fasteners, scuffs at traffic points. Support stairs, platforms, pipes, cables and fixtures. Show how equipment is reached. Avoid unexplained power, oversized beacons, gratuitous clutter and built-in player rewards.
- For an abandoned site, pick visible causes of damage that fit the place. A burnt electrical panel can leave soot above it, warped shutters, cut leads and dead fixtures. A waterfront site can have salt streaks, a tidal stain and torn fabric caught on railings. Keep repairs local and makeshift. Keep debris out of intended building space and leave no misleading pickup props.
- Use GTA Scout for stock context, props and material references. Mix verified in-game props with custom Blender geometry and original textures where needed. Keep borrowed context out of the distributed asset. Prefer references to stock model IDs for appropriate dressing. Check the port's rules about breakables and lootable boxes.
- Use Blender core, hard-surface, texturing, optimization and asset QA workflows. Model in metres in a local frame tied to measured world XYZ and yaw. Keep separate editable collections for gameplay, references, lights and collision. Check the silhouette at game camera distance. Render with the laptop over SSH when requested or available for this project.

## Make it a base

Leave enough usable floor for players to build. Count every route in from boots, vehicles, water, adjacent ledges and roof. Check side gaps, climbing and windows. Size choke points against current defence bounds, pivot and open pose. Include motor clearance and space to stand behind and adjust a panel. Keep at least one workable route during construction. An empty shell should not grant ownership or free defences.

Before cutting a stair opening, plot the approaches, usable width between rails and turning space at the bottom, top and each intermediate landing. Aim for landing depth at least equal to the clear flight width. Try a return flight when a straight run would finish against a wall. Support the stringers, move pipes and lights out of the way, and align the collision ramp with the tread centres. Check the climb and descent at eye level and with the third-person camera. Sweep both edges and the turn for head and shoulder clearance.

Check the view through every window from both sides. Test the exported model with the server’s client shaders when available. An Ariane or Blender preview can differ from MTA. Preserve intended collision independently of the glazing. If transparency fails, keep the sightline geometrically clear and confine the visible glass to perimeter details.

For a working example, compare the two stair flights and window strips in `tools/blender/north_pier.blend` with `resources/[scavengesurvive]/north_pier`. Use the structure and tests as a reference. Give the new site its own design, file paths and unused collision ID.

Read [handoff](references/handoff.md) for export, validation and optional progress pictures. Distinguish Ariane views, Blender renders, isolated server results and in-client playtests. Give coordinates, entry directions, how the site can be defended, file links, remaining checks and actual deployment status.
