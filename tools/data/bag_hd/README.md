# Bin bag textures

`binbags/` holds the PNGs `python -m tools.make_bags txd` packs into `prop_models/files/binbags.txd`, the
dictionary of the three torn-open bin bags (`tools/make_bags.py`):

| File | Size | What it is | Where the models use it |
|---|---|---|---|
| `bag_plastic.png` | 512x512 | The outside of a black polythene sack, tileable both ways, folds running along V | The outer wall and the knot's tails; V runs from the base to the rim |
| `bag_inside.png` | 256x256 | The inside of the sack: darker and smoother, tileable both ways | The inner wall and the floor |
| `bag_torn.png` | 256x128 | A strip of torn plastic, tileable along U; its top edge is the stress-whitened torn edge, its bottom plain plastic | The band either side of the rim, the torn edge on the rim |

All three are opaque RGB. The models multiply them by a day prelight of about 0.2, as dark as the closed bags'.

The three PNGs here are stand-ins: streaks of filtered noise shaded as folds, generated once with numpy and Pillow
to judge the models' shape. They are to be replaced by painted textures of the same names, sizes and layout; after
replacing one, run `python -m tools.make_bags txd`.
