-- UADD - Wuber: which slot of Wuber's lines holds a player's name.
--
-- A player may be called like one of our words («Тінь», «Мороз»), so a name is told by the slot it stands in, never by
-- what it says (lesson 13). Only the lines that may leave the screen are here: the alerts and the big button's titles
-- (both go to the alert character) and the month's share line. Read from Wuber 2.9.12: every caller fills these slots
-- by W.ShowName, W.Short, DR.WhoShown or DR.ShortShown.

local _, ns = ...

local type, select, ipairs, pairs = type, select, ipairs, pairs
local find, gsub, match, sub = string.find, string.gsub, string.match, string.sub

-- the English line = the numbers of its name slots
local NAMES = {
    -- alerts (Drive/Ready, Queue, Raid, Raincheck, Service, Mail, Core)
    ["%s left without paying %s."] = "1",
    ["Ask %s if they paid."] = "1",
    ["%s asked again: blocked for not paying."] = "1",
    ["%s leads the group: only the leader can invite. Ask %s to make you leader."] = "12",
    ["%s asks for a raincheck: their paid ride failed. Give one from their row."] = "1",
    ["%s asked for %s, not %s: on your list because you added them."] = "1",
    ["%s asked for %s: on your list because you added them."] = "1",
    ["The game asks \"%s\" - say yes so %s can join."] = "2",
    ["%s joined, but asked for %s."] = "1",
    ["Summon for %s didn't go through: summon again"] = "1",
    ["Click the summoning portal - %s is on the way!"] = "1",
    ["Paused: %s waited 4 minutes for a summon. Resume when you're back."] = "1",
    ["%s has %s: stop your summon."] = "12",
    ["Mail seen: %s from %s."] = "2",
    ["Mail seen: %s from %s, %s."] = "2",
    ["%s went BALLER: +%s"] = "1",
    ["%s went BALLER: +5g"] = "1",
    -- the big button's title: one of these, or its jobs joined by ", " (Drive/Plan.lua, Queue.lua:987)
    ["Summon sent to %s"] = "1",
    ["%s has a summon waiting"] = "1",
    ["Waiting for %s's %s"] = "1",
    ["Waiting for %s to accept"] = "1",
    ["Invited %s"] = "1",
    ["%s is in the queue"] = "1",
    ["%s asked for a summon"] = "1",
    ["%s is in the group"] = "1",
    ["Accept %s from %s"] = "2",
    ["Summon %s"] = "1",
    ["Summoning %s"] = "1",
    ["Give lead to %s"] = "1",
    ["%s summons %s"] = "12",
    ["Greet %s"] = "1",
    ["Tell %s"] = "1",
    ["Remove %s"] = "1",
    ["Oops: remove %s"] = "1",
    ["Make room: %s"] = "1",
    ["Ask %s to summon %s"] = "12",
    ["%s %s (chat box)"] = "2",
    ["%s %s"] = "2",                                       -- only after one of VERBS (Settings says "Europe Normal" by it)
    -- the month's share line (UI/Rider/Wrapped.lua): the second slot of "My ..." is the line's own rest, names in it
    ["favourite driver %s"] = "1",
    ["My %s on Wuber: %s."] = "2",
    ["My month on Wuber: %s."] = "1",
}
-- Wuber's own words in a name's slot, when it knows no name.
local OWN = { ["%s summons %s"] = { "Your crew", "Your Warlock" } }
-- Drive/Cast.lua VERB: what the button does to the player named after it.
local VERBS = { "Thank", "Answer", "Price for", "Refuse", "Remind", "Greet", "Wuber tip for", "Say sorry to", "Ask", "Tell" }

local function Verb(text)
    for _, en in ipairs(VERBS) do
        if text == en or text ~= nil and text == ns.T[en] then return true end
    end
    return false
end

-- "Водій 1" (Wuber's "Streaming: hide names") in English, or nil. No player's name has a digit.
local ROLES = { "Driver %d", "Seller %d", "Clicker %d", "Mage %d", "Rider %d" }
function ns.Alias(text)
    local n = match(text, "%d+")
    if not n then return nil end
    for _, en in ipairs(ROLES) do
        local uk = ns.T[en]
        if type(uk) == "string" and gsub(uk, "%%d", n) == text then return (gsub(en, "%%d", n)) end
    end
    return nil
end

-- For slot i of the English line en: what goes into the English line, and true when the slot is a name's (the value is
-- then never looked up as a word). first: the line's first value. ns.asis: a line whose every value stays (Sends.lua).
function ns.NameSlot(en, i, v, first)
    if type(v) ~= "string" then return v, false end
    if en == ns.asis then return v, true end
    local slots = NAMES[en]
    if not slots or not find(slots, i, 1, true) or en == "%s %s" and not Verb(first) then return v, false end
    if not ns.Cyr(v) then return v, true end
    for _, own in ipairs(OWN[en] or {}) do
        if v == ns.T[own] then return own, true end
    end
    return ns.Alias(v) or v, true
end

-- ── Is it English already? ────────────────────────────────────────────────────────────────────
--
-- A line made on hold or after off is English with a Cyrillic name in it, and nothing remembers how it was made. It is
-- known by its shape: one of the lines above, Cyrillic in name slots only.

local shapes
local function Shapes()
    if shapes then return shapes end
    shapes = {}
    for en, slots in pairs(NAMES) do
        local p = gsub(gsub(en, "[%-%.%+%[%]%(%)%$%^%%%?%*]", "%%%0"), "%%%%[sd]", "(.-)")
        shapes[#shapes + 1] = { en = en, slots = slots, find = "^" .. p .. "$" }
    end
    return shapes
end

local function Fits(shape, ok, _, ...)
    if not ok then return false end
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if ns.Cyr(v) and (not find(shape.slots, i, 1, true) or #v > 100 or find(v, "[%.,:;!%?%(%)|\"%c]") or ns.Alias(v)) then
            return false
        end
    end
    return shape.en ~= "%s %s" or Verb((...))
end

local function One(text)
    if not ns.Cyr(text) then return true end
    for _, shape in ipairs(Shapes()) do
        if Fits(shape, find(text, shape.find)) then return true end
    end
    return false
end

-- true: the text, or each text it is glued of (". ", ", "), is Wuber's English, and its Cyrillic is players' names.
local left = 0
local function All(text)
    if One(text) then return true end
    local from = 1
    while true do
        local a, b = find(text, "[%.!%?,] ", from)
        left = left - 1
        if not a or left < 0 then return false end
        local stop = sub(text, a, a)
        if (One(sub(text, 1, stop == "," and a - 1 or a)) or stop == "." and One(sub(text, 1, a - 1)))
            and All(sub(text, b + 1)) then return true end
        from = b + 1
    end
end
function ns.Named(text)
    left = 200
    return All(text)
end
