-- Steps 9 on of flow_uwu.py (the second Lua file: the limit is 300 lines): the reused rows, the preview's FitFont, the
-- Mochiy lock, the five errors. Helpers are in HARNESS.uwu.h (flow_uwu.lua).
local H = HARNESS
local M = H.uwu
local R, h = M.R, M.h
local Res, State, CyrFont, Key, Uadd, Cyr, IsMochiy = h.Res, h.State, h.CyrFont, h.Key, h.Uadd, h.Cyr, h.IsMochiy
local S, U, ns, T
local function Ctx() S, U, ns, T = h.ctx() end

-- 9: rows reused: each refresh sets the font object again (Options.lua:606, :623); ours must stay over it.
R[9] = function()
    Ctx()
    local out = {}
    S.ShowSounds()
    local ok, why = true, ""
    for i = 1, 4 do
        S.Refresh() M.wait(0.2)
        local g, c = S.rows[1].label, S.rows[2].label
        if g:GetText() ~= h.UK.group or not CyrFont(g) then ok, why = false, "refresh " .. i .. ": " .. tostring(g:GetText()) end
        if c:GetText() ~= T.clip or CyrFont(c) then ok, why = false, "clip row changed: " .. tostring(c:GetText()) end
    end
    Res(out, "a reused heading row stays ours in a Cyrillic font after each refresh; a clip name stays English", ok, why)
    S.ShowGeneral()
    return out
end

-- 10: the preview: FitFont puts the addon's Latin file on the sub line AFTER our text, at each refresh and again later.
R[10] = function()
    Ctx()
    local out = {}
    local pv = S.preview
    S.Preview() M.wait(0.05)
    local text1, font1 = pv.sub:GetText(), CyrFont(pv.sub)
    M.wait(2)
    S.Preview() M.wait(1.5)
    Res(out, "preview sub line: ours and a Cyrillic font right after FitFont", text1 == h.UK.sub and font1,
        tostring(text1) .. " " .. tostring(pv.sub:GetFont()))
    Res(out, "preview sub line: still ours in a Cyrillic font after the next refresh and a wait",
        pv.sub:GetText() == h.UK.sub and CyrFont(pv.sub), tostring(pv.sub:GetFont()))
    Uadd("off")
    local p = pv.sub:GetFont()
    Uadd("on")
    Res(out, "preview sub line: off gives the English and the addon's Latin file back",
        p == pv.subFont[1] or tostring(p):lower() == tostring(pv.subFont[1]):lower(), tostring(p))
    return out
end

-- 11: Mochiy Pop One has no Cyrillic: no Cyrillic ever lands in a line drawn in it, whatever data says.
R[11] = function()
    Ctx()
    local out = {}
    local hostile = { S.T.main1, S.T.mainN, S.T.mile, S.T.sample }
    for i, en in ipairs(hostile) do ns.UWU[Key(en)] = "Хибний тест " .. i end    -- data that would put Cyrillic there
    ns.Words.Forget() ns.Screen.W.Forget()
    S.Counter(1) S.Counter(4210) S.Bubble(S.T.mile, 1000) S.Bubble(S.T.sample, 128) S.Preview()
    M.wait(0.5)
    S.Counter(1) S.Preview() M.wait(0.3)
    local bad, n = {}, 0
    for _, fs in ipairs(S.mochiy()) do
        n = n + 1
        local t = fs:GetText()
        if not IsMochiy(fs) then bad[#bad + 1] = "font moved to " .. tostring(fs:GetFont()) .. " (" .. tostring(t) .. ")" end
        if IsMochiy(fs) and Cyr(t) then bad[#bad + 1] = "Cyrillic in Mochiy: " .. tostring(t) end
    end
    Res(out, "no Cyrillic text in any of the " .. n .. " Mochiy lines (counter, preview, bubble), also from hostile data",
        #bad == 0 and n >= 5, table.concat(bad, "; "))
    Res(out, "the Mochiy lines are the English the addon wrote",
        S.counter.main:GetText() == T.main1 and S.preview.main:GetText() == T.mainN and S.preview.text:GetText() == T.sample,
        tostring(S.counter.main:GetText()))
    for _, en in ipairs(hostile) do ns.UWU[Key(en)] = nil end
    ns.Words.Forget() ns.Screen.W.Forget()
    S.Redraw() M.wait(0.1)
    return out
end

-- 13: errors: 5 turn the module off, the English back (last: it stays off). Step 12: flow_uwu3.lua.
R[13] = function()
    Ctx()
    local mt = getmetatable(ns.UWU)
    setmetatable(ns.UWU, { __index = function() error("uwu: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.UWU, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and State("en"),
        tostring(ns.On()) .. " | " .. select(2, State("en")))
end
