-- UADD - Details! Damage Meter: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23). Its locale table and its own tables are never written (lesson 1): only drawn FontStrings change, so
-- what it saves, compares or sends in a report stays English (lesson 14).
--   * Roots: its main windows (the title label, the toolbar), the options window, the report, welcome, bookmark,
--     custom, breakdown (both kinds) and the small windows. A frame it makes later under them (or by a root's name)
--     starts a walk again (U.Walk's OnNewFrame), so windows made on first open are covered (lesson 2).
--   * Not walked: the bars (DetailsRowFrame<N>: names and numbers, secret in a fight on this client, and its report
--     reads them back), its news windows (lesson 43), the statistics window (it compares its own label texts).
--   * Hidden options pages (21 built at first open, kept): skipped while hidden, walked when one shows (lesson 48).
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
--   * Spell and NPC names in the rows of its bar tooltip and breakdown: by the row's own data (Names.lua Row).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find = string.find

local S = {}
ns.Screen = S

local ROOTS = {
    "DetailsOptionsWindow", "DetailsReportWindow", "DetailsWelcomeWindow", "DetailsSwitchPanel",
    "DetailsBookmarkManager", "DetailsBreakdownWindow", "DetailsCustomPanel", "DetailsYesNoWindow",
    "DetailsAllAttributesFrame", "DetailsCDTrackerWindow", "DetailsClassColorManager", "DetailsEventTrackerOptions",
    "DetailsCurrentRealDPSOptions", "DetailsSpellBreakdownOptionsPanel", "DetailsCopyValueFrame",
    "DetailsWindowOptionsBarTextEditor", "DetailsWindowOptionsBrokerTextEditor", "DetailsWaitForPluginFrame",
    "DetailsPluginContainerWindow", "DetailsDLC12TooltipFrame",   -- the tools window (sidebar, pages); a bar's tooltip
}
local INDEXED = { "DetailsBaseFrame", "DetailsBreakdownMidnightMainPanel" }      -- one per window: 1, 2, ...
local MAXINDEX = 16
-- Its detached windows (the options preview among them) take numbers 90 to 120.
local DETACHED_FIRST, DETACHED_LAST = 90, 120
-- Names a new frame may start with to start a walk (no lookup): the roots, and the title label of a window.
-- The Spell List's pages (DetailsForge<page>FilterPanel, ...FillPanel) are made at the first click on their button.
local PREFIX = { "DetailsAttributeStringInstance", "DetailsForge" }
for _, n in ipairs(ROOTS) do PREFIX[#PREFIX + 1] = n end
for _, n in ipairs(INDEXED) do PREFIX[#PREFIX + 1] = n end

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    for _, base in ipairs(INDEXED) do
        for i = 1, MAXINDEX do
            local f = rawget(_G, base .. i)
            if type(f) == "table" then list[#list + 1] = f end
        end
    end
    for i = DETACHED_FIRST, DETACHED_LAST do
        local f = rawget(_G, INDEXED[1] .. i)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local W
local pages = setmetatable({}, { __mode = "k" })         -- hidden options pages with our OnShow walk

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

-- A text of its windows we have no Ukrainian for: noted for the owner (U.Missed: off by default), never in a fight.
function S.Miss(en, fs)
    if Fighting() or type(U.Missed) ~= "function" then return end
    if type(en) == "string" and find(en, "^%$%a+$") then return end   -- a Cooltip mark (a divider line), never drawn
    pcall(U.Missed, "dt", en, fs)
end

-- An options page shows: walk that page only, on the next frame, never in a fight (lesson 36).
local function PageShown(page)
    if not ns.On() or type(page) ~= "table" then return end
    local function Go()
        if not ns.On() then return end
        if Fighting() then
            if U.AfterCombat(Go) then return end
        end
        W.Walk(page)
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Go) end) else Go() end
end
S.PageShown = PageShown

local function Shown(f)
    local ok, yes = pcall(f.IsShown, f)
    return ok and yes and true or false
end

-- Skipped frames: the news windows; a hidden options page (its OnShow walks it).
local function Skip(f, name)
    name = U.Plain(name)
    if not name then return false end
    if find(name, "^DetailsNewsWindow") then return true end
    -- In the tools window: the statistics page (it reads its labels back into a report, lesson 14) and the API page
    -- (a developer page: code words). The Spell List is walked: its rows are text boxes (skipped), its heads ours.
    if find(name, "^DetailsRaidHistoryWindow") or find(name, "^DetailsAPI2Frame") then
        return true
    end
    if find(name, "^DetailsOptionsWindowTab%d+$") and not Shown(f) then
        if not pages[f] then
            pages[f] = true
            U.HookScript(f, "OnShow", ns.Guard(function(page) PageShown(page) end))
        end
        return true
    end
    return false
end

-- Lesson 13: the player's own names (a profile, a custom display, a skin they saved) show in dropdowns and lists.
-- None is a key of ours unless it matches an English text of Details word for word; the walker never asks a text
-- with Cyrillic. A text in a frame whose name says profile stays as it is.
local function PlayerLabel(fs)
    local ok, p = pcall(fs.GetParent, fs)
    for _ = 1, 3 do
        if not ok or type(p) ~= "table" then return false end
        local okN, name = pcall(p.GetName, p)
        name = okN and U.Plain(name) or nil
        if name and find(name, "[Pp]rofile") then return true end
        ok, p = pcall(p.GetParent, p)
    end
    return false
end

-- Its own font file set by hand after our text (box case of 2026-12-09): the title label gets SetFont with the
-- player's font file (Accidental Presidency, no Cyrillic) right after its text, and again a second later; so do
-- its bars, menus and the options preview. The walker hooks only SetFontObject, and the core's font hook skips a
-- file the glyph table does not know. So each text we answered gets our own SetFont post-hook: while ours shows
-- and the new file is not Cyrillic, the walker puts ours on again (its font object, else our file at its size, read
-- back: lessons 44, 45) or the English back. The addon's new font is the walker's record, so off gives it back
-- (lesson 32). Never on UADD's own font calls (a flag; U.Hooks.Busy). Cooltip.lua does the same for its lines.
local fontHooked, refixing = setmetatable({}, { __mode = "k" }), false
local function Refont(fs)
    if refixing or not W.Ours(fs) or (U.Hooks and U.Hooks.Busy()) then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then return end
    refixing = true
    local okA, err = pcall(W.Apply, fs)
    refixing = false
    if not okA then error(err, 0) end
end
local function OnFont(fs)
    local ok, err = pcall(Refont, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "dt", tostring(err))
end
local function HookFont(fs)
    if fontHooked[fs] or not ns.On() or type(fs) ~= "table" or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end
S.Refont = Refont

W = U.Walk({
    key = "dt",
    title = "Details! Damage Meter",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        local uk, wait = ns.Words.Translate(en), nil
        if not uk then uk, wait = ns.Names.Row(en, fs) end       -- a game name in a row (Names.lua)
        if not uk then S.Miss(en, fs) end
        if uk then pcall(HookFont, fs) end
        return uk, not wait                                      -- "not now": never kept (lessons 34, 40)
    end,
    hints = true,
    prefix = PREFIX,
    font = true,
})
S.W = W

-- A text it makes later on a frame already walked (a list's rows made when it opens, lesson 54: new rows, same
-- frame): one walk on the next frame (W.Later: one for many, after a fight). Cheap first (lesson 12): on, then a
-- weak-table look-up of the owner; any other frame's new text costs nothing more.
local fontHook = false
local function NewText(owner)
    if ns.On() and W.Known(owner) then W.Later() end
end
S.NewText = NewText

function S.Install()
    if not ns.On() then return end
    if not fontHook then fontHook = U.OnNewFontString(NewText) end
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
