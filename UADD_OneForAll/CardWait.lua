-- UADD - OneForAll: the game name on its buff reminder card's title (Cards.lua W.BuffTitle): a weapon item's id for
-- ClassicUA's API, and a "not now" asked again. Nothing of OneForAll's is written; its saved ids are only read.

local _, ns = ...
local U = UADD
local T = {}
ns.Words.CardWait = T

-- A title's "not now" asked again (lesson 34 again, the owner's shot of 2026-12-17: an oil's name English). OneForAll
-- sets a title only when an aura or an item changes (QoL.lua checkBuffs), so one shown before ClassicUA settles (login,
-- /reload) or in combat stayed English. Every 3 s, at most 10 times, never in combat (lesson 36), while it still shows
-- that English, through the walker (its miss is never kept): fit, font, held and off as ever.
local RETRY, TRIES = 3, 10
local waits = {}                                   -- title FontString -> { en, n, timer } (its 4 cards are kept)

function T.NotNow(item, s, id)                     -- the route's own "not now" (a miss of P.Item and J.Spell hides it)
    local R = U.UALL
    if type(R) ~= "table" then return false end
    local route = item and R.Item or R.Spell
    if type(route) ~= "function" then return false end
    local ok, _, later = pcall(route, s, id)
    return ok and later == true
end

-- A weapon card's item id, for ClassicUA's API (lesson 103 again, the owner's shot of 2026-12-20: "Minor Wizard Oil"
-- English with ClassicUA on). Asked by English alone, only ClassicUA's probe could answer, and it gives nothing while
-- it still looks for its zone text (a plain miss, no "not now"), so the title stayed English. Its API answers by id at
-- once, in combat too. The id: OneForAll's own for that key (OneForAllCharDB.buffIDs[key] = "i<id>", QoL.lua
-- AddBuffReminder), else the game's for that name; never one the game names otherwise.
function T.ItemId(key, en)
    local id
    local db = rawget(_G, "OneForAllCharDB")
    local ids = type(db) == "table" and rawget(db, "buffIDs")
    local v = type(ids) == "table" and rawget(ids, key)
    if type(v) == "string" and not U.Secret(v) then id = tonumber(v:match("^i(%d+)$")) end
    local C = rawget(_G, "C_Item")
    if not id then
        local f = (type(C) == "table" and C.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
        if type(f) == "function" then
            local ok, r = pcall(f, en)
            if ok and not U.Secret(r) and type(r) == "number" then id = r end
        end
    end
    if not id or id <= 0 or id % 1 ~= 0 then return nil end
    local by = type(C) == "table" and C.GetItemNameByID
    if type(by) == "function" then
        local ok, n = pcall(by, id)
        if ok and not U.Secret(n) and type(n) == "string" and n ~= "" and n ~= en then return nil end
    end
    return id
end

local function Again(fs, en)
    local w = waits[fs]
    if not w or w.en ~= en or not ns.On() or U.AfterCombat(function() Again(fs, en) end) then return end
    local ok, t = pcall(fs.GetText, fs)
    local S = ns.Screen
    if not ok or t ~= en or type(S) ~= "table" or type(S.W) ~= "table" or type(S.W.Apply) ~= "function" then
        waits[fs] = nil
        return
    end
    S.W.Apply(fs)
end

function T.Later(fs, en)
    if not (C_Timer and C_Timer.After) then return end
    local w = waits[fs]
    if not w or w.en ~= en then w = { en = en, n = 0, timer = false } waits[fs] = w end
    if w.timer or w.n >= TRIES then return end
    w.n, w.timer = w.n + 1, true
    C_Timer.After(RETRY, function() w.timer = false U.SafeCall(Again, fs, en) end)
end

function T.Done(fs) waits[fs] = nil end            -- ours shows: nothing to ask again
