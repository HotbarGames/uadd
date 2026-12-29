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
    return T.IdOf(id, en)
end
function T.IdOf(id, en)                            -- id, never one the game names otherwise; nil: none
    if not id or id <= 0 or id % 1 ~= 0 then return nil end
    local C = rawget(_G, "C_Item")
    local by = type(C) == "table" and C.GetItemNameByID
    if type(by) == "function" then
        local ok, n = pcall(by, id)
        if ok and not U.Secret(n) and type(n) == "string" and n ~= "" and n ~= en then return nil end
    end
    return id
end

-- The names of the player's watched buffs (OneForAllCharDB.buffReminders' keys) asked once as a fight begins, before its
-- lockdown: in a fight ClassicUA is not probed for a name not asked before ("not now"), so a card that came in one
-- stayed English until its end (the owner's game of 2026-12-27). The core keeps each answer: a second fight costs a look-up.
local MANY = 40
function T.Warm()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
    local db = rawget(_G, "OneForAllCharDB")
    local list, n = type(db) == "table" and rawget(db, "buffReminders"), 0
    for key in pairs(type(list) == "table" and list or {}) do
        n = n + 1
        if n > MANY then return end
        if type(key) == "string" and #key <= 120 and not key:find("[|%[%(\n]") then
            local item = key:match("^(.+)@%a%a$")
            T.NotNow(item, item or key, item and T.ItemId(key, item) or nil)
        end
    end
end

local buttons = {}                                 -- title FontString -> { on }: its snooze button as last set (T.Zz)

local function Ask(fs, en)                         -- its title once more through the walker, while it shows that English
    local ok, t = pcall(fs.GetText, fs)
    local S = ns.Screen
    if not ok or t ~= en or type(S) ~= "table" or type(S.W) ~= "table" or type(S.W.Apply) ~= "function" then
        waits[fs] = nil
        return
    end
    S.W.Apply(fs)
end

local function Again(fs, en)
    local w = waits[fs]
    if not w or w.en ~= en or not ns.On() or U.AfterCombat(function() Again(fs, en) end) then return end
    local z = buttons[fs]
    if z and z.on == nil then                      -- never set by the addon: as it shows now (3 s English: saved why)
        z.on = true
        U.Lost("oneforall", en, "zz", fs)
    end
    Ask(fs, en)
end

local function Shown(b)
    local ok, v = pcall(b.IsShown, b)
    return not (ok and not U.Secret(v) and not v)
end

-- The snooze button set after the title (QoL.lua checkBuffs: c.zz:SetShown, on every run). Only a change does anything,
-- in a fight too: a card is no protected frame. Its Apply sets the title alone, so nothing comes back here.
local function OnZz(fs, b)
    local z, on = buttons[fs], Shown(b)
    local was = z.on
    if was == on then return end
    z.on = on
    local W, w = ns.Screen.W, waits[fs]
    if on and was == false then                    -- turned on: ours no longer has its room, nor is a kept answer true
        W.Forget()
        local r = ns.On() and W.Ours(fs)
        if r then fs:SetText(r.en) end             -- asked again by the walker's own hook
    elseif w and ns.On() then
        Ask(fs, w.en)
    end
end

-- true: do not judge uk's width yet. A new card's button is made shown and set for good only after the title, so a "too
-- wide" beside it was a false one: English until the end of a fight, and a false "width" saved (a review, 2026-12-27).
-- room: beside the button.
function T.Zz(c, fs, s, uk, room)
    local b = rawget(c, "zz")
    if type(b) ~= "table" or type(b.SetShown) ~= "function" then return false end
    local z = buttons[fs]
    if not z then
        z = {}
        if not Shown(b) then z.on = false end
        buttons[fs] = z
        hooksecurefunc(b, "SetShown", function() U.SafeCall(OnZz, fs, b) end)
    end
    if z.on ~= nil or ns.Fit.Verdict(ns.Fit.Measure(fs, uk), room) then return false end
    T.Later(fs, s)                                 -- the button never set: asked again all the same
    return true
end

-- name: a source's "not now", not a width. Its tries used up: English until the card's text changes, and why is saved.
function T.Later(fs, en, name)
    if not (C_Timer and C_Timer.After) then return end
    local w = waits[fs]
    if not w or w.en ~= en then w = { en = en, n = 0, timer = false } waits[fs] = w end
    if w.timer then return end
    if w.n >= TRIES then
        if name then U.Lost("oneforall", en, "tries", fs) end
        return
    end
    w.n, w.timer = w.n + 1, true
    C_Timer.After(RETRY, function() w.timer = false U.SafeCall(Again, fs, en) end)
end

function T.Done(fs) waits[fs] = nil end            -- ours shows: nothing to ask again

-- A title refused before any source is asked: false, and why (U.Lost, only while /uadd missed on, lesson 108). "nobuff"
-- on a hidden card is no loss: a spare one, redrawn when the key is let go.
function T.No(fs, s, why)
    if not (U.MissedOn and U.MissedOn()) then return false end
    local ok, shown = pcall(function() return U.Yes(fs:GetParent():IsShown()) end)
    if why ~= "nobuff" or (ok and shown) then U.Lost("oneforall", s, why, fs) end
    return false
end

-- The card's own tooltip (QoL.lua card's OnEnter): its first line is the buff's name alone, or "<item> (<hand>)". The
-- tooltip gate asks only our words, which hold no game names, so that line stayed English over a title of ours
-- (lessons 56, 110; the owner's game of 2026-12-28). Known by the tooltip's owner, a card of the reminder.
local HAND = { mh = "main hand", oh = "off hand" }
function T.Hovered()                               -- the buff key of the card the game tooltip belongs to, or nil
    local h, tip = rawget(_G, "OneForAllBuffReminder"), rawget(_G, "GameTooltip")
    if not U.CanRead(h) then return nil end
    local okh, up = pcall(h.IsShown, h)             -- no card on screen: nothing more is asked (lesson 12)
    if not okh or not U.Yes(up) then return nil end
    local c = U.OwnerOf(tip)
    if not c or U.Secret(c) or type(rawget(c, "title")) ~= "table" then return nil end
    local p = U.ParentOf(c)
    if U.Secret(p) or p ~= h then return nil end
    local key = U.Plain(rawget(c, "spell"))
    return key and #key <= 120 and key ~= "Example buff" and key or nil
end
local function Line(key)                           -- that line as the addon writes it; its item, its hand
    local item, hand = key:match("^(.+)@(%a%a)$")
    if item and HAND[hand] then return item .. " (" .. HAND[hand] .. ")", item, HAND[hand] end
    return key
end
function T.IsTip(s)
    local key = T.Hovered()
    return key ~= nil and s == (Line(key))
end
-- Ours for that line, or nil (it stays English) and true when a source says "not now" (asked again by the core).
function T.Tip(s)
    local key = T.Hovered()
    if not key then return nil end
    local line, item, hand = Line(key)
    if s ~= line then return nil end
    local W = ns.Words
    local en, id, uk = item or key, nil, nil
    if item then
        id = T.ItemId(key, item)
        local ok, v = pcall(W.P.Item, item, id)
        uk = ok and v or nil
    else
        uk = W.Pieces.Spell(key)
    end
    if type(uk) ~= "string" or uk == en or uk:find("|", 1, true) or not uk:find("[\208-\210]") then
        return nil, T.NotNow(item, en, id)
    end
    if not item then return uk end
    local h = W.Translate(hand)
    return h and (uk .. " (" .. h .. ")") or nil
end
