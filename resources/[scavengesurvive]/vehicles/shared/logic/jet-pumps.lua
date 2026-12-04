-- The airfields' jet fuel pumps (server/jetpumps.lua, client/jetpumps.lua): pure logic, no MTA calls. The pumps are
-- the power resource's sites of kind "pump" (power/data/sites.lua): `pump` is the cabinet's x, y, z (the ground under
-- it) and rz, its mains box on the back is what powers it. A player takes the nozzle off the pump and walks the hose
-- out to an aircraft's fuel cap; the hose pays out up to HOSE_LENGTH from the reel.

local PUMP_MODEL, NOZZLE_MODEL = 20328, 20329 -- prop_models jet_pump, jet_nozzle (tools/make_props.py)
-- pump model space (tools/make_props.py JET_*): where the hose leaves the reel's rollers, where a hung-up nozzle's
-- grip sits and how it is turned there; the nozzle's own model space: where the hose screws on
local HOSE_OUT = { 0.52, 0.215, 0.43 }
local HOLSTER = { 0.34, 0.30, 1.02 }
local HOLSTER_ROT = { -90, 0, 0 }
local NOZZLE_HOSE = { 0.0, -0.13, -0.012 }
-- the nozzle in the right hand (GTA bone 24), as the welder's torch (vehicles client/carmour.lua TORCH_HAND)
local NOZZLE_HAND = { 0.04, 0.02, -0.02, 0, 90, 180 }
local HOSE_LENGTH = 15.0 -- metres of hose on the reel
local REACH = 2.2 -- metres from the pump a player takes or hangs up its nozzle from
local LITRES_PER_TICK, TICK_MS = 2.0, 100 -- 20 L a second while the key is held at the cap
local STOCK_MIN, STOCK_MAX = 1500, 4000 -- litres a pump's tank holds at a server start (not saved, as petrol pumps)

-- a point in a pump's model space turned into the world (the pump only turns about Z)
local function toWorld(pump, v)
    local r = math.rad(pump[4] or 0)
    local c, s = math.cos(r), math.sin(r)
    return pump[1] + v[1] * c - v[2] * s, pump[2] + v[1] * s + v[2] * c, pump[3] + v[3]
end

-- the power sites that are pumps, in their order
local function pumpsOf(sites)
    local out = {}
    for _, s in ipairs(sites or {}) do
        if s.kind == "pump" and type(s.pump) == "table" then
            out[#out + 1] = s
        end
    end
    return out
end

-- the pump site within `reach` of x, y, z in that interior and dimension (its cabinet's foot), or nil
local function pumpAt(pumps, x, y, z, int, dim, reach)
    local best, bestD = nil, reach
    for _, s in ipairs(pumps) do
        if (s.interior or 0) == (int or 0) and (s.dimension or 0) == (dim or 0) then
            local p = s.pump
            local d = math.sqrt((p[1] - x) ^ 2 + (p[2] - y) ^ 2 + (p[3] + 1.0 - z) ^ 2)
            if d <= bestD then
                best, bestD = s, d
            end
        end
    end
    return best
end

-- metres from a pump's hose outlet to x, y, z
local function hoseRun(site, x, y, z)
    local ox, oy, oz = toWorld(site.pump, HOSE_OUT)
    return math.sqrt((ox - x) ^ 2 + (oy - y) ^ 2 + (oz - z) ^ 2)
end

-- litres one tick pours: at most LITRES_PER_TICK, what the tank still takes and what the pump has left
local function pourStep(space, stock)
    return math.max(0, math.min(LITRES_PER_TICK, space, stock))
end

return {
    PUMP_MODEL = PUMP_MODEL,
    NOZZLE_MODEL = NOZZLE_MODEL,
    HOSE_OUT = HOSE_OUT,
    HOLSTER = HOLSTER,
    HOLSTER_ROT = HOLSTER_ROT,
    NOZZLE_HOSE = NOZZLE_HOSE,
    NOZZLE_HAND = NOZZLE_HAND,
    HOSE_LENGTH = HOSE_LENGTH,
    REACH = REACH,
    LITRES_PER_TICK = LITRES_PER_TICK,
    TICK_MS = TICK_MS,
    STOCK_MIN = STOCK_MIN,
    STOCK_MAX = STOCK_MAX,
    toWorld = toWorld,
    pumpsOf = pumpsOf,
    pumpAt = pumpAt,
    hoseRun = hoseRun,
    pourStep = pourStep,
}
