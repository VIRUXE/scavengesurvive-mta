# Desert cliff textures

The two PNGs are the reviewed diffuse tiles. The built-in image-generation tool repainted each from the matching native in `des_nw.txd` in a local GTA San Andreas `models/gta3.img`. The two prompts are in `prompts.json`. The original UV layout supplies the large rock features. The finishing pass matched the broad colour to the original, crossfaded a 3.5% overlap on both axes and resampled to the final dimensions. Mean RGB values are within three levels of the originals on every channel.

| Native | Original | Reviewed PNG | TXD bytes |
| --- | --- | --- | ---: |
| des_yelrock | 256 x 128 | 1024 x 512 | 349,752 |
| des_redrockmid | 512 x 256 | 2048 x 1024 | 1,398,332 |

Run `python -m tools.cliff_textures` from the repository root with Pillow's DDS/BC1 encoder. Each TXD contains one opaque DXT1 texture with repeat addressing, trilinear filtering and a full mip chain through 1 x 1. Clients download the two TXDs. The cliff variant of the existing world lighting shader samples the existing neutral dirt detail texture along three world-space planes. This keeps the scale of the fine grain independent of stretched terrain UVs. Clients using the fallback lighting technique still get the diffuse repaints.

## Map coverage

At (-1221.18, 2076.68, 78.46), the player stands on dirt on `nw_bit_20` (11522). Its east-facing view looks into the pale cliff. Neighbours `nw_bit_21` (11523) and `nw_bit_24` (11526) carry the same pale rock. The first two models also use the red rock on other faces. Road, scrub, sand and grass keep their own materials.

GTA Scout's texture catalogue, the stock IDE and IPL files and the materials in the DFFs give the following model IDs. Within each column all full-resolution stock natives are pixel-identical. One import per native per dictionary covers these meshes. The smaller natives in the distant `lod_countn2` dictionary keep their stock images.

| Stock dictionary | Models using des_yelrock | Models using des_redrockmid |
| --- | --- | --- |
| des_nw | 11508, 11511, 11512, 11517, 11518, 11521, 11522, 11523, 11525, 11526, 11530, 11531, 11552 | 11429, 11508, 11512, 11513, 11518, 11522, 11523, 11527, 11528, 11531, 11647 |
| des_nw2 | 11506, 11507, 11509, 11514, 11515, 11516, 11520, 11524 | None |
| des_sw | 11535, 11542, 11553, 11554, 11555, 11557, 11559, 11560 | 11532, 11533, 11554 |
| des_n | None | 16097, 16157, 16162, 16163, 16165, 16166, 16167, 16168, 16169, 16170, 16252, 16253, 16397, 16693, 16694 |
| des_se1 | None | 16109, 16147, 16148, 16149, 16211, 16212, 16262, 16264 |
| des_ne | 16187, 16189, 16257 | 16172, 16173, 16174, 16176, 16177, 16178, 16179, 16255 |
| des2vegas_join | None | 16175 |
| des_cen | None | 16192, 16193, 16195, 16196, 16197, 16200, 16201, 16202, 16206, 16207, 16258 |

## In-game review

With the local client at 14:00 in clear weather, capture before and after restarting `world` with the TXDs installed. The camera positions and look targets below reproduce the views at a 70-degree field of view.

| Face | Camera | Look at |
| --- | --- | --- |
| Reported Tierra Robada cliff, 11522 | -1221.18, 2076.68, 80.0 | -1190.7, 2071.1, 88.2 |
| Tierra Robada red ledge, 16206 (`cen_bit_14`) | -560.0, 1674.4, 58.0 | -535.4, 1695.4, 65.5 |
| Bone County rock and sand, 16187 (`ne_bit_17`) | 648.5, 2058.5, 35.0 | 631.3, 2067.5, 36.0 |
