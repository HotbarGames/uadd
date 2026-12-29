-- Step 35 of flow_ofa.py (OneForAll 6.23.0, the review of 2026-12-29): the same question asked again and again, and
-- every kind of name whose source says "not now".
--   * SetGuard and GearSwitch know their question by its label's text (SetWords.lua S.Answer): also when the very same
--     text is set again (a second sale of one item), with the hold key or an off and on in between (lesson 14).
--   * A template's item name and item link that the core's own slots read (UADD/CodeText.lua), a quest link, a spec's
--     name (Gear.lua): each asked again by itself once its source answers (Later.lua; lessons 34, 103).
--   * A text no source may be asked with (codes, brackets, a line break) is never sent to the Item route (lesson 25).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local function Fresh(ns)
    ns.Words.Forget()
    UADD.NameForget()
    ns.Screen.W.Forget()
end

local function Questions(out, ns)
    local f = CreateFrame("Frame", "OneForAllConfirm", UIParent)
    f:SetSize(380, 130)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetWidth(330)
    local label = f.text
    M.wait(0.2)
    ns.Screen.Sync() M.wait(0.2)
    local LINK = "|cff1eff00|Hitem:501::::::::20:::::|h[%s]|h|r"
    local SOLD, BACK = "Sold from your gear set: %s. Buy it back?", "Put your gear set \"%s\" back on?"
    for _, v in ipairs({ { "buy back", SOLD, LINK:format("Sprocket Hat"), LINK:format("Капелюх зубчика") },
        { "put back", BACK, "Tank", "Tank" } }) do
        local en, uk = string.format(v[2], v[3]), string.format(ns.OFA[Key(v[2])] or "?", v[4])
        local function Ask() f.text:SetText(en) f:Show() end
        local function Known(name, want)              -- question() of SetGuard and GearSwitch: "ours"
            Res(out, v[1] .. ": " .. name, f.text:GetText() == en and label:GetText() == want
                and (want == en or CyrFont(label)), Plain(f.text:GetText()) .. " / " .. Plain(label:GetText()))
        end
        for i = 1, 4 do Ask() Known("asked " .. i .. " times, the addon knows it", uk) end
        M.key(true)
        Known("held", en)
        Ask() Known("asked again while held", en)
        M.key(false)
        Known("released", uk)
        Ask() Known("asked again after the release", uk)
        Uadd("off")
        Known("off", en)
        Ask() Known("asked again while off", en)
        Uadd("on") M.wait(0.3)
        Known("on again", uk)
        Ask() Ask() Known("asked twice more", uk)
    end
    f:Hide()
    _G.OneForAllConfirm = nil
end

local function Waits(out, ns)
    local A = UADD.UALL
    local item, quest, text = A.Item, A.Quest, A.Text
    local gw = rawget(OneForAll, "GEAR_WEIGHTS")
    -- a spec of this step alone: Gear.lua keeps a good answer for the session
    OneForAll.GEAR_WEIGHTS = { WARRIOR = { specs = { { name = "Gizmancy" } } } }
    local busy, odd, told = true, nil, {}
    local function Refused(n) return type(n) ~= "string" or #n > 80 or n:find("[|%[%]%(\n]") end   -- as the core's routes
    local ITEMS = { ["Sprocket Hat"] = "Капелюх зубчика" }
    A.Item = function(n)
        if Refused(n) then odd = n return nil end
        if busy then told[n] = true return nil, true end
        return ITEMS[n]
    end
    A.Quest = function(_, n) if Refused(n) then return nil end if busy then told[n] = true return nil, true end return n == "The Wobbly Quest" and "Хитке завдання" or nil end
    A.Text = function(n) if Refused(n) then return nil end if busy then told[n] = true return nil, true end return n == "Gizmancy" and "Гаджетство" or nil end
    Fresh(ns)
    local f = CreateFrame("Frame", "OneForAllTrainerSpells", UIParent)
    f:SetSize(470, 632)
    local IL, QL = "|cff1eff00|Hitem:501::::::::20:::::|h[%s]|h|r", "|cffffff00|Hquest:77:20|h[%s]|h|r"
    local GONE, JUNK = "%s is not on sale any more.", "%s is no longer on your junk list."
    local ARROW = "|TInterface\\Buttons\\UI-MicroStream-Green:14:14|t"
    local function T(en, x) return string.format(ns.OFA[Key(en)] or "?", x) end
    local LIST = {
        { "a template's item name", GONE:format("Sprocket Hat"), T(GONE, "Капелюх зубчика") },
        { "a template's item link", JUNK:format(IL:format("Sprocket Hat")), T(JUNK, IL:format("Капелюх зубчика")) },
        { "a template's quest link", JUNK:format(QL:format("The Wobbly Quest")), T(JUNK, QL:format("Хитке завдання")) },
        { "a spec's name", "|cffc79c6eGizmancy:|r " .. ARROW .. "+4.0%", "|cffc79c6eГаджетство:|r " .. ARROW .. "+4.0%" },
        { "a name no source has", GONE:format("Wobbly Gizmo"), GONE:format("Wobbly Gizmo") },
    }
    local fs = {}
    for i, v in ipairs(LIST) do
        fs[i] = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs[i]:SetText(v[2])
    end
    ns.Screen.Sync() M.wait(1)
    for i, v in ipairs(LIST) do Res(out, v[1] .. ", \"not now\": English", fs[i]:GetText() == v[2], Plain(fs[i]:GetText())) end
    Res(out, "each source was asked and said \"not now\"", told["Sprocket Hat"] and told["The Wobbly Quest"] and told["Gizmancy"] and true
        or false, "")
    busy = false
    M.wait(5)
    for i, v in ipairs(LIST) do
        Res(out, v[1] .. ", its source ready: right by itself", fs[i]:GetText() == v[3], Plain(fs[i]:GetText()))
    end
    ns.Words.P.Item("[Wobbly] Gizmo") ns.Words.P.Item("Wobbly\nGizmo") ns.Words.P.Item(("Wobbly "):rep(20))
    Res(out, "the Item route is never asked with codes, brackets, a line break or a long text", odd == nil, Plain(odd or ""))
    f:Hide()
    _G.OneForAllTrainerSpells = nil
    A.Item, A.Quest, A.Text, OneForAll.GEAR_WEIGHTS = item, quest, text, gw
    Fresh(ns)
end

R.again = function()
    local out = {}
    M.inject()
    local ns, A = H.ns.UADD_OneForAll, UADD.UALL
    local item, chardb = A.Item, rawget(_G, "OneForAllCharDB")
    local spells = rawget(_G, "OneForAllTrainerSpells")
    A.Item = function(n) return n == "Sprocket Hat" and "Капелюх зубчика" or nil end
    OneForAllCharDB = { gearSets = { { name = "Tank" } } }
    Fresh(ns)
    Questions(out, ns)
    A.Item = item
    Waits(out, ns)
    OneForAllCharDB, OneForAllTrainerSpells = chardb, spells
    Fresh(ns)
    return out
end
