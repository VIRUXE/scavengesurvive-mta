-- luacheck: read_globals guiGridListGetItemText
-- The Items window's Kits and Economy tabs (shell: client/items.lua, `ctx.items`). Kits lists the saved kits, shows
-- one's rows and gives, saves, snapshots or deletes it; Economy counts every item type by place against the loot
-- limit. The server answers staffItemKitsShown / staffItemStatsShown and checks level and duty on every request.
return function(ctx)
    local shell = ctx.items
    if type(shell) ~= "table" or type(shell.addTab) ~= "function" then
        return
    end

    local BH, GAP = 24, 4
    local STATS_LOCK_MS = 1500
    local DESTS = {
        { "Ground (world)", "world" },
        { "My hands", "hands" },
        { "My inventory", "inv" },
        { "My bag", "bag" },
        { "Open container", "open" },
        { "Vehicle trunk", "trunk" },
        { "Glovebox", "glove" },
        { "Container id", "c" },
    }

    local function text(v)
        if v == nil or v == false then
            return ""
        end
        return tostring(v)
    end

    local function trim(s)
        return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    end

    local function width()
        return tonumber(shell.W) or 980, tonumber(shell.H) or 560
    end

    local function level()
        return type(shell.meta) == "table" and tonumber(shell.meta.level) or 0
    end

    local function click(element, fn)
        addEventHandler("onClientGUIClick", element, function(button)
            if button == "left" then
                fn()
            end
        end, false)
    end

    local function combo(x, y, w, h, items, parent)
        local c = guiCreateComboBox(x, y, w, h, items[1], false, parent)
        for _, label in ipairs(items) do
            guiComboBoxAddItem(c, label)
        end
        guiComboBoxSetSelected(c, 0)
        return c
    end

    local function comboIndex(c)
        local i = guiComboBoxGetSelected(c)
        return (i and i >= 0) and i or 0
    end

    local function sortedKeys(t)
        local keys = {}
        for k in pairs(t) do
            keys[#keys + 1] = k
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)
        return keys
    end

    -- Kits -----------------------------------------------------------------------------------------------------

    local kits = { built = false, ui = {}, list = {}, all = {}, pick = nil }

    local function kitRowText(row)
        if type(row) ~= "table" then
            return nil
        end
        local parts = { string.format("%s x %s", text(row.n or 1), text(row.u)) }
        if type(row.hp) == "table" then
            parts[#parts + 1] = "hp " .. text(row.hp.value) .. (row.hp.percent and "%" or "")
        elseif row.hp ~= nil and row.hp ~= false then
            parts[#parts + 1] = "hp " .. text(row.hp)
        end
        if type(row.d) == "table" then
            local keys = sortedKeys(row.d)
            if #keys > 0 then
                local names = {}
                for i, k in ipairs(keys) do
                    names[i] = tostring(k)
                end
                parts[#parts + 1] = table.concat(names, ",")
            end
        elseif row.d ~= nil and row.d ~= false and row.d ~= "" then
            parts[#parts + 1] = text(row.d)
        end
        return table.concat(parts, "  ")
    end

    local function selectedKit()
        local ui = kits.ui
        local sel = guiGridListGetSelectedItem(ui.grid)
        local idx = sel and sel >= 0 and guiGridListGetItemData(ui.grid, sel, 1)
        return type(idx) == "number" and kits.list[idx] or nil
    end

    local function showKit()
        local ui = kits.ui
        local k = selectedKit()
        if not k then
            guiSetText(ui.rows, "Select a kit to see what it holds.")
            return
        end
        local lines = {
            string.format("%s   (level %s, by %s, %s)", text(k.name), text(k.minLevel), text(k.by), text(k.updated)),
            "",
        }
        local items = type(k.items) == "table" and k.items or {}
        for _, row in ipairs(items) do
            local line = kitRowText(row)
            if line then
                lines[#lines + 1] = line
            end
        end
        if #items == 0 then
            lines[#lines + 1] = "(empty)"
        end
        guiSetText(ui.rows, table.concat(lines, "\n"))
        guiMemoSetCaretIndex(ui.rows, 0)
        guiSetText(ui.name, text(k.name))
    end

    local function fillKits()
        local ui = kits.ui
        guiGridListClear(ui.grid)
        kits.list = {}
        for _, k in ipairs(kits.all) do
            if type(k) == "table" and k.name then
                kits.list[#kits.list + 1] = k
                local n = guiGridListAddRow(ui.grid)
                local cells = {
                    text(k.name),
                    tostring(type(k.items) == "table" and #k.items or 0),
                    text(k.minLevel),
                    text(k.by),
                    text(k.updated),
                }
                for col, cell in ipairs(cells) do
                    guiGridListSetItemText(ui.grid, n, col, cell, false, false)
                end
                guiGridListSetItemData(ui.grid, n, 1, #kits.list)
                if kits.pick and kits.pick == k.name then
                    guiGridListSetSelectedItem(ui.grid, n, 1, false)
                end
            end
        end
        showKit()
    end

    local function kitAction(sub, name, payload)
        shell.status("...")
        triggerServerEvent("staffItemKitActionIssued", localPlayer, sub, name, payload or {})
    end

    -- A kit's name from the selection or the name edit.
    local function kitName(preferEdit)
        local ui = kits.ui
        local typed = trim(guiGetText(ui.name))
        local k = selectedKit()
        if preferEdit and typed ~= "" then
            return typed
        end
        return k and k.name or (typed ~= "" and typed or nil)
    end

    local function applyLevel()
        local ui = kits.ui
        local lvl = level()
        local ok = lvl >= 3
        local edit = lvl >= 4
        for _, e in ipairs(ui.all) do
            if isElement(e) then
                guiSetVisible(e, ok)
            end
        end
        guiSetVisible(ui.hint, not ok)
        for _, e in ipairs(ui.editors) do
            guiSetEnabled(e, edit)
        end
    end

    local function kitsBuild(tab)
        local ui = kits.ui
        local W, H = width()
        ui.all, ui.editors = {}, {}
        local function add(e)
            ui.all[#ui.all + 1] = e
            return e
        end
        local function editor(e)
            ui.editors[#ui.editors + 1] = e
            return e
        end
        ui.hint = guiCreateLabel(10, 10, W - 20, 40, "Kits need staff level 3 or higher.", false, tab)
        guiSetVisible(ui.hint, false)
        local lw = 430
        ui.grid = add(guiCreateGridList(6, 6, lw, H - 12, false, tab))
        guiGridListSetSortingEnabled(ui.grid, false)
        for _, col in ipairs({
            { "Name", 0.28 },
            { "Items", 0.1 },
            { "Min lvl", 0.12 },
            { "By", 0.2 },
            { "Updated", 0.26 },
        }) do
            guiGridListAddColumn(ui.grid, col[1], col[2])
        end
        local rx = lw + 14
        local rw = W - rx - 6
        ui.rows = add(guiCreateMemo(rx, 6, rw, 240, "", false, tab))
        guiMemoSetReadOnly(ui.rows, true)

        local y = 254
        add(guiCreateLabel(rx, y + 3, 120, 20, "Give to (blank = me)", false, tab))
        ui.player = add(guiCreateEdit(rx + 130, y, 160, BH, "", false, tab))
        y = y + BH + GAP
        local labels = {}
        for i, d in ipairs(DESTS) do
            labels[i] = d[1]
        end
        add(guiCreateLabel(rx, y + 3, 120, 20, "Destination", false, tab))
        ui.dest = add(combo(rx + 130, y, 150, 200, labels, tab))
        ui.destId = add(guiCreateEdit(rx + 284, y, 60, BH, "", false, tab))
        ui.give = add(guiCreateButton(rx + 350, y, 70, BH, "Give", false, tab))

        y = y + BH + GAP + 14
        add(guiCreateLabel(rx, y + 3, 120, 20, "Kit name", false, tab))
        ui.name = add(editor(guiCreateEdit(rx + 130, y, 200, BH, "", false, tab)))
        y = y + BH + GAP
        add(guiCreateLabel(rx, y + 3, 120, 20, "Items", false, tab))
        ui.line = add(editor(guiCreateEdit(rx + 130, y, rw - 130 - 76, BH, "", false, tab)))
        ui.save = add(editor(guiCreateButton(rx + rw - 70, y, 70, BH, "Save", false, tab)))
        y = y + BH + GAP
        local hint = add(guiCreateLabel(rx + 130, y, rw - 130, 20, 'Like "Wrench x2 + M9Pistol mag=5"', false, tab))
        guiLabelSetColor(hint, 170, 170, 170)
        y = y + 24
        add(guiCreateLabel(rx, y + 3, 120, 20, "Snapshot of player", false, tab))
        ui.snapPlayer = add(editor(guiCreateEdit(rx + 130, y, 160, BH, "", false, tab)))
        ui.snap = add(editor(guiCreateButton(rx + 296, y, 124, BH, "Snapshot", false, tab)))
        y = y + BH + GAP + 6
        ui.delete = add(editor(guiCreateButton(rx, y, 120, BH, "Delete kit", false, tab)))
        guiSetProperty(ui.delete, "NormalTextColour", "FFFF7070")

        click(ui.grid, showKit)
        click(ui.give, function()
            local k = selectedKit()
            if not k then
                return shell.status("Select a kit first.", true)
            end
            local kind = DESTS[comboIndex(ui.dest) + 1][2]
            local dest = { kind = kind }
            if kind == "c" or kind == "trunk" or kind == "glove" then
                dest.id = tonumber(guiGetText(ui.destId)) -- a trunk or glovebox without one: the vehicle nearby
                if kind == "c" and not dest.id then
                    return shell.status("Type the container id.", true)
                end
            end
            local who = trim(guiGetText(ui.player))
            kitAction("give", k.name, { recipient = who ~= "" and who or nil, dest = dest })
        end)
        click(ui.save, function()
            local name, line = kitName(true), trim(guiGetText(ui.line))
            if not name or line == "" then
                return shell.status("Type the kit's name and its items.", true)
            end
            kits.pick = name
            kitAction("save", name, { line = line })
        end)
        click(ui.snap, function()
            local name, who = kitName(true), trim(guiGetText(ui.snapPlayer))
            if not name or who == "" then
                return shell.status("Type the kit's name and the player.", true)
            end
            kits.pick = name
            kitAction("snap", name, { player = who })
        end)
        click(ui.delete, function()
            local k = selectedKit()
            if not k then
                return shell.status("Select a kit first.", true)
            end
            kitAction("del", k.name, {})
        end)
        kits.built = true
        applyLevel()
    end

    addEventHandler("staffItemKitsShown", root, function(list)
        if not kits.built or not shell.visible() or type(list) ~= "table" then
            return
        end
        local keep = selectedKit()
        kits.pick = kits.pick or (keep and keep.name) or nil
        kits.all = list
        fillKits()
        kits.pick = nil
    end)

    shell.addTab(4, "kits", "Kits", {
        build = function(tab)
            kitsBuild(tab)
        end,
        show = function(prefill)
            if not kits.built then
                return
            end
            applyLevel()
            if level() < 3 then
                return
            end
            if type(prefill) == "table" and prefill.name then
                kits.pick = tostring(prefill.name)
            end
            triggerServerEvent("staffItemKitsRequested", localPlayer)
        end,
        -- the shell destroys the window after this and builds the tab again on the next open
        closed = function()
            kits.built, kits.ui, kits.list, kits.all, kits.pick = false, {}, {}, {}, nil
        end,
    })

    -- Economy --------------------------------------------------------------------------------------------------

    local eco = { built = false, ui = {}, rows = {}, meta = {}, lock = nil }
    local COLS = {
        { "Type", 0.1, "uname" },
        { "Name", 0.16, "name" },
        { "World", 0.07, "world", true },
        { "Loot", 0.06, "loot", true },
        { "Inv", 0.06, "inv", true },
        { "Bag", 0.06, "bag", true },
        { "Box", 0.06, "box", true },
        { "Veh", 0.06, "veh", true },
        { "Supply", 0.07, "supply", true },
        { "Carried", 0.07, "carried", true },
        { "Total", 0.07, "total", true },
        { "Limit", 0.07, "limit", true },
        { "24 h", 0.07, "delta", true },
    }

    local function num(v)
        return tonumber(v) or 0
    end

    local function fillEco()
        local ui = eco.ui
        local filter = guiGetText(ui.filter):lower()
        local over = guiCheckBoxGetSelected(ui.over)
        guiGridListSetSortingEnabled(ui.grid, false)
        guiGridListClear(ui.grid)
        local shown, total = 0, 0
        for _, r in ipairs(eco.rows) do
            local name = text(shell.name(r.uname))
            local limit = tonumber(r.limit)
            local overLimit = limit ~= nil and num(r.total) > limit
            local hay = (text(r.uname) .. " " .. name):lower()
            if (filter == "" or hay:find(filter, 1, true)) and (not over or overLimit) then
                shown = shown + 1
                total = total + num(r.total)
                local n = guiGridListAddRow(ui.grid)
                for col, c in ipairs(COLS) do
                    local v = r[c[3]]
                    if c[3] == "name" then
                        v = name
                    end
                    local isNum = c[4] and tonumber(v) ~= nil
                    local cell = (v == nil or v == false) and "" or tostring(v)
                    if c[3] == "delta" and isNum and tonumber(v) > 0 then
                        cell = "+" .. cell
                        isNum = false
                    end
                    guiGridListSetItemText(ui.grid, n, col, cell, false, isNum and true or false)
                    if overLimit then
                        guiGridListSetItemColor(ui.grid, n, col, 255, 100, 100)
                    end
                end
            end
        end
        guiGridListSetSortingEnabled(ui.grid, true)
        local at = text(eco.meta.at)
        guiSetText(
            ui.totals,
            string.format(
                "%d of %d types, %d items%s%s",
                shown,
                #eco.rows,
                total,
                at ~= "" and ("   as of " .. at) or "",
                eco.meta.compare and "   (compared with 24 h ago)" or ""
            )
        )
    end

    local function ecoRequest()
        local ui = eco.ui
        if isTimer(eco.lock) then
            return
        end
        guiSetEnabled(ui.refresh, false)
        eco.lock = setTimer(function()
            if eco.built and isElement(ui.refresh) then
                guiSetEnabled(ui.refresh, true)
            end
        end, STATS_LOCK_MS, 1)
        shell.status("...")
        triggerServerEvent("staffItemStatsRequested", localPlayer, guiCheckBoxGetSelected(ui.compare) and true or false)
    end

    local function ecoBuild(tab)
        local ui = eco.ui
        local W, H = width()
        ui.compare = guiCreateCheckBox(8, 8, 170, 20, "Compare with 24 h ago", false, false, tab)
        ui.refresh = guiCreateButton(182, 6, 80, BH, "Refresh", false, tab)
        guiCreateLabel(274, 10, 40, 20, "Filter", false, tab)
        ui.filter = guiCreateEdit(314, 6, 180, BH, "", false, tab)
        ui.over = guiCreateCheckBox(504, 8, 130, 20, "Over limit only", false, false, tab)
        ui.grid = guiCreateGridList(6, 36, W - 12, H - 66, false, tab)
        guiGridListSetSelectionMode(ui.grid, 0)
        for _, c in ipairs(COLS) do
            guiGridListAddColumn(ui.grid, c[1], c[2])
        end
        ui.totals = guiCreateLabel(8, H - 24, W - 16, 20, "", false, tab)
        click(ui.refresh, ecoRequest)
        addEventHandler("onClientGUIChanged", ui.filter, fillEco, false)
        click(ui.over, fillEco)
        addEventHandler("onClientGUIDoubleClick", ui.grid, function(button)
            if button ~= "left" then
                return
            end
            local sel = guiGridListGetSelectedItem(ui.grid)
            local uname = sel and sel >= 0 and guiGridListGetItemText(ui.grid, sel, 1)
            if uname and uname ~= "" then
                shell.select("inspector", { scope = "t:" .. uname })
            end
        end, false)
        eco.built = true
    end

    addEventHandler("staffItemStatsShown", root, function(rows, meta)
        if not eco.built or not shell.visible() or type(rows) ~= "table" then
            return
        end
        eco.meta = type(meta) == "table" and meta or {}
        eco.rows = {}
        for _, r in ipairs(rows) do
            if type(r) == "table" and r.uname then
                eco.rows[#eco.rows + 1] = r
            end
        end
        fillEco()
        if eco.meta.error then
            shell.status(text(eco.meta.error), true)
        else
            shell.status(#eco.rows .. " item types.")
        end
    end)

    shell.addTab(5, "economy", "Economy", {
        build = function(tab)
            ecoBuild(tab)
        end,
        show = function(prefill)
            if not eco.built then
                return
            end
            if type(prefill) == "table" and prefill.uname then
                guiSetText(eco.ui.filter, tostring(prefill.uname))
            end
            ecoRequest()
        end,
        closed = function()
            if isTimer(eco.lock) then
                killTimer(eco.lock)
            end
            eco.lock = nil
            eco.built, eco.ui, eco.rows, eco.meta = false, {}, {}, {}
        end,
    })
end
