-- UADD - GearQuest Forever: its Filter window (1.5: GearQuestFilterWindow, a panel under its log window).
--
-- Its words there come from its L (ours through Locale.lua; held, off and on: Screen.lua's walk). Its headings get
-- its own font call (Fonts.lua puts our face on them), but many of its small labels get none: they keep the game
-- font object they were made on (GameFontNormalSmall and the like), which has no Cyrillic on Forever, so our words
-- there drew as boxes (docs/OPEN-BOXES.md, closed 2026-12-22; lesson 32 again).
--   * After it builds the window and after each refresh of it (its side rows are made and filled there), each text
--     in it gets the font that draws it: UADD's Cyrillic face while it shows Cyrillic (Rows.lua's CyrOn: core
--     U.CyrOnLocked, else U.CyrOnOwn, read back; a button's label in every state through the core, lesson 46), its
--     own font back when it does not (U.FontBack; held: ours stays, U.FontsKept, owner 2026-11-27).
--   * A Cyrillic text no font of ours took: its English back, then its own font (lesson 45), never boxes.
--   * A text that already has our face (a heading Fonts.lua did) keeps it: nothing saved, Fonts.lua gives it back.
--   * Held, off and on: Module.lua runs the same pass after the walk switched its words, out of combat (lesson 36).
--     Its refresh hook runs in a fight too: one window the player just opened or clicked, fonts only, no protected
--     frame, at most MAX texts.
-- Any error leaves the text as it was.

local _, ns = ...
local U = UADD
local G = ns.Glued

local Fi = {}
ns.Filter = Fi

local CYR = "[\208-\211]"
local DEPTH, MAX = 8, 600
local GetText = G.GetText
local fixed = 0

local function Kind(f)
    local ok, k = pcall(f.GetObjectType, f)
    return ok and k or nil
end

local function Fix(fs)
    local R = ns.Rows
    local t = GetText(fs)
    if not (t and t:find(CYR)) then return R.FontBack(fs) end
    if R.CyrOn(fs) then
        fixed = fixed + 1
        if U.Glue then pcall(U.Glue.Watch, fs, "gq") end   -- a mark our file lacks (lesson 51)
        return
    end
    local en = ns.Screen.Other(t, true)                   -- no face of ours took: its English, whole (lesson 45)
    if en and en ~= t then G.SetRaw(fs, en) end
    R.FontBack(fs)
end

local function Walk(f, depth, seen)
    if seen.n >= MAX or depth > DEPTH or seen[f] then return end
    seen[f], seen.n = true, seen.n + 1
    local k = Kind(f)
    if k == "EditBox" or k == "GameTooltip" then return end   -- the player's numbers; not its window
    if k == "FontString" then return Fix(f) end
    for _, r in ipairs(U.Regions(f)) do
        if seen.n < MAX and Kind(r) == "FontString" then seen.n = seen.n + 1; Fix(r) end
    end
    for _, c in ipairs(U.Children(f)) do Walk(c, depth + 1, seen) end
end

local function Panel()
    local p = rawget(_G, "GearQuestFilterWindow")
    return type(p) == "table" and type(p.GetObjectType) == "function" and p or nil
end

local function Look()
    local p = Panel()
    if p then Walk(p, 1, { n = 0 }) end
end

local hooked = false
function Fi.Install()
    if hooked then return end
    local g = ns.Loc.Addon()
    local log = g and rawget(g, "Log")
    if type(log) ~= "table" then return end
    hooked = true
    for _, name in ipairs({ "EnsureFilterWindow", "RefreshFilterWindow" }) do
        if type(rawget(log, name)) == "function" then hooksecurefunc(log, name, G.Guard(Look)) end
    end
end

-- After the walk switched its words (on, held, off): each text's font follows it.
function Fi.Sync()
    if hooked then Look() end
end

function Fi.Count() return fixed end
