-- The journal's own texts on the World Map, outside its window: inside a dungeon FDJ lends its
-- dungeon map (ForeverDungeonJournalFrame.dungeonMapPanel) to the World Map while the journal is
-- shut, with its "World Map" button and the Scarlet Monastery wing buttons (fdjWing). Their words
-- are FDJ's own and come from our strings; their fonts are fixed here, the way Screen.lua fixes
-- the journal's window (Fonts.lua, shown frames only, MIN_GAP apart).
-- OpenMap's dungeon view on the same map is another addon: UADD_OpenMap handles it.
-- Only frames FDJ made are touched; nothing of the World Map's own.

local _, ns = ...
local M = {}
ns.Map = M

local function Visible(f) return type(f) == "table" and f.IsVisible and f:IsVisible() end

local roots = {}

-- The frames FDJ put on the World Map, now.
local function Collect()
    wipe(roots)
    local journal = rawget(_G, "ForeverDungeonJournalFrame")
    roots[#roots + 1] = type(journal) == "table" and journal.dungeonMapPanel or nil
    roots[#roots + 1] = rawget(_G, "ForeverDungeonJournalWorldMapToggle")
    local map = rawget(_G, "WorldMapFrame")
    if not Visible(map) then return end
    for _, parent in ipairs({ map, map.ScrollContainer }) do
        for _, c in ipairs(type(parent) == "table" and parent.GetChildren and { parent:GetChildren() } or {}) do
            if c.fdjWing ~= nil then roots[#roots + 1] = c end
        end
    end
end

-- Is any of them shown? Each one found also brings a look when it is shown (Screen.WatchShow).
function M.AnyShown()
    Collect()
    local any = false
    for _, f in ipairs(roots) do
        ns.Screen.WatchShow(f)
        any = any or Visible(f)
    end
    return any
end

-- Called by Screen.Scan while our language is wanted: `walk` is Screen's own walk (fonts).
function M.Look(walk)
    Collect()
    for _, f in ipairs(roots) do if Visible(f) then walk(f) end end
end

-- ── The dungeon map's two boxes (FDJ's Systems/MapBossSize.lua; docs/LESSONS2.md lesson 15) ─────────────────
-- On each map draw FDJ.UpdateMapBossSizer sets the boss-icon size box's title and calls FDJ.UpdateMapQuestToggle,
-- which sets the hide-quests box's label. Both take the word from a table of their own, by language, with no ukUA,
-- so they stayed English. Wrapped (Language.lua's Install; FDJ's own kept from the first Install on, lesson 37):
-- after FDJ's own call a label that shows one of these English texts (known by its hash, no English kept here)
-- gets ours, its Cyrillic font first, then the box widths as FDJ sets them. The hold key, off and on call FDJ's
-- own UpdateMapBossSizer again (M.Labels, after combat): held or off it draws its English.
-- The hint tip over both boxes stays English: it is a GameTooltip line, which the module does not hook.
local WORDS = {
    caa18658 = "Значки босів",               -- the boss-icon size box's title
    ["7bc47ee4"] = "Сховати завдання",       -- the hide-quests box's label
}
M.WORDS = WORDS
local orig = {}
local on = false

local function Ours() return on and ns.Lang.Active() end

-- One label to ours, when it shows an English text we have words for. True when it changed.
local function Swap(fs)
    if type(fs) ~= "table" or not fs.GetText then return false end
    local uk = WORDS[UADD.Hash(fs:GetText()) or ""]
    if not uk then return false end
    if not UADD.IsCyrFont((fs:GetFont())) then ns.Fonts.Fix(fs) end
    if not UADD.IsCyrFont((fs:GetFont())) then return false end     -- no Cyrillic font: English stays
    fs:SetText(uk)
    return true
end

local function Width(fs) return fs.GetStringWidth and fs:GetStringWidth() or 60 end

-- An error: reported and counted (UADD.Fault turns the module off), but the hook works again after "on" (lesson 19).
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(UADD.ReportError, err)
        pcall(UADD.Fault, "dj", err)
    end
end

local AfterToggle = Guard(function(panel, sizer)
    local q = type(panel) == "table" and rawget(panel, "fdjQuestToggle")
    if not (Ours() and type(q) == "table" and Swap(q.label)) then return end
    local w = math.max(sizer and sizer.GetWidth and sizer:GetWidth() or 92, 4 + 22 + Width(q.label) + 10)
    q:SetWidth(w)
    if sizer and sizer.GetWidth and sizer:GetWidth() < w then sizer:SetWidth(w) end
end)

local AfterSizer = Guard(function(panel, holder)
    local c = type(panel) == "table" and rawget(panel, "fdjBossSizer")
    if not (Ours() and type(c) == "table" and Swap(c.label)) then return end
    c:SetWidth(math.max(92, Width(c.label) + 14))
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    -- FDJ's own call lays the quests box out again over the boss box's new width (and widens it to match).
    if fdj and type(fdj.UpdateMapQuestToggle) == "function" then
        pcall(fdj.UpdateMapQuestToggle, panel, holder, c:IsShown() and c or nil)
    end
end)

local function UpdateMapQuestToggle(panel, holder, sizer, ...)
    orig.UpdateMapQuestToggle(panel, holder, sizer, ...)      -- it returns nothing
    AfterToggle(panel, sizer)
end

local function UpdateMapBossSizer(panel, holder, floorButtons, ...)
    orig.UpdateMapBossSizer(panel, holder, floorButtons, ...)
    AfterSizer(panel, holder)
end

local WRAPS = { UpdateMapBossSizer = UpdateMapBossSizer, UpdateMapQuestToggle = UpdateMapQuestToggle }

-- The two boxes in the language of now, by FDJ's own call with the arguments its map draw passes (the journal
-- window's map panel, art holder and floor buttons): only once FDJ made them, never in combat (once after it,
-- with the state of then).
local waiting = false
function M.Labels()
    local fdj, f = rawget(_G, "ForeverDungeonJournal_NS"), rawget(_G, "ForeverDungeonJournalFrame")
    local panel, holder = type(f) == "table" and rawget(f, "dungeonMapPanel"), type(f) == "table" and rawget(f, "dungeonMapArtHolder")
    if waiting or not (fdj and type(fdj.UpdateMapBossSizer) == "function" and type(panel) == "table"
        and type(holder) == "table" and rawget(panel, "fdjBossSizer")) then return end
    if UADD.AfterCombat(function() waiting = false UADD.SafeCall(M.Labels) end) then waiting = true return end
    pcall(fdj.UpdateMapBossSizer, panel, holder, rawget(f, "dungeonMapFloorButtons"))
    ns.Screen.Schedule()
end

-- Only the functions this journal has.
function M.Install(fdj)
    for name, wrap in pairs(WRAPS) do
        if type(fdj[name]) == "function" and fdj[name] ~= wrap then orig[name], fdj[name] = orig[name] or fdj[name], wrap end
    end
    on = true
end

-- FDJ's functions back where nobody wrapped ours since, and the boxes' English back.
function M.Uninstall(fdj)
    for name, wrap in pairs(WRAPS) do
        if orig[name] and fdj[name] == wrap then fdj[name] = orig[name] end
    end
    on = false
    UADD.SafeCall(M.Labels)
end
