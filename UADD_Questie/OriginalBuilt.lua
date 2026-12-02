-- UADD - Questie: pages built while the show-original key is held (lesson 71).
--
-- Questie builds each page of its options window once, on its first show, and the Journey's texts
-- when it opens. A page first shown while held is built English (l10n speaks enUS then; quest
-- names come through O.EnglishName) and Questie never builds it again: the owner's "stays English
-- after Shift" (2026-12-03). So each Questie frame shown while held is kept (O.Shown in
-- OriginalWindows.lua calls O.HeldShown), and on release (O.ToUkrainian) its labels that show
-- exactly the English of one key of ours, or a quest name we made English, marks kept, get that
-- Ukrainian: hidden pages too, they stay built. Read back: a label no Cyrillic font took on gets
-- its English again (lesson 45). The texts each control's item keeps (tooltips) the same way, exact
-- keys only. After combat only, the last state, and only while the module is still on (lesson 36).

local _, ns = ...
local U = UADD
local L, O = ns.Locale, ns.Original

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local heldShown = setmetatable({}, { __mode = "k" }) -- Questie frames shown while held (built English maybe)
local madeEnglish = {}                              -- quest names made English while held: en -> uk; false: two

-- O.EnglishName (Original.lua) gave en for our uk while held.
function O.MadeEnglish(en, uk)
    local old = madeEnglish[en]
    if old == nil then madeEnglish[en] = uk elseif old ~= uk then madeEnglish[en] = false end
end

function O.HeldShown(frame) heldShown[frame] = true end

-- "/uadd questie off" while held put the English back: keep it.
function O.ForgetBuilt()
    for f in pairs(heldShown) do heldShown[f] = nil end
    madeEnglish = {}
end

-- The reverse of O.EnglishLabel: text (no Cyrillic) whose one word is a Questie key with our
-- Ukrainian (what l10n gives it now; one key has one, though two keys may share it, lesson 23) or a
-- quest name made English while held (made; two Ukrainian for one English: stop), with that
-- Ukrainian, else nil. tr: Questie's l10n.translations. A key with "%" is a format: never.
function O.UkrainianLabel(text, tr, made)
    if type(text) ~= "string" or text == "" or text:find("[\208-\210]") then return nil end
    return O.Relabel(text, function(body)
        local name = made and made[body]
        if name == false then return nil, true end
        if name then return name end
        local entry = tr and not body:find("%", 1, true) and rawget(tr, body)
        local uk = type(entry) == "table" and rawget(entry, L.LOCALE)
        if type(uk) == "string" and uk:find("[\208-\210]") then return uk end
        return nil
    end)
end

-- Questie's own frames only: its options window, a page of it, the Journey it has now (lesson 49:
-- a pooled AceGUI frame it let go may be another addon's by now).
local function Owned(f)
    local E = Module("QuestieOptionsEngine")
    if E and rawget(E, "popup") == f then return true end
    local jf = rawget(_G, "QuestieJourneyFrame")
    if type(jf) == "table" and rawget(jf, "frame") == f then return true end
    local ok, name = pcall(f.GetName, f)
    return ok and type(name) == "string" and name:find("^QuestieOptionsTab_") ~= nil
end

-- A frame we may walk, shown or hidden (a page built while held and hidden since stays built).
local function Usable(f)
    local ok, yes = pcall(function() return not f:IsForbidden() and not U.WalkFrames.Protected(f) end)
    return ok and yes
end

local function Always() return true end

local waiting = false
local Restore
local function Later()
    waiting = false
    local ok, err = pcall(Restore)
    if not ok then U.ReportError(err); U.Fault("questie", err) end
end

-- A page's control keeps its item (QuestieOptionsControls.Create: control.itemData), whose texts
-- _NormalizeItem translated at build: the hover tooltip (_ApplyTooltip) and a later refresh read
-- them again. So each field that is exactly the English of a key of ours gets that Ukrainian. A
-- format key (a table: the Journey's title) gave a filled text, no key: it stays English. Dropdown
-- entries are not built with the page (the tab's lists or a function at menu open): nothing here.
local FIELDS = { "title", "tooltip", "description", "btnLabel", "minLabel", "maxLabel" }

function O.UkrainianItem(item, tr)
    if type(item) ~= "table" or type(tr) ~= "table" then return 0 end
    local n = 0
    for _, field in ipairs(FIELDS) do
        local text = rawget(item, field)
        if type(text) == "string" and text ~= "" and not text:find("%", 1, true) then
            local entry = rawget(tr, text)
            local uk = type(entry) == "table" and rawget(entry, L.LOCALE)
            if type(uk) == "string" and uk:find("[\208-\210]") then item[field] = uk; n = n + 1 end
        end
    end
    return n
end

local function Item(f, tr)
    local item = rawget(f, "itemData")
    if type(item) ~= "table" then return end
    local ok, err = pcall(O.UkrainianItem, item, tr)
    if not ok then U.ReportError(err); U.Fault("questie", err) end
end

-- Called on release (O.ToUkrainian, inside O.Redraw's pcall). Returns the frames walked.
function Restore()
    if waiting or O.held then return 0 end          -- held again before it ran: the next release does it
    if L.state ~= "on" or not L.IsActive() then     -- turned off (maybe while it waited): English stays
        O.ForgetBuilt()
        return 0
    end
    if U.AfterCombat(Later) then waiting = true; return 0 end
    local roots = {}
    for f in pairs(heldShown) do
        heldShown[f] = nil
        if Owned(f) then roots[#roots + 1] = f end
    end
    local made = madeEnglish
    madeEnglish = {}
    if #roots == 0 then return 0 end
    local l10n = L.Questie_l10n()
    local tr = l10n and type(l10n.translations) == "table" and l10n.translations or nil
    return O.Walk(roots, Usable, Always, function(fs)
        local ok, text = pcall(fs.GetText, fs)
        local uk = ok and O.UkrainianLabel(text, tr, made)
        if not uk or uk == text then return end
        fs:SetText(uk)
        if not U.IsCyrFont((fs:GetFont())) then fs:SetText(text) end
    end, tr and function(f) Item(f, tr) end)
end
O.Restore = Restore
