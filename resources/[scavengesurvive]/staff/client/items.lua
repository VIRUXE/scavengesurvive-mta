-- The Items window (/additem alone, /items and friends): a CEGUI window of tabs for every staff tool on item
-- types and live items. This file is the shell and the first tab. The shell (ctx.items) owns the window, the tab
-- registry (client/items_inspect.lua and client/items_more.lua register their tabs into it), the status line, the 5 s
-- refresh and the two events every tab shares (staffItemsShown opens or raises the window on a tab,
-- staffItemActionAnswered fills the status line). The Types tab lists every item type with a spec sheet (loot tables,
-- recipes, live counts) and the spawn form that sends staffItemSpawnIssued. The server checks level and duty on every
-- event; nothing the server sends is assumed well formed here.
-- GUI functions that postdate the generated luacheck lists:
-- luacheck: read_globals guiCreateStaticImage guiStaticImageLoadImage guiGetSelectedTab guiSetSelectedTab
-- luacheck: read_globals guiCheckBoxSetSelected guiBringToFront setClipboard
return function(ctx)
    local W, H = 1000, 640
    local TAB_W, TAB_H = 970, 530 -- usable size inside a tab
    local REFRESH_MS = 5000
    local ROW_CAP = 300
    local GREY = { 170, 170, 170 }

    local function loadFrom(path, chunk)
        local f = fileOpen(path, true)
        local src = fileRead(f, fileGetSize(f))
        fileClose(f)
        return assert(loadstring(src, chunk))()
    end

    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local logic = {}
    for _, name in ipairs({ "contents", "resolve", "expr", "history", "catalog" }) do
        logic[name] = loadFrom("shared/logic/item_" .. name .. ".lua", "=staff/item_" .. name .. ".lua")
    end

    local shell = { meta = {}, logic = logic, W = TAB_W, H = TAB_H }
    local win = nil -- { window, panel, status, timer }, nil while closed
    local tabs = {} -- { order, name, title, mod, element } sorted by order
    local current = nil -- the visible tab's entry
    local caches = { catalog = nil, lang = nil, defs = {}, icons = {}, iconMap = nil, loot = nil, recipes = nil }

    -- Shell services ------------------------------------------------------------------------------------------

    function shell.visible()
        return win ~= nil
    end

    function shell.canEdit()
        return shell.meta.canEdit == true
    end

    function shell.status(text, bad)
        if win then
            guiSetText(win.status, tostring(text or ""))
            guiLabelSetColor(win.status, bad and 255 or 200, bad and 120 or 255, bad and 120 or 200)
        end
    end

    function shell.def(uname)
        if type(uname) ~= "string" then
            return nil
        end
        if caches.defs[uname] == nil then
            caches.defs[uname] = exports.data:itemType(uname) or false
        end
        return caches.defs[uname] or nil
    end

    function shell.name(uname)
        local name = lang.itemName(uname)
        return (type(name) == "string" and name ~= "") and name or tostring(uname)
    end

    -- Built once per language (an item type list never changes while the resource runs).
    function shell.catalog()
        local code = lang.code()
        if not caches.catalog or caches.lang ~= code then
            caches.lang = code
            caches.catalog = logic.resolve.build(exports.data:itemTypes(), shell.def, lang.itemName)
        end
        return caches.catalog
    end

    function shell.contentsCtx(def)
        local cal = type(def) == "table" and type(def.categoryData) == "table" and def.categoryData.calibre
        local medical = type(shell.meta.medical) == "table" and shell.meta.medical or {}
        return { ammoTypes = cal and exports.data:ammoTypesForCalibre(cal) or {}, medical = medical }
    end

    -- A file of another running resource, or nil (not running, not downloaded, or not loadable).
    local function otherResourceFile(resource, path)
        local res = getResourceFromName(resource)
        if not res or getResourceState(res) ~= "running" then
            return nil
        end
        local full = ":" .. resource .. "/" .. path
        if not fileExists(full) then
            return nil
        end
        local ok, value = pcall(loadFrom, full, "=" .. resource .. "/" .. path)
        return ok and value or nil
    end

    -- ":crafting/client/icons/<file>" for a type with a render, nil otherwise.
    function shell.icon(uname)
        if type(uname) ~= "string" then
            return nil
        end
        if not caches.iconMap then
            local map = otherResourceFile("crafting", "client/icons.lua")
            if type(map) ~= "table" then
                return nil
            end
            caches.iconMap = map
        end
        if caches.icons[uname] == nil then
            local file = caches.iconMap[uname]
            local path = file and (":crafting/client/icons/" .. file) or nil
            caches.icons[uname] = path and fileExists(path) and path or false
        end
        return caches.icons[uname] or nil
    end

    -- The crafting recipe list, or nil while crafting is not running.
    local function recipeList()
        local craft = otherResourceFile("crafting", "shared/logic/craft.lua")
        return type(craft) == "table" and craft.RECIPES or nil
    end

    -- Tabs ----------------------------------------------------------------------------------------------------

    function shell.addTab(order, name, title, mod)
        tabs[#tabs + 1] = { order = tonumber(order) or 99, name = name, title = title, mod = mod or {}, seq = #tabs }
        table.sort(tabs, function(a, b)
            if a.order ~= b.order then
                return a.order < b.order
            end
            return a.seq < b.seq
        end)
    end

    local function tabByName(name)
        for _, t in ipairs(tabs) do
            if t.name == name then
                return t
            end
        end
        return nil
    end

    local function activate(t, prefill)
        if current and current ~= t and current.mod.hide then
            current.mod.hide()
        end
        current = t
        if t.mod.show then
            t.mod.show(prefill)
        end
    end

    function shell.select(name, prefill)
        local t = win and tabByName(name)
        if not t or not t.element then
            return false
        end
        activate(t, prefill)
        guiSetSelectedTab(win.panel, t.element)
        return true
    end

    -- Window ---------------------------------------------------------------------------------------------------

    local function destroy()
        if not win then
            return
        end
        for _, t in ipairs(tabs) do
            if t.mod.closed then
                t.mod.closed()
            end
            t.element = nil
        end
        if isTimer(win.timer) then
            killTimer(win.timer)
        end
        destroyElement(win.window)
        win, current = nil, nil
        ctx.cursor(-1)
        triggerServerEvent("staffItemsClosed", localPlayer)
    end

    local function tick()
        if win and current and current.mod.tick then
            current.mod.tick()
        end
    end

    -- the tab the user clicked: the event's parameter, or whatever the panel reports as selected
    local function tabSwitched(selected)
        if not win then
            return
        end
        local element = selected
        local found = nil
        for _, t in ipairs(tabs) do
            if t.element == element then
                found = t
            end
        end
        if not found then
            element = guiGetSelectedTab(win.panel)
            for _, t in ipairs(tabs) do
                if t.element == element then
                    found = t
                end
            end
        end
        if found and found ~= current then
            activate(found, nil)
        end
    end

    local function open()
        ctx.cursor(1)
        local sw, sh = guiGetScreenSize()
        local window = guiCreateWindow((sw - W) / 2, (sh - H) / 2, W, H, "Items", false)
        guiWindowSetSizable(window, false)
        win = { window = window }
        win.panel = guiCreateTabPanel(10, 25, W - 20, H - 75, false, window)
        for _, t in ipairs(tabs) do
            t.element = guiCreateTab(t.title, win.panel)
            if t.mod.build then
                t.mod.build(t.element, shell)
            end
        end
        win.status = guiCreateLabel(12, H - 38, W - 150, 20, "", false, window)
        local close = guiCreateButton(W - 130, H - 42, 118, 28, "Close (Escape)", false, window)
        addEventHandler("onClientGUIClick", close, function(button)
            if button == "left" then
                destroy()
            end
        end, false)
        -- propagating: the event's source is the panel or the tab, depending on the client build
        addEventHandler("onClientGUITabSwitched", window, tabSwitched, true)
        win.timer = setTimer(tick, REFRESH_MS, 0)
    end

    addEventHandler("staffItemsShown", root, function(meta, tab, prefill)
        if type(meta) ~= "table" or type(meta.level) ~= "number" then
            return
        end
        shell.meta = meta
        caches.icons = {}
        if not win then
            open()
        else
            guiBringToFront(win.window)
        end
        if not shell.select(type(tab) == "string" and tab or "types", type(prefill) == "table" and prefill or nil) then
            shell.select("types", nil)
        end
    end)

    addEventHandler("staffItemActionAnswered", root, function(text, bad)
        if not win then
            return
        end
        bad = bad == true
        shell.status(tostring(text or ""), bad)
        if current and current.mod.answered then
            current.mod.answered(text, bad)
        end
    end)

    function shell.escape()
        if win then
            destroy()
            return true
        end
        return false
    end

    ctx.items = shell

    -- Types tab -----------------------------------------------------------------------------------------------

    local CATEGORIES = { "ammo", "bag", "food", "generic", "liquid", "safebox", "weapon" }
    local MODES = { "Any type", "Has contents", "In loot tables", "Craftable", "Restricted (level 4)", "No icon" }
    local DESTS = {
        { "World at feet", "world" },
        { "Hands", "hands" },
        { "Inventory", "inv" },
        { "Worn bag", "bag" },
        { "Open container", "open" },
        { "Vehicle trunk", "trunk" },
        { "Glovebox", "glove" },
        { "Container id", "c" },
    }
    local DEST_ID = { trunk = "optional", glove = "optional", c = "required" } -- kinds that take an id
    local MAX_FIELDS = 4
    local FIELD_Y, FIELD_STEP = 330, 26

    local ui = nil -- the Types tab's widgets and state while the window is open
    local types = {}

    local function comboItems(items, x, y, w, h, parent)
        local combo = guiCreateComboBox(x, y, w, h, items[1], false, parent)
        for _, text in ipairs(items) do
            guiComboBoxAddItem(combo, text)
        end
        guiComboBoxSetSelected(combo, 0)
        return combo
    end

    local function comboIndex(combo)
        local i = guiComboBoxGetSelected(combo)
        return (i and i >= 0) and i or 0
    end

    local function comboText(combo)
        local i = guiComboBoxGetSelected(combo)
        return (i and i >= 0) and guiComboBoxGetItemText(combo, i) or nil
    end

    local function click(element, fn)
        addEventHandler("onClientGUIClick", element, function(button)
            if button == "left" and ui then
                fn()
            end
        end, false)
    end

    local function lootIndex()
        if not caches.loot then
            local tables = {}
            for _, name in ipairs(logic.catalog.LOOT_TABLES) do
                tables[name] = exports.data:lootTable(name)
            end
            caches.loot = logic.catalog.lootIndex(tables)
        end
        return caches.loot
    end

    local function recipeIndex()
        if not caches.recipes then
            local list = recipeList()
            if not list then
                return nil
            end
            caches.recipes = logic.catalog.recipeIndex(list)
        end
        return caches.recipes
    end

    local function fieldsOf(def)
        return logic.contents.fields(def, shell.contentsCtx(def))
    end

    local function hasContents(e)
        if ui.hasFields[e.uname] == nil then
            ui.hasFields[e.uname] = e.def ~= nil and #fieldsOf(e.def) > 0
        end
        return ui.hasFields[e.uname]
    end

    local MODE_TESTS = {
        false,
        hasContents,
        function(e)
            return lootIndex()[e.uname] ~= nil
        end,
        function(e)
            local idx = recipeIndex()
            local r = idx and idx[e.uname]
            return r ~= nil and #r.asResult > 0
        end,
        function(e)
            return e.def ~= nil and (logic.catalog.restricted(e.def, shell.meta.lootLimits or {})) == true
        end,
        function(e)
            return shell.icon(e.uname) == nil
        end,
    }

    local function liveCount(uname)
        local counts = shell.meta.counts
        return type(counts) == "table" and tonumber(counts[uname]) or nil
    end

    local function addLimited(lines, list, limit, fmt)
        for i, r in ipairs(list) do
            if i > limit then
                lines[#lines + 1] = string.format("  +%d more", #list - limit)
                break
            end
            lines[#lines + 1] = "  " .. fmt(r)
        end
    end

    local function specText(uname, def)
        local lines = logic.catalog.specLines(def)
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Loot:"
        local drops = lootIndex()[uname]
        if drops and #drops > 0 then
            addLimited(lines, drops, 14, function(d)
                local limits = ""
                if (tonumber(d.perLimit) or 0) > 0 or (tonumber(d.serverLimit) or 0) > 0 then
                    limits = string.format(
                        "  (limit %s per spawn, %s on server)",
                        tostring(d.perLimit),
                        tostring(d.serverLimit)
                    )
                end
                return string.format(
                    "%s  %.1f%%  (weight %s)%s",
                    tostring(d.table),
                    d.share,
                    tostring(d.weight),
                    limits
                )
            end)
        else
            lines[#lines + 1] = "  in no loot table"
        end
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Recipes:"
        local idx = recipeIndex()
        if not idx then
            lines[#lines + 1] = "  unavailable (the crafting resource is not running)"
        else
            local r = idx[uname]
            local any = false
            for _, part in ipairs({
                { "Made by", r and r.asResult },
                { "Ingredient of", r and r.asIngredient },
                { "Tool for", r and r.asTool },
            }) do
                if part[2] and #part[2] > 0 then
                    any = true
                    lines[#lines + 1] = part[1] .. ":"
                    addLimited(lines, part[2], 8, function(rec)
                        return logic.catalog.recipeLine(rec, shell.name)
                    end)
                end
            end
            if not any then
                lines[#lines + 1] = "  in no recipe"
            end
        end
        lines[#lines + 1] = ""
        local live = liveCount(uname)
        lines[#lines + 1] = live and string.format("Live in the world and in inventories: %d", live)
            or "Live count: not known (see the Economy tab)"
        return table.concat(lines, "\n")
    end

    local function setIcon(uname)
        local path = uname and shell.icon(uname)
        if path then
            if ui.icon then
                guiStaticImageLoadImage(ui.icon, path)
            else
                ui.icon = guiCreateStaticImage(576, 6, 64, 64, path, false, ui.tab)
            end
            guiSetVisible(ui.icon, true)
        elseif ui.icon then
            guiSetVisible(ui.icon, false)
        end
    end

    -- Spawn form ------------------------------------------------------------------------------------------------

    local function formEnabled()
        local on = shell.canEdit() and ui.sel ~= nil
        for _, el in ipairs({ ui.qty, ui.dest, ui.player, ui.hp, ui.random, ui.spawnBtn, ui.full, ui.empty }) do
            guiSetEnabled(el, on)
        end
        for _, el in ipairs(ui.fieldEls) do
            guiSetEnabled(el, on)
        end
        local kind = DESTS[comboIndex(ui.dest) + 1][2]
        guiSetEnabled(ui.destId, on and DEST_ID[kind] ~= nil)
        guiSetEnabled(ui.copyBtn, ui.sel ~= nil)
        guiSetText(
            ui.formHint,
            shell.canEdit()
                    and "Player blank = you, or who you spectate. Hands, inventory, bag and open act on that player."
                or "Spawning needs staff level 3 and being on duty. You can still copy the command."
        )
    end

    local function clearFields()
        for _, el in ipairs(ui.fieldEls) do
            if isElement(el) then
                destroyElement(el)
            end
        end
        ui.fieldEls, ui.controls, ui.fields = {}, {}, {}
    end

    local function setValues(values)
        for _, f in ipairs(ui.fields) do
            local c, v = ui.controls[f.key], values[f.key]
            if c and v ~= nil then
                if f.kind == "choice" then
                    for i, choice in ipairs(f.choices or {}) do
                        if choice == v then
                            guiComboBoxSetSelected(c, i - 1)
                        end
                    end
                else
                    guiSetText(c, string.format("%g", tonumber(v) or 0))
                end
            end
        end
    end

    local function buildFields(def)
        clearFields()
        local fields = def and fieldsOf(def) or {}
        for i = 1, math.min(#fields, MAX_FIELDS) do
            local f, y = fields[i], FIELD_Y + (i - 1) * FIELD_STEP
            ui.fields[i] = f
            local label = guiCreateLabel(576, y + 4, 90, 20, tostring(f.label), false, ui.tab)
            ui.fieldEls[#ui.fieldEls + 1] = label
            if f.kind == "choice" then
                local choices = f.choices or {}
                local c =
                    guiCreateComboBox(670, y, 200, 24 + 20 * math.max(1, math.min(#choices, 6)), "", false, ui.tab)
                for _, choice in ipairs(choices) do
                    guiComboBoxAddItem(c, tostring(choice))
                end
                if #choices > 0 then
                    guiComboBoxSetSelected(c, 0)
                end
                ui.controls[f.key] = c
                ui.fieldEls[#ui.fieldEls + 1] = c
            else
                local e = guiCreateEdit(670, y, 80, 24, "", false, ui.tab)
                local hint = guiCreateLabel(
                    758,
                    y + 4,
                    200,
                    20,
                    string.format("%g to %g", f.min or 0, f.max or 0),
                    false,
                    ui.tab
                )
                guiLabelSetColor(hint, GREY[1], GREY[2], GREY[3])
                ui.controls[f.key] = e
                ui.fieldEls[#ui.fieldEls + 1] = e
                ui.fieldEls[#ui.fieldEls + 1] = hint
            end
        end
        if def then
            setValues(logic.contents.full(def, shell.contentsCtx(def)))
        end
        guiSetVisible(ui.full, #ui.fields > 0)
        guiSetVisible(ui.empty, #ui.fields > 0)
    end

    -- The form as plain values, or nil, reason.
    local function readForm()
        local uname = ui.sel
        if not uname then
            return nil, "Select an item type first."
        end
        local qty = tonumber(guiGetText(ui.qty))
        if not qty or qty < 1 or qty ~= math.floor(qty) then
            return nil, "Quantity must be a whole number of at least 1."
        end
        local kind = DESTS[comboIndex(ui.dest) + 1][2]
        local id = tonumber(guiGetText(ui.destId))
        if DEST_ID[kind] == "required" and not id then
            return nil, "That destination needs a container id."
        end
        local caps = type(shell.meta.caps) == "table" and shell.meta.caps or {}
        if tonumber(caps.qty) and qty > caps.qty then
            return nil, string.format("At most %d items per command at your level.", caps.qty)
        end
        if kind == "world" and tonumber(caps.world) and qty > caps.world then
            return nil, string.format("At most %d items in the world per command.", caps.world)
        end
        local hp = nil
        local hpText = guiGetText(ui.hp):gsub("%s", "")
        if hpText ~= "" then
            local percent = hpText:sub(-1) == "%"
            local n = tonumber(percent and hpText:sub(1, -2) or hpText)
            if not n or n < 0 then
                return nil, "hp must be a number or a percentage like 50%."
            end
            hp = { value = n, percent = percent or nil }
        end
        local random = guiCheckBoxGetSelected(ui.random)
        local values = nil
        if #ui.fields > 0 and not random then
            values = {}
            for _, f in ipairs(ui.fields) do
                local c = ui.controls[f.key]
                if f.kind == "choice" then
                    values[f.key] = comboText(c)
                else
                    local n = tonumber(guiGetText(c))
                    if not n then
                        return nil, tostring(f.label) .. " must be a number."
                    end
                    values[f.key] = n
                end
            end
        end
        local recipient = guiGetText(ui.player):match("^%s*(.-)%s*$")
        return {
            uname = uname,
            qty = qty,
            hp = hp,
            dest = { kind = kind, id = id and math.floor(id) or nil },
            recipient = recipient ~= "" and recipient or nil,
            values = values,
            random = random or nil,
        }
    end

    local function sameValues(a, b)
        for k, v in pairs(a) do
            if b[k] ~= v then
                return false
            end
        end
        for k in pairs(b) do
            if a[k] == nil then
                return false
            end
        end
        return true
    end

    -- The /additem spec of a form: a preset when the values are Full or Empty, key=value pairs otherwise.
    local function exprSpec(form)
        local seg = { query = form.uname, qty = form.qty, hp = form.hp, random = form.random }
        if form.values then
            local def = shell.def(form.uname)
            local cctx = shell.contentsCtx(def)
            if sameValues(form.values, logic.contents.full(def, cctx)) then
                seg.preset = "full"
            elseif sameValues(form.values, logic.contents.empty(def, cctx)) then
                seg.preset = "empty"
            else
                seg.pairs = {}
                for k, v in pairs(form.values) do
                    seg.pairs[k] = tostring(v)
                end
            end
        end
        return { recipient = form.recipient, dest = form.dest, segments = { seg } }
    end

    local function spawn()
        if not shell.canEdit() then
            return shell.status("Spawning needs staff level 3 and being on duty.", true)
        end
        local form, err = readForm()
        if not form then
            return shell.status(err, true)
        end
        shell.status("...")
        triggerServerEvent("staffItemSpawnIssued", localPlayer, {
            recipient = form.recipient,
            dest = form.dest,
            segments = {
                {
                    uname = form.uname,
                    qty = form.qty,
                    hp = form.hp,
                    values = form.values,
                    random = form.random,
                },
            },
        })
    end

    local function copyCommand()
        local form, err = readForm()
        if not form then
            return shell.status(err, true)
        end
        local line = logic.expr.toCommand(exprSpec(form))
        if setClipboard(line) then
            shell.status("Copied: " .. line)
        else
            shell.status("Could not reach the clipboard.", true)
        end
    end

    -- Grid ---------------------------------------------------------------------------------------------------------

    local function selectType(uname)
        ui.sel = uname
        local def = uname and shell.def(uname)
        if not def then
            ui.sel = nil
            guiSetText(ui.title, "No type selected")
            guiSetText(ui.spec, "Select an item type to see its spec sheet.")
            setIcon(nil)
            buildFields(nil)
            formEnabled()
            return
        end
        guiSetText(
            ui.title,
            string.format("%s  (%s, id %d)", shell.name(uname), uname, shell.catalog().byUname[uname].id)
        )
        guiSetText(ui.spec, specText(uname, def))
        guiMemoSetCaretIndex(ui.spec, 0)
        setIcon(uname)
        buildFields(def)
        formEnabled()
    end

    local function selectedUname()
        local r = guiGridListGetSelectedItem(ui.grid)
        return r and r >= 0 and guiGridListGetItemData(ui.grid, r, 1) or nil
    end

    -- Refills the grid for the filter, keeping (or moving the selection to) a type and the scroll position.
    local function refill(pick)
        local catalog = shell.catalog()
        local keep = pick or ui.sel
        local ci = comboIndex(ui.category)
        local test = MODE_TESTS[comboIndex(ui.mode) + 1]
        local found = logic.resolve.filter(guiGetText(ui.filter), catalog, nil, ci > 0 and CATEGORIES[ci] or nil)
        local list = {}
        for _, e in ipairs(found) do
            if not test or test(e) then
                list[#list + 1] = e
            end
        end
        local scroll = guiGridListGetVerticalScrollPosition(ui.grid)
        guiGridListClear(ui.grid)
        local shown, keepRow = math.min(#list, ROW_CAP), nil
        for i = 1, shown do
            local e = list[i]
            local def = e.def or {}
            local n = guiGridListAddRow(ui.grid)
            local live = liveCount(e.uname)
            guiGridListSetItemText(ui.grid, n, 1, tostring(e.id), false, false)
            guiGridListSetItemText(ui.grid, n, 2, e.uname, false, false)
            guiGridListSetItemText(ui.grid, n, 3, shell.name(e.uname), false, false)
            guiGridListSetItemText(ui.grid, n, 4, tostring(e.category), false, false)
            guiGridListSetItemText(ui.grid, n, 5, tostring(def.size or ""), false, false)
            guiGridListSetItemText(ui.grid, n, 6, tostring(def.maxHitpoints or ""), false, false)
            guiGridListSetItemText(ui.grid, n, 7, live and tostring(live) or "-", false, false)
            guiGridListSetItemData(ui.grid, n, 1, e.uname)
            if e.uname == keep then
                keepRow = n
            end
        end
        if keepRow then
            guiGridListSetSelectedItem(ui.grid, keepRow, 1)
            if not pick and scroll then
                guiGridListSetVerticalScrollPosition(ui.grid, scroll)
            end
        end
        local text = string.format("%d of %d types", shown, #catalog.entries)
        if #list > shown then
            text = string.format("%d of %d matching types (+%d more, narrow the filter)", shown, #list, #list - shown)
        elseif #list < #catalog.entries then
            text = string.format("%d matching of %d types", #list, #catalog.entries)
        end
        guiSetText(ui.count, text)
        -- a selected type that the filter hides stays loaded in the sheet and the form
        if pick then
            selectType(pick)
        end
    end

    local function onClickGrid()
        local uname = selectedUname()
        if uname and uname ~= ui.sel then
            selectType(uname)
        end
    end

    local function debouncedRefill()
        if isTimer(ui.debounce) then
            killTimer(ui.debounce)
        end
        ui.debounce = setTimer(function()
            if ui then
                refill()
            end
        end, 150, 1)
    end

    -- Tab module -----------------------------------------------------------------------------------------------------

    function types.build(tab)
        ui = { tab = tab, fields = {}, fieldEls = {}, controls = {}, hasFields = {} }
        guiCreateLabel(8, 10, 40, 20, "Filter", false, tab)
        ui.filter = guiCreateEdit(50, 6, 190, 24, "", false, tab)
        local cats = { "All categories" }
        for _, c in ipairs(CATEGORIES) do
            cats[#cats + 1] = c
        end
        ui.category = comboItems(cats, 248, 6, 130, 190, tab)
        ui.mode = comboItems(MODES, 384, 6, 182, 160, tab)

        local grid = guiCreateGridList(6, 38, 560, TAB_H - 66, false, tab)
        guiGridListSetSortingEnabled(grid, false)
        for _, col in ipairs({
            { "Id", 0.07 },
            { "Unique name", 0.22 },
            { "Name", 0.28 },
            { "Category", 0.12 },
            { "Size", 0.07 },
            { "Hp", 0.08 },
            { "Live", 0.12 },
        }) do
            guiGridListAddColumn(grid, col[1], col[2])
        end
        ui.grid = grid
        ui.count = guiCreateLabel(8, TAB_H - 24, 556, 20, "", false, tab)
        guiLabelSetColor(ui.count, GREY[1], GREY[2], GREY[3])

        ui.title = guiCreateLabel(648, 10, 318, 20, "", false, tab)
        guiLabelSetColor(ui.title, 255, 220, 0)
        ui.spec = guiCreateMemo(576, 74, 390, 190, "", false, tab)
        guiMemoSetReadOnly(ui.spec, true)

        guiCreateLabel(576, 278, 56, 20, "Quantity", false, tab)
        ui.qty = guiCreateEdit(632, 274, 44, 24, "1", false, tab)
        local names = {}
        for i, d in ipairs(DESTS) do
            names[i] = d[1]
        end
        ui.dest = comboItems(names, 684, 274, 150, 190, tab)
        ui.destId = guiCreateEdit(842, 274, 70, 24, "", false, tab)
        guiCreateLabel(576, 306, 40, 20, "Player", false, tab)
        ui.player = guiCreateEdit(620, 302, 130, 24, "", false, tab)
        guiCreateLabel(762, 306, 24, 20, "Hp", false, tab)
        ui.hp = guiCreateEdit(788, 302, 80, 24, "", false, tab)

        local presetY = FIELD_Y + MAX_FIELDS * FIELD_STEP
        ui.full = guiCreateButton(576, presetY, 60, 24, "Full", false, tab)
        ui.empty = guiCreateButton(642, presetY, 60, 24, "Empty", false, tab)
        ui.random = guiCreateCheckBox(716, presetY + 2, 250, 20, "Random loot data", false, false, tab)
        ui.spawnBtn = guiCreateButton(576, presetY + 32, 190, 30, "Spawn", false, tab)
        ui.copyBtn = guiCreateButton(774, presetY + 32, 190, 30, "Copy command", false, tab)
        ui.formHint = guiCreateLabel(576, presetY + 68, 390, 28, "", false, tab)
        guiLabelSetColor(ui.formHint, GREY[1], GREY[2], GREY[3])
        guiLabelSetHorizontalAlign(ui.formHint, "left", true)

        addEventHandler("onClientGUIChanged", ui.filter, debouncedRefill, false)
        addEventHandler("onClientGUIComboBoxAccepted", ui.category, function()
            refill()
        end, false)
        addEventHandler("onClientGUIComboBoxAccepted", ui.mode, function()
            refill()
        end, false)
        addEventHandler("onClientGUIComboBoxAccepted", ui.dest, function()
            if ui then
                formEnabled()
            end
        end, false)
        click(grid, onClickGrid)
        click(ui.full, function()
            local def = ui.sel and shell.def(ui.sel)
            if def then
                setValues(logic.contents.full(def, shell.contentsCtx(def)))
            end
        end)
        click(ui.empty, function()
            local def = ui.sel and shell.def(ui.sel)
            if def then
                setValues(logic.contents.empty(def, shell.contentsCtx(def)))
            end
        end)
        click(ui.spawnBtn, spawn)
        click(ui.copyBtn, copyCommand)
        selectType(nil)
    end

    function types.show(prefill)
        if not ui then
            return
        end
        ui.hasFields = {} -- the medical lists in meta can change between openings
        local pick = nil
        if type(prefill) == "table" then
            if type(prefill.uname) == "string" and shell.def(prefill.uname) then
                pick = prefill.uname
                guiSetText(ui.filter, pick)
                guiComboBoxSetSelected(ui.category, 0)
                guiComboBoxSetSelected(ui.mode, 0)
            elseif type(prefill.query) == "string" then
                guiSetText(ui.filter, prefill.query:sub(1, 64))
            end
        end
        refill(pick)
        formEnabled()
        guiBringToFront(ui.filter)
    end

    function types.closed()
        if ui and isTimer(ui.debounce) then
            killTimer(ui.debounce)
        end
        ui = nil
    end

    shell.addTab(1, "types", "Types", types)

    return shell
end
