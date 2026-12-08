-- luacheck: read_globals guiCreateStaticImage setClipboard
-- The Items window's Inspector and History tabs (shell: client/items.lua, `ctx.items`). Inspector looks items up by id,
-- player, container, vehicle, type or "near", lists them in a grid, shows one item's details and runs the edit
-- actions on the selection; History shows an item's, character's or container's timeline. The server answers
-- staffItemScopeShown / staffItemInspected / staffItemHistoryShown and checks level and duty on every request; nothing
-- here is trusted.
return function(ctx)
    local shell = ctx.items
    if type(shell) ~= "table" or type(shell.addTab) ~= "function" then
        return
    end

    local BH, GAP = 24, 4
    local MAX_FIELDS = 3 -- the most contents fields a type has (a calibre weapon: ammo, magazine, reserve)
    local KEY_MAX = 64 -- the server cuts a lookup text to this
    local MAX_IDS = 60
    local MOVES = { "My feet", "My hands", "My inventory", "Container id", "Player's inventory" }
    local MOVE_TO = { "feet", "hands", "inv", "c", "player" }
    local HINT = "Type an item id, a player name, c:ID (container), v:ID (vehicle), t:Type or near, then Go."
    local GREY = { 170, 170, 170 }

    local function text(v)
        if v == nil or v == false then
            return ""
        end
        return tostring(v)
    end

    local function trim(s)
        return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")):sub(1, KEY_MAX)
    end

    local function width()
        return tonumber(shell.W) or 980, tonumber(shell.H) or 560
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

    local function grey(label)
        guiLabelSetColor(label, GREY[1], GREY[2], GREY[3])
    end

    -- Inspector -----------------------------------------------------------------------------------------------

    local ins = {
        built = false,
        active = false,
        ui = {},
        rows = {},
        text = nil, -- the lookup last requested
        stack = {}, -- earlier lookups, for Back
        scope = nil,
        meta = nil,
        pick = nil, -- an item id to select when the rows arrive
        formFor = nil, -- the item id the contents fields were filled for
        form = { controls = {}, fields = {}, widgets = {} },
        modal = nil,
        icon = nil,
        shownId = nil,
    }

    local function modalOpen()
        return ins.modal ~= nil and isElement(ins.modal.window)
    end

    local function closeModal()
        if ins.modal then
            if isElement(ins.modal.window) then
                destroyElement(ins.modal.window)
            end
            ins.modal = nil
        end
    end

    local function selectedIds()
        local ui = ins.ui
        local seen, ids = {}, {}
        if not ui.grid then
            return ids, seen
        end
        for _, item in ipairs(guiGridListGetSelectedItems(ui.grid) or {}) do
            local idx = guiGridListGetItemData(ui.grid, item.row, 1)
            local r = type(idx) == "number" and ins.rows[idx] or nil
            if r and not seen[r.id] then
                seen[r.id] = true
                ids[#ids + 1] = r.id
            end
        end
        return ids, seen
    end

    local function rowById(id)
        for _, r in ipairs(ins.rows) do
            if r.id == id then
                return r
            end
        end
        return nil
    end

    local function request(lookup)
        ins.text = lookup
        triggerServerEvent("staffItemScopeRequested", localPlayer, lookup)
    end

    local function lookup(lookupText, push)
        local t = trim(lookupText)
        if t == "" then
            return shell.status(HINT, true)
        end
        if push and ins.text and ins.text ~= t then
            ins.stack[#ins.stack + 1] = ins.text
            if #ins.stack > 20 then
                table.remove(ins.stack, 1)
            end
        end
        guiSetText(ins.ui.lookup, t)
        shell.status("...")
        request(t)
    end

    local function updateEnabled()
        local ui = ins.ui
        if not ui.grid then
            return
        end
        local can = shell.canEdit() and true or false
        local ids = selectedIds()
        local one = #ids == 1
        local any = #ids > 0
        local row = one and rowById(ids[1]) or nil
        local level = type(shell.meta) == "table" and tonumber(shell.meta.level) or 0
        guiSetEnabled(ui.hp, can and any)
        guiSetEnabled(ui.setHp, can and any)
        guiSetEnabled(ui.apply, can and one and #ins.form.fields > 0)
        guiSetEnabled(ui.raw, can and one and level >= 5)
        guiSetVisible(ui.raw, level >= 5)
        guiSetEnabled(ui.moveTo, can and any)
        guiSetEnabled(ui.moveArg, can and any)
        guiSetEnabled(ui.move, can and any)
        guiSetEnabled(ui.delete, can and any)
        guiSetEnabled(ui.withContents, can and any)
        guiSetEnabled(ui.goBtn, can and one)
        guiSetEnabled(ui.open, can and one and row ~= nil and (row.own ~= nil or row.containerId ~= nil))
        guiSetEnabled(ui.history, one)
        guiSetEnabled(ui.back, #ins.stack > 0)
        guiSetText(ui.selection, #ids == 0 and "Nothing selected" or (#ids .. " selected"))
    end

    local function clearForm()
        local form = ins.form
        for _, e in ipairs(form.widgets) do
            if isElement(e) then
                destroyElement(e)
            end
        end
        form.controls, form.fields, form.widgets = {}, {}, {}
        ins.formFor = nil
    end

    -- Builds the contents fields for the detail's type and fills them from detail.values.
    local function buildForm(d)
        clearForm()
        ins.formFor = d.id
        local def = shell.def(d.uname)
        if not def or type(d.values) ~= "table" then
            return
        end
        local fields = shell.logic.contents.fields(def, shell.contentsCtx(def))
        local ui, form = ins.ui, ins.form
        for i = 1, math.min(#fields, MAX_FIELDS) do
            local f = fields[i]
            local y = ui.fieldY + (i - 1) * (BH + GAP)
            form.fields[i] = f
            form.widgets[#form.widgets + 1] = guiCreateLabel(ui.rx, y + 3, 92, 20, text(f.label), false, ui.tab)
            local value = d.values[f.key]
            if f.kind == "choice" and type(f.choices) == "table" then
                local c = guiCreateComboBox(ui.rx + 96, y, 170, 24 + 20 * math.min(#f.choices, 5), "", false, ui.tab)
                local at = 0
                for k, choice in ipairs(f.choices) do
                    guiComboBoxAddItem(c, tostring(choice))
                    if tostring(choice) == tostring(value) then
                        at = k - 1
                    end
                end
                guiComboBoxSetSelected(c, at)
                form.controls[f.key] = c
                form.widgets[#form.widgets + 1] = c
            else
                local e = guiCreateEdit(ui.rx + 96, y, 90, BH, text(value), false, ui.tab)
                form.controls[f.key] = e
                form.widgets[#form.widgets + 1] = e
                local range = guiCreateLabel(
                    ui.rx + 192,
                    y + 3,
                    120,
                    20,
                    string.format("%g to %g", tonumber(f.min) or 0, tonumber(f.max) or 0),
                    false,
                    ui.tab
                )
                grey(range)
                form.widgets[#form.widgets + 1] = range
            end
        end
        updateEnabled()
    end

    local function fieldValues()
        local values = {}
        for _, f in ipairs(ins.form.fields) do
            local c = ins.form.controls[f.key]
            if f.kind == "choice" then
                local i = guiComboBoxGetSelected(c)
                values[f.key] = (i and i >= 0) and guiComboBoxGetItemText(c, i) or nil
            else
                values[f.key] = tonumber(guiGetText(c)) or guiGetText(c)
            end
        end
        return values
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

    local function detailLines(d)
        local lines = {
            string.format("%s  #%s  (%s)", text(shell.name(d.uname)), text(d.id), text(d.uname)),
            string.format("HP %s / %s    Kind: %s", text(d.hp), text(d.maxHp), text(d.kind)),
            string.format(
                "Where: %s    Slot: %s    Container: %s",
                text(d.where),
                d.slot and text(d.slot) or "-",
                d.containerId and ("#" .. text(d.containerId)) or "-"
            ),
        }
        if type(d.chain) == "table" and #d.chain > 0 then
            lines[#lines + 1] = "Chain:"
            for _, c in ipairs(d.chain) do
                lines[#lines + 1] = "  " .. text(c)
            end
        end
        if type(d.holder) == "table" then
            lines[#lines + 1] = string.format(
                "Holder: %s (character %s, %s)",
                text(d.holder.name),
                text(d.holder.charId),
                d.holder.online and "online" or "offline"
            )
        end
        if type(d.pos) == "table" then
            lines[#lines + 1] = string.format(
                "At %.1f, %.1f, %.1f  int %s dim %s",
                tonumber(d.pos.x) or 0,
                tonumber(d.pos.y) or 0,
                tonumber(d.pos.z) or 0,
                text(d.pos.interior),
                text(d.pos.dimension)
            )
        end
        if type(d.own) == "table" then
            lines[#lines + 1] = string.format(
                "Own container #%s: %s of %s used, %s items",
                text(d.own.containerId),
                text(d.own.used),
                text(d.own.size),
                text(d.own.count)
            )
        end
        lines[#lines + 1] = string.format("Created %s    Updated %s", text(d.created), text(d.updated))
        lines[#lines + 1] = "Live: " .. (d.live and "yes (in the game now)" or "no (database only)")
        if type(d.loot) == "table" then
            lines[#lines + 1] = string.format("Loot: spawn #%s, zone %s", text(d.loot.spawnId), text(d.loot.zone))
        end
        if d.despawn then
            lines[#lines + 1] = "Despawns: " .. text(d.despawn)
        end
        if d.restricted then
            lines[#lines + 1] = "Restricted type (loot limit): level 4 to create"
        end
        if type(d.data) == "table" then
            lines[#lines + 1] = ""
            lines[#lines + 1] = "Data:"
            local keys = sortedKeys(d.data)
            if #keys == 0 then
                lines[#lines + 1] = "  (empty)"
            end
            for _, k in ipairs(keys) do
                local v = d.data[k]
                lines[#lines + 1] =
                    string.format("  %s: %s", tostring(k), type(v) == "table" and toJSON(v, true) or text(v))
            end
        end
        return lines
    end

    -- The 5 s refresh sends the same item again: only what changed is written, so the memo keeps its scroll
    -- position and a half-typed hp is not replaced.
    local function showDetail(d)
        local ui = ins.ui
        local fresh = ins.shownId ~= d.id
        local body = table.concat(detailLines(d), "\n")
        if fresh or ins.shownText ~= body then
            guiSetText(ui.details, body)
            guiMemoSetCaretIndex(ui.details, 0)
            ins.shownText = body
        end
        if fresh then
            if isElement(ins.icon) then
                destroyElement(ins.icon)
            end
            ins.icon = nil
            local path = shell.icon(d.uname)
            if path then
                ins.icon = guiCreateStaticImage(ui.rx + ui.rw - 66, 38, 64, 64, path, false, ui.tab)
            end
        end
        if fresh or ins.shownHp ~= d.hp then
            guiSetText(ui.hp, text(d.hp))
            ins.shownHp = d.hp
        end
        if ins.formFor ~= d.id then
            buildForm(d)
        end
        ins.shownId = d.id
    end

    local function inspect()
        local ui = ins.ui
        local ids = selectedIds()
        if #ids == 1 then
            triggerServerEvent("staffItemInspectRequested", localPlayer, ids[1])
        else
            if isElement(ins.icon) then
                destroyElement(ins.icon)
            end
            ins.icon, ins.shownId, ins.shownText, ins.shownHp, ins.detail = nil, nil, nil, nil, nil
            clearForm()
            guiSetText(
                ui.details,
                #ids == 0 and "Select an item to see its details."
                    or (#ids .. " items selected.\n\nHp, Move and Delete run on every one.")
            )
        end
        updateEnabled()
    end

    local function fillGrid()
        local ui = ins.ui
        local _, keep = selectedIds()
        if ins.pick then
            keep = { [ins.pick] = true }
        end
        local scroll = guiGridListGetVerticalScrollPosition(ui.grid)
        guiGridListClear(ui.grid)
        for i, r in ipairs(ins.rows) do
            local n = guiGridListAddRow(ui.grid)
            local cells = {
                text(r.where),
                r.slot and text(r.slot) or "",
                "#" .. text(r.id),
                text(r.uname),
                text(shell.name(r.uname)),
                text(r.hp),
                text(r.sum),
                r.live and "*" or "",
            }
            for col, cell in ipairs(cells) do
                guiGridListSetItemText(ui.grid, n, col, cell, false, false)
            end
            guiGridListSetItemData(ui.grid, n, 1, i)
            if keep[r.id] then
                guiGridListSetSelectedItem(ui.grid, n, 1, false)
            end
        end
        if scroll then
            guiGridListSetVerticalScrollPosition(ui.grid, scroll)
        end
        ins.pick = nil
        local meta = ins.meta or {}
        local label = ins.scope and text(ins.scope.label) or ""
        local total = tonumber(meta.total) or #ins.rows
        local count = meta.truncated and string.format("%d of %d (truncated)", #ins.rows, total)
            or string.format("%d of %d", #ins.rows, total)
        guiSetText(ui.scope, label ~= "" and (label .. "   " .. count) or count)
        if meta.error then
            guiSetText(ui.scope, text(meta.error))
        end
        guiLabelSetColor(ui.scope, 255, meta.error and 120 or 255, meta.error and 120 or 255)
        inspect()
    end

    local function issue(sub, args, multi)
        local ids = selectedIds()
        if #ids == 0 then
            return shell.status("Select an item first.", true)
        end
        if #ids > 1 and not multi then
            return shell.status("Select one item for that.", true)
        end
        if #ids > MAX_IDS then
            return shell.status("Select at most " .. MAX_IDS .. " items.", true)
        end
        shell.status("...")
        triggerServerEvent("staffItemActionIssued", localPlayer, ids, sub, args or {})
    end

    local function openRaw()
        if modalOpen() then
            return
        end
        local ids = selectedIds()
        if #ids ~= 1 then
            return shell.status("Select one item for that.", true)
        end
        local ui = ins.ui
        local sw, sh = guiGetScreenSize()
        local w, h = 520, 360
        local window = guiCreateWindow((sw - w) / 2, (sh - h) / 2, w, h, "Raw data of #" .. ids[1], false)
        guiWindowSetSizable(window, false)
        local json = ""
        if ins.shownId == ids[1] and ins.detail and type(ins.detail.data) == "table" then
            -- toJSON wraps its value in an array ("[ { ... } ]"); the item's data is the object inside
            json = (toJSON(ins.detail.data, true) or ""):match("^%s*%[%s*(.-)%s*%]%s*$") or ""
        end
        local memo = guiCreateMemo(10, 28, w - 20, h - 80, json, false, window)
        local save = guiCreateButton(w - 220, h - 44, 100, 28, "Save", false, window)
        local cancel = guiCreateButton(w - 112, h - 44, 100, 28, "Cancel", false, window)
        ins.modal = { window = window, memo = memo }
        guiBringToFront(memo)
        click(save, function()
            local body = guiGetText(memo)
            closeModal()
            issue("raw", { json = body })
        end)
        click(cancel, closeModal)
        if ui.tab then
            shell.status("Raw data is level 5 only: invalid JSON is refused by the server.")
        end
    end

    local function moveArgs()
        local ui = ins.ui
        local to = MOVE_TO[comboIndex(ui.moveTo) + 1]
        local arg = trim(guiGetText(ui.moveArg))
        if to == "c" then
            local id = tonumber(arg)
            if not id then
                return nil, "Type the container id."
            end
            return { to = "c", id = id }
        elseif to == "player" then
            if arg == "" then
                return nil, "Type the player's name."
            end
            return { to = "player", player = arg }
        end
        return { to = to }
    end

    local function build(tab)
        local ui = ins.ui
        local W, H = width()
        ui.tab = tab
        guiCreateLabel(8, 10, 50, 20, "Lookup", false, tab)
        ui.lookup = guiCreateEdit(58, 6, 200, BH, "", false, tab)
        local go = guiCreateButton(262, 6, 40, BH, "Go", false, tab)
        local me = guiCreateButton(306, 6, 40, BH, "Me", false, tab)
        local near = guiCreateButton(350, 6, 46, BH, "Near", false, tab)
        ui.back = guiCreateButton(400, 6, 50, BH, "Back", false, tab)
        ui.scope = guiCreateLabel(458, 10, W - 464, 20, "", false, tab)

        local gridW = 580
        ui.grid = guiCreateGridList(6, 38, gridW, H - 44, false, tab)
        guiGridListSetSortingEnabled(ui.grid, false)
        guiGridListSetSelectionMode(ui.grid, 1)
        for _, col in ipairs({
            { "Where", 0.2 },
            { "Slot", 0.06 },
            { "Id", 0.09 },
            { "Type", 0.14 },
            { "Name", 0.18 },
            { "Hp", 0.06 },
            { "Data", 0.22 },
            { "Live", 0.05 },
        }) do
            guiGridListAddColumn(ui.grid, col[1], col[2])
        end

        local rx = gridW + 14
        local rw = W - rx - 4
        ui.rx, ui.rw = rx, rw
        ui.details = guiCreateMemo(rx, 38, rw - 70, 190, "", false, tab)
        guiMemoSetReadOnly(ui.details, true)

        -- rows below: hp 234, fields 264-344, apply 348, move 380 (its list drops to 520, inside the tab's 530)
        local y = 234
        guiCreateLabel(rx, y + 3, 24, 20, "Hp", false, tab)
        ui.hp = guiCreateEdit(rx + 26, y, 60, BH, "", false, tab)
        ui.setHp = guiCreateButton(rx + 92, y, 80, BH, "Set hp", false, tab)
        ui.raw = guiCreateButton(rx + 178, y, 100, BH, "Raw data...", false, tab)
        ui.fieldY = y + BH + GAP + 2
        ui.apply = guiCreateButton(rx, ui.fieldY + MAX_FIELDS * (BH + GAP), 140, BH, "Apply contents", false, tab)

        y = ui.fieldY + MAX_FIELDS * (BH + GAP) + BH + GAP + 4
        ui.moveTo = combo(rx, y, 150, 140, MOVES, tab)
        ui.moveArg = guiCreateEdit(rx + 154, y, 120, BH, "", false, tab)
        ui.move = guiCreateButton(rx + 278, y, 70, BH, "Move", false, tab)

        y = y + BH + GAP + 2
        ui.delete = guiCreateButton(rx, y, 70, BH, "Delete", false, tab)
        guiSetProperty(ui.delete, "NormalTextColour", "FFFF7070")
        ui.withContents = guiCreateCheckBox(rx + 76, y + 2, 120, 20, "with contents", false, false, tab)
        ui.goBtn = guiCreateButton(rx + 200, y, 60, BH, "Go to", false, tab)
        ui.open = guiCreateButton(rx + 264, y, 110, BH, "Open container", false, tab)

        y = y + BH + GAP
        ui.history = guiCreateButton(rx, y, 70, BH, "History", false, tab)
        ui.selection = guiCreateLabel(rx + 80, y + 3, 200, 18, "", false, tab)

        local function go_()
            lookup(guiGetText(ui.lookup), true)
        end
        click(go, go_)
        addEventHandler("onClientGUIAccepted", ui.lookup, go_, false)
        click(me, function()
            lookup(getPlayerName(localPlayer), true)
        end)
        click(near, function()
            lookup("near", true)
        end)
        click(ui.back, function()
            local prev = table.remove(ins.stack)
            if prev then
                lookup(prev, false)
            end
        end)
        click(ui.grid, inspect)
        addEventHandler("onClientGUIDoubleClick", ui.grid, function(button)
            if button ~= "left" then
                return
            end
            local ids = selectedIds()
            local r = #ids == 1 and rowById(ids[1]) or nil
            if r and r.own then
                lookup("c:" .. text(r.own), true)
            end
        end, false)

        click(ui.setHp, function()
            local hp = tonumber(guiGetText(ui.hp))
            if not hp then
                return shell.status("Type a number for the hp.", true)
            end
            issue("hp", { hp = hp }, true)
        end)
        click(ui.apply, function()
            if #ins.form.fields == 0 then
                return shell.status("This item has no contents to set.", true)
            end
            issue("contents", { values = fieldValues() }, false)
        end)
        click(ui.raw, openRaw)
        click(ui.move, function()
            local args, err = moveArgs()
            if not args then
                return shell.status(err, true)
            end
            issue("move", args, true)
        end)
        click(ui.delete, function()
            issue("delete", { withContents = guiCheckBoxGetSelected(ui.withContents) and true or false }, true)
        end)
        click(ui.goBtn, function()
            issue("goto", {}, false)
        end)
        click(ui.open, function()
            issue("open", {}, false)
        end)
        click(ui.history, function()
            local ids = selectedIds()
            if #ids ~= 1 then
                return shell.status("Select one item for that.", true)
            end
            shell.select("history", { key = tostring(ids[1]) })
        end)
        ins.built = true
        guiSetText(ui.details, HINT)
        updateEnabled()
    end

    addEventHandler("staffItemScopeShown", root, function(scope, rows, meta)
        if not ins.built or not shell.visible() or type(rows) ~= "table" then
            return
        end
        local list = {}
        for _, r in ipairs(rows) do
            if type(r) == "table" and tonumber(r.id) then
                list[#list + 1] = r
            end
        end
        ins.rows = list
        ins.scope = type(scope) == "table" and scope or nil
        ins.meta = type(meta) == "table" and meta or {}
        if ins.pick == nil and ins.scope and ins.scope.kind == "item" and #list == 1 then
            ins.pick = list[1].id
        end
        fillGrid()
        if ins.meta.error then
            shell.status(text(ins.meta.error), true)
        else
            shell.status(string.format("%d rows.", #list))
        end
    end)

    addEventHandler("staffItemInspected", root, function(id, d)
        if not ins.built or not shell.visible() then
            return
        end
        local ids = selectedIds()
        if #ids ~= 1 or ids[1] ~= id then
            return
        end
        if type(d) ~= "table" then
            guiSetText(ins.ui.details, "Item #" .. text(id) .. " no longer exists.")
            ins.detail, ins.shownId, ins.shownText, ins.shownHp = nil, nil, nil, nil
            return
        end
        ins.detail = d
        showDetail(d)
        updateEnabled()
    end)

    shell.addTab(2, "inspector", "Inspector", {
        build = function(tab)
            build(tab)
        end,
        show = function(prefill)
            ins.active = true
            updateEnabled()
            if type(prefill) == "table" then
                if prefill.id then
                    ins.pick = tonumber(prefill.id)
                    return lookup(tostring(prefill.id), true)
                elseif prefill.scope then
                    return lookup(tostring(prefill.scope), true)
                end
            end
            if ins.text then
                guiSetText(ins.ui.lookup, ins.text)
                request(ins.text)
            else
                shell.status(HINT)
            end
        end,
        hide = function()
            ins.active = false
            closeModal()
        end,
        -- the shell destroys the window after this and builds every tab again on the next open: nothing of the
        -- old widgets may be kept (the lookup and its Back list stay, so reopening shows the same items)
        closed = function()
            ins.active, ins.built = false, false
            closeModal()
            ins.ui, ins.rows, ins.scope, ins.meta, ins.pick = {}, {}, nil, nil, nil
            ins.form = { controls = {}, fields = {}, widgets = {} }
            ins.formFor, ins.icon, ins.detail = nil, nil, nil
            ins.shownId, ins.shownText, ins.shownHp = nil, nil, nil
        end,
        tick = function()
            if ins.built and ins.active and ins.text and not modalOpen() then
                request(ins.text)
            end
        end,
        answered = function(_, bad)
            if not bad and ins.built then
                ins.formFor = nil -- the next detail refills the contents fields
                if ins.text then
                    request(ins.text)
                end
            end
        end,
    })

    -- History --------------------------------------------------------------------------------------------------

    local his = { built = false, ui = {}, rows = {}, key = nil, stale = false }

    local function historyRequest(lookupText)
        local t = trim(lookupText)
        if t == "" then
            return shell.status("Type an item id, ch:ID, a player name or c:ID.", true)
        end
        his.key, his.stale = t, false
        guiSetText(his.ui.lookup, t)
        shell.status("...")
        triggerServerEvent("staffItemHistoryRequested", localPlayer, t)
    end

    local function historyLine(r)
        return string.format(
            "%s | %s | %s | %s | %s%s",
            text(r.at),
            text(r.event),
            text(r.where),
            text(r.who),
            text(r.change),
            r.id and (" | #" .. text(r.id)) or ""
        )
    end

    local function historyBuild(tab)
        local ui = his.ui
        local W, H = width()
        guiCreateLabel(8, 10, 50, 20, "Lookup", false, tab)
        ui.lookup = guiCreateEdit(58, 6, 220, BH, "", false, tab)
        local go = guiCreateButton(282, 6, 40, BH, "Go", false, tab)
        local copy = guiCreateButton(326, 6, 60, BH, "Copy", false, tab)
        ui.label = guiCreateLabel(394, 10, W - 400, 20, "", false, tab)
        ui.grid = guiCreateGridList(6, 38, W - 12, H - 66, false, tab)
        guiGridListSetSortingEnabled(ui.grid, false)
        for _, col in ipairs({
            { "Time", 0.14 },
            { "Event", 0.14 },
            { "Where", 0.2 },
            { "Who", 0.14 },
            { "Change", 0.28 },
            { "Item", 0.08 },
        }) do
            guiGridListAddColumn(ui.grid, col[1], col[2])
        end
        local hint = guiCreateLabel(
            8,
            H - 24,
            W - 16,
            20,
            "Double-click a row with an item to open it in the Inspector.",
            false,
            tab
        )
        grey(hint)
        local function run()
            historyRequest(guiGetText(ui.lookup))
        end
        click(go, run)
        addEventHandler("onClientGUIAccepted", ui.lookup, run, false)
        click(copy, function()
            local lines = {}
            for _, r in ipairs(his.rows) do
                lines[#lines + 1] = historyLine(r)
            end
            if #lines == 0 then
                return shell.status("Nothing to copy.", true)
            end
            setClipboard(table.concat(lines, "\n"))
            shell.status(#lines .. " lines copied.")
        end)
        addEventHandler("onClientGUIDoubleClick", ui.grid, function(button)
            if button ~= "left" then
                return
            end
            local sel = guiGridListGetSelectedItem(ui.grid)
            local idx = sel and sel >= 0 and guiGridListGetItemData(ui.grid, sel, 1)
            local r = type(idx) == "number" and his.rows[idx] or nil
            if r and r.id then
                shell.select("inspector", { id = r.id })
            end
        end, false)
        his.built = true
    end

    addEventHandler("staffItemHistoryShown", root, function(key, rows, meta)
        if not his.built or not shell.visible() or type(rows) ~= "table" then
            return
        end
        if key ~= nil and his.key ~= nil and tostring(key) ~= his.key then
            return
        end
        meta = type(meta) == "table" and meta or {}
        local ui = his.ui
        his.rows = {}
        guiGridListClear(ui.grid)
        for _, r in ipairs(rows) do
            if type(r) == "table" then
                his.rows[#his.rows + 1] = r
                local n = guiGridListAddRow(ui.grid)
                local cells = {
                    text(r.at),
                    text(r.event),
                    text(r.where),
                    text(r.who),
                    text(r.change),
                    r.id and ("#" .. text(r.id)) or "",
                }
                for col, cell in ipairs(cells) do
                    guiGridListSetItemText(ui.grid, n, col, cell, false, false)
                end
                guiGridListSetItemData(ui.grid, n, 1, #his.rows)
            end
        end
        local label = text(meta.label)
        if meta.truncated then
            label = label .. " (truncated)"
        end
        if meta.error then
            label = text(meta.error)
            guiLabelSetColor(ui.label, 255, 120, 120)
        else
            guiLabelSetColor(ui.label, 255, 255, 255)
        end
        guiSetText(ui.label, label)
        shell.status(string.format("%d events.", #his.rows), meta.error ~= nil)
    end)

    shell.addTab(3, "history", "History", {
        build = function(tab)
            historyBuild(tab)
        end,
        show = function(prefill)
            if not his.built then
                return
            end
            if type(prefill) == "table" and prefill.key then
                historyRequest(tostring(prefill.key))
            elseif his.key and his.stale then
                historyRequest(his.key) -- the window was closed since: the grid is new and empty
            elseif not his.key then
                shell.status("Type an item id, ch:ID, a player name or c:ID, then Go.")
            end
        end,
        closed = function()
            his.built, his.ui, his.rows, his.stale = false, {}, {}, true
        end,
    })
end
