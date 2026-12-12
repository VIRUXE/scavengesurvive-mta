-- Local events
addEvent("itemUseAttempted", false)
addEvent("itemMoved", false)
addEvent("itemDestroyed", false)

-- Server to client events
addEvent("toastShown", true)
addEvent("blastAnnounced", true) -- handled by items (blastShare): a charge's item damage, ahead of its explosion

-- Client to server events
addEvent("holdActionCancelRequested", true)
