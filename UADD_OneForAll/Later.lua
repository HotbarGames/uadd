-- UADD - OneForAll: a game name whose source said "not now", asked again (lessons 34, 36, 103).
--
-- The owner's game of 2026-12-28: its trainer window's spell rows ("Drain Mana") stayed English although ClassicUA and
-- UALL Forever both have them. A route answers nil, "not now" (in combat, just after login, its source busy), and
-- OneForAll sets such a text once. The readers dropped the second value, so Screen.lua's Lookup gave a plain miss, and
-- the walker keeps a miss: that label never asked again while its text stayed the same.
--   * W.Late(pcall(route, ...)): the same ok and answer, the "not now" noted (P.late). P.waits (CodeText.lua, Shapes.lua)
--     counts those of the core's own slots: an item's name, an item or quest link.
--   * L.Begin() before a Lookup's readers, L.Miss(fs, en) at its miss: true while a source said "not now" in between:
--     the caller never keeps that miss. The label is asked again with all the others: every RETRY s, at most TRIES times,
--     never in combat, only while it still shows that English. Then its miss is kept as any other: a source that is
--     off for good costs nothing more.
-- Its buff cards have their own (CardWait.lua). Loaded after Words.lua, before the readers.

local _, ns = ...
local U = UADD
local W = ns.Words
local P = W.P
local L = {}
ns.Later = L

local RETRY, TRIES = 3, 10
local waits = setmetatable({}, { __mode = "k" })   -- FontString -> { en, n }
local mark, armed = 0, false

function W.Late(ok, uk, wait)
    if ok and wait == true then P.late = true end
    return ok, uk
end

local function Shows(fs, en)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) == en
end

local Arm
local function Tick()
    armed = false
    local S = ns.Screen
    if not (S and S.W and ns.WordsWanted()) then       -- held or off: the release or the "on" asks each text again
        for fs in pairs(waits) do waits[fs] = nil end
        return
    end
    if U.AfterCombat(Tick) then armed = true return end
    local list, more = {}, false
    for fs, w in pairs(waits) do
        if w.n < TRIES then list[#list + 1] = fs end
    end
    for _, fs in ipairs(list) do
        local w = waits[fs]
        if w and not Shows(fs, w.en) then
            waits[fs] = nil
        elseif w then
            w.n = w.n + 1
            S.W.Apply(fs)
            if waits[fs] == w and w.n < TRIES then
                if Shows(fs, w.en) then more = true else waits[fs] = nil end
            end
        end
    end
    if more then Arm() end
end
Arm = function()
    if armed or not (C_Timer and C_Timer.After) then return end
    armed = true
    C_Timer.After(RETRY, function() U.SafeCall(Tick) end)
end

function L.Begin() P.late, mark = false, P.waits end

function L.Miss(fs, en)
    if not P.late and P.waits == mark then return false end
    local w = waits[fs]
    if not w or w.en ~= en then
        w = { en = en, n = 0 }
        waits[fs] = w
    end
    if w.n >= TRIES then return false end
    Arm()
    return true
end
