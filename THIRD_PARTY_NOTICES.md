# Third-party notices

## Scavenge & Survive (upstream gamemode)

Files under `resources/[scavengesurvive]/data/generated/` and `sql/seed/` are generated from data in
<https://github.com/Southclaws/ScavengeSurvive> (commit 399ba8e8fd164243b32fb694f4bb6ce37fe40c35),
Copyright (C) Barnaby "Southclaws" Keene, Mozilla Public License 2.0 (see `LICENSE-MPL-2.0`).
Upstream asks that credits, including in-game credit messages, are kept.

## Scavenge & Survive maps

`resources/[scavengesurvive]/maps/data/*.lua` was converted from upstream's
`scriptfiles/maps/**/*.map` (object placements by Southclaws and the Scavenge & Survive community, 2008-2017),
licensed CC BY-SA 4.0 (see `LICENSE-CC-BY-SA-4.0`), except `maps/data/zones.lua`, which was converted from
`pyss/data/regions.json` (MPL-2.0). The converted placement data stays under that licence.
`tools/data/vanilla_objects.txt` is a list of GTA:SA object model ids read from the game's own `.ide` files.

## SA-MP custom object models

`resources/[scavengesurvive]/models/files/` holds the SA-MP custom object models (ids 11682–11753 and
18631–19999) that the gamemode's item types and maps use, copied unchanged out of the SA-MP 0.3.7 client's
`SAMP.img` (`.dff` and `.txd`) and `SAMPCOL.img` (`allsampcols.col`, split into single-model `.col` files) by
`tools/extract_samp_models.py`, plus the handful of vanilla GTA:SA texture dictionaries those models reference that
no vanilla model owns (copied from the game's own archives). SA-MP's object definitions (`tools/data/samp.ide`:
id, model, texture dictionary, draw distance) are SA-MP's as well. These assets belong to the SA-MP team and
Rockstar Games respectively and are included so the gamemode runs as upstream designed it; they are not covered
by this repository's licence.

## Fort Carson strip textures

The roof and parapet in `world/files/fort_carson_strip.txd` use Poly Haven's CC0 photographs.
The signs also use the plaster for paint wear.

- [Tarred Gravel](https://polyhaven.com/a/tarred_gravel) by Dimitrios Savva
- [Gravel Floor](https://polyhaven.com/a/gravel_floor) by Matterfield and Jenelle van Heerden
- [Yellow Plaster](https://polyhaven.com/a/yellow_plaster) by Rob Tuytel

## Desert cliff textures

The cliff repaints in `world/files/des_yelrock.txd` and `world/files/des_redrockmid.txd`
use Rockstar Games' GTA San Andreas terrain textures as image-generation references.
The original artwork belongs to Rockstar Games. The reviewed PNGs, prompts and source
dictionary names are in `tools/data/cliff_textures/`.

## Everything else

New code in this repository is released under the Unlicense (see `LICENSE`).
