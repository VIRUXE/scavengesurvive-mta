-- The gas seen from within (client/main.lua gives this its ctx): faint puffs close around the camera that stream
-- past on the wind, as thick as the gas is where each one is. The fog, the far clip and the sky of the inside view
-- are main's; this only puts something in the air that moves.
-- The puffs have no state: space is cut into cells that ride the wind, every cell near the camera holds one puff,
-- and what a puff is (its place in the cell, its size, its strength) comes from a hash of the cell. A cell that
-- comes into reach fades in, one that leaves fades out.
-- Returns { draw = function(dt, strength) }: strength is main's eased gas strength around the camera.
return function(ctx)
    local sqrt, sin, floor, min, abs = math.sqrt, math.sin, math.floor, math.min, math.abs

    local CELL, CELL_Z = 20, 14 -- metres: a cell across and up
    local REACH = 60 -- metres: no puff is drawn further than this
    local FADE_OUT = 22 -- metres before REACH over which a puff fades out
    local FADE_IN_FROM, FADE_IN = 2.5, 9 -- metres: where a puff coming at the camera starts to fade, and over how far
    local SIZE_MIN, SIZE_MORE = 6, 12 -- metres
    local ALPHA_MIN, ALPHA_MORE = 0.07, 0.09 -- of full
    local SPEED_MIN = 3 -- metres a second the puffs stream at in the lightest wind
    local SPAN = 3 -- cells either way across; three layers up: 6 * 6 * 3 = 108 puffs at most

    local driftX, driftY = 0, 0 -- how far the wind has carried the cells

    -- 0..1 from a cell and a salt
    local function hash(i, j, k, salt)
        local v = sin(i * 12.9898 + j * 78.233 + k * 37.719 + salt * 4.581) * 43758.5453
        return v - floor(v)
    end

    local function draw(dt, strength)
        local active = ctx.active
        local head = active.lobes[1]
        local wx, wy = ctx.wind()
        local speed = SPEED_MIN
        if head then
            speed = math.max(SPEED_MIN, sqrt(head.vx * head.vx + head.vy * head.vy))
        end
        driftX = driftX + wx * speed * dt / 1000
        driftY = driftY + wy * speed * dt / 1000
        if strength < 0.01 then
            return
        end
        local quad, gasAt, BLOB = ctx.quad, ctx.gasAt, ctx.BLOB
        local camX, camY, camZ = getCameraMatrix()
        local ci, cj, ck = floor((camX - driftX) / CELL), floor((camY - driftY) / CELL), floor(camZ / CELL_Z + 0.5)
        for i = ci - SPAN, ci + SPAN - 1 do
            for j = cj - SPAN, cj + SPAN - 1 do
                for k = ck - 1, ck + 1 do
                    local x = (i + hash(i, j, k, 1)) * CELL + driftX
                    local y = (j + hash(i, j, k, 2)) * CELL + driftY
                    local z = (k - 0.5 + hash(i, j, k, 3)) * CELL_Z
                    local dx, dy, dz = x - camX, y - camY, z - camZ
                    local d = sqrt(dx * dx + dy * dy + dz * dz)
                    if d < REACH and d > FADE_IN_FROM then
                        local fade = min(1, (d - FADE_IN_FROM) / FADE_IN, (REACH - d) / FADE_OUT)
                        fade = fade * min(1, (CELL_Z * 1.5 - abs(dz)) / (CELL_Z * 0.5))
                        local gas = fade > 0 and gasAt(x, y, z) or 0
                        if gas > 0 then
                            local h = hash(i, j, k, 4)
                            local size = SIZE_MIN + SIZE_MORE * h
                            local alpha = 255 * (ALPHA_MIN + ALPHA_MORE * hash(i, j, k, 5)) * sqrt(gas) * fade
                            if alpha >= 1 then
                                quad(
                                    x,
                                    y,
                                    z + size / 2,
                                    x,
                                    y,
                                    z - size / 2,
                                    size,
                                    alpha,
                                    h,
                                    BLOB,
                                    size * 0.3,
                                    5,
                                    floor(h * 977) % 16,
                                    0
                                )
                            end
                        end
                    end
                end
            end
        end
    end

    return { draw = draw }
end
