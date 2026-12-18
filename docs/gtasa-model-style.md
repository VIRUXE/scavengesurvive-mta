# How Rockstar built San Andreas: the model style guide

What a new model has to do to sit in the vanilla map without standing out. Everything here was measured on the
retail PC game (2026-12-18): 13,762 map models and the 5,345 textures they use, read by
`python -m tools.sa_style_survey`, plus street captures from Ariane, wireframe and vertex-colour renders from Blender
and texture sheets from `rage textures`. The working rules for modelling are in the skill `gtasa-model-style`
(`.agents/skills/gtasa-model-style/SKILL.md`, shared by both skill directories); this file is the evidence behind
them. The skill `create-ss-base` (scouting and building a player base shell) uses it for the look.

Numbers written `a / b / c` are the 10th percentile, the median and the 90th percentile. Colours are stored byte
values, 0 to 255.

## Why our models looked out of place

The same measurements on the port's own models, next to vanilla:

| | vanilla props | `prop_models` (139) | vanilla buildings | `house_shell` (43) |
| --- | --- | --- | --- | --- |
| Day vertex colour, median brightness | 62 | **212** | 52 | **117** (most faces a flat 144) |
| Texels per metre | 103 | **632** | 33 | **107** |
| Median edge length | 0.33 m | **under 0.05 m** | 3.1 m | **0.4 m** |
| Triangles | 86 | **584** | 384 | 436 (up to 29,000) |
| Normals stored | 9% | **99%** | 1% | 51% |

Decision (2026-12-18): **higher quality textures are fine.** Resolution and texel density above vanilla are kept
on purpose and the check does not mark them. What a new texture still has to match is vanilla's palette, grime and
baked light (see Textures), so the sharper picture reads as the same world.

Three things to fix, in the order they hurt, and one that is a choice:

1. **Prelight three times too bright, and flat.** Vanilla paints every vertex dark and shaded; we painted white.
   A white model glows beside its neighbours at noon and at night.
2. **Too many small polygons.** Bevels, rounded corners and subdivided flat faces do not exist in the vanilla map.
3. **Saturated, clean, full-range textures and tinted materials.** Vanilla textures are grimy photographs in the
   middle of the brightness range, and 99% of materials are plain white.
4. (Choice, kept.) Textures six times sharper than vanilla: 632 texels per metre on props against 103.

`python -m tools.sa_style_survey check <file.dff>` prints this comparison for any DFF.

## Reference pictures

In `docs/images/gtasa-style/` (read them before modelling a building):

- `street-houses.jpg`, `street-shops.jpg`, `street-city.jpg`, `street-industrial.jpg`: the game as it draws them.
- `mesh-<model>.jpg`: wireframe (two sides), day vertex colours alone, night vertex colours alone, for Sweet's
  house, a small-town shop, a San Fierro bay-window block, a 46 m tower and a suburban house with its plot.
- `textures-<txd>.jpg`: every texture of three typical dictionaries.

## Geometry

### Budgets

| | triangles | materials | footprint | height | draw distance |
| --- | --- | --- | --- | --- | --- |
| Buildings (2,729) | 46 / 384 / 1,320 | 1 / 6 / 15 | 13 / 55 / 149 m | 4.6 / 11 / 47 m | 80 / 140 / 290 |
| Props (721) | 12 / 86 / 320 | 1 / 1 / 4 | 0.3 / 1.3 / 3.2 m | 0.2 / 1.3 / 3.0 m | |
| Ground pieces (2,572) | 41 / 201 / 654 | 1 / 4 / 9 | 65 / 159 / 268 m | | |
| LODs (4,156) | 13 / 62 / 264 | 1 / 2 / 7 | | | 300 and up |

Typical whole objects: a bungalow with its porch 400 to 520 triangles; a suburban house including lawn, drive and
fence 700; a small-town shop 200 to 600; a three-storey San Fierro block with bay windows 860; a 46 m office tower
650; a two-storey motel round a courtyard 1,900; a trailer home 230 to 410.

### How the mesh is made

- **Triangles follow the outline, never the surface.** A wall is two triangles however large; an opening is cut in
  with a fan to the wall's corners. Median edge on a building is 3.1 m and the shortest tenth is still 0.5 m. No
  edge loops, no bevels, no chamfered corners, no subdivided flat faces (`mesh-sweetshou1_lae2.jpg`).
- **Hard edges everywhere, no normals.** 99% of buildings and 91% of props store no normals at all: shading is the
  vertex colours. Vertices are split at every corner (2.5 vertices per position).
- **Boxes pushed through each other.** A building is 1 / 7 / 49 loose pieces: the main box, a parapet strip, a sign
  box, a chimney, each closed on the sides that show and left open where it meets another. 14% of edges are open
  borders. Undersides and backs nobody sees are deleted (bottom faces are 3% of the area).
- **Right angles.** 96% of a typical building's wall area lines up with one pair of perpendicular directions.
  Curves are rare and coarse: a bay window is three flat faces, an arch six to eight segments.
- **The player's eye level gets the triangles.** The 46 m tower spends about 12 triangles on each upper facade and
  most of its 650 on the shop fronts, their recessed doors and the stepped cornice (`mesh-taftbldg1_lawn.jpg`).
- **Relief only where the silhouette changes.** Modelled: parapets, cornices of two or three square steps, porch
  posts, awnings, steps, a door or shop window set back 0.2 to 0.5 m. Painted into the texture: window frames,
  sills, bricks, panels, gutters, vents, door handles, most upper-floor windows.
- **A house brings its plot.** Lawn, path, drive, boundary wall and steps are in the same model as the house.

### Architecture, in metres

| | measured |
| --- | --- |
| Single door (texture on one quad) | width 0.97 / 1.14 / 1.52, height 2.03 / 2.24 / 2.69 |
| Double door | width 1.66 / 2.23 / 2.95, height 2.10 / 2.46 / 2.94 |
| Garage or roller door | width 2.8 / 5.3 / 10.0, height 2.5 / 3.0 / 4.95 |
| House window (one quad) | width 0.74 / 1.23 / 2.56, height 0.78 / 1.33 / 2.10 |
| Shop window | width 3.0 / 4.65 / 6.2, height 1.65 / 2.5 / 3.45 |
| Eave height of a pitched roof above the ground | 2.0 / 2.6 / 3.6 |
| Room height in vanilla interiors | 3.5 |
| Upper storey on a facade texture | about 3.0 (three window rows on a 9.3 m tile) |
| Ground-floor shop front | 4 to 6 (one 256 px texture, 5.8 to 6.8 m wide) |
| Parapet above a flat roof | 0.26 / 0.85 / 1.88 high, 0.13 / 0.5 / 2.3 thick |
| Roof pitch | 26 / 37 / 44 degrees; bungalows cluster at 27, San Fierro houses near 40 |
| Eave overhang | none on most roofs; 0.2 to 0.6 where there is one |

Doors are larger than real ones (about 1.1 by 2.25 m) because the player is. Flat roofs with a parapet are the
default for shops, offices and industry; pitched roofs are for houses, barns and sheds. Roofs carry clutter as
separate vanilla props (air conditioning units, vents, skylights, aerials), not as part of the building.

Regional habits seen in the captures: Los Santos low stucco boxes and bungalows, flat roofs, red clay tile on the
richer houses; San Fierro narrow three-storey timber fronts with bay windows and a cornice, steep roofs; Las Venturas
long low houses with tiled hip roofs, tilt-up industrial sheds; small towns one-storey brick or timber shop rows
with a tall false front, a canopy on posts and a sign box; desert towns adobe and brick with timber porches.

## Vertex colours (prelight)

Nothing on the map is lit at run time: 99.8% of buildings carry day colours and 98.6% night colours.

### Day

| on buildings | brightness |
| --- | --- |
| All vertices, median | 19 / 52 / 117 |
| Brightest 5% of a model | 87 / 176 / 212 |
| Walls, mean | 32 / 73.5 / 114 |
| Faces looking up (roofs, ground), mean | 34 / 84 / 132 |
| Faces looking down (soffits, canopies), mean | 9 / 37 / 74 |
| Spread inside one model (standard deviation) | 20 / 53 / 67 |
| Tint (highest minus lowest channel) | 0 / 2 / 7 |

- Dark on purpose. The average over all buildings is (76, 75, 72): about 30% grey, very slightly warm. Almost
  nothing is above 215. The stored colour multiplies the texture and the engine adds the time of day's ambient on
  top (engine behaviour, not measured here), so white vertices leave no room and the model glows.
- Never flat. One model spans roughly 10 to 180. The render in `mesh-sw_musicstore01.jpg` shows the recipe: a soft
  directional sun (one side lighter, the opposite darker), roofs lightest, undersides darkest, and smooth gradients
  along each face, darker into corners, under eaves and where a wall meets the ground. It reads as a radiosity
  bake, per vertex, so a large face needs no extra vertices: the gradient runs between its corners.
- Neutral. 84% of a building's vertices are pure grey. Colour belongs to the texture.
- Material colour is white on 98.9% of building materials.
- Props follow the same scale: median 62, walls 78, top faces 85, undersides 17.
- Interiors are a little brighter (median 81) and warmer (mean 92, 88, 84).

### Night

| on buildings | |
| --- | --- |
| Median brightness | 2 / 19 / 70 |
| Brightest 5% of a model | 23 / 78 / 200 |
| Night brightness over day brightness | 0.12 / 0.41 / 1.18 |
| Share of vertices brighter at night than by day | 0 / 12% / 50% |
| Mean colour | (42, 39, 31) |

- Night colours are the artificial light alone. Roofs and anything away from a lamp go to black or near it.
- Light pools are warm: amber and yellow on walls by doors, porches and street lamps (red over green over blue),
  now and then a green or white fluorescent wash under a canopy (`mesh-hashbury_08_sfs.jpg`,
  `mesh-swburbhaus01.jpg`).
- Lit windows are either brighter night colours on the window quads or a separate timed model that only exists at
  night: 160 timed objects, mostly on from 20:00 or 21:00 to 05:00 or 06:00, such as `ce_nitewindows1` (one
  material, 638 triangles of window quads laid over a whole town).
- The engine also has 2,134 light points stored in the models (coronas on lamps and signs).

## Textures

### Size, format, density

These are what vanilla does, for reference. They are not limits for new work (decision above): go larger and
denser when it looks better, with mipmaps, and keep neighbouring surfaces of one model at a similar density.

- Sizes on building materials: 256x256 37%, 128x128 34%, 64x64 11%, the 2:1 shapes of those 14%, 512 px 1.3%.
  Nothing larger.
- 92% DXT1, 8% DXT3 (the ones with alpha). 8.5% of textures have alpha: fences, railings, foliage, signs.
- Texels per metre, weighted by area: buildings 12 / 33 / 85, props 46 / 103 / 297, interiors 46 / 128 / 423,
  ground 11 / 41 / 77, LODs 1 / 2 / 6.
- A wall texture tiles: one tile covers 3.0 / 7.2 / 19.8 m across and 2.7 / 6.7 / 17.4 m up, and a wall face runs
  1 / 2.3 / 7 tiles. Brick 128 px tiles every 1 to 3 m; concrete and stucco 256 px every 3 to 8 m; roof tarmac
  256 px stretched over 10 to 20 m.
- A model draws on a shared dictionary (often 15 to 40 textures used by a whole block), and the same generic
  textures appear everywhere: `ws_rooftarmac1` alone covers 0.69 km2 of roofs.

### What is in the picture

Seen on the sheets (`textures-*.jpg`) and measured on 5,345 textures:

| | measured |
| --- | --- |
| Mean brightness | 68 / 126 / 179 (weighted by the area covered: 118) |
| Darkest and lightest 2% of pixels | 53 and 185 at the median: no pure black, no pure white |
| Contrast (standard deviation of brightness) | 10 / 31 / 61; concrete 11, render 18, brick 23, wood 37 |
| Saturation | 0.04 / 0.16 / 0.47; concrete 0.07, render 0.11, brick 0.23, ground 0.29 |
| Colour by covered area | warm 58%, neutral grey 21%, green 17%, cool 5% |
| Grain (mean step between neighbouring pixels) | 2.9 / 7.4 / 15.9 |

- **Photographs, not paintings.** Real surfaces shot straight on, cropped, shrunk to 128 or 256 px and compressed.
  The softness and block noise of that process is part of the look.
- **Dirty.** Water streaks from the top edge, a dark or mossy band at the foot, patched paint, rust runs. The grime
  is in the texture, sized for one storey, so it repeats with the tile.
- **Lighting baked in.** Shadows under ledges, shaded steps, the dark inside a window, sky and trees reflected in
  glass. Texture and vertex colour together carry all the shading.
- **Whole pieces of building on one texture.** A shop front with its arch, sign band, windows and door on one
  256 px square mapped to one quad; a block of six windows with their air conditioners; a door with its frame and
  transom on a 64x128. The mesh behind them is a flat rectangle.
- **Muted.** The average surface is a warm grey (128, 122, 105). Strong colour is reserved for signs, awnings and
  the odd painted wall, and even those are faded.

## Collision, LOD, IDE

- LODs are separate models of 13 / 62 / 264 triangles with their own 32 or 64 px textures at 2 texels per metre,
  drawn from 300 units out. A model the size of a house needs none in the port unless it is seen from far.
- IDE flags on buildings (names from the GTAMods table): 128 no shadows received on 47%, 4 draw last (alpha) on
  31%, 2097152 no backface culling on 21% (thin walls, fences, canopies seen from both sides).
- Glass is opaque texture nearly everywhere. See-through glass is a few low railings and shop fronts with a
  modelled interior.

## Method and limits

- `python -m tools.sa_style_survey scan` (27 s) reads every `objs`, `tobj` and `anim` model of the IDEs in
  `gta.dat` from `gta3.img` and `gta_int.img` with gta-scout's copy of DragonFF (`GTA_SCOUT_PATH`, game in
  `GTA_SA_PATH`, default `D:\Games\gtasa`). `report` prints the tables. `textures` (5 minutes) decodes the top mip
  of every texture those models use; `texreport` prints them. `model <name>` shows one model in full. Results go to
  `tools/data/sa_style_*.jsonl`, git-ignored.
- Models are sorted by shape and name, not by hand: "building" is anything at least 3 m tall and 5 m wide with 30%
  wall area that is not ground or a LOD, so it includes bridges, dams and rock faces. That widens the ranges; the
  medians are sound. Door, window and roof figures come from texture names and face shapes and count a few hundred
  cases each.
- Street captures: Ariane (`C:\dev\gta\sa\tools\ariane-agent`, `camera` then wait five seconds then `capture`;
  `capture-pose` fires before the area has streamed in). `inspect-zone x y radius` names the models at a spot.
- Texture sheets: `rage textures D:/Games/gtasa/models/gta3.img <name>.txd --sheet -o <dir>`. This needs rage 0.30
  or newer (`C:\dev\gta\v\tools\rage-cli\target\release\rage.exe`); the 0.26 on the Windows PATH and the 0.27
  on thinkcentre read GTA V only.
- On thinkcentre the tool finds the game at `/gta/sa/gamefiles/GTA San Andreas` and gta-scout at
  `/gta/sa/gta-scout` by itself; Ariane there is `/gta/sa/ariane-agent` (see the `create-ss-base` skill's
  fieldwork notes).
- Mesh pictures: Blender in the background, geometry built straight from DragonFF's parser, Workbench with flat
  lighting and vertex colours.
