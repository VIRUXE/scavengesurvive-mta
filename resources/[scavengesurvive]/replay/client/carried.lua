-- What the focused character carried at the replay clock: hands, holster, worn gear, bag and pockets, each item that
-- holds a container followed by what was inside it (a worn rucksack's contents, a held box's). A CEGUI list at the
-- right of the screen, rebuilt only when what it shows changes. The rows come with each actor
-- (session.actors[char].carried, built by server/session.lua buildCarried from replay_carried): an entry with
-- `place` is carried itself while present, one with `in_item` only while that item is carried too.
return function(ctx)
    local lang = ctx.lang
    local timeline = ctx.timeline

    -- lang:begin
    local SECTION_LABELS = {
        held = "replay.carried.hands",
        holster = "replay.carried.holster",
        worn = "replay.carried.worn",
        bag = "common.inventory.bag",
        pockets = "common.box.pockets",
    }
    -- lang:end
    local ORDER = { "held", "holster", "worn", "bag", "pockets" }
    -- hat, mask, armour, eyes and parachute are all worn gear
    local SECTION_OF = { held = "held", holster = "holster", bag = "bag", pockets = "pockets" }

    local W, H = 300, 400
    local win, grid = nil, nil
    local shown = nil -- signature of what the list holds now

    local function open()
        if win then
            return
        end
        local sw, sh = guiGetScreenSize()
        win =
            guiCreateWindow(sw - W - 12, math.max(60, sh * 0.5 - H / 2), W, H, lang.text("replay.carried.title"), false)
        guiWindowSetSizable(win, false)
        grid = guiCreateGridList(10, 26, W - 20, H - 36, false, win)
        guiGridListAddColumn(grid, "", 0.66)
        guiGridListAddColumn(grid, "", 0.26)
        guiGridListSetSortingEnabled(grid, false)
        guiSetAlpha(win, 0.55)
        shown = nil
    end

    local function close()
        if win and isElement(win) then
            destroyElement(win)
        end
        win, grid, shown = nil, nil, nil
    end

    local function setCursor(on)
        if win then
            guiSetAlpha(win, on and 1 or 0.55)
        end
    end

    local function byName(a, b)
        local na, nb = lang.itemName(a.uname), lang.itemName(b.uname)
        if na ~= nb then
            return na < nb
        end
        return a.id < b.id
    end

    -- the carried entries at t: sections = { key -> { entry } }, inside = { item id -> { entry } }
    local function at(list, t)
        local sections, inside, carried = {}, {}, {}
        for _, e in ipairs(list) do
            if e.place and timeline.present(e, t) then
                local key = SECTION_OF[e.place] or "worn"
                sections[key] = sections[key] or {}
                table.insert(sections[key], e)
                carried[e.id] = true
            end
        end
        for _, e in ipairs(list) do
            if e.in_item and carried[e.in_item] and timeline.present(e, t) then
                inside[e.in_item] = inside[e.in_item] or {}
                table.insert(inside[e.in_item], e)
            end
        end
        for _, l in pairs(sections) do
            table.sort(l, byName)
        end
        for _, l in pairs(inside) do
            table.sort(l, byName)
        end
        return sections, inside
    end

    -- the list for one actor ({ name, carried }) at clock t
    local function update(actor, t)
        if not win then
            return
        end
        local sections, inside = at(actor and actor.carried or {}, t)
        local rows = {}
        local sig = { tostring(actor and actor.name) }
        for _, key in ipairs(ORDER) do
            local l = sections[key]
            if l then
                rows[#rows + 1] = { section = lang.text(SECTION_LABELS[key]) }
                for _, e in ipairs(l) do
                    rows[#rows + 1] = { name = lang.itemName(e.uname), detail = e.detail }
                    sig[#sig + 1] = e.id .. ":" .. tostring(e.detail)
                    for _, c in ipairs(inside[e.id] or {}) do
                        rows[#rows + 1] = { name = "    " .. lang.itemName(c.uname), detail = c.detail, child = true }
                        sig[#sig + 1] = e.id .. ">" .. c.id .. ":" .. tostring(c.detail)
                    end
                end
            end
            sig[#sig + 1] = "|"
        end
        local text = table.concat(sig, ",")
        if text == shown then
            return
        end
        shown = text
        guiGridListClear(grid)
        local title = lang.text("replay.carried.title")
        guiSetText(win, actor and actor.name and (title .. ": " .. actor.name) or title)
        if #rows == 0 then
            local row = guiGridListAddRow(grid)
            guiGridListSetItemText(grid, row, 1, "-", false, false)
            return
        end
        for _, r in ipairs(rows) do
            local row = guiGridListAddRow(grid)
            if r.section then
                guiGridListSetItemText(grid, row, 1, r.section, true, false)
            else
                guiGridListSetItemText(grid, row, 1, r.name, false, false)
                guiGridListSetItemText(grid, row, 2, r.detail or "", false, false)
                if r.child then
                    guiGridListSetItemColor(grid, row, 1, 190, 190, 190)
                    guiGridListSetItemColor(grid, row, 2, 190, 190, 190)
                end
            end
        end
    end

    return { open = open, close = close, update = update, setCursor = setCursor }
end
