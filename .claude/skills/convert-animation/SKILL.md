---
name: convert-animation
description: Convert humanoid animations (Mixamo FBX downloads, other FBX or BVH mocap) into GTA San Andreas IFP files and play them in MTA:SA. Use this whenever someone wants a custom or new animation, pose, emote, idle, action clip or get-up in the game, drops an .fbx/.bvh into animations/, asks to replace one of the borrowed GTA animations (BOM_Plant_Loop, COPBROWSE_LOOP, ...), or mentions IFP, engineLoadIFP, retargeting or Mixamo, even if they never say "convert". Also use it to debug a custom animation that does not show in game.
---

# Convert an animation into the game

GTA:SA plays animations from IFP blocks. MTA loads extra blocks on the client with `engineLoadIFP`. The project's
`tools/anim_convert.py` turns a source clip into one, retargeted onto GTA's ped skeleton:

```
source FBX/BVH --Blender (tools/anim_convert_blender.py)--> rest + every frame as world matrices
GTA ped DFF from gta3.img --DragonFF gtaLib--> GTA skeleton (bone ids, rest pose)
retarget per frame --> IFP keys (tools/ifp.py writes ANP3) --> resources/.../files/<name>.ifp
```

## 1. Convert

```
python -m tools.anim_convert "animations/Flip Kick.fbx" --gta D:/Games/gtasa \
    --block ssr_poses --out "resources/[scavengesurvive]/character/files/poses.ifp" --merge \
    --plot "<scratchpad>/check.png"
```

- **`--merge`** keeps the animations already in `--out`. Without it the file holds only the new ones. Merge when
  you add to a block that is in use (`poses.ifp` holds `lay_back`).
- **Names** come from the file name (`Flip Kick.fbx` -> `flip_kick`), or from `--names a,b` with one per source. Each
  is at most 23 characters, the field size in the format.
- **`--gta`** is needed on this machine. The registry lookup only finds an install with `SAMP/SAMP.img`; the game is
  at `D:/Games/gtasa`.
- **`--in-place`** drops the hips' horizontal travel. The tool prints the travel. A clip that moves the body metres
  away (Flip Kick: 4.46 m) snaps back at the end unless it is played with `updatePosition` true.
- **`--no-ground`** keeps the scaled hips height as it is. By default the whole clip shifts so its lowest joint over
  all frames sits at standing-foot level (-0.975 below the ped origin).
- **`--ped`** picks the skeleton (default `wfyri`). GTA shares animations across all peds, so this rarely matters.

The tool needs Blender 5.x and the DragonFF add-on installed in it. It finds both by itself, or takes `--blender`
and `DRAGONFF_PATH`. It also needs numpy, and matplotlib for `--plot`.

## 2. Check before it goes near the game

Read the printed line and look at the plot. Read the PNG with the Read tool.

- **The plot** shows `--plot` stick figures at six frames, front (X-Z) and side (Y-Z). Each frame is centred on the
  pelvis, with its travel in the title. Left limbs are blue, right red, and the green line is foot level. Compare
  with what the clip should do: wrong-way limbs, a body facing backwards or a figure under the line are retarget
  problems.
- **`root z`** is the hips' range. Standing is about 0.02, lying about -0.9, airborne above 0.5.
- **`unmapped [...]`** lists GTA bones the source rig has no counterpart for. Those keep GTA's rest pose. Extend
  `BONES` in the tool with the rig's bone names; Mixamo rigs and CMU-style BVH share the names it knows.
- **Re-running a conversion** gives the same bytes. Use this to prove a tool change did not move existing clips:
  convert to a scratch file and compare it with the committed IFP.

## 3. Play it in MTA

Custom IFP blocks **do not sync from the server**. A server `setPedAnimation(player, "ssr_poses", ...)` returns
`true` and no client shows anything. Each client must load the block and play the animation on the ped itself. The
working pattern lives in `character` (the `/lay` pose):

- **Load:** `meta.xml` lists the file (`<file src="files/poses.ifp"/>`). The client calls
  `engineLoadIFP(path, "ssr_poses")` on `onClientResourceStart` and logs with `outputDebugString` if it fails.
  `engineLoadIFP` needs to be in that folder's `read_globals` in `.luacheckrc`.
- **Say who plays what:** the server sets element data naming the animation,
  `setElementData(player, "character.customPose", key, "broadcast", "deny")`, and sets `false` to stop. Server-set
  data uses `"deny"`, and clients never set element data (CLAUDE.md).
- **Play on every client:** on `onClientElementDataChange` for that key, on `onClientElementStreamIn`, and for every
  streamed-in player at resource start. Call `setPedAnimation(player, block, anim, -1, loop, updatePosition, false,
  freezeLastFrame)` if `isElementStreamedIn(player)`. This also covers players who join or come into range later.
- **Clear it everywhere the state ends:** getting up, death, entering a vehicle, the resource stopping. Otherwise the
  data outlives the pose and the next stream-in replays it.
- **Built-in animations still sync normally from the server,** so transitions such as getting up use GTA's own
  (`PED/getup` from the back, `PED/getup_front` from the front).

A new block name must not clash with GTA's internal blocks. Keep the project's `ssr_` prefix.

## 4. Verify in game

`server-config/rcon.ps1` (add `-Prod` for production) drives a client:

- **Run the command:** `lua local p = getPlayerFromName("X") executeCommandHandler("lay", p) return
  getElementData(p, "character.customPose")`.
- **Read the client's state:** `clua X local b, a = getPedAnimation(localPlayer) return tostring(b) .. "/" ..
  tostring(a)`, then `chat X 1` for the result. If the block was loaded, it reads the custom block and name
  (`ssr_poses/lay_back`). Right after a direct client-side `setPedAnimation` it may read `ped/run_wuzi`, the stand-in
  MTA plays custom animations through. That is fine. `false/nil` means nothing is playing.
- **Look at it:** `screenshot X` saves to `dev/screenshots/` on the server. It only uploads while the player's game
  is not minimized (the anticheat logs "game minimized" when it is).
- `rr <resource>` is refused while a player is in the air. Wait, or add `force` only when the user says so.

## 5. Before committing

- **Licence.** The repo is public (CC BY-SA / MPL). Mixamo's terms allow its animations inside a game, but
  redistributing the raw files is a question to check. Ask before committing a Mixamo-derived IFP, and never commit
  the source FBX (`animations/` stays untracked). CMU mocap and the user's own captures are free of this.
- **A player-facing animation is a feature.** It updates the wiki topic page (EN + PT), `site/data/changes.json`,
  and `wiki/Commands.md` / `Controls.md` for a new command or key, in the same change (CLAUDE.md).
- `luacheck`, `stylua --check` and `python -m tools.dff_qa` (if models changed) are clean. Commit only when the user
  asks.

## Why the retarget works the way it does

The two rigs disagree in three ways:

- **Axes.** A matrix `A` from both rest poses (up = hips to head, left = right hand to left hand) maps the source
  world into GTA ped space. This handles Mixamo facing -Y in Blender and GTA facing +Y.
- **Rest pose.** GTA's bind pose has the arms down; Mixamo's is a T-pose. Copying rotations straight across would
  raise every arm by about 90 degrees. Each mapped bone gets a correction `C` that turns GTA's rest bone direction
  onto the source's.
- **Bone axes.** Every rig rolls its bones differently. So the retarget moves world-space *changes from rest*
  (`D = A * pose * rest^-1 * A^-1`) rather than local rotations. GTA's target world rotation is `D * C * W_rest`,
  and the local rotation is read back down the hierarchy. Unmapped bones (fingers, breasts, jaw) keep their rest
  rotation.

IFP format facts checked against `ped.ifp` and `anim.img/beach.ifp` are in the docstring of `tools/ifp.py`:
quaternions /4096, times in 1/60 s, root translation /1024 in ped space. The root bone (id 0) carries the body's
orientation: standing it is `(0.008, 0, 0.708, 0.706)` at `(0, 0, 0.023)`.
