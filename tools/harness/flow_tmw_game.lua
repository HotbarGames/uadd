-- Steps 13 and 14 of flow_tmw.py (split out of flow_tmw_steps.lua for the size budget; helpers read through H.tmw).
-- 13: game globals on its option frames (UADD_TellMeWhen/Game.lua): a panel header (COMBAT), a dropdown's pick it sets
-- again at each reload (NONE), the layout direction box's header (PRIMARY), the editor's Okay button, and a condition
-- tab "<word>: 0" (its copied tabText): ours -> held English (a reload while held too) -> released ours -> off English
-- in its own font -> on ours. Each word from the glossary, never the global written.
-- 14: the same words as names the player typed (lesson 13): a group "Combat" (its button and tip), a list row "None",
-- a row of another list "None", a row typed in our Ukrainian: each exactly as typed, on, after a reload, held,
-- released, off, on; the sound channel list's row (MUSIC_VOLUME) is ours meanwhile.
local H = HARNESS
local M = H.tmw
local R, UK = M.R, M.UK
local Show, Faults, Res = M.Show, M.Faults, M.Res

R[13] = function()
    local S, out, G = TellMeWhenStandIn, {}, UADD.Glossary
    local o = S.LoadOptions()
    M.wait(0.2)
    local en = { COMBAT, NONE, PRIMARY, OKAY, M.en["L:" .. S.KEYS.cond] .. ": 0" }
    local uk = { G.Text("meter.combat"), G.Text("ui.none"), G.Text("ui.dir_primary"), G.Text("ui.ok"), UK.cond .. ": 0" }
    local function Now()
        return { o.header:GetText(), o.pick:GetText(), o.dir.Header:GetText(), S.IE.OkayButton:GetText(), o.tab:GetText() }
    end
    local seq = {}
    local function Want(name, list, how)
        local now = Now()
        for i = 1, #list do
            if now[i] ~= list[i] then seq[#seq + 1] = name .. "#" .. i .. "=" .. tostring(now[i]) end
        end
        local f = Faults(how)
        if #f > 0 then seq[#seq + 1] = name .. ":" .. Show(f) end
    end
    Want("on", uk)
    o.frame.RequestReload()                          -- its pick set to the English global again
    M.wait(0.1)
    Want("reload", uk)
    M.key(true)
    Want("held", en, "held")
    o.frame.RequestReload()
    M.wait(0.1)
    Want("held reload", en, "held")
    M.key(false)
    Want("released", uk)
    M.uadd("off")
    Want("off", en, "off")
    M.uadd("on")
    Want("on again", uk)
    Res(out, "game globals on its frames (header, a pick set again at each reload, direction header, Okay, a tab with "
        .. "its count): ours -> held English -> released ours -> off English in its own font -> on ours", #seq == 0,
        table.concat(seq, " ", 1, math.min(#seq, 6)))
    return out
end

R[14] = function()
    local S, out, G = TellMeWhenStandIn, {}, UADD.Glossary
    local o = S.options[#S.options] or S.LoadOptions()
    local typed = G.Text("ui.none")                  -- a row the player typed in our Ukrainian: never turned English
    local music, seq = G.Text("ui.music"), {}
    local function Read(name)
        local now = { o.group:GetText(), o.group.__title, o.row.Name:GetText(), S.rows[1].text:GetText(),
            S.rows[2].text:GetText() }
        local was = { COMBAT, COMBAT, NONE, NONE, typed }
        for i = 1, #was do
            if now[i] ~= was[i] then seq[#seq + 1] = name .. "#" .. i .. "=" .. tostring(now[i]) end
        end
    end
    -- The sound channel list opened (its row: chan), then the names set again and the player's list opened again
    -- (the hooks on their SetText), a reload of the page too.
    local function Set(name, chan)
        S.OpenMenu({ MUSIC_VOLUME }, o.channel)
        M.wait(0.1)
        local ch = S.rows[1].text:GetText()
        if name and ch ~= chan then seq[#seq + 1] = name .. ":channel=" .. tostring(ch) end
        S.Names(o, COMBAT, NONE)
        S.OpenMenu({ NONE, typed })                  -- another list (the player's profiles)
        o.frame.RequestReload()
        M.wait(0.1)
        if name then Read(name .. "+set") end
    end
    Set()
    -- Each change of words redraws what is shown (Redraw.lua): read first, then set again.
    for _, s in ipairs({ { "on", nil, music }, { "held", true, MUSIC_VOLUME }, { "released", false, music },
        { "off", "off", MUSIC_VOLUME }, { "on again", "on", music } }) do
        if s[2] == true or s[2] == false then M.key(s[2]) elseif s[2] then M.uadd(s[2]) end
        Read(s[1])
        Set(s[1], s[3])
    end
    S.Close()
    Res(out, "names the player typed (a group \"" .. COMBAT .. "\": button, tip; rows \"" .. NONE .. "\", one in our "
        .. "Ukrainian) stay as typed on, held, released, off, on; the sound channel row ours", #seq == 0,
        table.concat(seq, " ", 1, math.min(#seq, 6)))
    return out
end
