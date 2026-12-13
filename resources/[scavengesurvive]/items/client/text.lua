-- The Note and Sign dialogs (upstream item/note.pwn, item/sign.pwn, #136): the server opens them (noteOpened,
-- signEditOpened) and the answer goes back with the item id it was opened for. A blank note takes a message
-- (Done / Cancel); a written note shows it (Close / Tear); a sign takes its text (Accept / Close). A body's
-- name and reason (bodyInspected, #139) is a plain message box.
return function(machines)
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")()
    local L = lang.text
    local NOTE_ID, SIGN_ID, MACHINE_ID = "items:note", "items:sign", "items:machine"
    local open = nil -- { kind = "note" | "sign" | "machine", itemId, written }
    -- lang:begin
    local SIGN_BODY = "items.sign.body"
    local TITLES =
        { scrap = "items.machine.scrapTitle", refine = "items.machine.refineTitle", water = "items.machine.waterTitle" }
    local MACHINE = "items.machine.title"
    -- lang:end

    addEventHandler("noteOpened", localPlayer, function(itemId, text)
        open = { kind = "note", itemId = itemId, written = text ~= "" }
        if text == "" then
            local prompt = L("items.note.writePrompt")
            exports.ui:dialogOpen(
                NOTE_ID,
                "input",
                L("items.note.title"),
                prompt,
                L("common.tweak.done"),
                L("common.action.cancel")
            )
        else
            exports.ui:dialogOpen(
                NOTE_ID,
                "msgbox",
                L("items.note.title"),
                text,
                L("common.help.close"),
                L("items.note.tear")
            )
        end
    end)

    addEventHandler("signEditOpened", localPlayer, function(itemId)
        open = { kind = "sign", itemId = itemId }
        exports.ui:dialogOpen(
            SIGN_ID,
            "input",
            L("items.sign.title"),
            L(SIGN_BODY),
            L("common.prompt.accept"),
            L("common.help.close")
        )
    end)

    addEventHandler("bodyInspected", localPlayer, function(name, reason)
        exports.ui:dialogOpen("items:body", "msgbox", name, L(reason), L("common.help.close"), "")
    end)

    addEventHandler("potInspected", localPlayer, function(status)
        exports.ui:dialogOpen("items:pot", "msgbox", L("items.plant.potTitle"), status, L("common.help.close"), "")
    end)

    -- a machine's menu (#145, upstream machine.pwn _mach_HoldInteract): Start cooks what is inside
    addEventHandler("machineMenuShown", localPlayer, function(itemId, kind, fuel)
        open = { kind = "machine", itemId = itemId }
        local body = machines.menuBody(kind, tonumber(fuel) or 0)
        exports.ui:dialogOpen(
            MACHINE_ID,
            "msgbox",
            L(TITLES[kind] or MACHINE),
            body,
            L("items.machine.start"),
            L("common.action.cancel")
        )
    end)

    addEventHandler("uiDialogResponded", root, function(id, accepted, text)
        local o = open
        if not o then
            return
        end
        if id == NOTE_ID and o.kind == "note" then
            open = nil
            if o.written then
                if not accepted then
                    triggerServerEvent("noteTearRequested", localPlayer, o.itemId)
                end
            elseif accepted and tostring(text or "") ~= "" then
                triggerServerEvent("noteWritten", localPlayer, o.itemId, tostring(text))
            end
        elseif id == SIGN_ID and o.kind == "sign" then
            open = nil
            if accepted and tostring(text or "") ~= "" then
                triggerServerEvent("signTextSubmitted", localPlayer, o.itemId, tostring(text))
            end
        elseif id == MACHINE_ID and o.kind == "machine" then
            open = nil
            if accepted then
                triggerServerEvent("machineStartRequested", localPlayer, o.itemId)
            end
        end
    end)
end
