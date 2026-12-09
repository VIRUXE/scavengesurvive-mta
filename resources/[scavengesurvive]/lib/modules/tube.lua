-- A cable or hose drawn as a shaded tube (client only): the triangle list round a centre line, for
-- dxDrawMaterialPrimitive3D / dxDrawPrimitive3D. GTA's own ropes are only lines (CRope::Render) and MTA lights nothing
-- it draws, so the faces are shaded here: each face by how much it turns up to `light`, `ambient` of it on the faces
-- turned away, all of it times `shade` (1 by day or in a lit room, less in the dark). Used by the Extension Cord
-- (items client/power.lua) and the jet fuel pumps' hose (vehicles client/jetpumps.lua).
--   local tube = loadstring(exports.lib:getModule("tube"), "=lib/tube.lua")()
--   local verts = tube.build(points, { radius = 0.007, sides = 6, rgb = { 225, 200, 20 }, shade = 1, textured = true })

local function norm(x, y, z)
    local l = math.sqrt(x * x + y * y + z * z)
    if l < 1e-6 then
        return 0, 0, 1
    end
    return x / l, y / l, z / l
end

-- pts: { { x, y, z }, ... }; o: radius, sides, rgb (untextured colour), light ({ x, y, z }, default from above),
-- ambient (0..1), shade (0..1), textured (vertices carry u, v), vStep (metres of tube per texture repeat).
-- Vertices are { x, y, z, colour, u, v } textured or { x, y, z, colour }.
local function build(pts, o)
    local radius, sides = o.radius or 0.01, o.sides or 6
    local rgb, ambient, shade = o.rgb or { 200, 200, 200 }, o.ambient or 0.45, o.shade or 1
    local light = o.light or { 0.3, 0.2, 0.93 }
    local textured, vStep = o.textured, o.vStep or 0.1
    local lx, ly, lz = norm(light[1], light[2], light[3])
    local verts = {}
    local along = 0
    for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        local dx, dy, dz = norm(b[1] - a[1], b[2] - a[2], b[3] - a[3])
        -- a frame round the segment: u across it (level where it can be), v = d x u
        local ux, uy, uz = norm(-dy, dx, 0)
        if math.abs(dz) > 0.99 then
            ux, uy, uz = 1, 0, 0
        end
        local vx, vy, vz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
        local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 + (b[3] - a[3]) ^ 2)
        local v0, v1 = along / vStep, (along + len) / vStep
        along = along + len
        for k = 0, sides - 1 do
            local a0, a1 = 2 * math.pi * k / sides, 2 * math.pi * (k + 1) / sides
            local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
            local n0x, n0y, n0z = ux * c0 + vx * s0, uy * c0 + vy * s0, uz * c0 + vz * s0
            local n1x, n1y, n1z = ux * c1 + vx * s1, uy * c1 + vy * s1, uz * c1 + vz * s1
            local mx, my, mz = norm(n0x + n1x, n0y + n1y, n0z + n1z)
            local lit = (ambient + (1 - ambient) * math.max(0, mx * lx + my * ly + mz * lz)) * shade
            local col = textured and tocolor(255 * lit, 255 * lit, 255 * lit, 255)
                or tocolor(rgb[1] * lit, rgb[2] * lit, rgb[3] * lit, 255)
            local function corner(p, nx, ny, nz, u, v)
                local x, y, z = p[1] + nx * radius, p[2] + ny * radius, p[3] + nz * radius
                if textured then
                    return { x, y, z, col, u, v }
                end
                return { x, y, z, col }
            end
            local u0, u1 = k / sides, (k + 1) / sides
            local p00 = corner(a, n0x, n0y, n0z, u0, v0)
            local p01 = corner(a, n1x, n1y, n1z, u1, v0)
            local p10 = corner(b, n0x, n0y, n0z, u0, v1)
            local p11 = corner(b, n1x, n1y, n1z, u1, v1)
            verts[#verts + 1] = p00
            verts[#verts + 1] = p10
            verts[#verts + 1] = p11
            verts[#verts + 1] = p00
            verts[#verts + 1] = p11
            verts[#verts + 1] = p01
        end
    end
    return verts
end

-- GTA's day/night balance for building colours (world/client/blackout.lua nightBalance): 1 at night, 0 by day
local function night()
    local h, m = getTime()
    local t = h * 60 + m
    if t < 360 or t >= 1260 then
        return 1
    elseif t < 420 then
        return (420 - t) / 60
    elseif t < 1200 then
        return 0
    end
    return (t - 1200) / 60
end

return { build = build, night = night }
