-- Worn masks against the toxic cloud (shared/logic/masks.lua). ctx = { state, hands, destroy, world, masks, toast,
-- sendInventory, log } built by server/main.lua; a mask's condition lives in its item data and reaches the DB
-- through hands.queueData, like armour points. A mask wears two ways: by the gas breathed through it (breathed,
-- called by toxic once a second in the cloud) and, slowly, by simply being worn (the IDLE_MS timer here).
return function(ctx)
    local state, hands, destroy, world, masks = ctx.state, ctx.hands, ctx.destroy, ctx.world, ctx.masks
    local toast, sendInventory, log = ctx.toast, ctx.sendInventory, ctx.log
    local IDLE_MS = 60 * 1000
    local shown = {} -- player -> the whole % the inventory last showed, so it is resent only when that changes

    local function left(item)
        local d = item.data
        return math.ceil(tonumber(d.wear) or tonumber(d.filter) or 0)
    end

    -- What masks.breathe or masks.idle returned for the player's worn mask: a spent disposable is thrown away, a
    -- filter that ran out is announced, and the inventory hears of it when the whole % moved. idle = the wear came
    -- from plain wearing: the data is then saved only when that % moved, not every minute.
    local function applyWear(player, item, wear, idle)
        if not wear then
            return
        end
        if wear == "spent" then
            hands.setGear(player, "mask", nil)
            destroy(item.id, player, nil, "worn out")
            world.syncPlayer(player)
            shown[player] = nil
            toast(player, "MASK_SPENT")
            log.event("items.maskWorn", {
                player = player,
                item_id = item.id,
                uname = item.uname,
                spent = true,
                idle = idle or nil,
            })
            return
        end
        local now = left(item)
        local moved = shown[player] ~= now
        if not idle or moved or wear == "filter" then
            hands.queueData(item)
        end
        if wear == "filter" then
            toast(player, "FILTER_SPENT")
            log.event("items.maskWorn", {
                player = player,
                item_id = item.id,
                uname = item.uname,
                filter = 0,
                idle = idle or nil,
            })
        end
        if moved then
            shown[player] = now
            hands.publishMask(player)
            sendInventory(player)
        end
    end

    -- The player breathed gas of this strength for dt seconds: the worn mask takes its wear and the share of the
    -- gas it kept out is returned (0 without a mask).
    local function breathed(player, concentration, dt)
        local item = state.mask[player]
        if not item or not masks.spec(item.uname) then
            return 0
        end
        if masks.ensure(item, math.random) then
            hands.queueData(item)
        end
        local kept = masks.protection(item.uname, item.data)
        applyWear(player, item, masks.breathe(item, concentration, dt), false)
        return kept
    end

    -- A Filter used from the hand: it goes into the worn mask, the old one is thrown away. True when handled.
    local function useFilter(player, filterId)
        local item = state.mask[player]
        local m = item and masks.spec(item.uname)
        if not m or m.kind ~= "filtered" then
            toast(player, "FILTER_NO_MASK")
            return true
        end
        destroy(filterId, player, function(ok)
            local worn = isElement(player) and state.mask[player]
            if not ok or not worn or worn.id ~= item.id then
                return
            end
            masks.fitFilter(worn)
            hands.queueData(worn)
            shown[player] = nil
            hands.publishMask(player)
            sendInventory(player)
            toast(player, "FILTER_FITTED")
            log.event("items.filterFitted", { player = player, item_id = worn.id, uname = worn.uname })
        end, "used")
        return true
    end

    -- Plain wear: every worn mask ages a little each minute, in the gas or out of it. A staff member on duty is
    -- out of the game (as in toxic's exposure), and so is a dead body.
    local function idleTick()
        local worn = {}
        for player, item in pairs(state.mask) do
            worn[#worn + 1] = { player, item }
        end
        for _, pair in ipairs(worn) do
            local player, item = pair[1], pair[2]
            local playing = isElement(player)
                and state.mask[player] == item
                and masks.spec(item.uname)
                and not isPedDead(player)
                and getElementData(player, "staff.duty") ~= true
                and exports.character:getCharacterId(player)
            if playing then
                if masks.ensure(item, math.random) then
                    hands.queueData(item)
                end
                applyWear(player, item, masks.idle(item, IDLE_MS / 1000), true)
            end
        end
    end
    setTimer(idleTick, IDLE_MS, 0)

    addEventHandler("onPlayerQuit", root, function()
        shown[source] = nil
    end)

    return { breathed = breathed, useFilter = useFilter }
end
