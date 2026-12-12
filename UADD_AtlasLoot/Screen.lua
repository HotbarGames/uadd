-- UADD - AtlasLoot Forever: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * The named windows are roots: the main window, its loot page (made with no parent, so a root of its own), the
--     favourites page and search window, and the BiS panels it puts on the PvP window. A frame the addon makes later
--     under them, or named "AtlasLoot..." (its buttons, drop-downs, select lists, BiS panels), starts a walk again
--     (U.Walk's OnNewFrame), so windows made on first open are covered (lesson 2).
--   * Its words are set once into its own tables at load (AL[...] copied into its data and drop-downs): the walker
--     finds them on screen by their English, so nothing of theirs is ever written, and off gives each one back.
--   * Its news footer (the BiS announcement) is left out (lesson 43).
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
--     A favourites list's name is the player's (lesson 13): its list window (AtlasFavListMainFrame, whose drop-down
--     shows the typed name) is never walked, so a list named like a word of ours ("Raid") stays as typed.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "AtlasLoot_GUI-Frame", "AtlasLoot_GUI-ItemFrame", "AtlasLoot_GUI-FavouritesFrame",
    "AtlasLoot_Search-Frame", "AtlasLootPVPSidePanel", "AtlasLoot_BiS_Footer" }
-- Its news (lesson 43), the tooltips it scans items with (never shown) and the favourites list window (the player's
-- list names, lesson 13).
local SKIP = { ["AtlasLoot_PSA_Footer"] = true, ["AtlasLootScanTooltip"] = true, ["AtlasLootQueryTooltip"] = true,
    ["AtlasFavListMainFrame"] = true }

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- A game name the source calls "not now" (ClassicUA still loading, lesson 40): that label's answer is not kept, and
-- one walk runs again a moment later, so the name shows once the source answers (the addon does not redraw it by
-- itself). At most AGAIN such walks until the next off/on: a source that never answers costs nothing more.
local AGAIN, again, pending = 10, 0, false
local function Again()
    if pending or again >= AGAIN or not (C_Timer and C_Timer.After) then return end
    pending, again = true, again + 1
    C_Timer.After(1, function()
        pending = false
        if ns.On() and S.W then S.W.Later() end
    end)
end

-- Lesson 83: it sets its own font file by path after a text is drawn (GUI.RefreshFonts: the title and the content bar
-- get the LibSharedMedia font again on each settings change). The core's SetFont repair (U.Hooks) takes the game
-- family's Latin file for one that draws Cyrillic, but a file set by hand pins it (lesson 44): boxes. So each text the
-- walker answers gets a SetFont post-hook once: while ours shows on it and the new file is not a Cyrillic one, the
-- walker redoes it (our font again, the addon's new file saved for off). Never while off or held (the English shows).
local hooked, refixing = setmetatable({}, { __mode = "k" }), false
local function Refix(fs)
    if refixing or not ns.WordsWanted() or not (S.W and S.W.Ours(fs)) or U.IsCyrFont((fs:GetFont())) then return end
    refixing = true
    S.W.Apply(fs)                                 -- the walker's own guard: never throws
    refixing = false
end
local function OnFont(fs)                         -- ns.Guard's way (Module.lua loads after this file)
    local ok, err = pcall(Refix, fs)
    if ok then return end
    refixing = false
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, "alf", tostring(err)) end
end
local function Watch(fs)
    if hooked[fs] or type(fs) ~= "table" or type(fs.SetFont) ~= "function" then return end
    hooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end

local W = U.Walk({
    key = "alf",
    title = "AtlasLoot Forever",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        local uk = ns.Words.Translate(en)
        if uk then Watch(fs) end
        if ns.Words.Waited() then Again() return uk, false end
        return uk
    end,
    prefix = "AtlasLoot",
    font = true,
})
S.W = W

function S.Install()
    if not ns.On() then return end
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    again = 0
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
