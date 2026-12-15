-- UADD - WoW Fitness: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * The named windows are roots: the main window (made at its first open), the quick panel and the alert anchor. A
--     frame the addon makes later under them (a tab page at its first view) starts a walk again (U.Walk's OnNewFrame),
--     so pages made on first open are covered (lesson 2). It has no What's New window (lesson 43).
--   * The player's own text is never changed: the walker skips text boxes (their placeholders are ours: hints) and any
--     text that already has Cyrillic; the places that show what the player typed are told by where they are.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "WoWFitnessMainFrame", "WoWFitnessQuickPanel", "WoWFitnessAlertAnchor" }
local SKIP = {}

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local function Parent(x)
    if type(x) ~= "table" or type(x.GetParent) ~= "function" then return nil end
    local ok, p = pcall(x.GetParent, x)
    return ok and type(p) == "table" and p or nil
end

-- Lesson 13, by place: an exercise row's name cell (a row with a colour swatch: My exercises, Statistics, Summary)
-- holds a custom exercise's name as typed; the preset dropdown (the row with New, Rename and Delete) and its button
-- hold the player's preset names. Returns "name" or "preset", else nil.
local function Place(fs)
    local row = Parent(fs)
    if not row then return nil end
    if rawget(row, "name") == fs and rawget(row, "swatch") ~= nil then return "name" end
    local dd = row
    for _ = 1, 2 do
        local up = Parent(dd)
        if up and rawget(up, "dd") == dd and rawget(up, "rename") ~= nil then return "preset" end
        dd = up
        if not dd then break end
    end
    return nil
end
S.Place = Place

-- The player's own text in a place of theirs: a custom exercise's name stays as typed; a preset's name too, but the
-- saved first preset's English (the addon's own word, lesson 14) shows ours, by display only. Second value false:
-- never kept (the lists change while playing).
local function PlayerLabel(en, where)
    if where == "preset" then return ns.Words.PresetName(en), false end
    if ns.Words.Custom(en) then return nil, false end
    return ns.Words.Translate(en), false
end

local W = U.Walk({
    key = "wfit",
    title = "WoW Fitness",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        local where = type(fs) == "table" and Place(fs)
        if where then return PlayerLabel(en, where) end
        return ns.Words.Translate(en)
    end,
    prefix = "WoWFitness",
    hints = true,                -- the new exercise box's placeholder (Settings 413); never what is typed (lesson 44)
    font = true,
})
S.W = W
-- The player's custom exercises changed (Words.lua Names): each text's kept answer is asked again at its next draw.
ns.Words.Changed = function() W.Forget() end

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
