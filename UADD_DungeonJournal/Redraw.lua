-- The journal's light redraw (the hold key, names that arrive, a window opened after a switch) and its
-- first-run mode chooser. Split from Language.lua (ns.Lang); the full redraw, L.Redraw, stays there.

local _, ns = ...
local L = ns.Lang

local dirty = false        -- a switch came while the journal window was shut: redraw it when it opens

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Frame() return rawget(_G, "ForeverDungeonJournalFrame") end

-- Is one of FDJ's quest tracker windows shown? They are named ForeverDungeonJournalQuestTracker,
-- ...Tracker2, ...Tracker3 (a saved slot number, so there may be gaps). FDJ shows one only from its
-- own tracker redraw, which draws it in the language of that moment.
local function TrackerShown()
    for i = 1, 12 do
        local t = rawget(_G, "ForeverDungeonJournalQuestTracker" .. (i > 1 and i or ""))
        if type(t) == "table" and t.IsShown and t:IsShown() then return true end
    end
    return false
end

-- ── The first-run mode chooser (docs/LESSONS2.md lesson 15) ───────────────────────────────────
-- FDJ.ShowModeChooser sets the chooser's texts once, when it shows it, so it stayed Ukrainian while the key was
-- held and after "/uadd dj off". While it shows, FDJ's own call shows it again: that only sets each text in the
-- language of now and shows it (its wrapper sets the RPG card's button and its width). Never on a shut chooser
-- (that would open it), never in combat: once after it, with the state of then. A look follows, so the fonts go
-- back once its English is on (Screen.lua, Fonts.lua F.Restore).
local waiting = false
function L.Chooser()
    local c, fdj = rawget(_G, "ForeverDungeonJournalModeChooser"), FDJ()
    if waiting or not (fdj and type(fdj.ShowModeChooser) == "function" and type(c) == "table"
        and c.IsShown and c:IsShown()) then return end
    if UADD.AfterCombat(function() waiting = false UADD.SafeCall(L.Chooser) end) then waiting = true return end
    local ok, err = pcall(fdj.ShowModeChooser, true)
    ns.Screen.Schedule()
    if not ok then error(err, 0) end
end

-- The PvP icon's right-click menu (FDJ's Systems/PvP.lua) sets its one label when it shows, so held and off it
-- kept the word of that show. While it shows, the label gets FDJ's word of now; after combat when in it.
local menuWaiting = false
function L.PvPMenu()
    local m, fdj = rawget(_G, "ForeverDungeonJournalPvPMenu"), FDJ()
    local fs = type(m) == "table" and type(m.hide) == "table" and m.hide.text
    if menuWaiting or not (fdj and type(fdj.L) == "function" and fs and m.IsShown and m:IsShown()) then return end
    if UADD.AfterCombat(function() menuWaiting = false UADD.SafeCall(L.PvPMenu) end) then menuWaiting = true return end
    fs:SetText(fdj.L("TIER_HIDE"))
    ns.Screen.Schedule()
end

-- Nothing of ours touches the journal's frames in combat: a redraw asked for then (the hold key,
-- names, the window opened after a switch, the folded search) is done once when combat ends; the
-- mark stays till then.
-- FDJ itself redraws its own frames in combat (a click, its Favourites list on a bag update).
local function InCombat() return InCombatLockdown and InCombatLockdown() end
local waiter = CreateFrame("Frame")
waiter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    UADD.SafeCall(L.Light)
end)

-- The open page only (the hold key, names that just arrived): no sound, no menu.
-- Only the shown page is redrawn. A shut journal window is marked and redrawn when it opens
-- (L.OnShown); FDJ shows its search results and its trackers only from a fresh draw.
function L.Light()
    if InCombat() then return waiter:RegisterEvent("PLAYER_REGEN_ENABLED") end
    if not L.Active() then ns.Prose.Restore() end
    local f, fdj = Frame(), FDJ()
    if not (f and fdj) then return end
    -- FDJ's own relabel call, on any page and with the window shut too: the buttons above the home
    -- cards (Favourites, Loot Filter) are then right when home comes back, and FDJ's chain redraws
    -- its Favourites window (a window of its own that stays open over any page; shown or not, so
    -- it is right when it opens) and its open Loot Filter and Run Log windows.
    if type(fdj.RelocalizeLootFilter) == "function" then pcall(fdj.RelocalizeLootFilter, f) end
    if f:IsShown() then
        dirty = false
        if f.currentView == "home" then
            if type(fdj.RefreshHomeCards) == "function" then pcall(fdj.RefreshHomeCards) end
        elseif type(fdj.RefreshRPGPage) == "function" then
            pcall(fdj.RefreshRPGPage)
        end
        local box, results = f.searchEditBox, f.searchResultsFrame
        local text = box and UADD.Plain(box:GetText()) or ""
        if text ~= "" and results and results:IsShown() then pcall(ns.Search.Refresh, text) end
    else
        dirty = true
        ns.Screen.WatchShow(f)
    end
    if TrackerShown() and type(fdj.RefreshQuestTracker) == "function" then pcall(fdj.RefreshQuestTracker) end
    UADD.SafeCall(L.Chooser)
    UADD.SafeCall(ns.PvP.Redraw)
    UADD.SafeCall(L.PvPMenu)
    UADD.SafeCall(ns.Head.Texts)
    UADD.SafeCall(ns.Map.Labels)            -- the dungeon map's two boxes (Map.lua)
    UADD.SafeCall(ns.Tier.Redraw)           -- the Tier sets page, set when it draws (Tier.lua)
    ns.Screen.Schedule()
end

-- A journal window was shown (Screen.lua's OnShow hook, after FDJ's own draw on show).
function L.OnShown(frame)
    if dirty and frame == Frame() then L.Light() end
end

-- The show-original key: English while it is held.
function L.OnOriginal(show)
    if not L.Wants() then ns.held = false return end
    if (ns.held or false) == show then return end
    ns.held = show
    L.Light()
end
