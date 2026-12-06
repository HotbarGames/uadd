-- Step 26 of flow_ofa.py: lines OneForAll's 6.9/6.10 code builds (UADD_OneForAll/Extras.lua, Screen.lua's root;
-- lessons 6, 9, 12, 20, 60), each built as the pinned 6.10.0 code builds it:
--   QoLExtras.lua:294      FLT.Msg(format(L["You have not learned the flight path ...: %s (see the world map)."], FLT.Name(f[5])))
--   UI/InfoBar.lua:441     fmt(L["%s XP/h"], short(r)) or grey(fmt(L["%s XP/h"], "-")); short: "%d", "%.1fk", "%.0fk"
--   MapLandmarks.lua:487   the frame "OneForAllDockTimer" on UIParent, its lines (:513) set each second (:531, :535):
--                          format(L["leaves in %s"] / L["arrives in %s"], clock(secs)); clock: "%d:%02d"
--   MapLandmarks.lua:285   the pin tooltip's lines, the same templates
--   QoLExtras.lua:157-161  a node's tooltip: L[prof] .. " " .. need, and format(L["your skill: %d"], mine)
--   UI/Plugins.lua:524     GameTooltip:AddLine(format(L["From the addon %s"], p.addon))
--   UI/Plugins.lua:560     format(L["This page could not be built. ... addon %s."], p.addon) .. "\n\n|cff9d9d9d" .. p.failed .. "|r"
-- All parts known: whole Ukrainian; one unknown: whole English. The dock window: held, off: the English; on: ours.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

R.extras = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local A = UADD.UALL
    local npc = A.Npc
    A.Npc = function(n) if n == "Plonkus Wingmaster" then return "Плонкус Крилмайстер" end return nil end
    ns.Words.Forget()
    UADD.NameForget()
    local T = ns.Words.Translate
    local function O(en) return ns.OFA[Key(en)] end
    local function F(en, ...) local t = O(en) return t and string.format(t, ...) end
    local function Is(name, en, want)
        local got = T(en)
        Res(out, name, want ~= false and got ~= nil and got == want or (want == false and got == nil), Plain(got or en))
    end
    local FLY = "You have not learned the flight path of this zone yet: %s (see the world map)."
    Is("chat: the flight reminder, its flight master through the Npc route", string.format(FLY, "Plonkus Wingmaster"),
        F(FLY, "Плонкус Крилмайстер"))
    Is("chat: a flight master no source has: English", string.format(FLY, "Wobbly Gizmo"), false)
    local p = "|cff66ccffOneForAll:|r "
    local line = ns.Chat.Line(p .. string.format(FLY, "Plonkus Wingmaster"))
    Res(out, "chat: the line with its prefix", line == p .. (F(FLY, "Плонкус Крилмайстер") or "?"), Plain(line or "nil"))
    Is("info bar: XP per hour, a number", "540 XP/h", F("%s XP/h", "540"))
    Is("info bar: XP per hour, thousands (its short)", "12.3k XP/h", F("%s XP/h", "12.3k"))
    Is("info bar: XP per hour, none yet in grey", "|cff9d9d9d- XP/h|r", "|cff9d9d9d" .. (F("%s XP/h", "-") or "?") .. "|r")
    Is("info bar: words before XP/h: English", "wobbly XP/h", false)
    Is("dock: leaves in", "leaves in 1:23", F("leaves in %s", "1:23"))
    Is("dock: arrives in", "arrives in 12:05", F("arrives in %s", "12:05"))
    Is("dock: words in its time slot: English", "leaves in wobbly gizmo", false)
    Is("node tip: a profession and its skill", "Herbalism 150", O("Herbalism") and (O("Herbalism") .. " 150"))
    Is("node tip: mining", "Mining 275", O("Mining") and (O("Mining") .. " 275"))
    Is("node tip: a word not its profession: English", "Wobbling 150", false)
    local PLUG = "This page could not be built. The error comes from the addon %s."
    Is("plugins: the page that failed, its addon's name", string.format(PLUG, "PlonkTools"), F(PLUG, "PlonkTools"))
    Is("plugins: the error glued after it: English", string.format(PLUG, "PlonkTools") .. "\n\n|cff9d9d9dwobbly gizmo|r", false)
    Is("plugins: its tooltip's addon", "From the addon PlonkTools", F("From the addon %s", "PlonkTools"))
    -- the cheap tooltip gate (lesson 12) lets each tooltip line in
    local gate = {}
    Is("dock tip: its estimate note", "Estimated times, up to about 45 s off.", F("Estimated times, up to about %d s off.", 45))
    Is("node tip: your skill", "your skill: 132", F("your skill: %d", 132))
    Is("node tip: a word after the profession: English", "Herbalism Zorp", false)
    for _, s in ipairs({ "leaves in 1:23", "arrives in 0:05", "From the addon PlonkTools", "Herbalism 150", "Mining 75",
        "Estimated times, up to about 45 s off.", "your skill: 132" }) do
        if not ns.Words.Maybe(s) then gate[#gate + 1] = s end
    end
    Res(out, "tooltips: the gate lets its new lines in", #gate == 0, table.concat(gate, " | "))
    -- its dock window (made late, on UIParent): a root of ours, its lines redrawn each second
    local f = CreateFrame("Frame", "OneForAllDockTimer", UIParent)
    f:SetSize(250, 60)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local to = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local tl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    to:SetPoint("TOPLEFT", 14, -31) to:SetPoint("RIGHT", -14, 0) to:SetWordWrap(false)
    tl:SetPoint("TOPLEFT", 14, -48) tl:SetPoint("RIGHT", -14, 0) tl:SetWordWrap(false)
    tl:SetText("leaves in 1:23")
    f:Show()
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    local want = F("leaves in %s", "1:22")
    tl:SetText("leaves in 1:22")
    Res(out, "dock window: its line ours, in our font", want ~= nil and tl:GetText() == want and CyrFont(tl), Plain(tl:GetText()))
    M.key(true)
    Res(out, "dock window held: the English", tl:GetText() == "leaves in 1:22", Plain(tl:GetText()))
    M.key(false)
    Uadd("off")
    Res(out, "dock window off: the English", tl:GetText() == "leaves in 1:22", Plain(tl:GetText()))
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    tl:SetText("arrives in 0:59")
    Res(out, "dock window on again: ours", tl:GetText() == F("arrives in %s", "0:59"), Plain(tl:GetText()))
    f:Hide()
    A.Npc = npc
    ns.Words.Forget()
    UADD.NameForget()
    return out
end
