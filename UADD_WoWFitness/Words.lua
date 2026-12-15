-- UADD - WoW Fitness: our Ukrainian for one whole English text of WoW Fitness. data/text*.lua knows ours by the hash of
-- each text (T, in ns.WFIT) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of WoW Fitness is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact), or a usage line whose /wf command stays as printed (Usage);
--   2. the lines the addon glues from pieces (lessons 6, 7, 31; Glued.lua), each piece found by its shape, never by
--      its words:
--      * the exercise line (the alert, history, challenge and quick rows): [label ": " | label " — "] part (" + " part)*,
--        at most 4 parts; a part is amount, a unit letter (s, m) or none, a space, the exercise name, maybe a note in
--        brackets. The label is a text of ours (or the hourly template); the name is ours, or a custom exercise of the
--        player's, kept as typed (known by source: its C.EXERCISES entry is custom, lesson 13); the note is ours;
--      * a play time ("<h>h <mm>m", "<m>m") alone or at a line's end ("Total: " and the time);
--      * the saved first preset's name (the addon saves its English: lesson 14): ours by display only, where a line
--        holds it; the saved data is never written;
--      * pieces joined by "  ·  ": each one ours, or a character's key (Name-Realm) kept as it is;
--   3. as a template with its slots filled (U.Shapes), then the plural marks {one|few|many} (U.Plural);
--   4. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- One piece with no Ukrainian keeps the whole line English (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

ns.WFIT = ns.WFIT or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 400, 12, 400
local DEFAULT = "Code.693dbc6a"                  -- the first preset's name, saved in English by the addon
local HM, M_ = "Code.a4d6890e", "Code.0b875d9b"  -- play time: hours and minutes; minutes only
local P

local function Key(s) return "Code." .. U.Hash(s) end

local function Filled(uk)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- A play time as the addon writes it, ours (a format row of ours, its own numbers).
local function Duration(x)
    if type(x) ~= "string" or #x > 16 then return nil end
    local h, m = match(x, "^(%d+)h (%d%d)m$")
    local uk = h and ns.WFIT[HM]
    if h then
        if type(uk) ~= "string" then return nil end
        local ok, out = pcall(string.format, uk, tonumber(h), tonumber(m))
        return ok and out or nil
    end
    m = match(x, "^(%d+)m$")
    uk = m and ns.WFIT[M_]
    if type(uk) ~= "string" then return nil end
    local ok, out = pcall(string.format, uk, tonumber(m))
    return ok and Filled(out) or nil
end

-- A `t` slot: a whole text of ours, or a play time made ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    if W.Custom(x) then return nil end              -- the player's name in a slot of ours: the line stays English
    return P.Exact(x) or Duration(x)
end

P = U.Shapes(ns.WFIT, ns.SORT, { key = "wfit", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

-- The addon's own tables, read only (never written).
local function Addon(field)
    local A = rawget(_G, "WoWFitness")
    local C = type(A) == "table" and rawget(A, "C")
    local t = type(C) == "table" and rawget(C, field)
    return type(t) == "table" and t or nil
end

-- Lesson 13: the custom exercises' names (what the player typed), known by their entry, never by their words. A set,
-- made again only when the addon's own customVersion changes (it adds 1 at each add or delete, Core's
-- LoadCustomExercises): a lookup is two rawgets and a compare (lesson 84). That change also drops the kept answers
-- (ours and W.Changed's: Screen's walker), so a text kept before a custom name existed is asked again. With no
-- customVersion (an older addon): the set is made again on each call and nothing kept is dropped.
local names, nver = {}, nil
local function Names()
    local A = rawget(_G, "WoWFitness")
    local v = type(A) == "table" and rawget(A, "customVersion") or nil
    if v ~= nil and v == nver then return names end
    local set, n = {}, 0
    local list = Addon("EXERCISES")
    if list then
        for _, def in pairs(list) do
            n = n + 1
            if n > 400 then break end
            local name = type(def) == "table" and rawget(def, "custom") and rawget(def, "name")
            if type(name) == "string" then set[name] = true end
        end
    end
    if v ~= nver then                               -- the list changed: no kept answer outlives it (also the walker's)
        cache, ncache = {}, 0
        if P and P.Forget then pcall(P.Forget) end
        if W.Changed then pcall(W.Changed) end
    end
    names, nver = set, v
    return set
end
local function Custom(name) return name ~= nil and Names()[name] == true end
W.Custom = Custom

-- Lesson 14: the English name the addon saved for its first preset, when a saved preset still has it; else nil.
local function DefaultName()
    local db = rawget(_G, "WoWFitnessDB")
    local list = type(db) == "table" and rawget(db, "presets")
    if type(list) ~= "table" then return nil end
    for i = 1, 10 do
        local p = rawget(list, i)
        if type(p) ~= "table" then break end
        local name = rawget(p, "name")
        if type(name) == "string" and #name < 40 and Key(name) == DEFAULT then return name end
    end
    return nil
end
W.DefaultName = DefaultName
-- A preset's name as shown: the saved default English is ours (display only); any other name as typed.
function W.PresetName(name)
    if type(name) == "string" and name == DefaultName() then return ns.WFIT[DEFAULT] end
    return nil
end

-- For Glued.lua (the glued lines, try 2 above).
W.Filled, W.Duration = Filled, Duration

-- A usage line with a `/wf ...` command of choices ("||" in it, from "/wf " up to " - " or the end): the command is
-- the addon's, shown as it prints it, and our data holds none of it (CLAUDE.md "Other addons' texts"). Our row is the
-- line with the command cut to "/wf" (tools/wfit_rules.py usage); the command goes back in place of our one "/wf".
local function Usage(s)
    local a = find(s, "/wf ", 1, true)
    if not a then return nil end
    local b = find(s, " - ", a, true) or (#s + 1)
    local cmd = sub(s, a, b - 1)
    if #cmd > 120 or not find(cmd, "||", 1, true) or find(cmd, "\n", 1, true) then return nil end
    local uk = P.Exact(sub(s, 1, a - 1) .. "/wf" .. sub(s, b))
    if type(uk) ~= "string" then return nil end
    local p = find(uk, "/wf", 1, true)
    if not p or find(uk, "/wf", p + 3, true) then return nil end
    return sub(uk, 1, p - 1) .. cmd .. sub(uk, p + 3)
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s) or Duration(s) or Usage(s)
    if uk then return uk end
    local Gl = ns.Glued
    if Gl then
        if find(s, "%d[sm]? ") then
            uk = Gl.Exercises(s)
            if uk then return uk end
        end
        if find(s, Gl.DOT, 1, true) then
            uk = Gl.Dotted(s)
            if uk then return uk end
        end
        uk = Gl.Preset(s)
        if uk then return uk end
        if find(s, "%dm$") then
            uk = Gl.Timed(s)
            if uk then return uk end
        end
    end
    return Filled(P.Shapes(s))
end

-- Several lines: each one ours, or one with no words at all.
local function Lines(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        elseif Custom(one) then
            return nil
        else
            local uk = Whole(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

local function Look(s)
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    if Custom(s) then return nil end                -- lesson 13: a custom exercise's name, anywhere, stays as typed
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "wfit", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.WFIT[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.WFIT[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- The custom exercises and presets change while playing: a name's answer may change with them.
function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
