-- Steps 7-13 of flow_spf.py (the first part, with the helpers, is flow_spf.lua; it runs before this file and
-- lends its helpers through HARNESS.spf.h). Steps: 7 Map Filter menu  8 settings page  9 arrow set every frame
-- 10 glued lines (no half)  11 off and on x100  12 combat  13 game names (UADD.UALL routes)  15 5 errors (last).
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local UK, Res, Cyr, CyrFont, Whole, Uadd = h.UK, h.Res, h.Cyr, h.CyrFont, h.Whole, h.Uadd
local Texts, ShowAll, AllEnglish, AllOurs, Boxes, C = h.Texts, h.ShowAll, h.AllEnglish, h.AllOurs, h.Boxes, h.C
local NPC_UK = h.NPC_UK

R[7] = function()
    local T = h.T
    local out, b0 = {}, Boxes()
    local rows = M.menu()
    local want = { UK.mFilter, UK.mFlight, UK.mButton, UK.mSub }
    local ok, got = #rows == 5 and rows[1][1] == M.game and not rows[1][2], {}
    for i = 2, #rows do
        got[#got + 1] = tostring(rows[i][1])
        if rows[i][1] ~= want[i - 1] or not rows[i][2] then ok = false end
    end
    Res(out, "Map Filter menu: its rows are ours in a Cyrillic font, the game's row is not touched", ok, table.concat(got, " | "))
    Res(out, "Map Filter menu: nothing forbidden was called on a lent row", #C.bad == 0, C.bad[1])
    M.menuClose()
    M.key(true)
    local held = M.menu()
    M.menuClose()
    M.key(false)
    local eng = { T.mFilter, T.mFlight, T.mButton, T.mSub }
    local hok = #held == 5
    for i = 2, #held do if held[i][1] ~= eng[i - 1] then hok = false end end
    Res(out, "Map Filter menu opened while the hold key is held: English", hok, held[2] and held[2][1])
    Uadd("off")
    local off = M.menu()
    M.menuClose()
    Uadd("on")
    local ook = #off == 5
    for i = 2, #off do if off[i][1] ~= eng[i - 1] then ook = false end end
    Res(out, "Map Filter menu opened with the module off: English", ook, off[2] and off[2][1])
    Res(out, "Map Filter menu: no box", Boxes() == b0, Boxes() - b0)
    return out
end

R[8] = function()
    local S, T = h.S, h.T
    local f, out = S.BuildSettings(), {}
    M.wait(0.3)
    local one = f.tip:GetText()
    Res(out, "settings page: heading, check and slider text are ours, in a Cyrillic font",
        f.head:GetText() == UK.setHead and f.check:GetText() == UK.setCheck and f.slider:GetText() == string.format(UK.setSlider, 5)
        and Cyr(f.head, f.check, f.slider), f.head:GetText() .. " | " .. f.check:GetText() .. " | " .. f.slider:GetText())
    Res(out, "settings page: a tooltip glued from two sentences is whole Ukrainian or whole English (never a mix)",
        one == T.setTipA .. " " .. T.setTipB or one == UK.setTipA .. " " .. UK.setTipB or Whole(one), one)
    Res(out, "settings page: the glued tooltip is in a Cyrillic font when it shows Cyrillic", not Whole(one) or CyrFont(f.tip), "")
    Uadd("off")
    Res(out, "settings page: off: English back", f.head:GetText() == T.setHead and f.check:GetText() == T.setCheck and
        f.slider:GetText() == string.format(T.setSlider, 5) and f.tip:GetText() == T.setTipA .. " " .. T.setTipB,
        f.head:GetText() .. " | " .. f.tip:GetText())
    Uadd("on")
    Res(out, "settings page: on: ours again", f.head:GetText() == UK.setHead, f.head:GetText())
    return out
end

R[9] = function()
    local S, T, ns = h.S, h.T, h.ns
    local a, out = S.BuildArrow(), {}
    M.wait(0.2)
    local calls0 = S.calls
    local tr = ns.Words.Translate
    local n = 0
    ns.Words.Translate = function(...) n = n + 1 return tr(...) end
    M.frames(100)
    ns.Words.Translate = tr
    Res(out, "arrow: the line is ours after 100 frames of its own redraw", a.Lines:GetText() == UK.arrowLines and
        a.Distance:GetText() == UK.arrowDist:format(120), a.Lines:GetText() .. " | " .. a.Distance:GetText())
    Res(out, "arrow: its font is Cyrillic", CyrFont(a.Lines) and CyrFont(a.Distance), "")
    Res(out, "arrow: the module asks its words at most 8 times in 100 frames (lesson 12)", n <= 8, n)
    Res(out, "arrow: the addon set its text again each frame (the stand-in's compare sees our text)",
        S.calls - calls0 >= 100, S.calls - calls0)
    a.yd = 119
    M.frames(2)
    Res(out, "arrow: a new distance is ours at once", a.Distance:GetText() == UK.arrowDist:format(119), a.Distance:GetText())
    a.yd = 120
    M.frames(2)
    Uadd("off")
    M.frames(3)
    Res(out, "arrow: off: English back and it stays English", a.Lines:GetText() == T.arrowLines and
        a.Distance:GetText() == string.format(T.arrowDist, 120), a.Lines:GetText())
    Uadd("on")
    M.frames(3)
    Res(out, "arrow: on: ours again", a.Lines:GetText() == UK.arrowLines, a.Lines:GetText())
    return out
end

-- Glued lines: a line is whole Ukrainian or whole English (lessons 6, 7, 27)
R[10] = function()
    local S, T = h.S, h.T
    local p, out = S.panel, {}
    local fs = p.rows[1].Detail
    local function Put(text) fs:SetText(text) M.frames(2) return fs:GetText() end
    local function Joined(a, b) return string.format(T.join, a, b) end
    local both = Put(Joined(T.npc, T.title))
    Res(out, "glued name . title, both ours: whole Ukrainian", Whole(both) and both:find(NPC_UK, 1, true) and
        both:find(UK.title, 1, true), both)
    for _, case in ipairs({
        { "known name, title nobody has", Joined(T.npc, T.unknownTitle) },
        { "name nobody has, title of ours", Joined("Wibble Zorp", T.title) },
        { "both nobody has", Joined("Wibble Zorp", T.unknownTitle) },
        { "a line with its first word ours and the rest not (half)", "Plonk Wibble Zorp" },
        { "three parts glued with the same joiner", Joined(Joined(T.npc, T.title), "Wibble") },
        { "a player's text with a middle dot", "Quix " .. string.char(194, 183) .. " Wibble" },
        { "a name and an empty title", Joined(T.npc, "") },
    }) do
        local got = Put(case[2])
        Res(out, "glued: " .. case[1] .. ": whole English or whole Ukrainian", got == case[2] or Whole(got), got)
    end
    local back = Put(Joined(T.npc, T.unknownTitle))
    Res(out, "glued: a half-known line has no Cyrillic at all", not back:find("[\208\209]"), back)
    S.Redraw() M.wait(0.1)
    return out
end

R[11] = function()
    local S, T, ns = h.S, h.T, h.ns
    local p, out = S.panel, {}
    for _ = 1, 100 do
        SlashCmdList.UADD("spf off")
        SlashCmdList.UADD("spf on")
    end
    M.wait(0.5)
    S.Redraw() M.wait(0.1)
    Res(out, "off and on x100: ours, in a Cyrillic font", AllOurs() and CyrFont(p.headerTitle), ShowAll(Texts()))
    Res(out, "off and on x100: the words cache stays small", (ns.Words.CacheSize and ns.Words.CacheSize() or 0) <= 400, ns.Words.CacheSize())
    SlashCmdList.UADD("spf off") M.wait(0.3)
    local pre = ns.Words.Translate
    Res(out, "off x1: English exactly", AllEnglish() and p.rows[1].Detail:GetText() == string.format(T.join, T.npc, T.title),
        ShowAll(Texts()))
    SlashCmdList.UADD("spf on") M.wait(0.3)
    Res(out, "on again after x100: ours", AllOurs() and ns.Words.Translate == pre, ShowAll(Texts()))
    return out
end

R[12] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    h.S.Late()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", AllOurs(), ShowAll(Texts()))
    return out
end

-- Game names the module asks UADD.UALL for (Words.lua NAMES, lessons 9, 20). The two English texts (a zone's, an item's)
-- are read from the installed addon by flow_spf.py (M.names); stubs patch UADD.UALL.Zone and UADD.UALL.Item.
R[13] = function()
    local S, ns, out = h.S, h.ns, {}
    local nm = M.names
    if not nm then return Res(out, "game names (needs the installed addon's texts)", nil, "SKIP: texts not read") end
    local U = UADD
    local had = U.UALL ~= nil
    U.UALL = U.UALL or {}
    local ua, oz, oi, oa = U.UALL, U.UALL.Zone, U.UALL.Item, U.UALL.IsAvailable
    ua.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    local mode, calls = "none", 0
    local ZK, IK, LATIN = "Зорпоград", "Плонковий камінь", "Zorp Town"
    local function route(uk)
        return function(en)
            calls = calls + 1
            if mode == "none" then return nil end
            if mode == "wait" then return nil, true end
            if mode == "latin" then return LATIN end
            return uk
        end
    end
    ua.Zone, ua.Item = route(ZK), route(IK)
    local function Show(en)
        ns.Words.Forget() ns.Screen.W.Forget()
        UADD.NameForget()             -- the names core keeps answers by text; this stand-in route changes its answer
        S.panel.headerTitle:SetText(en) M.frames(3)
        return S.panel.headerTitle:GetText()
    end
    for _, k in ipairs({ { "zone", ZK }, { "item", IK } }) do
        local en = nm[k[1]]
        mode = "answer"
        local t = Show(en)
        Res(out, "game name (" .. k[1] .. "): an answer shows ours, in a Cyrillic font", t == k[2] and CyrFont(S.panel.headerTitle), t)
        mode = "none"
        t = Show(en)
        Res(out, "game name (" .. k[1] .. "): no answer stays whole English", t == en, t)
        mode = "wait"
        t = Show(en)
        local w1 = t
        mode = "answer"
        ns.Screen.W.Later() M.frames(3)         -- the module's next walk (a late ClassicUA, a window shown again)
        t = S.panel.headerTitle:GetText()
        Res(out, "game name (" .. k[1] .. "): a wait stays English, then an answer shows ours later (the wait is never kept)",
            w1 == en and t == k[2], w1 .. " | " .. t)
        mode = "latin"
        t = Show(en)
        Res(out, "game name (" .. k[1] .. "): an answer with Latin letters counts as none", t == en, t)
    end
    Res(out, "game name: the module asked the routes", calls > 0, calls)
    ua.Zone, ua.Item, ua.IsAvailable = oz, oi, oa
    if not had then U.UALL = nil end
    S.Redraw() M.wait(0.1)
    return out
end

R[15] = function()                  -- (step 14, the settings pages, is in flow_spf3.lua)
    local S, ns = h.S, h.ns
    local mt = getmetatable(ns.SPF)
    setmetatable(ns.SPF, { __index = function() error("spf: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.SPF, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and AllEnglish(),
        tostring(ns.On()) .. " | " .. ShowAll(Texts()))
end
