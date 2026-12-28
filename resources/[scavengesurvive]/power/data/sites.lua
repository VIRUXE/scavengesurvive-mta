-- Buildings wired for a generator: a mains box (prop_models 20307, its lever 20308) fixed where the building's own
-- supply would come in, and the lights a powered box switches on. The building's models stay as they are: the box
-- and lever are objects of their own and the light is the world resource's blackout shader lifting its cap inside
-- `room` (world:setRoomLight), plus a point light under each fitting for peds and vehicles.
--   box      x, y, z, rz of the box's origin (the centre of its back, on the wall), its front (+Y) out from the wall
--   floor    the floor's height under the box (a plugged cord lies there)
--   room    x1, y1, z1, x2, y2, z2: the volume the lights reach
--   roomFade metres beyond the room before the building light dies away (default 4)
--   fittings light positions x, y, z before the 0.6 m drop, with an optional radius per fitting
--   lightRadius default radius in metres (9 if omitted). GTA gives full intensity to half the radius, then
--            fades linearly to zero. Allow for height and overlap at player level. Walls don't block these lights.
--   cordPath x, y on the floor a plugged cord runs through from the Generator's side to the inlet's foot, so it goes
--            round walls instead of through them (in order, the Generator end first)
--   watts    what the lights draw from the generator
-- A jet fuel pump at an airfield (kind = "pump", the vehicles resource's pumps) is a site too: its `pump` is the
-- cabinet's x, y, z (the ground under it) and rz (its front, +Y, faces that way); the box is on the cabinet's back
-- (shared/logic/mains.lua PUMP_BOX), there is no room and nothing lights, and `watts` is the pump's motor.
return {
    {
        -- the car park under the three East LS project blocks (lae2_ground08): 30 x 61 m, two rows of four pillars,
        -- four twin-tube fittings down the middle (ws_fluorescent2). The box is on the east wall beside the ramp
        -- mouth, so the generator stands outside up the ramp and the cord runs down the ramp wall into the inlet.
        id = "eastls_projects",
        name = "East LS project car park",
        box = { 2352.02, -1267.6, 22.95, 90 },
        floor = 21.5,
        interior = 0,
        dimension = 0,
        -- the walls' inner faces (x 2322.38 .. 2352.03, y -1275.48 .. -1214.52) and a margin, so every wall is lit
        room = { 2322.1, -1275.8, 21.2, 2352.3, -1214.2, 24.9 },
        fittings = {
            { 2337.24, -1264.81, 24.4 },
            { 2337.24, -1251.09, 24.4 },
            { 2337.24, -1237.98, 24.4 },
            { 2337.24, -1225.9, 24.4 },
        },
        watts = 464, -- four twin 58 W fluorescent fittings
        -- from the ramp in at the north corner of its mouth, then along the east wall to the box
        cordPath = { { 2351.4, -1269.6 } },
    },
    {
        -- the Fort Carson drive-in's projection booth (drvin_projhut, rebuilt by world as a hut to walk into): one
        -- room with two enamel shade lamps, and the film projector the cinema resource runs off this site. The box
        -- is outside on the door's end wall, north of the door, so the Generator stands in the open by the hut.
        id = "fc_drivein",
        name = "Fort Carson drive-in projection booth",
        box = { 115.622, 1110.516, 13.94, 270 },
        floor = 12.61,
        interior = 0,
        dimension = 0,
        -- the walls' inner faces (x 105.82 .. 115.42, y 1107.22 .. 1111.83), the floor and the ceiling (12.69,
        -- 15.35) and a margin thinner than the 0.2 m walls: the hut stands in the open, and a wider box lit its
        -- outside faces too
        room = { 105.72, 1107.12, 12.62, 115.52, 1111.93, 15.4 },
        lightRadius = 3.0,
        fittings = {
            { 108.217, 1109.216, 15.007 },
            { 112.867, 1109.216, 15.007 },
        },
        watts = 1300, -- two 60 W lamps and the projector: its arc lamp's rectifier and the motor
    },
    {
        -- 17541, inside the street wall just south of the south shutter, facing west. The chains and
        -- wicket are on the middle pier. Workshop (right, inward, up) here is (0, 0.24, 1.45).
        id = "eastbeach_garage",
        name = "East Beach garage",
        box = { 2765.369, -1618.741, 11.372, 90 },
        floor = 9.922,
        interior = 0,
        dimension = 0,
        -- The shutters' backs are at x 2765.490 and the closed wicket's street face at 2765.515.
        room = { 2749.2, -1619.75, 9.912, 2765.497, -1601.23, 16.382 },
        roomFade = 0.01,
        -- At 4.96 m above the slab, 8.1 m keeps two lights in reach across the bays. The front row
        -- fades out about 4.1 m past the shutters at ped height. The building shader stays inside.
        lightRadius = 8.1,
        fittings = {
            { 2762.61, -1616.691, 15.482 },
            { 2762.61, -1610.491, 15.482 },
            { 2758.51, -1616.691, 15.482 },
            { 2758.51, -1610.491, 15.482 },
            { 2754.61, -1616.691, 15.482 },
            { 2754.61, -1610.491, 15.482 },
            { 2750.96, -1616.691, 15.482 },
            { 2750.96, -1610.491, 15.482 },
            { 2762.61, -1606.141, 15.482 },
            -- The north rooms are beyond the ceiling rows. Use the sconce lamp positions and
            -- shorter reach from practicals() in tools/house_shells/east_beach.py on both levels.
            { 2760.93, -1601.941, 12.312, radius = 5.6 },
            { 2756.69, -1601.941, 12.312, radius = 5.6 },
            { 2750.96, -1601.941, 12.312, radius = 5.6 },
            { 2762.21, -1601.941, 15.512, radius = 5.6 },
            { 2757.41, -1601.941, 15.512, radius = 5.6 },
            { 2752.06, -1601.941, 15.512, radius = 5.6 },
        },
        watts = 9 * 2 * 58 + (6 + 3) * 60, -- twin tubes, six sconces and three table lamps
        -- From the apron through the open south bay, then behind the jamb to the inlet.
        cordPath = { { 2766.15, -1616.7 }, { 2764.9, -1616.7 } },
    },
    -- the four airfields' jet fuel pumps, placed with Ariane (2026-12-04): the front faces the apron
    {
        -- SF airport: north-east of the three hose tanks (apfuel2_SFSe), facing the apron to the east
        id = "pump_sf",
        name = "SF airport jet fuel pump",
        kind = "pump",
        pump = { -1140.0, -134.0, 13.15, 270 },
        interior = 0,
        dimension = 0,
        watts = 750,
    },
    {
        -- LS airport: at the front east corner of a south-row hangar (arhang_LAS), facing north onto the taxiway
        id = "pump_ls",
        name = "LS airport jet fuel pump",
        kind = "pump",
        pump = { 1708.5, -2638.5, 12.55, 0 },
        interior = 0,
        dimension = 0,
        watts = 750,
    },
    {
        -- LV airport: at the front east corner of the west north hangar (HANGAR1_08_LVS), facing south onto the apron
        id = "pump_lv",
        name = "LV airport jet fuel pump",
        kind = "pump",
        pump = { 1634.5, 1644.5, 9.82, 180 },
        interior = 0,
        dimension = 0,
        watts = 750,
    },
    {
        -- Verdant Meadows: north apron edge between the fuel yard (by_fuelfence) and helipad (by_helimarkings),
        -- facing the helipad
        id = "pump_vm",
        name = "Verdant Meadows jet fuel pump",
        kind = "pump",
        pump = { 378.0, 2537.0, 15.55, 180 },
        interior = 0,
        dimension = 0,
        watts = 750,
    },
}
