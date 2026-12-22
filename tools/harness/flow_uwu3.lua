-- Step 12 of flow_uwu.py (the third Lua file): the placing screen (Placer.lua since 1.21), made late on the first
-- placing: a named bar (hint, button) and four nameless spots on UIParent (a label in a game font, a Mochiy sample).
-- Helpers are in HARNESS.uwu.h (flow_uwu.lua).
local H = HARNESS
local M = H.uwu
local R, h = M.R, M.h
local Res, CyrFont, Key, Uadd, Cyr, IsMochiy = h.Res, h.CyrFont, h.Key, h.Uadd, h.Cyr, h.IsMochiy
local S, U, ns, T
local function Ctx() S, U, ns, T = h.ctx() end

local UK = { hint = "Посуньте гаджети на місце.", done = "Плонкнуто", spotCrit = "Гаджет-крит",
    spotHurt = "Гаджет-бонк", spotTank = "Гаджет-хит", spotKill = "Гаджет-плонк" }
local SPOT_ROLE = { crit = "spotCrit", hurt = "spotHurt", tank = "spotTank", kill = "spotKill" }

-- { role, font string } of the placing screen now.
local function Items()
    local p, l = S.placer, {}
    if not p then return l end
    l[1], l[2] = { "hint", p.hint }, { "done", p.done:GetFontString() }
    for spot, role in pairs(SPOT_ROLE) do
        if p.spots[spot] then l[#l + 1] = { role, p.spots[spot].label } end
    end
    return l
end
-- mode "uk": ours in a Cyrillic font; "en": the English, no Cyrillic font; "held": the English. The Mochiy samples:
-- always the English in the Mochiy file.
local function State(mode)
    local bad, items = {}, Items()
    if #items ~= 6 then bad[1] = #items .. " texts" end
    for _, it in ipairs(items) do
        local role, fs = it[1], it[2]
        local want = mode == "uk" and UK[role] or T[role]
        if fs:GetText() ~= want then bad[#bad + 1] = role .. "=" .. tostring(fs:GetText()) end
        if mode == "uk" and not CyrFont(fs) then bad[#bad + 1] = role .. " font" end
        if mode == "en" and CyrFont(fs) then bad[#bad + 1] = role .. " Cyrillic font" end
    end
    for spot, f in pairs(S.placer and S.placer.spots or {}) do
        local t = f.text:GetText()
        if t ~= T.sample or Cyr(t) or not IsMochiy(f.text) then bad[#bad + 1] = spot .. " sample=" .. tostring(t) end
    end
    return #bad == 0, table.concat(bad, "; ")
end

-- 12: the placing screen: ours on the bar and the spot labels (made late, the spots nameless), the Mochiy samples
-- English; the hold key and off give the English back, on ours again; a second placing reuses them, still ours.
R[12] = function()
    Ctx()
    local out = {}
    for role, uk in pairs(UK) do ns.UWU[Key(T[role])] = uk end
    ns.Words.Forget()
    S.StartPlacing() M.wait(0.5)
    Res(out, "placing: the bar's hint and button and the 4 spot labels ours in a Cyrillic font; samples English",
        State("uk"))
    M.key(true)
    Res(out, "placing: held, the English", State("held"))
    M.key(false)
    Res(out, "placing: released, ours again", State("uk"))
    Uadd("off")
    Res(out, "placing: off, the English and the addon's fonts", State("en"))
    Uadd("on") M.wait(0.3)
    Res(out, "placing: on again, ours", State("uk"))
    S.StopPlacing() M.wait(0.1)
    S.StartPlacing() M.wait(0.5)
    Res(out, "placing: a second placing (frames reused), still ours", State("uk"))
    Res(out, "placing: the 4 spots found once", ns.Placer and ns.Placer.Count() == 4,
        tostring(ns.Placer and ns.Placer.Count()))
    -- The button's word is the game's DONE: on a client whose DONE is another English, our row of the fallback.
    local was = rawget(_G, "DONE")
    rawset(_G, "DONE", "Wrapped up gizmo")
    S.placer.done:SetText(DONE) M.wait(0.3)
    local got = S.placer.done:GetFontString():GetText()
    Res(out, "placing: the button with the game's own DONE word shows our row of it",
        got == ns.UWU["Code.7c84400b"] and Cyr(got), tostring(got))
    S.placer.done:SetText(T.done)
    rawset(_G, "DONE", was)
    S.StopPlacing() M.wait(0.1)
    return out
end
