-- The drive-in's geometry (data/sites.lua): where a projector hut's projector and lens are in the world, the screen
-- face's corners, and how much of a projected picture the daylight leaves. Pure logic, no MTA calls.

local PROJECTOR_MODEL = 20333 -- prop_models: the film projector standing on the hut's plinth
-- points in the hut's model space (drvin_projhut, model 16001, as work/drvin-projhut/scripts build it: the screen
-- is towards -Y)
local PLINTH = { -0.95, -1.4, 0.111 } -- the plinth's top, where the projector's origin stands
local LENS = { -0.95, -2.18, 1.411 } -- the projector's lens, just inside the projection port
local LAMP = { -0.95, -1.0, 2.35 } -- above the lamphouse: its light spills down into the booth
local REACH = 2.0 -- metres from the projector a player works it from

-- the screen face (drvin_screen, model 16000) in the screen's model space: it looks along +Y
local FACE_WIDTH, FACE_HEIGHT = 18.07, 8.52
local FACE_CENTRE = { 0.0, 0.4, 6.0 }

local DAY_WASH = 0.82 -- the share of the picture the sun takes off the screen at noon

-- a point in a placement's model space ({ x, y, z, rz }, turned about Z only) put into the world
local function toWorld(place, v)
    local r = math.rad(place[4] or 0)
    local c, s = math.cos(r), math.sin(r)
    return place[1] + v[1] * c - v[2] * s, place[2] + v[1] * s + v[2] * c, place[3] + v[3]
end

-- the screen face's four corners in the world, round the face: top left, top right, bottom right, bottom left
local function faceCorners(screen)
    local w, h, c = FACE_WIDTH / 2, FACE_HEIGHT / 2, FACE_CENTRE
    local out = {}
    for i, o in ipairs({ { -w, h }, { w, h }, { w, -h }, { -w, -h } }) do
        local x, y, z = toWorld(screen, { c[1] + o[1], c[2], c[3] + o[2] })
        out[i] = { x, y, z }
    end
    return out
end

-- how washed out the picture is (0 .. 1) for GTA's night balance (1 at night, 0 by day)
local function wash(night)
    return DAY_WASH * (1 - math.max(0, math.min(1, night)))
end

-- the sites by id
local function index(sites)
    local byId = {}
    for _, s in ipairs(sites) do
        if s.id then
            byId[s.id] = s
        end
    end
    return byId
end

local function filmByFile(films, file)
    for i, f in ipairs(films) do
        if f.file == file then
            return f, i
        end
    end
    return nil
end

return {
    PROJECTOR_MODEL = PROJECTOR_MODEL,
    PLINTH = PLINTH,
    LENS = LENS,
    LAMP = LAMP,
    REACH = REACH,
    toWorld = toWorld,
    faceCorners = faceCorners,
    wash = wash,
    index = index,
    filmByFile = filmByFile,
}
