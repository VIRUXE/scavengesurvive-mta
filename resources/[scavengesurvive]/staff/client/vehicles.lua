-- The vehicle manager (/veh alone): upstream's chat-only /vehicle as a CEGUI window. Three tabs. Fleet lists every
-- world vehicle with filters, shows the selected one's state and who used it, and runs every /veh action on the
-- selection (several rows at once where that makes sense). Spawn lists every vehicle type with its options. World has
-- the fleet's counts and the fleet-wide actions. The server sends the fleet (staffVehiclesShown) on opening and every
-- 5 s while the window is open, one vehicle's details on request (staffVehicleInspected), and the answer to each
-- action for the status line (staffVehicleActionAnswered). The server checks level and duty; nothing here is trusted.
return function(ctx)
    local win = nil -- the open window's elements and state
    local rows, meta = {}, {} -- the last fleet snapshot and its { level, duty, cap }
    local marks = {} -- vehicle id -> blip, kept after the window closes
    local typeCache = {}

    local W, H = 1000, 640
    local BW, BH, GAP = 95, 24, 4
    local REFRESH_MS = 5000

    local LOCKS = { [0] = "open", [1] = "locked (ext)", [2] = "locked" }
    local BAY = { [0] = "missing", [1] = "loose", [2] = "tight", [3] = "none" }
    local PART = { [0] = "ok", [1] = "ajar", [2] = "damaged", [3] = "damaged, ajar", [4] = "missing" }
    local TYRE = { [0] = "ok", [1] = "flat", [2] = "off" }
    local SEATS = { "First free seat", "Driver seat", "Seat 1", "Seat 2", "Seat 3" }
    local FLAG_HINT = "Flags: K key, P keypad, A armour, T tow bar, R towing, B flat battery, N no spawn point"

    local STATES = {
        { "Any state" },
        {
            "Occupied",
            function(r)
                return r.occupants > 0
            end,
        },
        {
            "Locked",
            function(r)
                return r.locked ~= 0
            end,
        },
        {
            "Wrecked",
            function(r)
                return r.blown
            end,
        },
        {
            "Sunk",
            function(r)
                return r.sunk
            end,
        },
        {
            "Off its spawn point",
            function(r)
                return r.leftSpawn and r.spawnId
            end,
        },
        {
            "Spawned by staff",
            function(r)
                return not r.spawnId
            end,
        },
        {
            "Never used",
            function(r)
                return not r.touched
            end,
        },
        {
            "Flat battery",
            function(r)
                return r.battery == 0
            end,
        },
        {
            "Out of fuel",
            function(r)
                return r.fuel <= 0
            end,
        },
    }
    local SORTS = { "Nearest first", "By id", "By type", "By health", "By fuel" }
    -- actions that run on every selected row; the rest want exactly one
    local MULTI = {
        delete = true,
        destroy = true,
        respawn = true,
        lock = true,
        unlock = true,
        removekey = true,
        unlockall = true,
        repair = true,
        refuel = true,
        freeze = true,
        battery = true,
        starter = true,
        eject = true,
        flip = true,
        health = true,
        fuel = true,
        colour = true,
    }

    local function vehicleType(uname)
        if typeCache[uname] == nil then
            typeCache[uname] = exports.data:vehicleType(uname) or false
        end
        return typeCache[uname] or nil
    end

    local function typeName(uname)
        local t = vehicleType(uname)
        return t and t.name or uname
    end

    local function status(text, bad)
        if win then
            guiSetText(win.status, text)
            guiLabelSetColor(win.status, bad and 255 or 200, bad and 120 or 255, bad and 120 or 200)
        end
    end

    local function comboText(combo)
        local i = guiComboBoxGetSelected(combo)
        return i and i >= 0 and guiComboBoxGetItemText(combo, i) or nil, i or -1
    end

    local function combo(x, y, w, h, items, parent)
        local c = guiCreateComboBox(x, y, w, h, items[1], false, parent)
        for _, text in ipairs(items) do
            guiComboBoxAddItem(c, text)
        end
        guiComboBoxSetSelected(c, 0)
        return c
    end

    -- Map marks -----------------------------------------------------------------------------------------------

    local function findVehicle(id)
        for _, v in ipairs(getElementsByType("vehicle")) do
            if getElementData(v, "vehicles.id") == id then
                return v
            end
        end
        return nil
    end

    local function unmark(id)
        if isElement(marks[id]) then
            destroyElement(marks[id])
        end
        marks[id] = nil
    end

    local function mark(row)
        unmark(row.id)
        local v = findVehicle(row.id)
        if v then
            marks[row.id] = createBlipAttachedTo(v, 0, 2, 255, 170, 60, 255, 0, 99999)
        else
            marks[row.id] = createBlip(row.x, row.y, row.z, 0, 2, 255, 170, 60, 255, 0, 99999)
        end
    end

    local function markCount()
        local n = 0
        for _ in pairs(marks) do
            n = n + 1
        end
        return n
    end

    -- Fleet tab -----------------------------------------------------------------------------------------------

    local function distanceTo(row)
        if row.dim ~= getElementDimension(localPlayer) then
            return nil
        end
        local x, y, z = getElementPosition(localPlayer)
        return getDistanceBetweenPoints3D(x, y, z, row.x, row.y, row.z)
    end

    local function flags(r)
        local f = (r.key and "K" or "") .. (r.keypad and "P" or "") .. (r.armoured and "A" or "")
        f = f .. (r.towbar and "T" or "") .. (r.trailer and "R" or "") .. (r.battery == 0 and "B" or "")
        return f .. (r.spawnId and "" or "N")
    end

    local function filtered()
        local text = guiGetText(win.filter):lower()
        local category, ci = comboText(win.category)
        local _, si = comboText(win.state)
        local test = STATES[si + 1] and STATES[si + 1][2]
        local out = {}
        for _, r in ipairs(rows) do
            local t = vehicleType(r.uname)
            local hay = table.concat({ "#" .. r.id, typeName(r.uname), r.uname, r.driver or "" }, " "):lower()
            if
                (text == "" or hay:find(text, 1, true))
                and (ci <= 0 or (t and t.category) == category)
                and (not test or test(r))
            then
                r.dist = distanceTo(r)
                out[#out + 1] = r
            end
        end
        local _, sort = comboText(win.sort)
        local key = ({
            [0] = function(r)
                return r.dist or 1e9
            end,
            [1] = function(r)
                return r.id
            end,
            [2] = function(r)
                return typeName(r.uname)
            end,
            [3] = function(r)
                return r.health
            end,
            [4] = function(r)
                return r.fuel
            end,
        })[sort] or function(r)
            return r.id
        end
        table.sort(out, function(a, b)
            local ka, kb = key(a), key(b)
            if ka == kb then
                return a.id < b.id
            end
            return ka < kb
        end)
        return out
    end

    local function selectedIds()
        local seen, ids = {}, {}
        for _, item in ipairs(guiGridListGetSelectedItems(win.grid) or {}) do
            local id = guiGridListGetItemData(win.grid, item.row, 1)
            if id and not seen[id] then
                seen[id] = true
                ids[#ids + 1] = id
            end
        end
        return ids, seen
    end

    local function rowById(id)
        for _, r in ipairs(rows) do
            if r.id == id then
                return r
            end
        end
        return nil
    end

    local function inspect()
        local ids = selectedIds()
        if #ids == 1 then
            triggerServerEvent("staffVehicleInspectRequested", localPlayer, ids[1])
        elseif #ids == 0 then
            guiSetText(win.details, "Select a vehicle to see its state and who used it.\n\n" .. FLAG_HINT)
        else
            guiSetText(win.details, #ids .. " vehicles selected.\n\nActions run on every one of them.")
        end
        guiSetText(win.selection, #ids == 0 and "Nothing selected" or (#ids .. " selected"))
    end

    -- Refills the grid, keeping the selection (or selecting `pick`) and the scroll position.
    local function fillFleet(pick)
        local grid = win.grid
        local _, keep = selectedIds()
        if pick then
            keep = { [pick] = true }
        end
        local scroll = guiGridListGetVerticalScrollPosition(grid)
        guiGridListClear(grid)
        local list = filtered()
        win.shown = list
        for _, r in ipairs(list) do
            local n = guiGridListAddRow(grid)
            guiGridListSetItemText(grid, n, 1, "#" .. r.id, false, false)
            guiGridListSetItemText(grid, n, 2, typeName(r.uname), false, false)
            guiGridListSetItemText(grid, n, 3, string.format("%d", r.health), false, false)
            guiGridListSetItemText(grid, n, 4, string.format("%.1f", r.fuel), false, false)
            guiGridListSetItemText(grid, n, 5, LOCKS[r.locked] or "?", false, false)
            guiGridListSetItemText(grid, n, 6, r.driver or (r.occupants > 0 and "(passengers)" or ""), false, false)
            guiGridListSetItemText(grid, n, 7, r.dist and string.format("%d m", r.dist) or "-", false, false)
            guiGridListSetItemText(grid, n, 8, flags(r), false, false)
            guiGridListSetItemData(grid, n, 1, r.id)
            local c = r.blown and { 150, 150, 150 }
                or (r.sunk and { 110, 170, 255 } or (r.occupants > 0 and { 120, 255, 120 } or nil))
            if c then
                for col = 1, 8 do
                    guiGridListSetItemColor(grid, n, col, c[1], c[2], c[3])
                end
            end
            if keep[r.id] then
                guiGridListSetSelectedItem(grid, n, 1, false)
            end
        end
        if scroll then
            guiGridListSetVerticalScrollPosition(grid, scroll)
        end
        guiSetText(win.count, string.format("%d of %d vehicles", #list, #rows))
        inspect()
    end

    local function damageLine(d)
        local bad = {}
        local function add(name, state, names)
            if state and state ~= 0 then
                bad[#bad + 1] = name .. " " .. (names[state] or tostring(state))
            end
        end
        local dmg = d.damage or {}
        add("bonnet", dmg.hood, PART)
        add("boot", dmg.tailgate, PART)
        for i, name in ipairs({ "front-left door", "front-right door", "rear-left door", "rear-right door" }) do
            add(name, dmg.doors and dmg.doors[i], PART)
        end
        for i, name in ipairs({ "front-left tyre", "rear-left tyre", "front-right tyre", "rear-right tyre" }) do
            add(name, dmg.tires and dmg.tires[i], TYRE)
        end
        local panels, lights = 0, 0
        for _, s in ipairs(dmg.panels or {}) do
            panels = panels + (s ~= 0 and 1 or 0)
        end
        for _, s in ipairs(dmg.lights or {}) do
            lights = lights + (s ~= 0 and 1 or 0)
        end
        if panels > 0 then
            bad[#bad + 1] = panels .. " damaged panels"
        end
        if lights > 0 then
            bad[#bad + 1] = lights .. " broken lights"
        end
        if type(dmg.loose) == "table" and #dmg.loose > 0 then
            bad[#bad + 1] = "loose: " .. table.concat(dmg.loose, ", ")
        end
        return #bad > 0 and table.concat(bad, ", ") or "whole"
    end

    local function showDetails(d)
        local t = vehicleType(d.uname) or {}
        local lines = {
            string.format(
                "%s  #%d  (%s, model %d, %s)",
                typeName(d.uname),
                d.id,
                d.uname,
                t.model or 0,
                t.category or "?"
            ),
            string.format(
                "Health %d / 990%s    Fuel %.1f / %.1f L",
                d.health,
                d.blown and " (wreck)" or "",
                d.fuel,
                t.maxFuel or 0
            ),
            string.format(
                "Lock: %s    Key: %s    Keypad: %s",
                LOCKS[d.locked] or "?",
                d.key and "fitted" or "none",
                d.keypad and "fitted" or "none"
            ),
            string.format(
                "Engine %s%s    Battery: %s (%s)    Starter: %s%s",
                d.engine and "on" or "off",
                d.frozen and ", frozen" or "",
                d.bay and (d.battery and (d.battery .. "%") or "none") or "no bay",
                BAY[d.batteryState] or "?",
                BAY[d.starterState] or "?",
                d.starter and string.format(", %d starts left", d.starter) or ""
            ),
            "Body: " .. damageLine(d),
            string.format(
                "Armour: %s    Tow bar: %s    Towing: %s    Colours: %s",
                d.armoured and "welded on" or "none",
                d.towbar and "fitted" or "none",
                d.trailer and ("#" .. d.trailer) or "nothing",
                d.colors or "?"
            ),
            string.format(
                "Trunk: %s    Glovebox: %s",
                d.containerId and ((d.trunkItems or 0) .. " items") or "none",
                d.gloveboxId and ((d.gloveboxItems or 0) .. " items") or "none"
            ),
            string.format(
                "Spawn point: %s%s%s",
                d.spawnId and ("#" .. d.spawnId) or "none (spawned by staff)",
                d.spawnId and d.leftSpawn and ", left it" or "",
                d.sunk and "    SUNK" or ""
            ),
            string.format(
                "Created %s    Last used %s",
                tostring(d.createdAt or "?"),
                tostring(d.lastUsedAt or "never")
            ),
            string.format(
                "At %.1f, %.1f, %.1f  (%s)%s",
                d.x,
                d.y,
                d.z,
                getZoneName(d.x, d.y, d.z),
                d.driver and ("    Driver: " .. d.driver) or (d.occupants > 0 and "    Passengers only" or "")
            ),
            "",
            "Who used it, newest first:",
        }
        if not d.history or #d.history == 0 then
            lines[#lines + 1] = "  nobody yet"
        end
        for _, e in ipairs(d.history or {}) do
            lines[#lines + 1] = string.format("  %s  %s  %s, seat %d", e.at, e.name, e.action, e.seat or 0)
        end
        guiSetText(win.details, table.concat(lines, "\n"))
        guiMemoSetCaretIndex(win.details, 0)
    end

    local function issue(sub, args)
        local ids = selectedIds()
        if #ids == 0 then
            return status("Select a vehicle first.", true)
        end
        if #ids > 1 and not MULTI[sub] then
            return status("Select one vehicle for that.", true)
        end
        status("...")
        triggerServerEvent("staffVehicleActionIssued", localPlayer, ids, sub, args or {})
    end

    local function refresh()
        triggerServerEvent("staffVehiclesRequested", localPlayer)
    end

    -- World tab -----------------------------------------------------------------------------------------------

    local function fillWorld()
        local n = { occupied = 0, locked = 0, wrecks = 0, sunk = 0, off = 0, staff = 0, unused = 0, flat = 0, dry = 0 }
        local byCategory, alive = {}, 0
        for _, r in ipairs(rows) do
            local t = vehicleType(r.uname)
            local c = t and t.category or "?"
            byCategory[c] = (byCategory[c] or 0) + 1
            alive = alive + ((r.sunk or r.transient) and 0 or 1)
            n.occupied = n.occupied + (r.occupants > 0 and 1 or 0)
            n.locked = n.locked + (r.locked ~= 0 and 1 or 0)
            n.wrecks = n.wrecks + (r.blown and 1 or 0)
            n.sunk = n.sunk + (r.sunk and 1 or 0)
            n.off = n.off + ((r.leftSpawn and r.spawnId) and 1 or 0)
            n.staff = n.staff + (r.spawnId and 0 or 1)
            n.unused = n.unused + (r.touched and 0 or 1)
            n.flat = n.flat + (r.battery == 0 and 1 or 0)
            n.dry = n.dry + (r.fuel <= 0 and 1 or 0)
        end
        local lines = {
            string.format("Vehicles in the world: %d", #rows),
            string.format("Counted against the cap: %d of %s", alive, meta.cap and tostring(meta.cap) or "?"),
            "",
            string.format("Occupied: %d", n.occupied),
            string.format("Locked: %d", n.locked),
            string.format("Never used: %d", n.unused),
            string.format("Off their spawn point: %d", n.off),
            string.format("Spawned by staff: %d", n.staff),
            string.format("Wrecks: %d", n.wrecks),
            string.format("Sunk: %d", n.sunk),
            string.format("Flat battery: %d", n.flat),
            string.format("Out of fuel: %d", n.dry),
            "",
            "By category:",
        }
        local names = {}
        for c in pairs(byCategory) do
            names[#names + 1] = c
        end
        table.sort(names)
        for _, c in ipairs(names) do
            lines[#lines + 1] = string.format("  %s: %d", c, byCategory[c])
        end
        lines[#lines + 1] = ""
        lines[#lines + 1] = string.format("Marked on the map: %d", markCount())
        guiSetText(win.world, table.concat(lines, "\n"))
        guiSetText(win.markAll, markCount() > 0 and "Clear map marks" or "Mark the list on the map")
        guiSetEnabled(win.fill, (meta.level or 0) >= 4)
        guiSetEnabled(win.respawnAll, (meta.level or 0) >= 5)
    end

    -- Spawn tab -----------------------------------------------------------------------------------------------

    local function fillTypes()
        local grid = win.types
        local text = guiGetText(win.typeFilter):lower()
        local category, ci = comboText(win.typeCategory)
        guiGridListClear(grid)
        for _, uname in ipairs(exports.data:vehicleTypes()) do
            local t = vehicleType(uname)
            local hay = t and (t.name .. " " .. uname .. " " .. tostring(t.model)):lower()
            if t and (text == "" or hay:find(text, 1, true)) and (ci <= 0 or t.category == category) then
                local n = guiGridListAddRow(grid)
                guiGridListSetItemText(grid, n, 1, t.name or uname, false, false)
                guiGridListSetItemText(grid, n, 2, uname, false, false)
                guiGridListSetItemText(grid, n, 3, tostring(t.model), false, false)
                guiGridListSetItemText(grid, n, 4, tostring(t.category or ""), false, false)
                guiGridListSetItemText(grid, n, 5, tostring(t.size or ""), false, false)
                guiGridListSetItemText(grid, n, 6, string.format("%.0f L", t.maxFuel or 0), false, false)
                guiGridListSetItemText(grid, n, 7, tostring(t.trunkSize or 0), false, false)
                guiGridListSetItemData(grid, n, 1, uname)
            end
        end
    end

    local function spawnSelected()
        local r = guiGridListGetSelectedItem(win.types)
        local uname = r and r >= 0 and guiGridListGetItemData(win.types, r, 1)
        if not uname then
            return status("Select a vehicle type first.", true)
        end
        local _, count = comboText(win.spawnCount)
        status("...")
        triggerServerEvent("staffVehicleSpawnIssued", localPlayer, uname, {
            fuel = tonumber(guiGetText(win.spawnFuel)) or 100,
            health = tonumber(guiGetText(win.spawnHealth)) or 990,
            colourA = tonumber(guiGetText(win.spawnColourA)) or false,
            colourB = tonumber(guiGetText(win.spawnColourB)) or false,
            locked = guiCheckBoxGetSelected(win.spawnLocked),
            warp = guiCheckBoxGetSelected(win.spawnWarp),
            count = count + 1,
        })
    end

    -- Window --------------------------------------------------------------------------------------------------

    local function destroy()
        if win then
            if isTimer(win.timer) then
                killTimer(win.timer)
            end
            if isTimer(win.soon) then
                killTimer(win.soon)
            end
            destroyElement(win.window)
            win = nil
            ctx.cursor(-1)
            triggerServerEvent("staffVehiclesClosed", localPlayer)
        end
    end

    local function categories()
        local seen, out = {}, { "Any category" }
        for _, uname in ipairs(exports.data:vehicleTypes()) do
            local t = vehicleType(uname)
            if t and t.category and not seen[t.category] then
                seen[t.category] = true
                out[#out + 1] = t.category
            end
        end
        table.sort(out, function(a, b)
            return a ~= "Any category" and (b == "Any category" or a < b) and b ~= "Any category"
        end)
        return out
    end

    local function click(element, fn)
        addEventHandler("onClientGUIClick", element, function(button)
            if button == "left" and win then
                fn()
            end
        end, false)
    end

    local function buildFleet(tab, cats)
        guiCreateLabel(8, 10, 40, 20, "Filter", false, tab)
        win.filter = guiCreateEdit(50, 6, 170, 24, "", false, tab)
        win.category = combo(228, 6, 130, 200, cats, tab)
        local states = {}
        for i, s in ipairs(STATES) do
            states[i] = s[1]
        end
        win.state = combo(364, 6, 160, 240, states, tab)
        win.sort = combo(530, 6, 120, 140, SORTS, tab)
        win.count = guiCreateLabel(660, 10, 200, 20, "", false, tab)
        local refreshBtn = guiCreateButton(878, 6, 94, 24, "Refresh", false, tab)

        local grid = guiCreateGridList(6, 38, 566, 490, false, tab)
        guiGridListSetSortingEnabled(grid, false)
        guiGridListSetSelectionMode(grid, 1)
        for _, col in ipairs({
            { "#", 0.09 },
            { "Type", 0.24 },
            { "HP", 0.08 },
            { "Fuel", 0.09 },
            { "Lock", 0.14 },
            { "Driver", 0.14 },
            { "Dist", 0.09 },
            { "Flags", 0.08 },
        }) do
            guiGridListAddColumn(grid, col[1], col[2])
        end
        win.grid = grid

        win.details = guiCreateMemo(580, 38, 392, 196, "", false, tab)
        guiMemoSetReadOnly(win.details, true)

        local x0, y0 = 580, 242
        local function at(col, row)
            return x0 + col * (BW + GAP), y0 + row * (BH + GAP)
        end
        local function button(col, row, text, fn)
            local x, y = at(col, row)
            local b = guiCreateButton(x, y, BW, BH, text, false, tab)
            click(b, fn)
            return b
        end
        local function act(sub, args)
            return function()
                issue(sub, args)
            end
        end
        local function edit(col, row, text)
            local x, y = at(col, row)
            return guiCreateEdit(x, y, BW, BH, text, false, tab)
        end

        button(0, 0, "Go to", act("goto"))
        button(1, 0, "Bring", act("get"))
        button(2, 0, "Enter", function()
            local _, seat = comboText(win.seat)
            issue("enter", seat > 0 and { seat - 1 } or {})
        end)
        win.seat = combo(x0 + 3 * (BW + GAP), y0, BW, 130, SEATS, tab)

        button(0, 1, "Eject all", act("eject"))
        button(1, 1, "Flip upright", act("flip"))
        button(2, 1, "To spawn point", act("respawn"))
        button(3, 1, "Spectate driver", function()
            local ids = selectedIds()
            local r = #ids == 1 and rowById(ids[1])
            if not r or not r.driver then
                return status("Select one vehicle that has a driver.", true)
            end
            triggerServerEvent("staffCommandIssued", localPlayer, "spec", r.driver)
            destroy()
        end)

        button(0, 2, "Lock", act("lock"))
        button(1, 2, "Unlock", act("unlock"))
        button(2, 2, "Remove key", act("removekey"))
        button(3, 2, "Remove locks", act("unlockall"))

        button(0, 3, "Engine on/off", act("engine"))
        button(1, 3, "Freeze/release", act("freeze"))
        button(2, 3, "Repair fully", act("repair"))
        button(3, 3, "Fill tank", act("refuel"))

        button(0, 4, "Charge battery", act("battery", { "charge" }))
        button(1, 4, "Flatten battery", act("battery", { "flat" }))
        button(2, 4, "New starter", act("starter"))
        button(3, 4, "Mark on map", function()
            local ids = selectedIds()
            if #ids == 0 then
                return status("Select a vehicle first.", true)
            end
            local on = 0
            for _, id in ipairs(ids) do
                if marks[id] then
                    unmark(id)
                else
                    mark(rowById(id))
                    on = on + 1
                end
            end
            status(on > 0 and (on .. " marked on the map (F11).") or "Map marks removed.")
            fillWorld()
        end)

        local health = edit(0, 5, "990")
        button(1, 5, "Set health", function()
            issue("health", { guiGetText(health) })
        end)
        local fuel = edit(2, 5, "20")
        button(3, 5, "Set fuel (L)", function()
            issue("fuel", { guiGetText(fuel) })
        end)

        local colourA, colourB = edit(0, 6, "0"), edit(1, 6, "1")
        button(2, 6, "Paint (0-255)", function()
            issue("colour", { guiGetText(colourA), guiGetText(colourB) })
        end)
        button(3, 6, "History", act("history"))

        button(0, 7, "Open trunk", function()
            issue("trunk")
            destroy()
        end)
        button(1, 7, "Open glovebox", function()
            issue("glovebox")
            destroy()
        end)
        local fire = button(2, 7, "Set on fire", act("destroy"))
        local delete = button(3, 7, "Delete", act("delete"))
        guiSetProperty(fire, "NormalTextColour", "FFFF7070")
        guiSetProperty(delete, "NormalTextColour", "FFFF7070")

        win.selection = guiCreateLabel(x0, y0 + 8 * (BH + GAP) + 4, 392, 18, "", false, tab)
        local hint = guiCreateLabel(x0, y0 + 8 * (BH + GAP) + 24, 392, 36, FLAG_HINT, false, tab)
        guiLabelSetColor(hint, 170, 170, 170)
        guiLabelSetHorizontalAlign(hint, "left", true)

        local function refill()
            fillFleet()
        end
        addEventHandler("onClientGUIChanged", win.filter, refill, false)
        addEventHandler("onClientGUIComboBoxAccepted", win.category, refill, false)
        addEventHandler("onClientGUIComboBoxAccepted", win.state, refill, false)
        addEventHandler("onClientGUIComboBoxAccepted", win.sort, refill, false)
        click(grid, inspect)
        addEventHandler("onClientGUIDoubleClick", grid, act("goto"), false)
        click(refreshBtn, refresh)
    end

    local function buildSpawn(tab, cats)
        guiCreateLabel(8, 10, 40, 20, "Filter", false, tab)
        win.typeFilter = guiCreateEdit(50, 6, 200, 24, "", false, tab)
        win.typeCategory = combo(258, 6, 140, 200, cats, tab)
        local grid = guiCreateGridList(6, 38, 640, 490, false, tab)
        guiGridListSetSortingEnabled(grid, false)
        for _, col in ipairs({
            { "Name", 0.27 },
            { "Type name", 0.22 },
            { "Model", 0.08 },
            { "Category", 0.13 },
            { "Size", 0.09 },
            { "Tank", 0.08 },
            { "Trunk", 0.08 },
        }) do
            guiGridListAddColumn(grid, col[1], col[2])
        end
        win.types = grid

        local x, lw = 660, 110
        local function field(y, text, value, w)
            guiCreateLabel(x, y + 4, lw, 20, text, false, tab)
            return guiCreateEdit(x + lw, y, w or 80, 24, value, false, tab)
        end
        win.spawnFuel = field(40, "Fuel (% of tank)", "100")
        win.spawnHealth = field(70, "Health (250-990)", "990")
        win.spawnColourA = field(100, "Colours (0-255)", "", 60)
        win.spawnColourB = guiCreateEdit(x + lw + 66, 100, 60, 24, "", false, tab)
        guiCreateLabel(x, 134, lw, 20, "How many", false, tab)
        win.spawnCount = combo(x + lw, 130, 80, 130, { "1", "2", "3", "4", "5" }, tab)
        win.spawnLocked = guiCreateCheckBox(x, 166, 300, 20, "Locked", false, false, tab)
        win.spawnWarp = guiCreateCheckBox(x, 190, 300, 20, "Put me in the driver seat", false, false, tab)
        local spawnBtn = guiCreateButton(x, 224, 300, 34, "Spawn", false, tab)
        local text = "Spawns 5 m in front of you, several in a row to the right. Empty colours keep the model's own."
            .. " Not in interiors. A spawned vehicle has no spawn point: it never respawns and the abandoned-vehicle"
            .. " cleanup retires it once nobody uses it."
        local hint = guiCreateLabel(x, 268, 310, 110, text, false, tab)
        guiLabelSetColor(hint, 170, 170, 170)
        guiLabelSetHorizontalAlign(hint, "left", true)

        addEventHandler("onClientGUIChanged", win.typeFilter, fillTypes, false)
        addEventHandler("onClientGUIComboBoxAccepted", win.typeCategory, fillTypes, false)
        addEventHandler("onClientGUIDoubleClick", grid, spawnSelected, false)
        click(spawnBtn, spawnSelected)
    end

    local function buildWorld(tab)
        win.world = guiCreateMemo(6, 10, 566, 518, "", false, tab)
        guiMemoSetReadOnly(win.world, true)
        local x, y, w = 580, 10, 300
        local function fleet(text, sub)
            local b = guiCreateButton(x, y, w, 30, text, false, tab)
            y = y + 36
            click(b, function()
                status("...")
                triggerServerEvent("staffFleetActionIssued", localPlayer, sub)
            end)
            return b
        end
        win.markAll = guiCreateButton(x, y, w, 30, "Mark the list on the map", false, tab)
        y = y + 36
        click(win.markAll, function()
            if markCount() > 0 then
                for id in pairs(marks) do
                    unmark(id)
                end
                status("Map marks removed.")
            else
                for _, r in ipairs(win.shown or {}) do
                    mark(r)
                end
                status(markCount() .. " vehicles of the Fleet list marked on the map (F11).")
            end
            fillWorld()
        end)
        win.fill = fleet("Fill to cap (Lead)", "fill")
        fleet("Delete all wrecks", "wrecks")
        fleet("Delete all sunk vehicles", "sunk")
        win.respawnAll = fleet("Respawn whole fleet (Developer)", "respawnall")
        guiSetProperty(win.respawnAll, "NormalTextColour", "FFFF7070")
        local text = "Fill to cap spawns vehicles on free spawn points until the fleet reaches its cap. Wrecks and sunk"
            .. " vehicles go with whatever is in them; occupied ones are left. Respawning the fleet deletes every"
            .. " vehicle and its cargo and rolls every spawn point again."
        local hint = guiCreateLabel(x, y + 6, 380, 100, text, false, tab)
        guiLabelSetColor(hint, 170, 170, 170)
        guiLabelSetHorizontalAlign(hint, "left", true)
    end

    local function open()
        ctx.cursor(1)
        local sw, sh = guiGetScreenSize()
        local window = guiCreateWindow((sw - W) / 2, (sh - H) / 2, W, H, "Vehicles", false)
        guiWindowSetSizable(window, false)
        win = { window = window }
        local tabs = guiCreateTabPanel(10, 25, W - 20, H - 75, false, window)
        local cats = categories()
        buildFleet(guiCreateTab("Fleet", tabs), cats)
        buildSpawn(guiCreateTab("Spawn", tabs), cats)
        buildWorld(guiCreateTab("World", tabs))
        win.status = guiCreateLabel(12, H - 38, W - 150, 20, "", false, window)
        local close = guiCreateButton(W - 130, H - 42, 118, 28, "Close (Escape)", false, window)
        click(close, destroy)
        fillTypes()
        win.timer = setTimer(refresh, REFRESH_MS, 0)
        guiBringToFront(win.filter)
    end

    addEventHandler("staffVehiclesShown", root, function(list, info)
        if type(list) ~= "table" or type(info) ~= "table" then
            return
        end
        if not win then
            if not info.open then
                return
            end
            open()
        end
        rows, meta = list, info
        -- a vehicle that is gone takes its map mark with it
        local alive = {}
        for _, r in ipairs(rows) do
            alive[r.id] = true
        end
        for id in pairs(marks) do
            if not alive[id] then
                unmark(id)
            end
        end
        fillFleet(info.open and info.pick or nil)
        fillWorld()
        if info.open then
            if info.duty then
                status(string.format("%d vehicles. Double-click a row to go to it.", #rows))
            else
                status("You are off duty: anything that changes a vehicle is refused until /duty.", true)
            end
        end
    end)

    addEventHandler("staffVehicleInspected", root, function(id, d)
        if not win or type(d) ~= "table" then
            return
        end
        local ids = selectedIds()
        if #ids == 1 and ids[1] == id then
            showDetails(d)
        end
    end)

    -- the answer to an action, then the fleet again shortly after (the action may still be settling)
    addEventHandler("staffVehicleActionAnswered", root, function(text)
        if not win then
            return
        end
        status(tostring(text))
        if not isTimer(win.soon) then
            win.soon = setTimer(refresh, 400, 1)
        end
    end)

    return {
        escape = function()
            if win then
                destroy()
                return true
            end
            return false
        end,
        isOpen = function()
            return win ~= nil
        end,
    }
end
