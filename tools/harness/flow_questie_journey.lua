-- Lua side of flow_questie_journey.py: Questie's real Journey window (12.22: Journey/Window/JourneyWindow.lua) and
-- its hints (JourneyHints.lua) next to our module, with the harness's HelpTip (wow_helptip.lua).
local H = HARNESS
local F = H.flow
local J = {}
F.J = J

local function M(name) return QuestieLoader:ImportModule(name) end
local function Cyr(t) return type(t) == "string" and t:find("[\208-\210]") ~= nil end
local function Box(fs, t) return Cyr(t) and not (UADD.IsCyrFont((fs:GetFont())) or UADD.Glue.FamilyCyr(fs, t)) end

local function Font(fs)
    local path, size, flags = fs:GetFont()
    local o = fs:GetFontObject()
    return table.concat({ tostring(path), tostring(size), tostring(flags), tostring(o and o:GetName()) }, "|")
end

-- ── The hints ─────────────────────────────────────────────────────────────────────────────────
-- Questie's hints up: their texts joined, how many, how many would show boxes, and how many of the pool's frames
-- have not the font of a frame fresh from the game's template.
function J.Tips()
    local fresh = Font(UIParent:CreateFontString(nil, "ARTWORK", "GameFontHighlight"))
    local out, box, font = {}, 0, 0
    for tip in HelpTip.framePool:EnumerateActive() do
        if tip.parent ~= J.otherParent then out[#out + 1] = tip.info.text end
        if Box(tip.Text, tip.Text:GetText()) then box = box + 1 end
        if Font(tip.Text) ~= fresh then font = font + 1 end
    end
    table.sort(out)
    return table.concat(out, "\n"), #out, box, font
end

-- Another addon's hint, from its own file.
local other = loadstring([[local parent, info = ... HelpTip:Show(parent, info)]], "@AddOns/OtherAddon/Tips.lua")
function J.Other(text)
    J.otherParent = J.otherParent or CreateFrame("Frame", nil, UIParent)
    other(J.otherParent, { text = text, buttonStyle = HelpTip.ButtonStyle.GotIt })
end
function J.OtherUp(text) return HelpTip:IsShowing(J.otherParent, text) end

-- Questie's own look at what to show. Entry: the first hint again, at a button that is on screen.
function J.Update() M("JourneyHints").Update() end
function J.Entry()
    local button = CreateFrame("Button", nil, UIParent)
    button:Show()
    M("JourneyHints").Register("entry", function() return button end, "minimap")
    J.Update()
end
function J.SeenAllBut(key)
    local seen = Questie.db.global.journeyHintsSeen
    for _, k in ipairs({ "entry", "zone", "search", "plus", "categories", "dungeon", "history", "settings" }) do
        if k ~= key then
            local up = M("JourneyHints")
            up.Acknowledge(k)                           -- ends the one that is up, as its "Got it" does
            seen[k] = true
        end
    end
end

-- ── The window ────────────────────────────────────────────────────────────────────────────────
function J.Open(tab)
    M("JourneyWindow").Show(tab)
    H.pump(40, nil, 0.05)
    return QuestieJourneyFrame and QuestieJourneyFrame:IsVisible() and true or false
end

-- A place as Questie tells it for a giver with one spawn in a zone, the client giving its English name first
-- (C_Map.GetAreaInfo, as an English client does). The zone: the first with a name of ours not asked before.
function J.PlaceIn()
    local l10n, info = M("l10n"), C_Map.GetAreaInfo
    local id, en
    for _, zones in pairs(l10n.zoneLookup) do
        for i, name in pairs(zones) do
            local e = l10n.translations[name]
            if type(e) == "table" and Cyr(rawget(e, "ukUA")) and (not id or i > id) then id, en = i, name end
        end
    end
    C_Map.GetAreaInfo = function(i) if i == id then return en end return info(i) end
    local text, _, tom = M("JourneyEntityDetails").GetPlace("npc", { id = 1, name = "x", spawns = { [id] = { { 6.5, 73.6 } } } })
    C_Map.GetAreaInfo = info
    return text, en, l10n.translations[en].ukUA, tom ~= nil
end

-- The longest shown list: its rows filled again from `part` (0 to 1) of its length. Returns that length.
function J.Scroll(part)
    local best
    for _, list in ipairs(H.lists) do
        local n = list:IsVisible() and list.provider and list.provider:GetSize() or 0
        if n > (best and best.provider:GetSize() or 0) then best = list end
    end
    if not best then error("journey: no list shown") end
    best:ScrollTo(math.floor(best.provider:GetSize() * part))
    return best.provider:GetSize()
end

-- A click on the first shown row that takes one and opens a page of details.
function J.Click()
    local done = false
    local function Try(f)
        if done or not f:IsVisible() then return end
        local click = f:GetObjectType() == "Button" and f:GetScript("OnClick")
        if click and f.GetElementData then done = pcall(click, f, "LeftButton") end
        for _, c in ipairs({ f:GetChildren() }) do Try(c) end
    end
    Try(QuestieJourneyFrame)
    H.pump(5, nil, 0.05)
    return done
end

-- A journey of a few days: quests accepted and done, and levels (the client's names for months and days).
function J.Live(n)
    CALENDAR_FULLDATE_MONTH_NAMES = CALENDAR_FULLDATE_MONTH_NAMES or { "January", "February", "March", "April", "May",
        "June", "July", "August", "September", "October", "November", "December" }
    CALENDAR_WEEKDAY_NAMES = CALENDAR_WEEKDAY_NAMES or { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday",
        "Friday", "Saturday" }
    for _ = 1, n do J.Level() end
end
function J.Level()
    local list = Questie.db.char.journey
    local at = #list + 1
    list[at] = { Event = "Level", NewLevel = at + 1, Timestamp = 1700000000 + at * 40000, Party = {} }
end
-- The window for a new note, opened or closed: its texts (its button is set once, and never again).
-- The game's ScrollingEditBoxTemplate gives its two inner frames.
function J.Note()
    local make = CreateFrame
    CreateFrame = function(kind, name, parent, template, ...)
        local f = make(kind, name, parent, template, ...)
        if template == "ScrollingEditBoxTemplate" then
            local box, edit = make("Frame", nil, f), make("EditBox", nil, f)
            f.GetScrollBox, f.GetEditBox, f.SetFocus = function() return box end, function() return edit end, function() end
        end
        return f
    end
    local ok, err = pcall(M("QuestieJourney").private.ToggleNoteWindow)
    CreateFrame = make
    if not ok then error(err, 0) end
    H.pump(5, nil, 0.05)
    return J.Texts(QuestieJourneyNoteFrame)
end
function J.Entries() return #Questie.db.char.journey end
function J.Refresh() M("JourneyWindow").Refresh(); H.pump(5, nil, 0.05) end

function J.Fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

function J.Close()M("JourneyWindow").Hide(); H.pump(5, nil, 0.05) end

local function Each(f, fn)
    if not f:IsVisible() then return end
    for _, r in ipairs({ f:GetRegions() }) do
        if r:GetObjectType() == "FontString" and r:IsVisible() then fn(r) end
    end
    for _, c in ipairs({ f:GetChildren() }) do Each(c, fn) end
end

-- The shown texts of the Journey: Ukrainian ones, all, those with boxes, then both lists.
function J.Texts(root)
    root = root or QuestieJourneyFrame
    local uk, n, box, ukList, enList = 0, 0, 0, {}, {}
    if not root then return 0, 0, 0, "", "" end
    Each(root, function(fs)
        local t = fs:GetText()
        if type(t) ~= "string" or t == "" then return end
        n = n + 1
        if Cyr(t) then uk = uk + 1; ukList[#ukList + 1] = t else enList[#enList + 1] = t end
        -- A label of the window is drawn in our own file (JourneyFont.lua), never only in a game font's.
        if Cyr(t) and not UADD.IsCyrFont((fs:GetFont())) then box = box + 1; J.boxed = Font(fs) .. " " .. t end
    end)
    return uk, n, box,table.concat(ukList, " / "), table.concat(enList, " / ")
end
