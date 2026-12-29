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

-- ── A tooltip FDJ fills on hover (lesson 15 again, docs/LESSONS10.md) ──────────────────────────
-- About a hundred of FDJ's frames fill GameTooltip once, in their own OnEnter, through FDJ.L: world map marks,
-- journal and home buttons, loot rows, tracker rows, the run log, the minimap button. Held, off and on such a tip
-- kept the words of the hover. While it shows and its owner is FDJ's, the owner's OnEnter runs again through the
-- client's ExecuteFrameScript (base script and its HookScript hooks, as FDJ's own refresh does): the language of
-- now, the fonts the tip takes (lesson 32). No ExecuteFrameScript: the tip stays as it is. GetScript gives the base
-- alone, and FDJ hooks that fill the whole tip (the lost quest, the locked RPG tab, edit mode) would lose to it.
-- FDJ's own: its code set the owner (GameTooltip:SetOwner post-hook, the stack once per owner, lesson 66; a weak
-- memo read before any call, lesson 12; a game family by name, no stack), or the LibDBIcon button by FDJ's name,
-- or a map mark by its two fields (_fdjKey, target).
-- Left alone, why:
--   * any other owner (another addon's, the game's), even when FDJ adds lines to its tip (item tips: ItemSource,
--     ItemIdLearner; ItemRefTooltip): its OnEnter is not FDJ's; the game fills those again itself;
--   * UIParent and WorldFrame: owners every addon shares (FDJ's settings fall back to UIParent);
--   * FDJ's hidden scan tooltip (never shown) and a tip FDJ fills from OnUpdate (the route line): no OnEnter;
--   * an owner not under the mouse: the tip came from a click or a timer, an OnEnter now would be a false hover;
--   * a forbidden owner, and anything in combat (lesson 36: once after it, with the state of then);
--   * OnEnter with a side effect that matters: none found in the pin (sounds, saved data, map changes and
--     attributes sit in OnClick); its OnEnters only fill, highlight and set an OnUpdate, so twice is harmless.
local FOLDER = "AddOns[/\\]ForeverDungeonJournal[/\\]"
local made = setmetatable({}, { __mode = "k" })   -- owner -> FDJ's code made it GameTooltip's owner
local function Noted(owner)
    if not (ns.db and ns.db.enabled) then return end
    if UADD.GameMade(owner) then made[owner] = false return end    -- nameplates, raid frames: by name, no stack
    made[owner] = UADD.MadeBy(FOLDER) and true or false
end
local hooked = false
function L.TipInstall()
    local tip = rawget(_G, "GameTooltip")
    if hooked or not (type(tip) == "table" and type(tip.SetOwner) == "function") then return end
    hooked = true
    for _, k in ipairs({ "UIParent", "WorldFrame" }) do                 -- shared owners: never FDJ's
        local f = rawget(_G, k)
        if type(f) == "table" then made[f] = false end
    end
    -- Every tooltip of the game passes here: a known owner leaves before any call; the stack once per owner.
    hooksecurefunc(tip, "SetOwner", function(_, owner)
        if type(owner) ~= "table" or made[owner] ~= nil or not UADD.CanRead(owner) then return end
        UADD.SafeCall(Noted, owner)
    end)
end

local function Fdjs(o)
    return made[o] or o == rawget(_G, "LibDBIcon10_ForeverDungeonJournal")
        or (o._fdjKey ~= nil and type(o.target) == "table")
end

local tipWaiting, tipRunning = false, false
function L.MapTip()
    local tip = rawget(_G, "GameTooltip")
    if tipWaiting or tipRunning or not (type(tip) == "table" and tip.IsShown and tip:IsShown() and tip.GetOwner) then
        return
    end
    local o = tip:GetOwner()
    if not UADD.CanRead(o) or o == rawget(_G, "UIParent") or o == rawget(_G, "WorldFrame") or not Fdjs(o) then return end
    if not (o.GetScript and o.IsMouseOver) or (o.IsForbidden and o:IsForbidden()) then return end
    if type(o:GetScript("OnEnter")) ~= "function" or not o:IsMouseOver() then return end
    if UADD.AfterCombat(function() tipWaiting = false UADD.SafeCall(L.MapTip) end) then
        local timer = rawget(_G, "C_Timer")              -- waiting only when a look was really put off
        tipWaiting = type(timer) == "table" and type(timer.After) == "function"
        return
    end
    local run = rawget(_G, "ExecuteFrameScript")
    if type(run) ~= "function" then return end
    tipRunning = true                                    -- an OnEnter that leads back here runs once
    local ok, err = pcall(run, o, "OnEnter")
    tipRunning = false
    if not ok then error(err, 0) end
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
    UADD.SafeCall(L.MapTip)                 -- a shown tooltip FDJ filled on hover
    UADD.SafeCall(ns.Route.Redraw)          -- the route's box and note, set when they open (Route.lua)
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
