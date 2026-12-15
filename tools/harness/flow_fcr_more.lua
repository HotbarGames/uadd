-- Steps 10-15 of flow_fcr.py (helpers and steps 1-3 are in flow_fcr.lua; they are read through H.fcr).
local H = HARNESS
local M = H.fcr
local R, UK = M.R, M.UK
local Res, CyrFont, Uadd, Texts, Want, Is, Show, Fmt, Plural = M.Res, M.CyrFont, M.Uadd, M.Texts, M.Want, M.Is, M.Show, M.Fmt, M.Plural
local LINKS = M.LINKS
local S, U, ns, T, PRE
-- the stand-in's names are set by M.inject() (step 1); each step reads them again when it runs
local function Step(f)
    return function()
        S, U, ns, T, PRE = FitCraftStandIn, UADD, H.ns.UADD_FitCraft, FitCraftStandIn.T, FitCraftStandIn.PREFIX
        return f()
    end
end

-- 10: timed: "for N seconds" with the second's plural
R[10] = Step(function()
    local out, bad = {}, {}
    for _, n in ipairs({ 1, 3, 25, 45 }) do
        S.popup.rows[1].text:SetText(Fmt(T.timed, n))
        M.wait(0.05)
        local got = S.popup.rows[1].text:GetText()
        local want = Fmt(UK.timed:gsub("{.-}", Plural(n, "секунду", "секунди", "секунд")), n)
        if got ~= want then bad[#bad + 1] = n .. ": " .. tostring(got) end
    end
    Res(out, "timed: 1 / 3 / 25 / 45 seconds take the right form", #bad == 0, table.concat(bad, "; "))
    S.Redraw()
    return out
end)

-- 11: a title with a game name: the routes (zone, npc, item, spell, quest, text) answer a known name with Ukrainian;
-- unknown, "not now" and a Latin answer leave the whole title English
R[11] = Step(function()
    local out = {}
    local ua = U.UALL or {}
    local had = U.UALL ~= nil
    U.UALL = ua
    local old = {}
    for _, r in ipairs({ "Zone", "Npc", "Item", "Spell", "Quest", "Text", "IsAvailable" }) do old[r] = ua[r] end
    local mode, calls = "known", 0
    local KNOWN, KUK = "Wobbly Hollow", "Хитка Лощина"
    local function route(a, b)
        local en = type(a) == "string" and a or b      -- Quest(id, name)
        calls = calls + 1
        if mode == "wait" then return nil, true end
        if mode == "latin" then return "Wobbly Hollow Ukr" end
        if mode == "known" and en == KNOWN then return KUK end
        return nil
    end
    for _, r in ipairs({ "Zone", "Npc", "Item", "Spell", "Quest", "Text" }) do ua[r] = route end
    ua.IsAvailable = function() return true end
    local function Title(name)
        ns.Words.Forget() ns.Screen.W.Forget() U.NameForget()
        S.Fire("zone", name) M.wait(0.1)
        return S.popup.title:GetText()
    end
    mode = "known"
    local t = Title(KNOWN)
    Res(out, "a title with a known game name is whole Ukrainian, in a Cyrillic font", t == Fmt(UK.zone, KUK) and CyrFont(S.popup.title), t)
    local en = Fmt(T.zone, "Mumbly Marsh")
    t = Title("Mumbly Marsh")
    Res(out, "a title with a game name no source knows is whole English", t == en, t)
    mode = "wait"
    t = Title(KNOWN)
    local w1 = t
    mode = "known"
    ns.Screen.W.Later() M.wait(1.2)         -- the module's next walk (a late ClassicUA, a window shown again)
    t = S.popup.title:GetText()
    Res(out, "a \"not now\" stays English, then ours on the next walk", w1 == Fmt(T.zone, KNOWN) and t == Fmt(UK.zone, KUK), w1 .. " | " .. t)
    mode = "latin"
    t = Title(KNOWN)
    Res(out, "an answer with Latin letters counts as none", t == Fmt(T.zone, KNOWN), t)
    Res(out, "the module asked the routes", calls > 0, calls)
    for r, f in pairs(old) do ua[r] = f end
    if not had then U.UALL = nil end
    U.NameForget()
    S.Redraw() M.wait(0.1)
    return out
end)

-- 12: a player-typed custom exercise name is a free slot: only our words around it; an unknown count row stays English
R[12] = Step(function()
    local out = {}
    S.Fire("custom", "Zumbo") M.wait(0.1)
    Res(out, "a title with a typed exercise name: our words, the name as typed", S.popup.title:GetText() == Fmt(UK.custom, "Zumbo"), S.popup.title:GetText())
    local weird = "my zumbo kick"
    S.Fire("custom", weird) M.wait(0.1)
    local got = S.popup.title:GetText()
    Res(out, "a typed name with small letters: ours around it, or the whole line English, never a half",
        got == Fmt(UK.custom, weird) or got == Fmt(T.custom, weird), got)
    S.popup.rows[1].text:SetText("5 zumbo kicks") M.wait(0.1)
    Res(out, "a count of a typed exercise nobody has the words for stays whole English", S.popup.rows[1].text:GetText() == "5 zumbo kicks",
        S.popup.rows[1].text:GetText())
    S.popup.rows[1].text:SetText("Zumbo") M.wait(0.1)
    Res(out, "a bare typed name stays as typed", S.popup.rows[1].text:GetText() == "Zumbo", S.popup.rows[1].text:GetText())
    S.Redraw()
    return out
end)

-- 13: the tutorial, made 4 s after login: its texts are ours; the callout's box holds the text
R[13] = Step(function()
    local out = {}
    M.wait(4.6)
    Res(out, "the welcome window, made 4 s after login, is ours", S.welcome ~= nil and S.welcomeText:GetText() == UK.welcome, tostring(S.welcome and S.welcomeText:GetText()))
    local body = S.callout and S.callout.body
    Res(out, "the callout's text is ours, in a Cyrillic font", body ~= nil and body:GetText() == UK.callout and CyrFont(body), tostring(body and body:GetText()))
    Res(out, "the callout's box holds our text (its height was set from the English)",
        body ~= nil and S.callout:GetHeight() >= body:GetStringHeight() + 40 - 0.5,     -- the stand-in's margin: text + 40
        S.callout and (S.callout:GetHeight() .. " < 40 + " .. body:GetStringHeight()))
    return out
end)

-- 14: fixed boxes (lesson 5): a fixed-width button's label fits in English and in ours; the link row's buttons are as wide as
-- their text, ours, held and back
R[14] = Step(function()
    local out = {}
    local function Fits(b) return b:GetFontString():GetStringWidth() <= b:GetWidth() + 0.5 end
    local fixed = { S.options.tabs[1], S.options.tabs[2], S.test, S.chip.doNow }
    local bad = {}
    for i, b in ipairs(fixed) do if not Fits(b) then bad[#bad + 1] = i .. ":" .. b:GetText() end end
    Res(out, "fixed-width buttons (tabs, Test, Do now): each label fits its box, ours", #bad == 0, table.concat(bad, "; "))
    local function Links()
        local worst
        for _, k in ipairs(LINKS) do
            local b = S.popup.link[k]
            if b:GetWidth() + 0.5 < b:GetFontString():GetStringWidth() then worst = k .. " " .. b:GetText() end
        end
        return worst
    end
    Res(out, "the link row: each button as wide as its text (ours)", Links() == nil, Links())
    M.key(true)
    local held = Links()
    M.key(false)
    Res(out, "the link row: still as wide as its text while the English is held", held == nil, held)
    Uadd("off")
    local off = Links()
    Uadd("on")
    Res(out, "the link row: and with the module off", off == nil, off)
    S.options:Hide()
    return out
end)

-- 15: 5 errors turn the module off, the English back (last)
R[15] = Step(function()
    local mt = getmetatable(ns.FCR)
    S.Open()
    setmetatable(ns.FCR, { __index = function() error("fcr: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.FCR, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    local o = S.options
    return Res({}, "5 errors turn the module off, English back (prompt and options window)",
        not ns.On() and Is(Texts(), Want(T)) and o.tabs[1]:GetText() == T.tab, tostring(ns.On()) .. " | " .. Show(Texts()))
end)
