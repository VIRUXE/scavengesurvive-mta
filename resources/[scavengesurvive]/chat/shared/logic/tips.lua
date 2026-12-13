-- The rotating chat tips (upstream server/info-message.pwn sent infomessage/messages every infomessage/interval
-- minutes): server/main.lua sends the next one every chat.tip_minutes (MINUTES when unset), client/help.lua shows it.
-- Plain words like the /help window (shared/logic/help.lua), one chat line each (under about 110 characters), true to
-- the wiki; {interact}, {putaway} and {dropitem} stand for the player's own keys (help.fill).
-- lang:begin
local TIPS = {
    "chat.tips.newHere",
    "chat.tips.oneLife",
    "chat.tips.wounds",
    "chat.tips.bleeding",
    "chat.tips.dirtyBandage",
    "chat.tips.antibiotics",
    "chat.tips.rawFood",
    "chat.tips.salty",
    "chat.tips.campfire",
    "chat.tips.holdBag",
    "chat.tips.giveItem",
    "chat.tips.drawGun",
    "chat.tips.slots",
    "chat.tips.bothHands",
    "chat.tips.recipes",
    "chat.tips.defences",
    "chat.tips.keypad",
    "chat.tips.carStart",
    "chat.tips.carEngine",
    "chat.tips.carLights",
    "chat.tips.petrol",
    "chat.tips.carMoved",
    "chat.tips.carLock",
    "chat.tips.loot",
    "chat.tips.supplyDrop",
    "chat.tips.quitHurt",
    "chat.tips.raiseHands",
    "chat.tips.channels",
    "chat.tips.radio",
    "chat.tips.language",
    "chat.tips.report",
    "chat.tips.bug",
    "chat.tips.tooltips",
}
-- lang:end

return { MINUTES = 5, TIPS = TIPS }
