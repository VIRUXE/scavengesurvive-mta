-- luacheck: max line length 260
-- The production catalog of the recipe browser: what machines, cooking and gathering make, derived from the
-- gameplay rules. Read on the client (the /recipes window, exports.items:getProductionRecipes) and on the server
-- (the Discord copy of the window, crafting's recipe export), so it takes everything as arguments:
-- build({ tr = key -> text in the reader's language, format = (key, ...) -> that text string.format'ed (lang.format),
--         unames = exports.data:itemTypes() (the unames in order), itemType = uname -> exports.data:itemType(uname),
--         machines, cooking, gardening, small, fishing = the logic modules })

local function build(ctx)
    local tr, format = ctx.tr, ctx.format
    -- a key's text, formatted with the arguments when there are any
    local function L(key, ...)
        if select("#", ...) == 0 then
            return tr(key)
        end
        return format(key, ...)
    end
    local machines, cooking, gardening, small, fishing =
        ctx.machines, ctx.cooking, ctx.gardening, ctx.small, ctx.fishing
    local out = {}
    local function add(id, kind, result, inputs, equipment, instructions)
        out[#out + 1] = {
            name = id,
            kind = kind,
            result = { uname = result, count = 1 },
            ingredients = inputs or {},
            tool = equipment,
            instructions = instructions,
        }
    end
    local function ingredient(uname, count, keep)
        return { uname = uname, count = count or 1, keep = keep }
    end
    for uname, value in pairs(machines.SCRAP) do
        add(
            "scrap:" .. uname,
            "machines",
            machines.RESULTS.scrap,
            { ingredient(uname) },
            "ScrapMachine",
            L("items.recipe.scrapValue", value, machines.MAX_ITEMS - 1)
        )
    end
    add(
        "refine",
        "machines",
        "RefinedMetal",
        { ingredient("ScrapMetal") },
        "RefineMachine",
        L("items.recipe.scrapMetal")
    )
    add("purify", "machines", "Bottle", { ingredient("Bottle") }, "WaterMachine", L("items.recipe.seaWater"))
    local machineHelp =
        L("items.recipe.machinePetrol", machines.FUEL_PER_ITEM, machines.COOK_S_PER_ITEM, machines.COOK_JITTER_S)
    for _, r in ipairs(out) do
        r.instructions = r.instructions .. "\n\n" .. machineHelp
    end
    for _, uname in ipairs(ctx.unames) do
        if cooking.canCook(ctx.itemType(uname)) then
            for _, cooker in ipairs({ "Campfire", "Barbecue" }) do
                local text = L(
                    "items.recipe.cooker",
                    tostring(cooker == "Campfire" and cooking.CAMPFIRE_COOK_S or cooking.BBQ_COOK_S)
                )
                if cooker == "Barbecue" then
                    text = text .. "\n" .. L("items.recipe.grill", cooking.PETROL_PER_FILL, cooking.FUEL_PER_FILL)
                end
                add("cook:" .. cooker .. ":" .. uname, "cooking", uname, { ingredient(uname) }, cooker, text)
            end
        end
    end
    for i, seed in ipairs(gardening.SEEDS) do
        if seed.crop then
            add(
                "grow:" .. i,
                "gathering",
                seed.crop,
                { ingredient(gardening.BAG), ingredient(gardening.POT, 1, true) },
                "Knife",
                L("items.recipe.plant", seed.grows, gardening.GROW_MS / 1000)
            )
        end
    end
    add(
        "molotov:fill",
        "combine",
        small.MOLOTOV_TO,
        { ingredient(small.MOLOTOV_FROM) },
        "GasCan",
        L("items.recipe.molotov", small.MOLOTOV_LITRES)
    )
    add(
        "fishing",
        "gathering",
        fishing.CATCH,
        {},
        fishing.ROD,
        L("items.recipe.fishing", fishing.MIN_WAIT_MS / 1000, fishing.MAX_WAIT_MS / 1000)
    )
    -- world/shared/logic/trees.lua: a held Chainsaw fells GTA's trees, a felled one grows back after RESPAWN_S
    add("fell:tree", "gathering", "WoodLog", {}, "Chainsaw", L("items.recipe.chainsaw"))
    add("harvest:meat", "gathering", "Meat", {}, "Knife", L("items.recipe.knifeMeat"))
    table.sort(out, function(a, b)
        return a.name < b.name
    end)
    return out
end

return { build = build }
