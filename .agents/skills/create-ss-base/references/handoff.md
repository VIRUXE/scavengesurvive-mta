# Verification and delivery

## Render and share

The laptop alias uses PowerShell. Check available Blender versions in C:\Program Files\Blender Foundation and free VRAM with nvidia-smi. Use a new remote job directory. Pack Blender assets and transfer the blend and render script via scp. Use Blender in background mode with --python-exit-code 1. In Cycles select OPTIX, refresh_devices(), enable the matching GPU, set scene.cycles.device to GPU and log the actual devices. Return and inspect the original renders. Test missing images and scale before a long batch. Do not transfer credentials, private gameplay data or the entire game.

When the current request authorizes Discord pictures, send good evidence as milestones happen. Typical choices are the bare site, the first fitted structure and the completed exterior and gameplay routes. Post only to the requested, verified destination. For #tmp in the server guild resolve the text channel by name with the local discord-relay bot, check its guild and channel IDs, suppress mentions and verify attachment names and sizes by reading the message back. Keep receipts outside the repo, check recent messages before retrying uncertain posts and avoid duplicate sends. Never log credentials. Keep concept images separate from evidence of runtime behavior.

## Package and verify

- Run the Blender game QA and look at wireframe and material views. Fix gaps, coplanar surfaces, disconnected pieces and bad normals. Document intentional tiling and modular seams. Preserve editable source. For shared previews omit proprietary context geometry or supply a local rebuild workflow.
- Follow a current port example for DFF, TXD, COL and the MTA resource. Frame names must be shorter than 24 characters and contain no _dam. Use mipmaps, correct winding, the intended UV orientation, and baked day and night vertex colours. Keep alpha geometry separate. Check model bounds, indices, file case, COL limits and every TXD binding after reloading. Run tools.dff_qa, stylua and luacheck. Never run the retired converter.
- Match the server's collision to the client. Use a supported collision companion or verified module API, with cleanup on stop. Verify whether world reload preserves dynamic objects before adding re-registration. The local ml_sageom 0.10 build retains them. Check for model ID conflicts. Keep stand-in objects invisible until replacement succeeds. Avoid replacing unrelated vanilla geometry. Verify floor rays, available headroom, door widths, stair transitions, wall rays, roof and approach in an isolated server with the installed module. Confirm stop restores previous collision. A floor visible only on the client can break building and drops.
- Check swimming, climbing, vehicles, door swing, item drops and restart with a consenting test client when available. Keep unverified parts explicit. Deliver the scoped assets without restarting a public server or modifying player property unless requested.

## Verify movement and sightlines

Check each tread centre at the middle and near both rails. For a flight starting at the first riser, tread i (starting at zero) has its centre at (i + 0.5) × tread depth along the run. Its walking surface is (i + 1) × rise above the lower landing. Transform these samples into world space with the actual placement and yaw. Start the ground probe just above each expected height so an upper slab cannot mask the flight beneath. Compare against the exported collision precision. Sweep the landing, entry, exit and traversable areas below the flight. Check headroom vertically and shoulder clearance across the route.

For windows, test exported render triangles across the intended eye-height band from inside and outside. Check shots and player access separately against the gameplay collision. Identify any intentionally solid barrier, nearby pillar or equipment cabinet that limits the view.

## Revise a live shell

Preserve a rollback copy. Compare the deployed files before replacing them. Check players and loose items on upper floors, landings, docks and any changed footprint. Wait for clear space if a resource restart could drop someone or trap them. Use versioned paths for changed files behind a caching download host and verify the served bytes. Reload only the approved resource. Recheck live collision, errors and client rendering separately.

## Publish when requested

Review the diff on the correct branch. Keep the editable, packed scene in `tools/blender/` with any local stock references removed. Check every file listed in `meta.xml` and the startup entry in `server-config/resources.xml`. Compare the tested and staged assets byte for byte. For player-facing changes check the English and Portuguese wiki and site entries. Stage only the relevant paths. Keep scratch worlds, screenshots, player data, local settings and bot receipts out of Git. Verify the pushed commit at the remote.
