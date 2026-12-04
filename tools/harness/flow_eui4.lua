-- More steps of flow_eui.py, run after flow_eui3.lua on the same game: its quest tracker again (Tracker.lua).
-- 11 a tracker made while the module is off (as when it is off at login): English; on: ours, the header too, never
--    the walker's word (Screen.lua leaves the tracker's strings to Tracker.lua); held and off: the whole English, the
--    header too; each line measured on what it shows after on, hold, release and off (its draw again).
-- 12 a "wait" that never ends: 5 asks more in an episode, then none; a new episode (Module's Sync) asks again. A reused
--    line with the same English and another kind: its own answer. A title another addon gave in Ukrainian: left
--    alone. In a fight Back and Sync do nothing; the English comes when it ends.
local H = HARNESS
local M = H.eui
local Q = M.Q
local OURS = "Завдання"

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Uadd(cmd) SlashCmdList.UADD("eui " .. cmd) M.wait(0.3) end
local function Cyr(fs) local p = fs:GetFont() return UADD.IsCyrFont(p), p end
local function Own(fs) local p = fs:GetFont() return p == EllesmereUI.OWN_FONT, p end
local function Boxes() local list = H.cyrBoxes(20) return #list == 0, table.concat(list, " | "):sub(1, 300) end
local function Texts(want, what)
    local bad = {}
    for i, w in ipairs(want) do
        local got = Q.lines[i].text:GetText()
        if got ~= w then bad[#bad + 1] = i .. ": " .. tostring(got) end
    end
    return #bad == 0, what .. " " .. table.concat(bad, " | ")
end
local function Measured()          -- each line measured on the text it shows now (its draw after our change)
    local bad = {}
    for i = 1, #Q.rows do
        local l = Q.lines[i]
        if l.measured ~= l.text:GetText() then bad[#bad + 1] = i .. ": " .. tostring(l.measured) end
    end
    return #bad == 0, table.concat(bad, " | ")
end

M.R[11] = function()
    local out, undo = {}, M.Routes()
    local HEAD = TRACKER_HEADER_QUESTS
    Uadd("off")
    if Q.frame then Q.frame:Hide() end
    Q.frame, Q.lines = nil, {}
    Q.Build()                                      -- the same global name: another frame, made while off
    local head = Q.header.text
    local en = { "Wibbleford Vale", "- 0/3 Gizmo Sprocket" }
    local uk = { "Віблфордська долина", "- 0/3 Гаджетна зірочка" }
    Q.rows = { { "zone", "Wibbleford Vale", en[1] }, { "obj", 90001, en[2] } }
    Q.Render()
    Q.RefreshFonts()
    M.wait(0.1)
    Res(out, "tracker made while off: English, the header too", Texts(en, "off") and head:GetText() == HEAD,
        head:GetText())
    Uadd("on")
    Res(out, "on: ours, the header our word in a Cyrillic font", Texts(uk, "on") and head:GetText() == OURS
        and Cyr(head), head:GetText())
    Res(out, "on: each line measured on ours", Measured())
    M.key(true)
    M.wait(0.1)
    Res(out, "held: the whole English, the header too", Texts(en, "held") and head:GetText() == HEAD, head:GetText())
    Res(out, "held: each line measured on the English", Measured())
    M.key(false)
    M.wait(0.1)
    Res(out, "release: ours, the header too", Texts(uk, "release") and head:GetText() == OURS, head:GetText())
    Res(out, "release: each line measured on ours", Measured())
    Uadd("off")
    Res(out, "off: the whole English, the header too", Texts(en, "off2") and head:GetText() == HEAD, head:GetText())
    Res(out, "off: each line measured on the English", Measured())
    Res(out, "off: the addon's own font, the header too", Own(Q.lines[1].text) and Own(head))
    Uadd("on")
    Res(out, "on again: ours, no boxes", Texts(uk, "on2") and head:GetText() == OURS and Boxes())
    undo()
    return out
end

M.R[12] = function()
    local out, undo = {}, M.Routes()
    local ns = H.ns.UADD_EllesmereUI
    local T, R = ns.Tracker, UADD.UALL
    local zone, asks = R.Zone, 0
    R.Zone = function(en, ...)
        if en == "Neverford" then asks = asks + 1 return nil, true end
        return zone(en, ...)
    end
    local two = { { "zone", "Wibbleford Vale", "Wibbleford Vale" }, { "obj", 90001, "- 0/3 Gizmo Sprocket" } }
    Q.rows = { two[1], two[2], { "zone", "Neverford", "Neverford" } }
    ns.Sync()
    Q.Render()
    M.wait(12)
    local first = asks
    M.wait(5)
    Res(out, "a wait never answered: asked, then 5 times more, then not again", first == 6 and asks == first,
        first .. " then " .. asks)
    ns.Sync()
    M.wait(4.5)
    Res(out, "a new episode (Module's Sync) asks again", asks - first >= 3, asks - first)
    Q.rows = { two[1], two[2] }
    Q.Render()
    M.wait(0.1)
    local was = Q.lines[2].text:GetText()
    Q.rows = { two[1], { "quest", 90002, two[2][3] } }   -- the same line reused, the same English, another kind
    Q.Render()
    M.wait(0.1)
    Res(out, "a reused line, same English, another kind: its own answer (here English)",
        was == "- 0/3 Гаджетна зірочка" and Q.lines[2].text:GetText() == two[2][3], Q.lines[2].text:GetText())
    -- the client's title in Ukrainian (another addon's), and a route that would answer it too: left as it is
    H.questTitles[90004] = "Чужий квест"
    M.NAMES.quest["Чужий квест"] = "Наш квест"
    Q.rows = { two[1], two[2], { "quest", 90004, "[4] Чужий квест" } }
    Q.Render()
    M.wait(0.1)
    -- the same for its header: another addon's own word in the game's global (a line its redraw puts back, the header not)
    local HEAD = TRACKER_HEADER_QUESTS
    TRACKER_HEADER_QUESTS = "Квести"
    Q.RefreshFonts()
    M.wait(0.1)
    local foreign, head = Q.lines[3].text, Q.header.text
    local at, atH = foreign:GetText(), head:GetText()
    M.key(true)
    M.key(false)
    M.wait(0.1)
    Res(out, "another addon's Ukrainian on a line and the header: left alone, after hold and release too",
        at == "[4] Чужий квест" and foreign:GetText() == at and atH == "Квести" and head:GetText() == atH,
        tostring(at) .. " / " .. tostring(foreign:GetText()) .. " / " .. tostring(atH) .. " / " .. tostring(head:GetText()))
    TRACKER_HEADER_QUESTS = HEAD
    Q.RefreshFonts()
    M.NAMES.quest["Чужий квест"] = nil
    Q.rows = { two[1], two[2] }
    Q.Render()
    M.wait(0.1)
    local uk1, fight, renders = Q.lines[1].text:GetText(), InCombatLockdown, Q.renders
    InCombatLockdown = function() return true end
    local back = T.Back()
    Uadd("off")
    T.Sync()
    M.wait(0.5)
    local still = Q.lines[1].text:GetText()
    InCombatLockdown = fight
    Res(out, "in a fight: Back and Sync do nothing (no English put, no draw again)",
        back == false and uk1 == "Віблфордська долина" and still == uk1 and Q.renders == renders,
        tostring(back) .. " " .. tostring(still) .. " " .. (Q.renders - renders))
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.5)
    Res(out, "the fight's end: the English, the addon's own font",
        Q.lines[1].text:GetText() == "Wibbleford Vale" and Own(Q.lines[1].text), Q.lines[1].text:GetText())
    Uadd("on")
    Res(out, "on again: ours, no boxes", Q.lines[1].text:GetText() == uk1 and Boxes(), Q.lines[1].text:GetText())
    R.Zone = zone
    undo()
    return out
end
