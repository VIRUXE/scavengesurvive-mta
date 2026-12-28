-- Global chat <-> Discord #in-game-chat, and join-part activity -> Discord #join-part.
-- Transport is the third-party discord resource (botder/mtasa-discord-bot, installed outside this repo with its
-- Node relay, see docs/runbooks/discord-bridge.md). Only global chat and player connection events cross.

local function loadFile(path)
    local f = assert(fileOpen(path, true), "discordchat: cannot open " .. path)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=discordchat/" .. path))()
end

local logic = loadFile("shared/logic/discordchat.lua")

local function bridge()
    local res = getResourceFromName("discord")
    return res and getResourceState(res) == "running" and res
end

local function getJoinPartChannel()
    local val = get("joinPartChannel")
    return (type(val) == "string" and val ~= "") and val or "1564285345426833608"
end

local function getInGameChatChannel()
    local val = get("inGameChatChannel")
    return (type(val) == "string" and val ~= "") and val or "in-game-chat"
end

local function getStaffChannel()
    local val = get("staffChannel")
    return (type(val) == "string" and val ~= "") and val or "1563498523507425421"
end

local function getDeathsChannel()
    local val = get("deathsChannel")
    return (type(val) == "string" and val ~= "") and val or "deaths"
end

addEventHandler("characterDeathLogged", root, function(playerName, cause, killerName)
    local res = bridge()
    if not res then
        return
    end
    local victim = logic.strip(playerName)
    local causeText = logic.strip(cause):gsub("^%l", string.upper)
    local killer = type(killerName) == "string" and logic.strip(killerName) or nil
    if victim == "" then
        return
    end
    local text = string.format(
        ":skull: **%s** died%s\n**Cause:** %s · <t:%d:F>",
        victim,
        killer and (" to **" .. killer .. "**") or "",
        causeText ~= "" and causeText or "Unknown",
        getRealTime().timestamp
    )
    call(res, "send", "staff.log", { text = text, channel = getDeathsChannel() })
end)

local spawnImages = loadFile("shared/spawn_images.lua")

local function calibreName(id)
    return exports.data:calibreName(id)
end

local function getSpawnsChannel()
    local val = get("spawnsChannel")
    return (type(val) == "string" and val ~= "") and val or "1572010791199055962"
end

local function spawnImageBase()
    local base = get("spawnImageBase")
    return (type(base) == "string" and base ~= "") and base or "https://dl.scavengesurvive-reborn.com/images/"
end

local function postSpawn(res, embed)
    if embed then
        call(res, "send", "spawn.post", { channel = getSpawnsChannel(), embed = embed })
    end
end

-- #spawns: one embed per vehicle or loot item, the region only (no coordinates).
addEventHandler("vehicleRefillSpawned", root, function()
    local res = bridge()
    if not res or not isElement(source) then
        return
    end
    local x, y, z = getElementPosition(source)
    local vt = exports.data:vehicleType(getElementData(source, "vehicles.type"))
    postSpawn(res, logic.vehicleSpawnEmbed(vt, getZoneName(x, y, z, true)))
end)

function logItemSpawn(playerName, itemUname, itemId, zone)
    local res = bridge()
    if not res then
        return false
    end
    local packet, payload = logic.itemSpawnPayload(playerName, itemUname, itemId, zone, getStaffChannel())
    if packet and payload then
        call(res, "send", packet, payload)
        return true
    end
    return false
end

function sendStaffLog(text)
    local res = bridge()
    if not res then
        return false
    end
    local packet, payload = logic.staffLogPayload(text, getStaffChannel())
    if packet and payload then
        call(res, "send", packet, payload)
        return true
    end
    return false
end

-- The bug tracker's forum mirror (staff/server/bugs.lua, the relay's library/BugForum.js): bug.post makes a forum
-- post, bug.status sets its tag, title and archived state, bug.message adds a line to its thread.
local BUG_PACKETS = { ["bug.post"] = true, ["bug.status"] = true, ["bug.message"] = true }
function sendBugForum(packet, payload)
    local res = bridge()
    if not res or not BUG_PACKETS[packet] or type(payload) ~= "table" then
        return false
    end
    call(res, "send", packet, payload)
    return true
end

-- The staff channel's /screenshot (staff/server/discordshots.lua, the relay's library/StaffScreenshot.js).
local SHOT_PACKETS = { ["shot.result"] = true, ["shot.names"] = true }
function sendStaffShot(packet, payload)
    local res = bridge()
    if not res or not SHOT_PACKETS[packet] or type(payload) ~= "table" then
        return false
    end
    call(res, "send", packet, payload)
    return true
end

addEventHandler("discordMembersQueried", root, function(request, query)
    local res = bridge()
    if res then
        call(res, "send", "chat.members.lookup", { request = request, query = query })
    else
        triggerEvent("discordMembersReturned", root, request, {})
    end
end)

addEventHandler("globalChatSent", root, function(text, original)
    local res = bridge()
    if res and getElementType(source) == "player" then
        call(res, "send", "chat.message.text", {
            author = logic.strip(getPlayerName(source)),
            text = logic.strip(text),
            -- Only mentions the player explicitly typed can ping. Translation and colour stripping can change text.
            original = type(original) == "string" and original or "",
        })
    end
end)

-- Posted once auth knows the player's language (the join line shows it).
addEventHandler("playerJoinAnnounced", root, function(code)
    local res = bridge()
    if not res then
        return
    end
    local name = getPlayerName(source)
    local langName = exports.data:languageName(code)
    for _, channel in ipairs({ getJoinPartChannel(), getInGameChatChannel() }) do
        local payload = logic.joinPayload(name, channel, langName)
        -- seconds from connect to every client resource running (auth's auth.loadS); absent if still loading
        local loadS = getElementData(source, "auth.loadS")
        if payload and type(loadS) == "number" then
            payload.load = loadS
        end
        if payload then
            call(res, "send", "player.join", payload)
        end
    end
end)

addEventHandler("onPlayerQuit", root, function(quitType, reason, responsible)
    local res = bridge()
    if not res then
        return
    end
    -- never announced as joined (left the login dialog, failed login): no leave line either; bans still post
    if quitType ~= "Banned" and getElementData(source, "auth.joinAnnounced") ~= true then
        return
    end
    local respName = false
    if isElement(responsible) then
        if getElementType(responsible) == "player" then
            respName = getPlayerName(responsible)
        else
            respName = "Console"
        end
    end
    local packet, payload = logic.quitPayload(getPlayerName(source), quitType, reason, respName, getJoinPartChannel())
    if packet and payload then
        call(res, "send", packet, payload)
    end
end)

addEventHandler("onPlayerChangeNick", root, function(previous, nick)
    local res = bridge()
    if not res then
        return
    end
    local payload = logic.nickChangePayload(previous, nick, getJoinPartChannel())
    if payload then
        call(res, "send", "player.nickchange", payload)
    end
end)

-- what the forum sends back (a post's thread id, a member's message in a bug thread, a tag changed by hand, a post
-- a member opened on Discord)
local BUG_ANSWERS = { ["bug.posted"] = true, ["bug.reply"] = true, ["bug.tagged"] = true, ["bug.opened"] = true }
addEventHandler("onDiscordPacket", root, function(packet, payload)
    if packet == "chat.members.results" and type(payload) == "table" then
        if type(payload.request) == "string" and type(payload.names) == "table" then
            triggerEvent("discordMembersReturned", root, payload.request, payload.names)
        end
        return
    end
    if BUG_ANSWERS[packet] and type(payload) == "table" then
        return triggerEvent("discordBugPacketReceived", root, packet, payload)
    end
    if packet == "shot.take" or packet == "shot.players" then
        return triggerEvent("discordShotPacketReceived", root, packet, payload)
    end
    if packet ~= "text.message" or type(payload) ~= "table" then
        return
    end
    local author = type(payload.author) == "table" and logic.strip(payload.author.name) or ""
    local text = type(payload.message) == "table"
            and logic.strip(payload.message.text):gsub("^%s+", ""):gsub("%s+$", "")
        or ""
    if author == "" or text == "" then
        return
    end
    exports.chat:sendGlobalExternal("Discord", author, text)
end)

-- lootSpawned is emitted only after the scarcity-budget placement transaction commits.
addEventHandler("lootSpawned", root, function(spawnId, _, spawnedItems)
    local res = bridge()
    if not res or type(spawnedItems) ~= "table" then
        return
    end
    local channel = get("itemRespawnsChannel") or "1567306210561237032"
    for _, item in ipairs(spawnedItems) do
        local def = exports.data:itemType(item.u)
        local area = getZoneName(item.x, item.y, item.z, false)
        local region = getZoneName(item.x, item.y, item.z, true)
        local text = string.format(
            "**%s** (`%s`)\n%s · %s\n**Coordinates:** `X %.3f · Y %.3f · Z %.3f`\n**Spawn point:** `%s` · <t:%d:T>",
            def and def.name or item.u,
            item.u,
            area,
            region,
            item.x,
            item.y,
            item.z,
            tostring(spawnId),
            getRealTime().timestamp
        )
        call(res, "send", "staff.log", { text = text, channel = channel })
        postSpawn(res, logic.itemSpawnEmbed(def, item.u, region, spawnImages, spawnImageBase(), calibreName))
    end
end)
