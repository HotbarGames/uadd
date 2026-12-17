-- UADD - Syndicator: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * The named windows are roots; a frame the addon makes later under them (or by its name prefix) starts a walk
--     again (U.Walk's OnNewFrame), so windows made on first open are covered (lesson 2).
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

-- Its windows: its options page (a nameless canvas in the game's Settings, found through Syndicator.OptionsCategory)
-- and its search builder, which Baganator's customise dialog holds (one named frame per Baganator skin; the builder is
-- made nameless under it, on first open: U.Walk walks a new frame under a known one).
local HOST = "BaganatorCustomiseDialogFrame"
local SKINS = { "blizzard", "blizzard_black", "dark", "elvui", "gw2_ui", "ndui", "ellesmereui" }
-- No window of it to leave out (it has no What's New, lesson 43) and no game-name frames.
local SKIP = {}

-- Its Settings canvas, as the game lays it out (UADD_RoadToSixty/Screen.lua Canvas()).
local function Canvas()
    local host = rawget(_G, "Syndicator")
    local cat = type(host) == "table" and rawget(host, "OptionsCategory") or nil
    if type(cat) ~= "table" then return nil end
    local panel = rawget(_G, "SettingsPanel")
    if type(panel) == "table" and type(panel.GetLayout) == "function" then
        local ok, layout = pcall(panel.GetLayout, panel, cat)
        if ok and type(layout) == "table" and type(layout.GetFrame) == "function" then
            local okF, f = pcall(layout.GetFrame, layout)
            if okF and type(f) == "table" then return f end
        end
    end
    local f = rawget(cat, "frame")
    return type(f) == "table" and f or nil
end

local function Roots()
    local list = {}
    local ok, canvas = pcall(Canvas)
    if ok and canvas then list[1] = canvas end
    for _, skin in ipairs(SKINS) do
        local f = rawget(_G, HOST .. skin)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- Lesson 13: the rows of its character and guild lists show the player's names (the row button keeps the name in its
-- own field fullName): never ours, even when a name is spelled like one of our words.
local function PlayerLabel(fs)
    local f, i = fs, 0
    while type(f) == "table" and i < 3 do
        if rawget(f, "fullName") ~= nil then return true end
        local ok, p = pcall(f.GetParent, f)
        if not ok then return false end
        f, i = p, i + 1
    end
    return false
end

local W = U.Walk({
    key = "syn",
    title = "Syndicator",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        return ns.Words.Translate(en)
    end,
    prefix = HOST,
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
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
