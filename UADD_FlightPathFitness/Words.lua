-- UADD - Flight Path Fitness: our Ukrainian for one whole English text of Flight Path Fitness. data/text*.lua knows ours by the hash of
-- each text (T, in ns.FPF). It has no %s templates (SORT stays empty): it glues its lines with `..`, so each literal
-- piece is a row and Glued.lua reads a glued line part by part. No English of Flight Path Fitness is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact; its 895-byte disclaimer too);
--   2. as a glued line, or a text of several lines, each part of ours (Glued.lua); one part with English left that is
--      not the player's own text: the whole text stays English (no half lines, lessons 6, 7, 27).
-- The player's own text (a custom exercise) is never ours, also when it reads like one of its texts (lesson 13).
-- Its 4 default workout texts are saved into its data and shown from there (lesson 14): ours only through W.Workout,
-- when the shown text is the saved one and is one of the 4 defaults (lead decision 7), never by Translate.

local _, ns = ...
local U = UADD
local find = string.find

ns.FPF = ns.FPF or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
-- Its History and Routes pages are one text each (up to 15 entries; a route a few lines): long, many lines.
local MAXLEN, MAXCACHE = 12000, 400
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.FPF, ns.SORT, { key = "fpf", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- Its 4 default workout texts (the hashes of its defaults; FlightPathFitness.lua's defaultWorkouts).
local DEFAULT = { ["Code.75ce8cc3"] = true, ["Code.8d5cb21d"] = true, ["Code.7cd7637f"] = true, ["Code.a3005ef1"] = true }
local SLOTS = { "short", "medium", "long", "extraLong" }

local function Look(s)
    local uk = P.Exact(s)
    if uk then return uk end
    local G = ns.Glued
    return G and G.Text(s) or nil
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local G = ns.Glued
    if G and G.Typed(s) then return nil end          -- the player's text, as typed (lesson 13): before the cache
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    if #s < 120 and DEFAULT[Key(s)] then return nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "fpf", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- One of its 4 default workout texts, as shown from its saved settings: ours only while the saved value of a flight
-- length is exactly this text and the text is one of its defaults; a text the player typed stays as typed.
function W.Workout(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > 200 or not DEFAULT[Key(s)] then return nil end
    local db = rawget(_G, "FlightPathFitnessDB")
    local saved = type(db) == "table" and rawget(db, "workouts")
    if type(saved) ~= "table" then return nil end
    for _, k in ipairs(SLOTS) do
        if rawget(saved, k) == s then
            local uk = P.Exact(s)
            return type(uk) == "string" and uk ~= "" and uk or nil
        end
    end
    return nil
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.FPF[Key(s)] ~= nil and not DEFAULT[Key(s)]
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.FPF[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
    if ns.Routes then pcall(ns.Routes.Forget) end
end
function W.CacheSize() return ncache end
