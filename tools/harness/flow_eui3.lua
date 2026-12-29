-- More steps of flow_eui.py, run after flow_eui2.lua on the same game: its own quest tracker (Tracker.lua).
-- 10 a stand-in of its tracker (EUI_CustomQuestTracker: a header, reused lines under a scroll child, each line's kind
--    and id set before its text, the height measured after), made after UADD loaded, in its Latin face. Made-up names
--    from stand-in routes: a zone, a quest title with level mark and tag, an objective item, a kill line, the
--    turn-in line, the header. A part no source has (an item, a title, a tag): the whole line English. A "wait" answer: English, then
--    ours once answered. Held: English at once in UADD's font; release: ours; off: English and its own font; on: ours.
local H = HARNESS
local M = H.eui

local Q = { lines = {}, rows = {} }
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Uadd(cmd) SlashCmdList.UADD("eui " .. cmd) M.wait(0.3) end
local function Cyr(fs) local p = fs:GetFont() return UADD.IsCyrFont(p), p end
local function Own(fs) local p = fs:GetFont() return p == EllesmereUI.OWN_FONT, p end
local function Boxes() local list = H.cyrBoxes(20) return #list == 0, table.concat(list, " | "):sub(1, 300) end

-- The stand-in tracker, as its Custom.lua builds and draws it (AcquireLine, RefreshFonts).
function Q.Build()
    if Q.frame then return end
    local f = CreateFrame("Frame", "EUI_CustomQuestTracker", UIParent)
    f:SetSize(260, 450)
    f:SetPoint("RIGHT")
    local header = CreateFrame("Button", nil, f)
    header:SetSize(260, 20)
    header.text = header:CreateFontString(nil, "OVERLAY")
    header.text:SetFont(EllesmereUI.OWN_FONT, 12, "")   -- a Latin face (its cache may give one): the hard case
    local scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetSize(260, 420)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)
    Q.frame, Q.header, Q.child = f, header, child
    EllesmereUI.RefreshQuestTrackerRows = function() C_Timer.After(0, Q.Render) end   -- its public redraw (Queue)
    f:Show()
end

local function Acquire(i, kind, id, text)
    local l = Q.lines[i]
    if not l then
        l = CreateFrame("Button", nil, Q.child)
        l.text = l:CreateFontString(nil, "OVERLAY")
        Q.lines[i] = l
    end
    if l.kind ~= kind then
        l.kind = kind
        l.text:SetFont(EllesmereUI.OWN_FONT, 12, "")   -- its face, picked when the kind changes (Latin)
        l.lastText = nil
    end
    l.id = id
    if l.lastText ~= text then
        l.lastText = text
        l.text:SetText(text)
        l.lastH = l.text:GetStringHeight()
        l.measured = l.text:GetText()                  -- what it measured (the stand-in's height is a constant)
    end
    l:Show()
    return l
end

function Q.Render()
    Q.renders = (Q.renders or 0) + 1
    for i, r in ipairs(Q.rows) do Acquire(i, r[1], r[2], r[3]) end
    for i = #Q.rows + 1, #Q.lines do Q.lines[i]:Hide() end
end
function Q.RefreshFonts() Q.header.text:SetText(TRACKER_HEADER_QUESTS) end

local NAMES = {
    zone = { ["Wibbleford Vale"] = "Віблфордська долина" },
    quest = { ["The Plonky Errand"] = "Плонкове доручення" },
    item = { ["Gizmo Sprocket"] = "Гаджетна зірочка" },
}
local slow = { asked = 0, answer = false }

local function Routes()
    local R = UADD.UALL
    local was = { Zone = R.Zone, Quest = R.Quest, Item = R.Item, Objective = R.Objective }
    R.Zone = function(en)
        if en == "Slowford" then
            slow.asked = slow.asked + 1
            if not slow.answer then return nil, true end
            return "Повільнобрід"
        end
        return NAMES.zone[en]
    end
    R.Quest = function(_, t) return NAMES.quest[t] end
    R.Item = function(en) return NAMES.item[en] end
    R.Objective = function(en, id)                    -- a kill line, only by its own quest's ID (lesson 116)
        if en == "0/4 Wobbly Kobold slain" and id == 90001 then return "Хиткий кобольд: 0/4 вбито" end
    end
    return function() R.Zone, R.Quest, R.Item, R.Objective = was.Zone, was.Quest, was.Item, was.Objective end
end
M.Q, M.NAMES, M.Routes = Q, NAMES, Routes             -- for flow_eui4.lua

-- For the chaos recipe (flow_eui.shown): its tracker drawn with ours on its lines, so the odd values go through our
-- SetText hook too. The stand-in routes stay on.
function M.tracker()
    Routes()
    ELITE = ELITE or "Elite"
    QUEST_WATCH_QUEST_READY = QUEST_WATCH_QUEST_READY or "Ready for turn-in"
    H.questTitles[90001] = "The Plonky Errand"
    Q.Build()
    Q.rows = { { "zone", "Wibbleford Vale", "Wibbleford Vale" }, { "quest", 90001, "[3] The Plonky Errand (" .. ELITE .. ")" },
        { "obj", 90001, "- 0/3 Gizmo Sprocket" }, { "obj", 90001, "- " .. QUEST_WATCH_QUEST_READY } }
    Q.Render()
end

M.R[10] = function()
    local out = {}
    local undo = Routes()
    ELITE = ELITE or "Elite"
    QUEST_WATCH_QUEST_READY = QUEST_WATCH_QUEST_READY or "Ready for turn-in"
    TRACKER_HEADER_QUESTS = TRACKER_HEADER_QUESTS or "Quests"
    H.questTitles[90001], H.questTitles[90002], H.questTitles[90003] = "The Plonky Errand", "Unknown Errand",
        "The Plonky Errand"
    Q.Build()
    local en = {
        "Wibbleford Vale",
        "[12+] The Plonky Errand (" .. ELITE .. ")",
        "- 0/3 Gizmo Sprocket",
        "- 1/2 Mystery Widget",
        "- " .. QUEST_WATCH_QUEST_READY,
        "[5] Unknown Errand",
        "[7] The Plonky Errand (Wobbly)",
        "Slowford",
        "- Gizmo Sprocket: 2/5",
        "- 0/4 Wobbly Kobold slain (0%)",
        "- 0/4 Wobbly Kobold slain",
    }
    local uk = {
        "Віблфордська долина", "[12+] Плонкове доручення (Елітне)", "- 0/3 Гаджетна зірочка", en[4],
        "- Готово до здачі", en[6], en[7], en[8], "- Гаджетна зірочка: 2/5",
        "- Хиткий кобольд: 0/4 вбито (0%)", en[11],       -- the last: another quest's line, no source by its ID
    }
    Q.rows = {
        { "zone", "Wibbleford Vale", en[1] }, { "quest", 90001, en[2] }, { "obj", 90001, en[3] },
        { "obj", 90001, en[4] }, { "obj", 90001, en[5] }, { "quest", 90002, en[6] }, { "quest", 90003, en[7] },
        { "zone", "Slowford", en[8] }, { "obj", 90001, en[9] },
        { "obj", 90001, en[10] }, { "obj", 90002, en[11] },
    }
    Q.Render()
    Q.RefreshFonts()
    local function Texts(want, what)
        local bad = {}
        for i, w in ipairs(want) do
            local got = Q.lines[i].text:GetText()
            if got ~= w then bad[#bad + 1] = i .. ": " .. tostring(got) end
        end
        return #bad == 0, what .. " " .. table.concat(bad, " | ")
    end
    local function AllFont(test)
        for i = 1, #Q.rows do
            if not test(Q.lines[i].text) then return false, i .. " " .. tostring((Q.lines[i].text:GetFont())) end
        end
        return true
    end
    local function Ours(fs) return not fs:GetText():find("[\208-\210]") or UADD.IsCyrFont((fs:GetFont())) end
    Res(out, "tracker: each line ours where every part is known, else whole English", Texts(uk, "lines"))
    Res(out, "tracker: the header's game word ours", Q.header.text:GetText() == "Завдання", Q.header.text:GetText())
    Res(out, "tracker: ours only in a Cyrillic font", AllFont(Ours))
    Res(out, "tracker: the height measured on ours", Q.lines[2].lastH == Q.lines[2].text:GetStringHeight(),
        tostring(Q.lines[2].lastH))
    Res(out, "tracker: no boxes", Boxes())
    slow.answer = true
    M.wait(2.5)
    local uk2 = { unpack(uk) }
    uk2[8] = "Повільнобрід"
    Res(out, "tracker: a wait answered: ours later, never kept English", Texts(uk2, "after wait"))
    Q.Render()
    Res(out, "tracker: its draw again with the same English keeps ours", Texts(uk2, "redraw"))
    M.key(true)
    M.wait(0.1)
    Res(out, "tracker held: the English at once", Texts(en, "held"))
    Res(out, "tracker held: the English in UADD's font", Cyr(Q.lines[1].text))
    M.key(false)
    M.wait(0.1)
    Res(out, "tracker release: ours again", Texts(uk2, "release"))
    Uadd("off")
    Res(out, "tracker off: the English", Texts(en, "off"))
    Res(out, "tracker off: the addon's own font", AllFont(function(fs) return Own(fs) end))
    Uadd("on")
    Res(out, "tracker on again: ours", Texts(uk2, "on"))
    Res(out, "tracker on again: no boxes", Boxes())
    undo()
    return out
end
