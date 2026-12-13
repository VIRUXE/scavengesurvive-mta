-- Infection, drugs and the end of a treatment (#94, shared/logic/medical.lua). items runs the hold actions and calls
-- treat(); the drugs count down here once a second and wear off with upstream's "%s has worn off" line.
-- ctx = { medical, survival, state, sendStats, wake, isKnockedOut } built by server/main.lua.
return function(ctx)
    local medical, survival, state = ctx.medical, ctx.survival, ctx.state
    local lang = loadstring(exports.lib:getModule("lang"), "=lib/lang.lua")() -- notices in the player's language
    local M = {}

    local function notice(player, text, ms)
        triggerClientEvent(player, "characterNoticeShown", player, text, ms or 3000)
    end

    -- LSD and Heroin paint the sky on the client; when the last of them wears off it goes back to the server's
    local function restoreSky(player)
        local hour, minute = getTime()
        triggerClientEvent(player, "drugSkyEnded", player, exports.world:getWeather(), hour, minute)
    end

    function M.applyDrug(player, st, name, ms)
        if getElementData(player, "auth.reauthProtection") then
            return false
        end
        if not medical.applyDrug(st.drugs, name, ms) then
            return false
        end
        if name == "Adrenaline" then
            st.crashMs = 0 -- a fresh dose ends the come-down
        end
        st.dirty = true
        notice(player, lang.formatFor(player, "character.medical.taken", lang.textFor(player, medical.drugText(name))))
        ctx.sendStats(player, true)
        return true
    end

    function M.setInfection(player, st, kind, on)
        if getElementData(player, "auth.reauthProtection") then
            return false
        end
        if kind ~= "food" and kind ~= "wound" then
            return false
        end
        st.infection[kind] = on == true
        st.dirty = true
        ctx.sendStats(player, true)
        return true
    end

    -- Called by the survival tick each second for every live character.
    function M.tick(player, st, dtMs)
        local hadSky = medical.drugSky(st.drugs) ~= nil
        local beforeAnti = st.drugs.Antibiotic
        local off = medical.tickDrugs(st.drugs, dtMs)
        local sync = #off > 0
        local crashStarted = false
        for _, name in ipairs(off) do
            notice(
                player,
                lang.formatFor(player, "character.medical.wornOff", lang.textFor(player, medical.drugText(name)))
            )
            if name == "Adrenaline" then
                st.crashMs = medical.CRASH_MS
                crashStarted = true
                sync = true
            end
        end
        if hadSky and not medical.drugSky(st.drugs) then
            restoreSky(player)
        end
        if medical.antibioticCrossed(beforeAnti, st.drugs.Antibiotic) then
            for kind, on in pairs(medical.antibioticRoll(st.infection, math.random)) do
                st.infection[kind] = on
                sync = true
            end
        end
        if not crashStarted and (st.crashMs or 0) > 0 then
            st.crashMs = st.crashMs - dtMs
            if st.crashMs <= 0 then
                st.crashMs = 0
                sync = true
            end
        end
        if not sync then
            return
        end
        st.dirty = true
        ctx.sendStats(player, true)
    end

    -- A death skips the drug tick, so the trip sky would stay up through the death camera.
    function M.onDied(player, st)
        if medical.drugSky(st.drugs) then
            restoreSky(player)
        end
        st.crashMs = 0
    end

    local function patientView(healer, patient)
        local st = state.byPlayer[patient]
        if
            not st
            or st.dead
            or getElementData(patient, "auth.reauthProtection")
            or getElementData(healer, "auth.reauthProtection")
        then
            return nil
        end
        return {
            bleed = st.bleed,
            wounds = #st.wounds,
            infection = st.infection,
            knockedOut = ctx.isKnockedOut(patient),
            hp = st.hp,
        },
            st
    end

    function M.canStart(healer, patient, uname, data)
        local view = patientView(healer, patient)
        return view and medical.needsTreatment(uname, data, view)
    end

    -- Apply the outcome using the patient's current state.
    function M.treat(healer, patient, uname, data)
        local view, st = patientView(healer, patient)
        if not view then
            return { used = false }
        end
        local r = medical.treat(uname, data, view, healer == patient, math.random, math.random)
        if not r.used then
            return { used = false }
        end
        if r.bleed then
            st.bleed = r.bleed
        end
        if r.removeWounds then
            survival.removeWounds(st.wounds, r.removeWounds) -- the oldest first (RemovePlayerWounds)
        end
        for kind, on in pairs(r.infect) do
            st.infection[kind] = on
        end
        if r.hp then
            st.hp = math.min(100, st.hp + r.hp)
            setElementHealth(patient, math.max(1, st.hp))
        end
        st.dirty = true
        if r.drug then
            M.applyDrug(patient, st, r.drug)
        end
        if r.wake then
            ctx.wake(patient)
        end
        for _, m in ipairs(r.messages) do
            local reader = m[1] == "infected" and patient or healer
            local text = lang.formatFor(reader, unpack(m, 2))
            if m[1] == "bleed" then
                outputChatBox(text, healer, 255, 255, 0)
            else
                notice(reader, text, 5000)
            end
        end
        ctx.sendStats(patient, true)
        return { used = true, consume = r.consume, data = r.data }
    end

    return M
end
