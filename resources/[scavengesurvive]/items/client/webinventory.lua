-- luacheck: read globals getCommandsBoundToKey
-- The inventory as a web page (the lib module webview's browser, page web/index.html, contract
-- web/src/bridge/protocol.ts): the payload of inventoryOpened becomes the page's view model, and the page's requests
-- become the server events the list (client/inventory.lua) triggers. It is the inventory: the list only stands in
-- while this client's browser cannot be made or its page never said it is ready. Requests go one at a time (the
-- server drops what passes its per-event rate, lib net): the next starts when the last was answered (a fresh
-- inventoryOpened, a refusing toast) or timed out.
return function(ctx)
    local itemview = ctx.itemview -- shared/logic/itemview.lua
    local surfaces = ctx.surfaces -- shared/logic/surfaces.lua
    local ground = ctx.ground -- shared/logic/ground.lua: the ground kind of a surface material
    local apparel = ctx.apparel
    local world = ctx.world -- client/world.lua: the items lying within reach
    local lang = ctx.lang
    local api = nil -- client/inventory.lua's labels, row actions, toast texts and health panel (bind)

    local PAGE = "web/index.html"
    local SCREEN = "inventory"
    local REACH = 2.0 -- the ground box: as far as the interact key picks up (client/main.lua pickupCandidates)
    local TICK_MS = 300 -- the ground box, its surface and the vitals follow at most this often
    local FRAME_TIMEOUT_MS = 3000 -- no new frame after an open/update: fall back to the list
    local REQUEST_MS = 1500 -- a request nothing answered is given up after this
    local CHAIN_MS = 3000 -- a drag through the hand waits this long for the hand to hold the item
    local REFRESH_MS = 250 -- after the hand changed: a fresh inventory is asked for unless one came by itself
    local QUIET_MS = 1500 -- an inventory answering a take or a use asked just before the page closed does not open it
    local QUEUE_MAX = 8
    local GROUND_PROBE = 2.0 -- metres below the player's centre the ground under their feet is looked for
    -- the page's own texts, by the keys it asks for them with (web/src/bridge/protocol.ts UI_TEXTS, the same list)
    -- lang:begin
    local UI_KEYS = {
        "items.box.freeOfRoom",
        "items.box.needsSpace",
        "items.box.full",
        "items.box.noDrop",
        "items.box.empty",
        "items.box.dragHint",
        "common.help.close",
    }
    -- lang:end
    local GEAR_SLOTS = { "hat", "mask", "eyes", "armour", "holster", "bag" }
    -- a row's actions that open a dialog or a panel of their own: the list closed for them, the page does too
    local CLOSES = { ["key:rename"] = true, ["radio:settings"] = true }
    -- the requests the list set its own quiet window after (client/inventory.lua runAction: take, drop, use)
    local QUIET = { itemTakeRequested = true, itemUseRequested = true }
    -- the server event behind a row action run through the list's runAction
    local ACTION_EVENTS = {
        take = "itemTakeRequested",
        drop = "itemTakeRequested",
        use = "itemUseRequested",
        wear = "itemWearRequested",
        combine = "combineRequested",
        ["radio:power"] = "radioSettingChanged",
    }

    local web = nil -- the webview (lib), created once at start and kept; nil without CEF
    local showing = false
    local cur = nil -- the last inventoryOpened payload shown
    local lastView = nil -- the last view model sent to the page (viewText)
    local index = {} -- item key -> { box, boxId, id, uname, slot, kind, carry, it, can }
    local heldNow = nil -- the item in hand as last heard (a payload's held, heldItemChanged)
    local queue = {}
    local pending = nil -- { key, steps, wait, at, event (of the step in flight) }
    local toldBusy = "" -- the key of the request the page was last told is waiting for an answer ("busy")
    local quietFrom = -QUIET_MS -- when the last take or use went
    local quietUntil = 0
    local groundSig = ""
    local groundSurface = "ground:default"
    local acted = false -- an item's action was chosen since the page opened (webInventoryItemActed, once)
    local dirty = false
    local ticker = nil
    local refreshTimer = nil
    local revision, painted = 0, 0
    local waitingSince = nil
    local onAction, onClosed -- the page's callbacks, below

    -- another ui list open (a menu): the inventory takes its place, as the list did
    local function closeUiList()
        local res = getResourceFromName("ui")
        if res and getResourceState(res) == "running" and exports.ui:listIsOpen() == true then
            exports.ui:listClose()
        end
    end

    -- the browser is made once, at start (lib webview: never destroyed and made again); nil when CEF cannot make it
    local function ensureWeb()
        if web then
            return web
        end
        local ok, mod = pcall(function()
            return loadstring(exports.lib:getModule("webview"), "=lib/webview.lua")()
        end)
        if not ok or type(mod) ~= "table" then
            return nil
        end
        local made
        ok, made = pcall(mod.create, {
            page = PAGE,
            waitForFrame = true,
            walk = true, -- the middle of the screen is left open: the player walks and looks around while it is up
            onAction = function(screen, action, args)
                onAction(screen, action, args)
            end,
            onClosed = function(screen)
                onClosed(screen)
            end,
        })
        web = ok and made or nil
        return web
    end

    local function wants()
        return web ~= nil and web.isAvailable() == true
    end

    local function refuse(key, text)
        if web then
            web.event(SCREEN, "refuse", { key = tostring(key or ""), text = tostring(text or "") })
        end
    end

    -- Surfaces --------------------------------------------------------------------------------------------------------

    -- the ground kind under the local player's feet; "ground:default" in a vehicle or over nothing
    local function groundUnder()
        if getPedOccupiedVehicle(localPlayer) then
            return "ground:default"
        end
        local x, y, z = getElementPosition(localPlayer)
        local T, F = true, false -- buildings and objects only; the material is the ninth value
        local hit, _, _, _, _, _, _, _, material =
            processLineOfSight(x, y, z, x, y, z - GROUND_PROBE, T, F, F, T, F, F, F, F, localPlayer)
        if not hit or not ground then
            return "ground:default"
        end
        return "ground:" .. ground.kindOf(material)
    end

    -- the side container's surface from what the server says it is (payload.sideOf)
    local function sideSurface(p)
        local s = p.sideOf
        if type(s) ~= "table" then
            return nil
        end
        local vt = nil
        if s.vehicle or s.model then
            vt = (s.vehicle and exports.data:vehicleType(s.vehicle))
                or (s.model and exports.data:vehicleTypeByModel(s.model))
                or nil
        end
        local t = s.uname and api.itemType(s.uname)
        return surfaces.sideSurface(s, vt, t and t.category)
    end

    -- View model ----------------------------------------------------------------------------------------------------

    local function sideTitle(p)
        return p.capacity and p.capacity.trunk and p.capacity.trunk.uname or lang.text("common.part.trunk")
    end

    -- every item its own action tables: toJSON writes a table met a second time in one message as "^T^n"
    local function copyActions(actions)
        local out = {}
        for i, a in ipairs(actions or {}) do
            out[i] = { id = a.id, label = a.label }
        end
        return out
    end

    -- name and state from the list's label (without its size), the type's size, the actions
    local function itemView(boxId, it, actions, extraDetail)
        local t = api.itemType(it.uname)
        local full = (api.formatLabel(t, it):gsub("^%[%d+%]", ""))
        local name, detail = itemview.splitLabel(full, t and t.name or it.uname)
        return {
            key = boxId .. ":" .. tostring(it.id),
            uname = it.uname,
            name = name,
            detail = detail or extraDetail,
            size = t and t.size or 1,
            actions = copyActions(actions),
        }
    end

    -- the request side of an item shown: what plan and act need, with the actions it was offered
    local function remember(entry, view)
        entry.can = {}
        for _, a in ipairs(view.actions) do
            entry.can[a.id] = true
        end
        index[view.key] = entry
        return view
    end

    -- the "Move to ..." actions of a row in each list, as client/inventory.lua's open() builds them
    local function moveActionsFor(p, which)
        local acts = {}
        if which ~= "inventory" then
            acts[#acts + 1] = { id = "move:inventory", label = lang.text("items.inventory.moveToPockets") }
        end
        if which ~= "bag" and p.bag then
            acts[#acts + 1] = { id = "move:bag", label = lang.format("items.inventory.moveTo", api.bagName(p)) }
        end
        if which ~= "trunk" and p.trunk and not p.takeOnly then
            acts[#acts + 1] = { id = "move:trunk", label = lang.format("items.inventory.moveTo", sideTitle(p)) }
        end
        return acts
    end

    -- pockets, bag or side container: the list's rows with the actions the list gives them there
    local function storeBox(p, boxId, title, rows, cap, which)
        local box = { id = boxId, kind = boxId, title = title, room = cap and cap.size or nil, items = {} }
        local side = which == "trunk" and (p.takeOnly or p.machine) or nil
        local droppable = which == "inventory" or nil
        for _, it in ipairs(rows or {}) do
            local t = api.itemType(it.uname)
            local actions = api.itemActions(it, t, moveActionsFor(p, which), p.held, side, droppable, which == "trunk")
            local entry = { box = boxId, boxId = boxId, id = tonumber(it.id), uname = it.uname, it = it }
            box.items[#box.items + 1] = remember(entry, itemView(boxId, it, actions))
        end
        return box
    end

    local function wearable(uname)
        return (apparel and apparel.isWearable(uname)) or uname == "Clothes"
    end

    -- the hand: put away first (the gear tile's click), then where to, Wear, Drop
    local function handBox(p)
        local box = { id = "hand", kind = "hand", title = lang.text(api.slotNames.held), items = {} }
        local held = p.held
        if held then
            local acts = { { id = "put_away", label = lang.text("items.menu.putAway") } }
            acts[#acts + 1] = { id = "put_held:inventory", label = lang.text("items.inventory.storeInPockets") }
            if p.bag then
                acts[#acts + 1] =
                    { id = "put_held:bag", label = lang.format("items.inventory.storeIn", api.bagName(p)) }
            end
            if p.trunk and not p.takeOnly then
                acts[#acts + 1] =
                    { id = "put_held:trunk", label = lang.format("items.inventory.storeIn", sideTitle(p)) }
            end
            if wearable(held.uname) then
                acts[#acts + 1] = { id = "wear", label = lang.text("common.action.wear") }
            end
            acts[#acts + 1] = { id = "drop", label = lang.text("common.inventory.drop") }
            local entry = { box = "hand", boxId = "hand", id = tonumber(held.id), uname = held.uname, it = held }
            box.items[1] = remember(entry, itemView("hand", held, acts))
        end
        return box
    end

    -- one box per gear tile but the hand; the back holds the worn bag (its item id is not sent: key "gear:bag:bag")
    -- or the parachute
    local function gearBoxes(p)
        local boxes = {}
        local gear = p.gear or {}
        for _, slot in ipairs(GEAR_SLOTS) do
            local boxId = "gear:" .. slot
            local box = { id = boxId, kind = "gear", title = lang.text(api.slotNames[slot]), items = {} }
            local it, wornOn = gear[slot], slot
            if slot == "bag" then
                local bag = p.capacity and p.capacity.bag
                if bag then
                    it = { id = "bag", uname = bag.uname }
                elseif gear.parachute then
                    it, wornOn = gear.parachute, "parachute"
                end
            end
            if type(it) == "table" and it.uname then
                local detail = nil
                if slot == "armour" and type(it.data) == "table" and it.data.ap then
                    detail = tostring(it.data.ap)
                end
                local acts = { { id = "take_off", label = lang.text("items.menu.takeOff") } }
                local entry = {
                    box = "gear",
                    boxId = boxId,
                    id = tonumber(it.id),
                    uname = it.uname,
                    slot = wornOn,
                    it = it,
                }
                box.items[1] = remember(entry, itemView(boxId, it, acts, detail))
            end
            boxes[#boxes + 1] = box
        end
        return boxes
    end

    local function signature(rows)
        local parts = {}
        for i, g in ipairs(rows) do
            parts[i] = tostring(g.id) .. ":" .. tostring(g.uname) .. ":" .. tostring(g.carry)
        end
        return table.concat(parts, ",")
    end

    -- what lies within reach: a container or a machine opens first (a tap of the interact key), then the lift
    local function groundBox(rows)
        local box = { id = "ground", kind = "ground", title = lang.text("items.box.ground"), items = {} }
        box.surface = groundSurface
        for _, g in ipairs(rows) do
            local it = { id = g.id, uname = g.uname, hp = g.hp, data = g.data }
            local acts = {}
            if g.kind == "machine" then
                acts[1] = { id = "open", label = lang.text("common.action.accessMachine") }
            elseif g.kind ~= "item" then
                acts[1] = { id = "open", label = lang.text("hud.action.open") }
            end
            if g.carry or g.kind == "item" then
                acts[#acts + 1] = { id = "pickup", label = lang.text("common.action.pickUp") }
            end
            local entry = {
                box = "ground",
                boxId = "ground",
                id = g.id,
                uname = g.uname,
                kind = g.kind,
                carry = g.carry,
                it = it,
            }
            box.items[#box.items + 1] = remember(entry, itemView("ground", it, acts))
        end
        return box
    end

    -- the casualty card (protocol.ts HealthView): wounds per body part, bleeding, the needs as meters and the rest as
    -- stamps; a translated "Hunger: 50%" splits at its colon into label and value
    local PART_IDS = { "head", "torso", "armR", "armL", "groin", "legR", "legL" } -- the order of bodyParts
    local function health()
        local stats = api.stats() or {}
        local function split(text)
            local label, value = text:match("^(.-)%s*:%s*(.+)$")
            return label or text, value or ""
        end
        local parts = {}
        for i, pt in ipairs(api.bodyParts(stats)) do
            parts[i] = { id = PART_IDS[i], label = lang.text(pt.name), wounds = pt.count }
        end
        local bleed = stats.bleed or 0
        local bleedLabel, bleedText = split(lang.format("items.inventory.bleed", bleed))
        local meters = {}
        local function meter(id, text, value, tone)
            local label, shown = split(text)
            meters[#meters + 1] = { id = id, label = label, text = shown, value = value, tone = tone }
        end
        local food, thirst = stats.food or 100, stats.thirst or 100
        meter("food", lang.format("items.inventory.hunger", math.floor(food)), food, api.needTone(food))
        meter("water", lang.format("items.inventory.thirst", math.floor(thirst)), thirst, api.needTone(thirst))
        local ko = api.koChance(stats)
        meter(
            "ko",
            lang.format("items.inventory.unconscious", ko),
            ko,
            ko >= 50 and "bad" or (ko > 10 and "warn" or "ok")
        )
        local tags = {}
        for _, row in ipairs(api.statusRows(stats)) do
            tags[#tags + 1] = { label = row[1], tone = row[3] }
        end
        return {
            parts = parts,
            bleed = { on = api.isBleeding(bleed), label = bleedLabel, text = bleedText },
            meters = meters,
            tags = tags,
        }
    end

    local function texts()
        local out = {}
        for _, key in ipairs(UI_KEYS) do
            out[key] = lang.text(key)
        end
        return out
    end

    -- the page's InventoryView (protocol.ts); rows: the ground items when the caller has them already
    local function build(p, rows)
        index = {}
        local cap = p.capacity or {}
        local boxes = { handBox(p) }
        boxes[#boxes + 1] = storeBox(p, "pockets", lang.text("common.box.pockets"), p.inventory, cap.inv, "inventory")
        if p.bag then
            local bag = storeBox(p, "bag", api.bagName(p), p.bag, cap.bag, "bag")
            bag.surface = surfaces.bagLining(cap.bag and cap.bag.uname)
            boxes[#boxes + 1] = bag
        end
        if p.trunk then
            local side = storeBox(p, "side", sideTitle(p), p.trunk, cap.trunk, "trunk")
            side.takeOnly = p.takeOnly and true or nil
            side.surface = sideSurface(p)
            boxes[#boxes + 1] = side
        end
        for _, box in ipairs(gearBoxes(p)) do
            boxes[#boxes + 1] = box
        end
        rows = rows or world.groundItems(REACH)
        groundSig = signature(rows)
        groundSurface = groundUnder()
        boxes[#boxes + 1] = groundBox(rows)
        dirty = false
        revision = revision + 1
        waitingSince = waitingSince or getTickCount()
        lastView = { revision = revision, boxes = boxes, health = health(), texts = texts() }
        return lastView
    end

    local function pushUpdate(rows)
        if showing and cur and api and web then
            web.update(SCREEN, build(cur, rows))
        end
    end

    -- the open inventory as text (exports.ui:inventoryViewText: staff spectate, the replay recorder): each box with
    -- something in it, its title and room, then one item a line
    local function viewText()
        if not showing or not lastView then
            return ""
        end
        local lines = {}
        for _, box in ipairs(lastView.boxes) do
            if #box.items > 0 or box.room then
                local head = tostring(box.title)
                if box.room then
                    local used = 0
                    for _, it in ipairs(box.items) do
                        used = used + (tonumber(it.size) or 1)
                    end
                    head = string.format("%s (%d/%d)", head, used, tonumber(box.room) or 0)
                end
                lines[#lines + 1] = head
                for _, it in ipairs(box.items) do
                    local detail = it.detail and (" (" .. tostring(it.detail) .. ")") or ""
                    lines[#lines + 1] = "    " .. tostring(it.name) .. detail
                end
            end
        end
        return table.concat(lines, "\n")
    end

    -- Closing -------------------------------------------------------------------------------------------------------

    local function killTimers()
        if isTimer(ticker) then
            killTimer(ticker)
        end
        if isTimer(refreshTimer) then
            killTimer(refreshTimer)
        end
        ticker, refreshTimer = nil, nil
    end

    -- what closing the list does (uiListClosed in client/inventory.lua): the side container is let go
    local function finish(keepContainer)
        local was = showing
        if not keepContainer and showing and cur and cur.trunk then
            triggerServerEvent("trunkCloseRequested", localPlayer)
        end
        waitingSince, painted = nil, revision
        quietUntil = quietFrom + QUIET_MS
        showing, cur, lastView, index, heldNow, pending, queue = false, nil, nil, {}, nil, nil, {}
        toldBusy = "" -- the page makes its inventory anew on the next open
        killTimers()
        if was then
            triggerEvent("webInventoryClosed", localPlayer)
        end
    end

    -- the input goes back at once; the page fades out (lib webview), or with instant is gone this frame
    local function close(instant)
        local was = showing
        finish()
        if web and (was or web.isOpen(SCREEN)) then
            web.close(SCREEN, instant == true)
        end
    end

    -- Requests ------------------------------------------------------------------------------------------------------

    -- a step that runs the list's row action instead of one server event; event: the one it triggers
    local function runStep(itemId, actionId)
        local event = ACTION_EVENTS[actionId]
            or (actionId:find("^move:") and "itemContainerMoveRequested")
            or (actionId:find("^put_held:") and "itemPutAwayRequested")
            or actionId
        return {
            event = event,
            run = function()
                api.runAction(itemId, actionId, true)
            end,
        }
    end

    local function fire(step)
        local event = step.event or step[1]
        if pending then
            pending.event = event
        end
        if QUIET[event] then
            quietFrom = getTickCount()
        end
        if step.run then
            return step.run()
        end
        triggerServerEvent(step[1], localPlayer, unpack(step, 2, step.n))
    end

    local function reasonText(reason)
        if reason == "HANDS_FULL" or reason == "TAKE_ONLY" or reason == "NOT_IN_CONTAINER" then
            return (api.toastText(reason))
        elseif reason == "HAND_EMPTY" then
            return lang.text("items.inventory.handNotEmpty")
        elseif reason == "NOT_WORN_THERE" then
            return lang.text("items.inventory.notWornThere")
        elseif reason == "CANNOT_LIFT" then
            return lang.text("items.inventory.cannotPickUp")
        end
        return nil -- "SAME": nothing to do, the page is shown what is
    end

    -- the page is told which request waits for the game's answer (none: ""), so a slow answer shows on the item
    local function tellBusy()
        local key = pending and pending.key or ""
        if showing and web and key ~= toldBusy then
            toldBusy = key
            web.event(SCREEN, "busy", { key = tostring(key) })
        end
    end

    -- a job's plan is made when it starts, from the state the answers to the jobs before it brought
    local function start(job)
        local plan, reason = job.make()
        if not plan then
            local text = reasonText(reason)
            if text then
                refuse(job.key, text)
            else
                pushUpdate()
            end
            return false
        end
        pending = { key = job.key, steps = plan.steps, wait = plan.wait, at = getTickCount() }
        tellBusy()
        fire(plan.steps[1])
        if plan.close and showing then
            close()
        end
        return true
    end

    local function nextJob()
        pending = nil
        while showing and #queue > 0 do
            if start(table.remove(queue, 1)) then
                return
            end
        end
        tellBusy()
    end

    local function enqueue(key, make)
        if #queue >= QUEUE_MAX then
            return
        end
        queue[#queue + 1] = { key = key, make = make }
        if not pending then
            nextJob()
        end
    end

    -- the hand changed (held) or a fresh inventory came (fresh): a drag through the hand goes on to its second step
    -- once the hand holds the item, any other request is answered by the fresh inventory
    local function progress(held, fresh)
        if not pending then
            return
        end
        local w = pending.wait
        if w then
            local matches = held
                and ((w.id and tonumber(held.id) == tonumber(w.id)) or (not w.id and held.uname == w.uname))
            if matches then
                pending.wait = nil
                pending.at = getTickCount()
                fire(pending.steps[2])
            end
            return
        end
        if fresh then
            nextJob()
        end
    end

    local function stateNow()
        local p = cur or {}
        return {
            handEmpty = not heldNow,
            hasBag = p.bag and true or false,
            side = p.trunk and true or false,
            takeOnly = p.takeOnly and true or false,
            slotFor = apparel and apparel.slotFor,
        }
    end

    local function move(key, to)
        enqueue(key, function()
            local src = index[key]
            if not src then
                return nil, "NOT_IN_CONTAINER"
            end
            return itemview.plan(src, to, stateNow())
        end)
    end

    -- a job of one step; closes: the page closes once it went
    local function once(step, closes)
        return function()
            return { steps = { step }, close = closes }
        end
    end

    local function act(key, actionId)
        local e = index[key]
        if not e then
            return refuse(key, (api.toastText("NOT_IN_CONTAINER")))
        end
        if not e.can[actionId] then
            return
        end
        if not acted then
            acted = true
            triggerEvent("webInventoryItemActed", localPlayer, e.uname, actionId)
        end
        local ev = itemview.ev
        if itemview.TARGET[e.box] then
            local t = api.itemType(e.uname)
            if CLOSES[actionId] or (actionId == "use" and not (t and t.category == "food")) then
                -- a dialog or a panel of its own (a Note, a radio's settings): the page goes as the list went, and the
                -- inventory a use answers with does not open it again
                if actionId == "use" then
                    quietFrom = getTickCount()
                end
                close()
                return api.runAction(e.id, actionId, true)
            end
            return enqueue(key, once(runStep(e.id, actionId)))
        elseif e.box == "hand" then
            if actionId == "put_away" then
                return enqueue(key, once(ev("itemPutAwayRequested")))
            elseif actionId == "drop" then
                return enqueue(key, once(ev("itemDropRequested")))
            end
            -- put_held:* and wear: the list's own (wearing Clothes closed the list from the gear tile)
            return enqueue(key, once(runStep(e.id, actionId), actionId == "wear" and e.uname == "Clothes"))
        elseif e.box == "gear" then
            return enqueue(key, once(ev("itemUnwearRequested", e.slot)))
        elseif e.box == "ground" then
            if actionId == "pickup" then
                return move(key, "hand")
            end
            if e.kind == "bag" then
                return enqueue(key, once(ev("itemBagOpenRequested", e.id)))
            end
            -- a box, a fixed box or a machine opens through the interaction, which with something in hand would
            -- use that on it instead (a bag opens by its own request, whatever the hand holds)
            if heldNow then
                return refuse(key, lang.text("items.inventory.handNotEmpty"))
            end
            local selection = { candidates = { e.id }, blocked = false, deconstruct = false, door = false }
            return enqueue(key, once(ev("itemPickupRequested", selection, e.id)))
        end
    end

    onAction = function(screen, action, args)
        if screen ~= SCREEN or not showing or not api or type(args) ~= "table" then
            return
        end
        if action == "painted" then
            local n = args.revision
            if type(n) == "number" and n > painted and n <= revision then
                painted = n
                waitingSince = n < revision and getTickCount() or nil
                web.reveal()
            end
            return
        end
        if type(args.key) ~= "string" then
            return
        end
        if action == "move" and type(args.to) == "string" then
            move(args.key, args.to)
        elseif action == "act" and type(args.id) == "string" then
            act(args.key, args.id)
        end
    end

    onClosed = function(screen)
        if screen == SCREEN and showing then
            finish()
        end
    end

    -- Following the state ---------------------------------------------------------------------------------------------

    local function tick()
        if not showing then
            return
        end
        if waitingSince then
            if isMainMenuActive() or web.isMinimized() then
                waitingSince = getTickCount()
            elseif getTickCount() - waitingSince > FRAME_TIMEOUT_MS then
                -- Keep the server's side container open for the list. Reload the page
                -- for next time, never draw or interact with its last frozen picture.
                local payload = cur
                finish(true)
                web.close(SCREEN, true)
                web.reload()
                api.fallback(payload)
                return
            end
        end
        if pending and getTickCount() - pending.at > (pending.wait and CHAIN_MS or REQUEST_MS) then
            -- unanswered (a request the server let pass without a word): the page is shown what is
            pending = nil
            pushUpdate()
            nextJob()
        end
        if groundUnder() ~= groundSurface then
            dirty = true
        end
        local rows = world.groundItems(REACH)
        if dirty or signature(rows) ~= groundSig then
            pushUpdate(rows)
        end
    end

    -- From client/inventory.lua's inventoryOpened: true when the page shows it (an update while it is up, or it
    -- opens); false leaves it to the list (a refresh with nothing shown, or no page on this client)
    local function takes(p)
        if type(p) ~= "table" or not api then
            return false
        end
        if showing then
            if isTimer(refreshTimer) then
                killTimer(refreshTimer)
                refreshTimer = nil
            end
            cur, heldNow = p, p.held or nil
            web.update(SCREEN, build(p))
            progress(heldNow, true)
            return true
        end
        if p.refresh or not wants() then
            return false
        end
        if getTickCount() < quietUntil then
            return true -- the answer to a take or use made just before the page closed: the list would not open either
        end
        closeUiList()
        waitingSince, painted = nil, revision
        cur, heldNow = p, p.held or nil
        if web.open(SCREEN, build(p)) == false then
            cur, lastView, index, heldNow = nil, nil, {}, nil
            return false
        end
        showing, acted = true, false
        ticker = setTimer(tick, TICK_MS, 0)
        triggerEvent("webInventoryOpened", localPlayer, p.bag and true or false)
        return true
    end

    addEventHandler("heldItemChanged", root, function(item)
        if not showing then
            return
        end
        heldNow = item or nil
        progress(heldNow, false)
        -- a pickup or a drop sends no inventory: one is asked for unless it comes by itself
        if isTimer(refreshTimer) then
            killTimer(refreshTimer)
        end
        refreshTimer = setTimer(function()
            refreshTimer = nil
            if showing then
                triggerServerEvent("inventoryOpenRequested", localPlayer, true)
            end
        end, REFRESH_MS, 1)
    end)

    -- a refusal while a request waits: the page is told with the toast's own text (the toast shows as well); only a
    -- code the request's handler can send counts (itemview.refuses), not a warning that came by itself
    addEventHandler("toastShown", root, function(code)
        if not showing or not pending or not api or not itemview.refuses(pending.event, code) then
            return
        end
        refuse(pending.key, (api.toastText(code)))
        nextJob()
    end)

    addEventHandler("characterStatsSynced", root, function()
        if showing then
            dirty = true
        end
    end)

    -- knocked out or dead: the inventory goes
    addEventHandler("knockedOut", root, function(durationMs)
        if showing and (tonumber(durationMs) or 0) > 0 then
            close(true)
        end
    end)

    addEventHandler("onClientPlayerWasted", localPlayer, function()
        if showing then
            close(true)
        end
    end)

    -- the inventory key (hud's "inventory" bind, Tab unless rebound) puts it away again: while the page has the
    -- keyboard the bind does not get the press, so the key is caught here and kept from the bind
    addEventHandler("onClientKey", root, function(key, press)
        if not press or not showing or isMTAWindowActive() or isConsoleActive() then
            return
        end
        if (getCommandsBoundToKey(key, "down") or {}).inventory == nil then
            return
        end
        cancelEvent()
        close()
    end)

    addEventHandler("onClientResourceStart", resourceRoot, function()
        ensureWeb()
    end)

    addEventHandler("onClientResourceStop", resourceRoot, function()
        if showing and web then
            web.close(SCREEN, true)
            triggerEvent("webInventoryClosed", localPlayer)
        end
    end)

    return {
        bind = function(a)
            api = a
        end,
        takes = takes,
        close = function()
            close()
        end,
        isOpen = function()
            return showing
        end,
        viewText = viewText,
    }
end
