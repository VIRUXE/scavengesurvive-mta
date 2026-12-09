-- Every drvin_screen (model 16000) in the world: the stock Fort Carson drive-in (countn2_stream3.ipl) and the ones
-- the maps place (maps/data/KAIJA.lua, LV.lua). The film is drawn on the model's texture, so every copy shows it.
-- A screen shows a film only where a projector hut (drvin_projhut, model 16001) throws one at it: such a site has an
-- id, the hut's placement and the mains site (power data/sites.lua) the projector runs off. A screen without a hut
-- stays blank.
-- The sound comes from the screen's speaker poles (drv_in_spkrs, model 3221, the stock lot's 17 from the same IPL;
-- the box sits about a metre above the placement), or from the screen itself where it has none.
--   pos      the screen's placement, x, y, z and rz (its face looks along +Y of it)
--   speakers { x, y, z } of each pole's box
--   id       the site's name (a screen with a projector)
--   hut      the projector hut's placement, x, y, z, rz (its projection port looks along -Y of it)
--   power    the mains site the projector and the booth's lights run off
return {
    {
        id = "fc_drivein",
        power = "fc_drivein",
        hut = { 110.617, 1109.516, 12.727, 0 },
        pos = { 110.81, 1023.99, 12.65, 0 },
        speakers = {
            { 91.38, 1085.67, 13.66 },
            { 105.38, 1085.67, 13.66 },
            { 112.38, 1085.67, 13.66 },
            { 100.14, 1076.79, 13.66 },
            { 107.14, 1076.79, 13.66 },
            { 121.14, 1076.79, 13.66 },
            { 128.14, 1076.79, 13.66 },
            { 94.97, 1067.2, 13.66 },
            { 108.97, 1067.2, 13.66 },
            { 115.97, 1067.2, 13.66 },
            { 122.97, 1067.2, 13.66 },
            { 96.88, 1057.22, 13.66 },
            { 110.88, 1057.22, 13.66 },
            { 124.88, 1057.22, 13.66 },
            { 98.65, 1047.66, 13.66 },
            { 112.65, 1047.66, 13.66 },
            { 119.65, 1047.66, 13.66 },
        },
    },
    { pos = { -1642.4, -484.9, 10.9, 136 } },
    { pos = { -1600.0, -527.3, 10.8, 136 } },
    { pos = { 1090.5, 2293.9, 3.1, 90 } },
}
