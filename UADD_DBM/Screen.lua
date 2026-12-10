-- UADD - Deadly Boss Mods: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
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

-- Its windows: the options window (DBM-GUI, made on the first /dbm), the info frame, the range check, the arrow, the
-- notes editor and its other small windows. Most are made on first use: their "DBM" name prefix starts a walk then.
local ROOTS = { "DBM_GUI_OptionsFrame", "DBMInfoFrame", "DBMRangeCheck", "DBMArrow", "DBMNotesEditor",
    "DBMHyperLinks", "DBMRaidChecksFrame", "DBMBattleRezTimerFrame" }
-- Left out: the update reminder (its news, lesson 43), the debug log, the fight texts (Swap.lua owns them: their
-- GetText must stay ours, the walker reads it back), the nameplate icons (no words; made by the hundred).
local SKIP = { "DBMUpdateReminder", "DBMDebugLogFrame", "DBMWarning", "DBMSpecialWarning", "DBMNameplate", "DBT_Bar_" }

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local function Skip(_, name)
    if type(name) ~= "string" then return false end
    for i = 1, #SKIP do
        local s = SKIP[i]
        if name:sub(1, #s) == s then return true end
    end
    return false
end

-- Lesson 13: the player's own names (profiles) show in edit boxes (never walked) and in its dropdowns' rows, which
-- stay English (Results: the dropdowns are not ours yet). No label of the walk holds one.
local function PlayerLabel(_) return false end

local W = U.Walk({
    key = "dbm",
    title = "Deadly Boss Mods",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        local uk = ns.Words.Text(en)
        if ns.Words.Waited() then return uk, false end     -- a game name not known yet: asked again later
        return uk
    end,
    prefix = { "DBM_GUI", "DBMInfoFrame", "DBMRangeCheck", "DBMArrow", "DBMNotesEditor", "DBMHyperLinks",
        "DBMRaidChecksFrame", "DBMBattleRezTimerFrame" },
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
