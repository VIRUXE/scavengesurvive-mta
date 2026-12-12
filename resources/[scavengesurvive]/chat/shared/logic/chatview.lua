-- What the web chat makes of a chat box line, pure. Resources print their lines with outputChatBox as they always
-- did (colour arguments, "#RRGGBB" codes in the text, upstream's " >  " prefix); the web chat shows such a line as a
-- notice and keeps only what the colours meant: red is harm or refusal, amber a warning, any other colour inside a
-- line marks a value (docs/ui-style.md rule 5: colour is information).

-- "bad", "warn" or nil for a colour
local function tone(r, g, b)
    if r >= 170 and g <= 140 and b <= 140 then
        return "bad"
    end
    if r >= 200 and g >= 110 and g <= 190 and b <= 90 then
        return "warn"
    end
    return nil
end

-- whether a colour code inside a line marks its stretch: not white, grey or the usual yellow of a server line
local function marks(r, g, b)
    local grey = math.abs(r - g) <= 24 and math.abs(g - b) <= 24
    local yellow = r >= 230 and g >= 200 and b <= 90
    return not grey and not yellow
end

-- text without its colour codes
local function plain(text)
    return (tostring(text or ""):gsub("#%x%x%x%x%x%x", ""))
end

-- A chat box line as a notice: { kind = "notice", text, tone, parts = { { text, strong, tone } } } (parts only when
-- some stretch is marked), or nil for a line with nothing to read. r, g, b are the line's own colour.
local function notice(text, r, g, b)
    text = tostring(text or "")
    local whole = plain(text):gsub("^%s*>%s+", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if whole == "" then
        return nil
    end
    local base = tone(tonumber(r) or 255, tonumber(g) or 255, tonumber(b) or 255)
    local parts, marked = {}, false
    local at, strong, own = 1, false, nil
    local function add(piece)
        if piece ~= "" then
            parts[#parts + 1] = { text = piece, strong = strong or nil, tone = own }
            marked = marked or strong or own ~= nil
        end
    end
    while true do
        local s, e, hex = text:find("#(%x%x%x%x%x%x)", at)
        if not s then
            add(text:sub(at))
            break
        end
        add(text:sub(at, s - 1))
        local cr, cg, cb = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
        own = tone(cr, cg, cb)
        strong = own == nil and marks(cr, cg, cb)
        at = e + 1
    end
    if parts[1] then
        parts[1].text = parts[1].text:gsub("^%s*>%s+", ""):gsub("^%s+", "")
    end
    return { kind = "notice", text = whole, tone = base, parts = marked and parts or nil }
end

return { tone = tone, plain = plain, notice = notice }
