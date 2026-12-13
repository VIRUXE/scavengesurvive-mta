-- The login and register dialogs as upstream showed them (accounts.pwn DisplayLoginPrompt / DisplayRegisterPrompt,
-- welcome-message.pwn): which dialog a player gets, with which language keys, what a refused attempt leads to,
-- and the welcome message a fresh account reads before playing. Pure: the server fills the keys through data's
-- t(), the client draws through ui's password/msgbox dialogs.
local prompt = {}

prompt.MAX_ATTEMPTS = 5
-- lang:begin
prompt.BUTTONS = { "common.prompt.accept", "common.prompt.leave" }
-- lang:end

-- The dialog for a mode ("login" | "register"); attempts > 0 is the "Incorrect password! N out of 5 tries" body.
function prompt.dialog(mode, name, attempts)
    if mode == "register" then
        return { titleKey = "auth.prompt.registerTitle", bodyKey = "auth.prompt.registerBody", args = { name } }
    end
    if (attempts or 0) > 0 then
        return { titleKey = "auth.prompt.loginTitle", bodyKey = "auth.prompt.wrongPassword", args = { attempts } }
    end
    return { titleKey = "auth.prompt.loginTitle", bodyKey = "auth.prompt.loginBody", args = { name } }
end

-- What follows a refused login or registration (accounts.lua codes):
-- { action = "reprompt" (mode, attempts) | "lookup" (account state changed, decide again) | "leave" (kick with the
--   grey broadcast) | "kick" (reason) | "none" (another path handles it), chatKey = language line to print first }
function prompt.onRefused(code, attempts)
    if code == "WEAK_PASSWORD" then
        return { action = "reprompt", mode = "register", chatKey = "auth.password.lengthRule" }
    elseif code == "BAD_PASSWORD" then
        if (attempts or 0) < prompt.MAX_ATTEMPTS then
            return { action = "reprompt", mode = "login", attempts = attempts }
        end
        return { action = "leave" }
    elseif code == "TOO_MANY_ATTEMPTS" then
        return { action = "leave" }
    elseif code == "NO_ACCOUNT" or code == "EXISTS" then
        return { action = "lookup" }
    elseif code == "INACTIVE" then
        return { action = "kick", reason = "auth.login.inactive" }
    elseif code == "NOT_WHITELISTED" then
        return { action = "none" }
    end
    return { action = "kick", reason = "auth.login.loadFailed" }
end

-- Welcome message (welcome-message.pwn): a message box whose only button counts down from 10 before it reads
-- Accept; closing it earlier shows it again. Upstream hardcoded the English text; its closing pointer to
-- scavenge-survive.wikia.com is gone (the wiki no longer exists). The texts are English; welcomeBody(tr) and
-- welcomeButton(n, tr) put them in the reader's language one paragraph at a time.
prompt.WELCOME_COUNTDOWN = 10
-- lang:begin
prompt.WELCOME_TITLE = "auth.prompt.welcomeTitle"
prompt.WELCOME_LINES = {
    "auth.prompt.tipFight",
    "",
    "auth.prompt.tipGroup",
    "",
    "auth.prompt.tipSupplies",
    "",
    "auth.prompt.tipUnarmed",
    "",
    "",
    "auth.prompt.rulesLine",
}
-- lang:end

-- the default tr: English, for a caller with no player to translate for
local function identity(s)
    return exports.data:t("en", s)
end

function prompt.welcomeBody(tr)
    tr = tr or identity
    local lines = {}
    for i, line in ipairs(prompt.WELCOME_LINES) do
        lines[i] = line ~= "" and tr(line) or line
    end
    return "#FFFFFF" .. table.concat(lines, "\n")
end

function prompt.welcomeButton(secondsLeft, tr)
    if (secondsLeft or 0) > 0 then
        return tostring(secondsLeft)
    end
    return (tr or identity)(prompt.BUTTONS[1])
end

return prompt
