---
name: gtasa-model-style
description: How to make a 3D model that looks like Rockstar made it for GTA San Andreas (2004): mesh, proportions, vertex colours, textures, all from measurements of the vanilla map. Use before modelling, texturing, prelighting, exporting or reviewing ANY new or changed world model for this project, whether a building, house shell, interior, map object, prop or item, and whenever something port-made "looks out of place", too clean, too bright, too sharp or too modern next to the vanilla world. Load it together with the Blender modelling skills (blender-director, environment-artist, prop-artist, hard-surface): where they disagree, this one wins.
---

# Model like Rockstar North, 2004

The generic modelling skills aim at modern game art: bevels, clean topology, PBR materials, baked normals. That is
what makes a model look wrong in San Andreas. The target here is the vanilla map, measured in
`docs/gtasa-model-style.md` (read it once per task; its tables hold every number below and many more). Vehicles,
peds and weapons are out of scope: they are lit and built differently.

This skill is the look. Finding a site, laying out a player base, collision, loading code and handoff are the
`create-ss-base` skill (`.agents/skills/create-ss-base`); sealing an existing base is `seal-player-base`. Use them
together: their steps, this skill's mesh, vertex colours and textures.

## Before modelling

1. Look at the real thing. `docs/images/gtasa-style/` has street captures, wireframes with the day and night
   vertex colours of five vanilla buildings, and texture sheets. For a specific kind of building, find vanilla
   examples and study them:
   - where: Ariane (Windows `C:\dev\gta\sa\tools\ariane-agent`, `.\ariane.ps1 start`; thinkcentre
     `/gta/sa/ariane-agent`, see `create-ss-base`'s fieldwork notes): `camera px py pz tx ty tz 60`, wait 5 s,
     `capture <png>`; `inspect-zone x y radius` names the models there.
   - numbers: `python -m tools.sa_style_survey model <name>` (triangles, materials with the metres each texture
     tile covers, vertex colour levels). Run `scan` first if `tools/data/sa_style_survey.jsonl` is missing (27 s).
   - textures: `rage textures D:/Games/gtasa/models/gta3.img <txd>.txd --sheet -o <dir>` (rage 0.30+,
     `C:\dev\gta\v\tools\rage-cli\target\release\rage.exe` if the one on PATH is older), or gta-scout to search.
2. Decide the budget from the table, not from taste.

| | triangles | materials | typical edge | vanilla texels per metre |
| --- | --- | --- | --- | --- |
| Building | 150 to 800 (tower 650, bungalow 450) | 3 to 10 | 2 to 5 m | 20 to 60 |
| Interior shell | 200 to 1,500 a room group | 5 to 15 | 0.5 to 2 m | 80 to 200 |
| Prop or item | 30 to 200 | 1 to 3 | 0.1 to 0.8 m | 60 to 180 |

The texel column is what vanilla does, not a limit: sharper textures are wanted (user decision 2026-12-18). A
playable base shell may also need more triangles than a vanilla facade for stairs, rails and openings that players
use; spend them there, never on bevels or flat faces.

## Mesh

- Triangles describe the outline only. A flat wall is one quad whatever its size. No bevels, no chamfers, no
  support loops, no subdivision, no smoothing. An opening is cut with a fan to the wall's corners.
- Build from boxes pushed through each other (main volume, parapet strip, sign box, chimney, canopy, posts). Do
  not weld them into one watertight skin. Delete every face nobody can see: bottoms, backs against another wall.
- Right angles. Curves are faceted and rare: a bay window is 3 faces, an arch 6 to 8 segments, a round post 6 to 8
  sides, a pipe on a prop 5 to 6.
- Spend triangles at eye level (doorways set back 0.2 to 0.5 m, steps, canopy, shop front); the upper floors of a
  tall building are bare boxes with a two or three step square cornice.
- Model only what changes the silhouette. Window frames, sills, bricks, panel lines, vents, handles, gutters and
  most upper windows are painted in the texture on a flat face.
- Proportions (metres): door 1.1 x 2.25 (double 2.2 x 2.45), garage door 5.3 x 3.0, house window 1.2 x 1.3, room
  height 3.5, upper storeys 3.0, shop-front storey 4 to 6, eave 2.6 above ground, parapet 0.85 high and 0.5 thick,
  roof pitch 27 degrees for bungalows and about 40 for steep town houses, little or no eave overhang.
- Flat roof with a parapet for shops, offices and industry; pitched for houses and sheds. Roof clutter (air
  conditioners, vents, aerials) is separate vanilla props placed on top.
- A house includes its plot: lawn, path, drive, steps and boundary wall in the same model.

## Vertex colours

This is where port-made models failed worst (three times too bright, and flat).

- Every model carries a `Day` and a `Night` colour set and **no normals** (`obj.dff.day_cols = obj.dff.night_cols
  = True`, `obj.dff.export_normals = False`). Material colour stays white.
- Day is dark and shaded, in stored bytes: walls about 72, faces looking up about 85, undersides about 35, the sunny
  side up to 150 to 180, deep corners down to 10 to 30, nothing above 215, and grey (no tint; an interior may be
  slightly warm and about 25 brighter).
- Night is the artificial light alone: near black (roofs 0 to 15), with warm amber pools, around (255, 186, 104)
  scaled down, on the vertices near doors, porches and lamps; a green-white wash under a fluorescent canopy.
- Use the baker instead of painting by hand, inside the Blender build script:

  ```python
  sys.path.insert(0, str(ROOT))
  from tools.sa_prelight import bake, summary
  bake(parts, lamps=[((x, y, z), radius)])        # interior=True for rooms
  print(summary(parts))
  ```

  Light is per vertex: a pool shows only where vertices lie inside the lamp's radius.

## Textures

Resolution is free: high quality textures are fine, and the check does not mark size or density. What makes a
sharp texture belong is everything else about it.

- Reuse vanilla textures where they already say the right thing (gta-scout finds them; the doc lists the common
  ones). A model that shares brick, stucco, roof and doors with its neighbours already belongs. A sharper
  replacement should be recognisably the same surface.
- A new texture is a photograph of a real surface shot straight on, or made to look like one. Never flat colour,
  never clean procedural noise, never glossy or stylised.
- Palette from the measurements: mean brightness 100 to 150, no pure black or white (keep roughly within 50 to
  190), saturation under 0.3 (about 0.1 for concrete and render, 0.2 for brick and wood), warm grey overall.
  Strong colour only on signs, awnings and the odd painted wall, and faded even there.
- Dirty and lit: streaks from the top edge, a dark band at the foot, patches, rust runs at fixings; shadow under
  ledges and inside window reveals; sky and trees reflected in glass. Glass is opaque unless a view through it is
  part of the design.
- Whole pieces of building on one texture still apply: a shop front with its sign band, windows and door on one
  quad; a block of windows; a door with its frame. Extra pixels go into that picture, not into extra geometry.
- Tile generic surfaces at a real-world scale (brick courses about 75 mm, boards 100 to 150 mm) and keep the
  surfaces of one model at a similar density, so a sharp door does not sit in a blurred wall.
- Mipmaps always. DXT1, or DXT3/DXT5 with alpha. Material colour stays white.

## Check before calling it done

```sh
python -m tools.sa_style_survey check <file.dff>      # mesh, vertex colours, texture palette, faces looking inwards
python -m tools.dff_facing <file.dff>                 # the last of those alone, with the places
python -m tools.dff_qa
```

**The game draws a face from its front only; Blender draws both sides.** A face wound inwards looks fine in every
Blender render and is a hole in game (the Weapon Rack, 2026-12-29: 44 of 208 faces, found by a player). So:

- Set `material.use_backface_culling = True` on every material before rendering a model to judge it, and render it
  from behind and from both sides as well as from the front. Look at each picture for gaps before showing it.
- Never run `recalc_face_normals` on faces that share no vertices (boards built quad by quad): it guesses. Wind them
  outwards in the builder and give the `make_props.py` row `"wound": True`.
- Import a DFF for such a render with `read_mat_split=True, remove_doubles=False`: by default the importer merges a
  face with its reversed twin, and a part that is solid in game looks open.
- A panel taken off a vanilla vehicle is a single skin: give whatever shows its back a reversed second face
  (`tools/build_bobcat_parts.py`).
- `dff_facing` must report 0 inward faces. The one exception is a model seen only from inside (a shaft, a room).
- Load the Blender skills too (`blender-director`, `prop-artist` or `hard-surface`, and `qa-review` before shipping).

Fix every line marked `!` or explain why the model is a real exception. Then look at it where it will stand: in
Ariane beside its vanilla neighbours, by day and at night (`environment --hour 12`, `--hour 23`), using the scratch
game folder recipe in `.claude/skills/seal-player-base/SKILL.md`. If it is the first thing the eye lands on in the
capture, it is not finished.

When a new measurement or rule is settled, add it to `docs/gtasa-model-style.md` in the same change.
