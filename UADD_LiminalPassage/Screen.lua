-- UADD - Liminal Passage: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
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

-- Its windows: the planner, and the template window it makes on the first click (lesson 2). It has no settings page,
-- no news window; its minimap and World Map tooltips are GameTooltip lines (Chat.lua).
local ROOTS = { "LiminalPassageFrame", "LiminalPassageTemplateFrame" }
local SKIP = {}

-- The inn finder's pop-up list hangs under its text box, where the walk never goes (a text box: hints only); its
-- empty-list line is set once, while hidden. It is a root of its own, so it is walked and its OnShow walks again.
local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    local main = rawget(_G, "LiminalPassageFrame")
    local pop = type(main) == "table" and rawget(main, "innMatches")
    if type(pop) == "table" then list[#list + 1] = pop end
    return list
end

-- Lesson 13: a /who row's title is another player's name, kept as it is even when it reads like a word of ours
-- ("Custom"): told by where it is (a row title of the players' list), never by its words.
local function PlayerLabel(fs)
    local f = rawget(_G, "LiminalPassageFrame")
    local list = type(f) == "table" and rawget(f, "playerList")
    local rows = type(list) == "table" and rawget(list, "rows")
    if type(rows) ~= "table" then return false end
    for _, row in pairs(rows) do
        if type(row) == "table" and rawget(row, "title") == fs then return true end
    end
    return false
end

-- A row title of the zones', the places' or the inn finder's list: a game name alone (a zone, a town, an inn), told by
-- where it is. Drawn only: the addon filters and sorts by its data and its text boxes, never by this text (lesson 14).
-- NamedRow(row): is it a row of those lists (its tooltip's first line is that name too: Chat.lua).
local NAMED = { "zoneList", "placeList", "innMatches" }
local function NamedRow(x, field)
    local f = rawget(_G, "LiminalPassageFrame")
    if type(f) ~= "table" or x == nil then return false end
    for _, name in ipairs(NAMED) do
        local list = rawget(f, name)
        local rows = type(list) == "table" and rawget(list, "rows")
        if type(rows) == "table" then
            for _, row in pairs(rows) do
                if type(row) == "table" and (field and rawget(row, field) or row) == x then return true end
            end
        end
    end
    return false
end
local function NameLabel(fs) return NamedRow(fs, "title") end
S.NamedRow = function(row) return NamedRow(row) end

-- Labels that show a zone name alone or a text of ours: the route chip, and the host title in compact mode.
local BARE = { "routeLabel", "hostTitle" }
local function BareLabel(fs)
    local f = rawget(_G, "LiminalPassageFrame")
    if type(f) ~= "table" then return false end
    for _, field in ipairs(BARE) do if rawget(f, field) == fs then return true end end
    return false
end

-- "Not now" from a name route (a source still loading) is never kept (second value false): the next draw, the
-- 1-second redraw too, asks again (lesson 34). A name no source has: the English, kept.
local function Kept(uk, wait)
    if wait and not uk then return nil, false end
    return uk
end
local function Named(en)
    local uk = ns.Words.Named(en)
    return Kept(uk, ns.Words.Waited())
end
local function Ours(en, fs)
    local uk = ns.Words.Translate(en)
    local wait = ns.Words.Waited()
    if uk or wait or not BareLabel(fs) then return Kept(uk, wait) end
    return Named(en)
end

local W = U.Walk({
    key = "lim",
    title = "Liminal Passage",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        if type(fs) == "table" and NameLabel(fs) then return Named(en) end
        return Ours(en, fs)
    end,
    prefix = "LiminalPassage",
    hints = true,                -- its filter boxes' placeholders; never what is typed (lesson 44)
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
