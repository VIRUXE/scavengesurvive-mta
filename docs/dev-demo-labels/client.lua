-- Demo labels, client part (docs/dev-demo-labels.md): run with `clua <player> <this file>`. describe() holds the
-- texts and is the part to rewrite for another subject; draw() is the look.
if potDemoStop then potDemoStop() end
local rows, nextAt = {}, 0
local PAD = 8
local CREAM, INK, SOFT = tocolor(238, 229, 205, 238), tocolor(38, 32, 26, 255), tocolor(92, 78, 62, 255)
local ACCENT = { grey = tocolor(130, 120, 105), blue = tocolor(52, 104, 150), green = tocolor(70, 125, 55), red = tocolor(176, 62, 40), gold = tocolor(196, 140, 30) }
local function describe(r)
    if not r.active then
        return "Empty pot", "grey", "Hold Seeds and press F to plant one. The pot must be on the ground: a carried pot never grows."
    end
    if r.grows == 0 then
        return "Unknown seed: decoration", "gold", "Unknown seeds need no growth, so the plant shows at once. It gives no food: a Knife only clears the pot." .. (r.water == 0 and r.growth <= 1 and " It is dry, so it dies at the next step." or "")
    end
    local need = math.max(0, r.grows - r.growth - r.water)
    if r.growth >= r.grows then
        if r.water == 0 then
            return "Ready, but dry", "red", "Harvest now with a Combat Knife. With no water it loses a step next, drops below full size and cannot be cut until it is watered and grows back."
        end
        return "Ready to harvest", "green", "Fully grown. Hold a Combat Knife and press F: one " .. r.name .. " appears and the pot empties. Water keeps it ripe while it waits."
    end
    if r.water == 0 then
        if r.growth <= 1 then
            return r.growth == 0 and "Just planted, no water" or "Dying of thirst", "red", "The next step finds no water, so the plant dies and the seed is lost. Pour water in before the countdown ends."
        end
        return "Withering", "red", "No water: it loses 1 growth each step instead of gaining 1, and dies at 0. " .. need .. " more water would finish it."
    end
    local tail = need == 0 and "It holds enough water to finish." or ("It still needs " .. need .. " more water to finish.")
    if r.growth == 0 then
        return "Planted and watered", "blue", "Nothing shows until the first step. Each step drinks 1 water and adds 1 growth. " .. tail
    end
    return "Growing", "blue", "The sprout rises with every step. Each one drinks 1 water (0.1 L from a bottle). " .. tail
end
local function draw()
    if isPlayerMapVisible() then return end
    local sw, sh = guiGetScreenSize()
    local cx, cy, cz = getCameraMatrix()
    local list = {}
    for i, r in ipairs(rows) do
        local dist = getDistanceBetweenPoints3D(cx, cy, cz, r.x, r.y, r.z)
        if dist < 18 then
            local x, y = getScreenFromWorldPosition(r.x, r.y, r.z + 0.75, 0.1)
            if x then list[#list + 1] = { i = i, r = r, x = x, y = y, d = dist } end
        end
    end
    if #list == 0 then return end
    local k = sh / 1080
    local pad, ts, bs = PAD * k, 1.1 * k, 1.0 * k
    local th, lh = dxGetFontHeight(ts, "default-bold"), dxGetFontHeight(bs, "default-bold")
    local best, bestD
    for _, e in ipairs(list) do
        local d = math.abs(e.x - sw / 2) + math.abs(e.y - sh / 2) * 0.5
        if not bestD or d < bestD then best, bestD = e, d end
    end
    table.sort(list, function(a, b) return a.d > b.d end)
    for _, e in ipairs(list) do
        local title, accent = describe(e.r)
        local text = e == best and (e.i .. ". " .. title) or tostring(e.i)
        local w, h = dxGetTextWidth(text, bs, "default-bold") + pad * 2, lh + 6 * k
        dxDrawRectangle(e.x - w / 2, e.y - h / 2, w, h, ACCENT[accent])
        dxDrawText(text, e.x - w / 2, e.y - h / 2, e.x + w / 2, e.y + h / 2, tocolor(255, 255, 255), bs, "default-bold", "center", "center")
    end
    local r = best.r
    local title, accent, why = describe(r)
    local left = math.max(0, math.ceil((nextAt - getTickCount()) / 1000))
    local w = 300 * k
    local _, wh = dxGetTextSize(why, w - pad * 2 - 6, bs, bs, "default", true)
    local h = pad * 2 + th + lh * 2 + wh + 8 * k
    local x, y = 20 * k, sh * 0.36
    dxDrawRectangle(x, y, w, h, CREAM)
    dxDrawRectangle(x, y, 4 * k, h, ACCENT[accent])
    dxDrawText(best.i .. ". " .. title, x + pad + 4 * k, y + pad, x + w, y + pad + th, INK, ts, "default-bold", "left", "top", true)
    local state = r.active and string.format("%s, growth %d/%d, water %d\nnext step in %d:%02d", r.name, r.growth, r.grows, r.water, math.floor(left / 60), left % 60) or "nothing planted"
    local ty = y + pad + th
    dxDrawText(state, x + pad + 4 * k, ty, x + w, ty + lh * 2, SOFT, bs, "default-bold", "left", "top", true)
    dxDrawText(why, x + pad + 4 * k, ty + lh * 2 + 4 * k, x + w - pad, y + h, INK, bs, "default", "left", "top", false, true)
end
local function got(list, secs)
    rows, nextAt = list, getTickCount() + secs * 1000
end
addEvent("potDemoSynced", true)
addEventHandler("potDemoSynced", localPlayer, got)
addEventHandler("onClientRender", root, draw)
function potDemoStop()
    removeEventHandler("onClientRender", root, draw)
    removeEventHandler("potDemoSynced", localPlayer, got)
    potDemoStop = nil
end
return "pot demo labels on"
