-- Texts Flight Path Fitness sets on a FontString it has just made and sizes from at once: its workout popup makes new
-- FontStrings for each exercise on every show, sets each text, then reads GetStringHeight to place the next one.
-- A walk on the next frame would come too late (the size read from the English, a longer Ukrainian cut). So each new
-- FontString of one of its named windows (or of a frame under one) is given to the walker at its birth: the walker's
-- SetText hook then puts ours in inside the addon's own SetText call (pattern: UADD_OpenMap/Born.lua).
-- Every CreateFontString of the game passes here (core U.OnNewFontString, under U.SafeCall, lesson 35): the module
-- off and a frame met before leave at a table look-up; the game's busy frames by their name only (U.GameMade); others
-- by at most 6 names up their parents, once per frame. No walk: only the frame's own regions, newest first, up to the
-- first one already given (the popup keeps its old FontStrings hidden, never reused: lesson 84, no growing cost).

local _, ns = ...
local U = UADD
local B = {}
ns.Born = B

local find = string.find
local CYR = "[\208-\210]"
local NAMED_SET = {}
for _, name in ipairs(ns.Screen.NAMED) do NAMED_SET[name] = true end
local isOurs = setmetatable({}, { __mode = "k" })   -- frame -> true under a named window, false not
local born = setmetatable({}, { __mode = "k" })     -- FontStrings already given to the walker
local kept = setmetatable({}, { __mode = "k" })     -- FontString -> its own font, while ours is on for typed text
local mine = setmetatable({}, { __mode = "k" })     -- FontString -> { en, uk }: our words around the player's text
local walker = setmetatable({}, { __mode = "k" })   -- FontString -> its last Cyrillic text that holds nothing typed
local busy = false

-- The player's own Cyrillic (a custom exercise's name in the popup, Library and Custom rows, lesson 13) is left as
-- typed, known by source (Glued.HasTyped: the saved custom fields), never by its words. The walker leaves every line
-- with Cyrillic alone, so such a line is this hook's alone; a Cyrillic line with nothing typed in it is the walker's
-- Ukrainian (it puts its font on itself; this hook runs inside the walker's own SetText too) and is left to it.
--   * Our words around the typed text ("<name> — beginner", "<n>. <name> — 8 reps"): Glued reads the line part by
--     part, the typed part kept; one part unknown: the line stays as the addon set it (no half lines, lesson 6).
--   * Its fonts have no Cyrillic (boxes, lesson 45): while on, the line gets UADD's font (U.CyrFix, its own saved),
--     and its own font back once it shows no Cyrillic, also after off (U.CyrUnfix: by its record, never by path,
--     lesson 18). Held: the English words back, our font kept (owner, 2026-11-27).
-- Busy path (its timer sets a text every frame): one GetText, one find, one compare when there is nothing to do.
local function Put(fs, t)
    busy = true
    local ok = pcall(fs.SetText, fs, t)
    busy = false
    return ok
end
local function Follow(fs)
    if busy then return end
    local ok, t = pcall(fs.GetText, fs)
    local s = ok and U.Plain(t) or nil
    local m = mine[fs]
    if m and s == m.uk then return end                          -- ours, as we put it
    mine[fs] = nil
    if not (s and find(s, CYR)) then                            -- English or none: its own font back
        if kept[fs] then U.CyrUnfix(fs, kept) end
        return
    end
    if not ns.On() or walker[fs] == s then return end
    local G = ns.Glued
    if not (G and G.HasTyped(s)) then walker[fs] = s return end
    walker[fs] = nil
    local uk = ns.WordsWanted() and G.Text(s) or nil
    if uk and Put(fs, uk) then
        local ok2, now = pcall(fs.GetText, fs)
        if ok2 and now == uk then mine[fs] = { en = s, uk = uk } elseif ok2 and now ~= s then Put(fs, s) end
    end
    U.CyrFix(fs, kept)
end
local function OnFollow(fs)
    local ok, err = pcall(Follow, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    if type(U.Fault) == "function" then pcall(U.Fault, "fpf", tostring(err)) end   -- 5: the module off (lesson 19)
end
B.Follow = Follow   -- for the checks

local function UnderNamed(f)
    local p = f
    for _ = 1, 8 do
        local name = U.Plain(p:GetName())
        if name and NAMED_SET[name] and rawget(_G, name) == p then return true end
        p = p:GetParent()
        if type(p) ~= "table" then return false end
    end
    return false
end

local function OnNewText(f)
    if type(f) ~= "table" or not ns.On() then return end
    local ours = isOurs[f]
    if ours == nil then
        ours = false
        if not U.GameMade(f) then
            local ok, v = pcall(UnderNamed, f)
            ours = ok and v == true
        end
        isOurs[f] = ours
    end
    if not ours then return end
    local list = U.Regions(f)
    local W = ns.Screen.W
    for i = #list, 1, -1 do
        local g = list[i]
        if born[g] then break end
        local ok, kind = pcall(g.GetObjectType, g)
        if ok and kind == "FontString" then
            born[g] = true
            W.Hook(g)
            pcall(hooksecurefunc, g, "SetText", OnFollow)   -- after the walker's own hook (lesson 35: U.Plain first)
        end
    end
end
B.OnNewText = OnNewText   -- for the checks

local hooked = false
-- Only while the module is on (lesson 37); the core hook stays, and leaves at once while off.
function B.Install()
    if not ns.On() then return end
    if not hooked then hooked = U.OnNewFontString(OnNewText) end
end
-- Our words back to the addon's English, only while ours still shows (lesson 23).
local function Back(fs)
    local m = mine[fs]
    mine[fs] = nil
    local ok, t = pcall(fs.GetText, fs)
    if m and ok and U.Plain(t) == m.uk then Put(fs, m.en) end
end
-- On again: the typed lines met before get UADD's font and our words again (their text may not change). Held: the
-- English words back, our font stays. Off: B.Remove.
function B.Sync()
    if not ns.On() then return B.Remove() end
    local wanted = ns.WordsWanted()
    for fs in pairs(born) do
        if mine[fs] and not wanted then pcall(Back, fs) end
        walker[fs] = nil
        pcall(Follow, fs)
    end
end
-- Off: the English words back, then each line its own font, also while the hold key is held (U.FontsForced, lesson
-- 32 again); a shown line that still shows the player's Cyrillic keeps ours until its text is English (U.FontBack:
-- no box, lesson 45), and Follow gives its own back then.
function B.Remove()
    for fs in pairs(mine) do pcall(Back, fs) end
    for fs in pairs(kept) do pcall(U.FontsForced, U.CyrUnfix, fs, kept) end
end
function B.Kept() local n = 0 for _ in pairs(kept) do n = n + 1 end return n end
