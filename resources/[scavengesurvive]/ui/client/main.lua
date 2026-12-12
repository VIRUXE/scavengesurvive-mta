-- dx UI kit entry: the shared canvas, the render loop and the exports (global wrappers).
-- The widgets are modules read from the downloaded files; docs/ui-reference-samp.md has the numbers.
local function loadModule(path)
    local f = fileOpen(path, true)
    local src = fileRead(f, fileGetSize(f))
    fileClose(f)
    return assert(loadstring(src, "=ui/" .. path))()
end
local canvas = loadModule("shared/logic/canvas.lua")
local dialog = loadModule("shared/logic/dialog.lua")
local sw, sh = guiGetScreenSize()
local ctx = { canvas = canvas, dialog = dialog, info = loadModule("shared/logic/info.lua"), c = canvas.new(sw, sh) }
-- the widgets' own labels (default buttons) in the player's language; callers translate the texts they pass
ctx.tr = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")().text
ctx.draw = loadModule("client/draw.lua")(ctx)
local notes = loadModule("client/webnotes.lua")()
local list = loadModule("client/list.lua")(ctx)
local dialogbox = loadModule("client/dialogbox.lua")(ctx)
local info = loadModule("client/info.lua")(ctx)

addEventHandler("onClientRender", root, function()
    if list.isOpen() then
        list.draw()
    end
    if dialogbox.isOpen() then
        dialogbox.draw()
    end
end)

-- the server side (server/main.lua) sends the tips of players who have them on
addEventHandler("helpTipShown", localPlayer, function(text, footer, ms)
    notes.tipShow(text, footer, ms)
end)

addEventHandler("helpTipHidden", localPlayer, function()
    notes.tipHide()
end)

-- the resource asking through an export (hints it puts up with ms 0 are its own to take away)
local function caller()
    return sourceResource and getResourceName(sourceResource) or getResourceName(getThisResource())
end

-- Exports (MTA needs global functions): other resources call exports.ui:actionText(...) etc.
-- text, ms, optional tone ("bad": a refusal, in red), optional slot. With ms above 0 it is a toast over everything;
-- with ms 0 it is a hint that stays, the base of (calling resource, slot or "default"), shown while no toast is.
function actionTextShow(text, ms, tone, slot)
    return notes.actionText(text, ms, tone, caller(), slot)
end

-- With a slot: only that base of the calling resource. Without: its toast showing and its "default" base.
function actionTextHide(slot)
    return notes.actionHide(caller(), slot)
end

-- Older name kept for callers: a 3 s action text (the colour arguments are ignored, upstream is always white).
function toast(text)
    return notes.actionText(text, 3000, nil, caller())
end

-- help tip (webnotes.lua): body, optional footer line, ms (0 keeps it until hidden)
function tipShow(text, footer, ms)
    return notes.tipShow(text, footer, ms)
end

function tipHide()
    return notes.tipHide()
end

-- the help tip is on screen (hud steps its skill bars aside from it)
function tipIsShown()
    return notes.tipShown()
end

function progressStart(label, durationMs)
    return notes.progressStart(label, durationMs)
end

function progressCancel()
    return notes.progressCancel()
end

function listOpen(listId, title, rows, buttons)
    return list.open(listId, title, rows, buttons)
end

function listUpdate(listId, rows, title)
    return list.update(listId, rows, title)
end

-- The inventory is a web page of items' own (client/webinventory.lua): for every caller asking whether a window is
-- open, closing it, or what it shows, it counts as the open list. A stopped items is not asked.
local function webInventoryOpen()
    local items = getResourceFromName("items")
    return items and getResourceState(items) == "running" and exports.items:webInventoryIsOpen() == true or false
end

function listClose()
    local closedWeb = false
    if webInventoryOpen() then
        closedWeb = exports.items:closeWebInventory() == true
    end
    return list.close() or closedWeb
end

-- the open list as text (staff spectate mirrors it, the replay recorder records it): only the inventory, or any list
-- when `any` is true
function inventoryViewText(any)
    local text = list.inventoryViewText(any == true)
    if text == "" and webInventoryOpen() then
        local web = exports.items:webInventoryViewText()
        return type(web) == "string" and web or ""
    end
    return text
end

function listIsOpen()
    return list.isOpen() or webInventoryOpen()
end

-- msgbox / input / password dialogs (dialogbox.lua); the answer arrives as uiDialogResponded(id, accepted, text)
local shownDialog = nil -- { id, title, body } of the dialog opened last, for dialogViewText

function dialogOpen(id, style, title, body, left, right)
    local ok = dialogbox.open(id, style, title, body, left, right)
    if ok then
        shownDialog = { id = id, title = tostring(title or ""), body = tostring(body or "") }
    end
    return ok
end

function dialogSetBody(id, body)
    local ok = dialogbox.setBody(id, body)
    if ok and shownDialog and shownDialog.id == id then
        shownDialog.body = tostring(body or "")
    end
    return ok
end

function dialogSetButtons(id, left, right)
    return dialogbox.setButtons(id, left, right)
end

function dialogClose()
    return dialogbox.close()
end

function dialogIsOpen()
    return dialogbox.isOpen()
end

-- the open dialog's title and text, for the replay recorder; never what is being typed into it
function dialogViewText()
    if not dialogbox.isOpen() or not shownDialog then
        return ""
    end
    return shownDialog.title .. "\n" .. shownDialog.body
end

-- read-only information windows (info.lua); the server side is exports.ui:showInfo
addEventHandler("infoShown", localPlayer, function(spec)
    info.show(spec)
end)
