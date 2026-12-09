-- The world's repeater masts: real mast, antenna and radar objects of the game's own map (positions from the IPL
-- placements of the game copy), each repeating any transmission it hears while its power site (power/data/sites.lua)
-- is lit (signal.sources). x, y, z is the placement's origin, close to the antenna's height.
--
-- With every one lit they chain across the map (no two neighbours further apart than signal.MAST_REACH): LS airport -
-- Mulholland - SF airport - Missionary Hill and Downtown SF - Big Ear - Area 69 - LV airport. With none lit a radio
-- carries only its own reach.
--
-- A mast without a mains box of its own hangs on the nearest site that has one: Mulholland on the East LS project
-- car park, Missionary Hill and the Downtown SF roof mast on the SF airport's fuel pump.
return {
    {
        -- the LS airport radar tower (ap_radar1_01, 1682), on the north apron; its site is the airport's fuel pump
        id = "ls_airport",
        site = "pump_ls",
        x = 1663.6,
        y = -2362.7,
        z = 31.7,
        reach = 3500,
    },
    {
        -- the radar mast on the Mulholland ridge above Vinewood (CE_radarmast3, 3763)
        id = "ls_mulholland",
        site = "eastls_projects",
        x = 1045.1,
        y = -716.3,
        z = 151.1,
        reach = 3500,
    },
    {
        -- the SF airport radar tower (ap_radar1_01, 1682, over ap_smallradar1_SFSe)
        id = "sf_airport",
        site = "pump_sf",
        x = -1691.6,
        y = -619.7,
        z = 29.6,
        reach = 3500,
    },
    {
        -- the Missionary Hill transmitter (transmitter_sfs, 10357, with its building transmitbldg_SFS and dishes)
        id = "sf_missionary",
        site = "pump_sf",
        x = -2501.8,
        y = -701.2,
        z = 227.1,
        reach = 3500,
    },
    {
        -- the roof mast on the Downtown SF tower (sf_roofmast, 3876)
        id = "sf_downtown",
        site = "pump_sf",
        x = -1740.3,
        y = 774.3,
        z = 166.5,
        reach = 3500,
    },
    {
        -- the Big Ear dishes in Bone County (radar_bit_05, 16264, the southernmost); the nearest site is the Fort
        -- Carson drive-in, 450 m south-east
        id = "big_ear",
        site = "fc_drivein",
        x = -303.5,
        y = 1281.3,
        z = 37.6,
        reach = 3500,
    },
    {
        -- the radar of Area 69 (a51_radar_scan, 16782); the nearest site is the Verdant Meadows fuel pump, 730 m
        id = "area69",
        site = "pump_vm",
        x = 210.4,
        y = 1822.7,
        z = 7.6,
        reach = 3500,
    },
    {
        -- the LV airport radar tower (ap_radar1_01, 1682, over smallradar02_lvS)
        id = "lv_airport",
        site = "pump_lv",
        x = 1294.9,
        y = 1502.5,
        z = 26.0,
        reach = 3500,
    },
}
