-- Steps 17 and 18 of flow_spf.py: the tooltip lines its files fill from a key name (Words.lua Keyed and the gate
-- W.Maybe), and the Nearby services search box's hint (Screen.lua hints = true, lesson 44).
-- Runs after flow_spf.lua, which lends its helpers (HARNESS.spf.h). SPF is GPL-3.0-or-later: its English may be here.
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local UK, Res = h.UK, h.Res

local KT, KT2 = "%s-click to plan a journey here", "%s-right-click the map to mark a road or wall for a report."
local function Tip(en)                      -- one line its files add to the game's tooltip: what is shown
    h.S.KeyTip(en)
    local t = GameTooltipTextLeft1:GetText()
    GameTooltip:Hide()
    return t
end

R[17] = function()
    local out, S, ns, T = {}, h.S, h.ns, h.T
    local W, Key = ns.Words, function(en) return "Code." .. UADD.Hash(en) end
    ns.SPF[Key(KT)], ns.SORT[Key(KT)] = "%s + клік, щоб спланувати сюди подорож", "f"
    ns.SPF[Key(KT2)], ns.SORT[Key(KT2)] = "%s + правий клік по карті, щоб позначити дорогу чи стіну для звіту.", "f"
    W.Forget()
    local a, b = Tip(KT:format("Shift")), Tip(KT2:format("Ctrl"))
    Res(out, "a key-name tooltip line: Ukrainian, the key kept", a == "Shift + клік, щоб спланувати сюди подорож", a)
    Res(out, "a second key-name tooltip line: Ukrainian, the key kept",
        b == "Ctrl + правий клік по карті, щоб позначити дорогу чи стіну для звіту.", b)
    local long = ("Wobbly-" .. string.rep("gizmo plonk ", 8)):sub(1, 100)
    local c, d, e = Tip(long), Tip("Self-Found"), Tip("Gizmo-click to plan a journey here")
    Res(out, "a 100-char Word-line, an unrelated hyphen line and an unknown key stay English",
        c == long and d == "Self-Found" and e == "Gizmo-click to plan a journey here", c .. " | " .. d .. " | " .. e)
    local t0 = os.clock()
    for _ = 1, 20 do W.Maybe(long) W.Maybe("Self-Found") W.Maybe(KT:format("Alt")) end
    Res(out, "the gate on those lines is cheap (under 5 ms each)", (os.clock() - t0) * 1000 / 60 < 5, "")
    -- lesson 12: other code's lines leave the Words cache alone (400 would wipe it)
    local before = W.CacheSize()
    for i = 1, 500 do W.Maybe("Word" .. i .. "-Magic Shell") W.Maybe("Anti-Magic Shell " .. i) end
    Res(out, "other code's hyphen lines leave the Words cache as it was", W.CacheSize() == before,
        before .. " -> " .. W.CacheSize())
    return out
end

-- Step 19: game names through the names core (UADD/Names.lua), made-up names on stand-in routes. Its tooltip lines
-- with a place slot ("Click to show %s", a ride's "Boat to %s": the gate W.Maybe and U.Shapes names), a heading whose
-- slot holds "<town>, <zone>", a lone place list (Words.lua Places), one unknown name (whole English), a "not now"
-- (never kept), and the dock's capitalised timetable line (Words.lua Capital, the dot gate).
local ZONES = { ["Wobble Vale"] = "Хитка Долина", ["Gizmo Post"] = "Пост Ґизмо" }
R[19] = function()
    local out, ns = {}, h.ns
    local W, ua = ns.Words, UADD.UALL
    local oldZ, oldA, late = ua.Zone, ua.IsAvailable, false
    ua.IsAvailable = function() return true end   -- a source is on, not ready yet: its "not now" is a real wait
    ua.Zone = function(en, ...)
        if ZONES[en] then return ZONES[en] end
        if en == "Later Glen" then if late then return "Пізня Долина" end return nil, true end
        return oldZ and oldZ(en, ...) or nil
    end
    UADD.NameForget() W.Forget()
    local a, b = Tip("Click to show Wobble Vale"), Tip("Boat to Gizmo Post")
    Res(out, "a dock pin's place line: ours with the zone of the routes", a == "Клацніть, щоб показати: Хитка Долина", a)
    Res(out, "a ride's title: ours with the place of the routes", b == "Корабель до: Пост Ґизмо", b)
    local c = W.Translate("Journey to Wobble Vale")
    Res(out, "the journey heading: ours with the zone of the routes", c == "Подорож до: Хитка Долина", c)
    local d, e = W.Translate("Gizmo Post, Wobble Vale"), W.Translate("Gizmo Post, Plonk Mire")
    Res(out, "a lone place list is the routes' words; one unknown part: whole English",
        d == "Пост Ґизмо, Хитка Долина" and e == nil, tostring(d) .. " | " .. tostring(e))
    local f = Tip("Click to show Plonk Mire")
    Res(out, "an unknown zone in the slot: the whole line English", f == "Click to show Plonk Mire", f)
    -- a slot in the middle of a template ("Or choose %s in ...", "Last seen %s ago": the gate's middle try), and the
    -- game's duration with its own plural escape (Words.lua Age), colour kept
    local m1, m2 = Tip("Or choose Clear journey in the journey tracker menu."), Tip("|cff808080Last seen 10 |4Day:Days; ago|r")
    Res(out, "a template with its slot in the middle: ours", m1 == "Або виберіть Скасувати подорож в меню трекера подорожі.", m1)
    Res(out, "a duration with the game's |4 escape: one unit of ours, colour kept",
        m2 == "|cff808080Востаннє бачили 10 д тому|r", m2)
    local m3 = Tip("Last seen 10 |4Wobble:Wobbles; ago")
    Res(out, "an unknown duration unit: the whole line English", m3 == "Last seen 10 |4Wobble:Wobbles; ago", m3)
    local g1 = W.Translate("Click to show Later Glen")
    late = true
    local g2 = W.Translate("Click to show Later Glen")
    Res(out, "a \"not now\" is never kept: asked again, ours once known",
        g1 == nil and g2 == "Клацніть, щоб показати: Пізня Долина", tostring(g1) .. " | " .. tostring(g2))
    local t = Tip("Arrives 2:37 \194\183 leaves 3:37")
    Res(out, "the dock's capitalised timetable line: whole Ukrainian, capital first, our dash",
        h.Whole(t) and t:find("^\208[\144-\175]") ~= nil and t:find(" \226\128\148 ", 1, true) ~= nil, t)
    ua.Zone, ua.IsAvailable = oldZ, oldA
    UADD.NameForget() W.Forget()
    return out
end

R[18] = function()
    local out, S, T = {}, h.S, h.T
    local hint = S.search.Instructions
    Res(out, "the search box's hint is ours", hint:GetText() == UK.search, hint:GetText())
    S.search:SetText(T.search)               -- the player typed the very English of the hint: never ours
    M.wait(0.5)
    Res(out, "a typed text equal to the hint stays as typed", S.search:GetText() == T.search, S.search:GetText())
    S.search:SetText("")
    return out
end
