-- UADD - WoW Forever Fitness: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * Roots: its named windows (the main window with its tabs and settings panel, the F.A.Q., the category picker,
--     bankruptcy, export, the achievement and quest toasts, the tracker, gambling, Quick Bets, the live deathroll
--     window, the Live Feed window, the PvP heat map, the kill-on-sight toast, the flight popup, the minimap button).
--     Most are made on first open: a frame named "WFF..." (its names all start so), or a new frame under a known one,
--     starts a walk again (U.Walk's shared new-frame fan, lessons 2, 89).
--   * Its pages are rebuilt in place (history, achievements and lists make new texts on every refresh, with no frame
--     shown): a new text on a frame already walked asks one walk on the next frame (U.OnNewFontString; cheap first:
--     on, then a weak-table look-up, lesson 12). A walk is sliced (lesson 84).
--   * Its row titles in history and achievements get a Latin file by hand (FRIZQT__, before the text): the walker puts
--     our Cyrillic font on after the text and reads it back (lessons 2, 32, 44); the core SetFont hook keeps ours over
--     a later file (lessons 77, 83). Off gives the addon's own font back by its record (lessons 18, 45).
--   * The player's own text is never changed (lesson 13): the walker skips text boxes (only their hints are ours), a
--     text with Cyrillic, the export window's text (what the player copies out), and the labels that show a player's
--     name, told by their frame (Names.lua Label).
--   * Saved English (a debt's type, a workout, an achievement's name) is only swapped where drawn (lesson 14).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = {
    "WFF_MainFrame", "WFF_FAQFrame", "WFF_CategoryPicker", "WFF_BankruptcyFrame", "WFF_ExportFrame",
    "WFF_AchievementToast", "WFF_QuestToast", "WFFTrackerFrame", "WFF_GamblingFrame", "WFF_QuickBetsFrame",
    "WFF_DeathrollWatch", "WFF_LiveFeedWindow", "WFF_HeatMapFrame", "WFF_KOSToast", "WFF_FlightPopup",
    "WFF_MinimapButton",
}
-- Its export box and its scroll frame: the text the player copies out stays as the addon wrote it.
local SKIP = { WFF_ExportEditBox = true, WFF_ExportScrollFrame = true }

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- Lesson 13: a label that shows the player's own text, told by where it is (the export window's box, by its global).
local function PlayerLabel(fs)
    local box = rawget(_G, "WFF_ExportEditBox")
    if box == nil then return false end
    local ok, p = pcall(fs.GetParent, fs)
    return ok and p == box
end

local function Skip(frame, name)
    if name ~= nil and SKIP[name] then return true end
    if type(frame) ~= "table" then return false end
    return frame == rawget(_G, "WFF_ExportEditBox") or frame == rawget(_G, "WFF_ExportScrollFrame")
end

-- The heat map's cursor readout: new coordinates on each mouse move (20 a second), a line that stays English
-- (halves_unfit). Only a whole row of ours (its hint) is asked there: one hash, no pieces, no cache churn (lesson 84).
local function Readout(fs)
    local hm = rawget(_G, "WFF_HeatMapFrame")
    return type(hm) == "table" and rawget(hm, "readout") == fs
end

local W = U.Walk({
    key = "wff",
    title = "WoW Forever Fitness",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        local N = ns.Names
        if N and N.Label(fs, en) then return nil, false end            -- a label of a player's name (Names.lua)
        if Readout(fs) and ns.WFF["Code." .. U.Hash(en)] == nil then return nil end
        local uk = ns.Words.Translate(en)
        if uk == nil and ns.Words.Waited() then return nil, false end   -- a game name not ready: asked again
        return uk
    end,
    prefix = "WFF",
    font = true,
    hints = true,
})
S.W = W

-- A text it makes later on a frame already walked (a page rebuilt in place): one walk on the next frame
-- (W.Later: one for many, after a fight). Cheap first (lesson 12): on, then a weak-table look-up of the owner.
local fontHook = false
local function NewText(owner)
    if ns.On() and W.Known(owner) then W.Later() end
end
S.NewText = NewText

-- The daily picker (WFF_CategoryPicker) is made on its first show, 5 s after login, while the login's roots walk may
-- still go on (its kept pages: thousands of frames, sliced, the frame's walk time shared by every walker). A new root
-- then waits for that whole walk to end (WalkJob "again"): the owner saw it all English (2026-12-16). So each show
-- of it walks only it at once (W.Walk: its own part, a few frames), after its skin's post-hook laid it out again;
-- later texts on it (its steps, the skin's Relayout) go through the walker's SetText hooks.
local pickHook = false
local function Picked()
    if not ns.On() then return end
    local f = rawget(_G, "WFF_CategoryPicker")
    if type(f) == "table" then W.Walk(f) end
end
local function PickHook()
    if pickHook or type(rawget(_G, "WFF_ShowCategoryPicker")) ~= "function" then return end
    pickHook = true
    hooksecurefunc("WFF_ShowCategoryPicker", function() U.SafeCall(Picked) end)
end

function S.Install()
    if not ns.On() then return end
    if not fontHook and type(U.OnNewFontString) == "function" then fontHook = U.OnNewFontString(NewText) end
    PickHook()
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
