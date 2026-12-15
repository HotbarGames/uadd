-- UADD - Flight Path Fitness: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- (or a glued line read part by part, Words.lua and Glued.lua) shows our Ukrainian, in UADD's Cyrillic font; off and
-- the hold key give the English back where ours still shows (lesson 23).
--   * Roots: its main window, its workout popup (made at the first workout: late, lesson 2), its options canvas, its
--     minimap button and its named dropdowns. A frame it makes later under them (or by a name prefix) starts a walk
--     again (U.Walk's shared new-frame fan, lesson 89), so its pages built on first view are covered.
--   * Texts it sets while it builds a frame and sizes from at once (the popup's GetStringHeight): Born.lua hooks each
--     new FontString at its birth, so ours is in before the size is read.
--   * Its category checkboxes set their font object after the text: the walker's SetFontObject hook puts ours back on.
--   * The player's own text is never changed (lesson 13): a text equal to a field of a custom exercise (the saved
--     custom table, the saved history copies) is not looked up; text boxes are never walked.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = {
    "FlightPathFitnessMainFrame", "FlightPathFitnessWorkoutPopup", "FlightPathFitnessOptionsPanel",
    "FlightPathFitnessMinimapButton",
    "FPFshortDifficulty", "FPFmediumDifficulty", "FPFlongDifficulty", "FPFextraLongDifficulty",
    "FPFEquipmentDropdown", "FPFExerciseManageCategoryDropdown", "FPFExerciseManageActionDropdown",
    "FPFExerciseDifficultyFilter",
}
S.NAMED = ROOTS
local SKIP = {}

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local function PlayerLabel(en)
    local G = ns.Glued
    return G ~= nil and G.Typed(en) or false
end

local W = U.Walk({
    key = "fpf",
    title = "Flight Path Fitness",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    -- A miss that asked a game name not known yet (a taxi name before UALL Forever or ClassicUA has it) is not kept by
    -- the walker either: the next draw of that text asks again (Words.lua keeps no such miss).
    Lookup = function(en, fs)
        if PlayerLabel(en) then return nil, false end
        local Wd = ns.Words
        Wd.P.asked = false
        local uk = Wd.Translate(en)
        if uk == nil and Wd.P.asked then return nil, false end
        return uk
    end,
    prefix = { "FlightPathFitness", "FPF" },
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
