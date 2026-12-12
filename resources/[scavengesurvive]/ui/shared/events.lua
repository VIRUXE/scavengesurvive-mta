-- server to client
addEvent("helpTipShown", true)
addEvent("helpTipHidden", true)
addEvent("infoShown", true)
addEvent("webviewPageReported", true) -- lib webview: the page started, or an error in it

-- client-local
addEvent("uiListActionSelected", false)
addEvent("uiListActionsOpened", false) -- a row's actions dialog opened (listId, rowId)
addEvent("uiListClosed", false)
addEvent("uiDialogResponded", false)
addEvent("webuiMessageSent", false) -- lib webview: a message from the notes page
