-- UADD - WoW Forever Fitness: the Live Feed's achievement and rank lines (its LiveFeed.lua EntryLine; lessons 6, 31).
-- The feed is one text, a line per entry: the time in grey, a dash and the player's name in their colours, then the
-- event's sentence in its colour, where the addon closes that colour around each white slot and opens it again after.
-- Our template row ("<verb> %s", sort t) never fits such a line: Words.lua's pieces stop at the player's name and at
-- the verb cut from its slot. So, asked only when Words.lua and Cells.lua found nothing:
--   * a text is a feed only when every line has the feed's head (time, dash or the dash alone) and the name after it;
--   * a line is ours only for the rows in FEED (an achievement earned, a rank reached): its verb and slot read back as
--     the template, the slot ours only by its exact row (P.Exact), the name kept as it is (one name, lesson 13; the
--     addon's own word for the player only by its exact row, as Words.lua's pieces read it), a weekday by U.DateUk;
--   * each feed line stands alone: ours whole, or English as drawn (one part missing: the whole line); other feed
--     lines stay as they are. Every colour code goes back where it was, around our words.
-- A long feed (up to 150 lines) is past Words.lua's length cap: Words.Translate asks here for it, never cached.
-- A text with a feed line named by letters is read only here (ns.FeedNamed): the name is kept by its place.
-- No English of WoW Forever Fitness is here: its rows are known by their keys.

local _, ns = ...
local U = UADD
local find, match, gsub, byte, sub = string.find, string.match, string.gsub, string.byte, string.sub
local concat = table.concat

local FEED = { ["Code.0c282436"] = true, ["Code.f69fa14b"] = true }    -- earned an achievement; reached a rank
-- The addon's own word for the player ("You", «Ви») takes the verb in the second person; our rows are third person.
local YOU = { ["Code.0c282436"] = "здобуваєте досягнення %s", ["Code.f69fa14b"] = "отримуєте ранг %s" }
local WHITE = "|cffffffff"
local MAXFEED, MAXLINES, MAXLINE = 40000, 200, 400

local function Key(s) return "Code." .. U.Hash(s) end

-- The head of a feed line: (time, dash colour, the rest), or nil. The time is nil when the addon hides it.
local function Head(l)
    local t, c, rest = match(l, "^|cff888888([^|]*)|r  (|c%x%x%x%x%x%x%x%x)%-|r  (.*)$")
    if t then return t, c, rest end
    c, rest = match(l, "^(|c%x%x%x%x%x%x%x%x)%-|r  (.*)$")
    if c then return nil, c, rest end
    return nil
end

-- A feed line: ours whole, or nil. isFeed: the line has the feed's head and a name.
local function Line(l)
    if #l > MAXLINE then return nil, false end
    local t, c, rest = Head(l)
    if not c then return nil, false end
    local wc, who, tail = match(rest, "^(|c%x%x%x%x%x%x%x%x)([^|]*)|r (.*)$")
    if not wc then return nil, false end
    local col, verb, x, col2 = match(tail, "^(|c%x%x%x%x%x%x%x%x)([^|]+)|r|cffffffff([^|]+)|r(|c%x%x%x%x%x%x%x%x)|r$")
    if not col or col ~= col2 or col ~= c or byte(verb, #verb) ~= 32 then return nil, true end
    local k = Key(verb .. "%s")
    local tpl = FEED[k] and ns.WFF[k]
    if type(tpl) ~= "string" or ns.SORT[k] ~= "t" or find(tpl, "{", 1, true) then return nil, true end
    if select(2, gsub(tpl, "%%s", "")) ~= 1 or find(gsub(tpl, "%%s", ""), "%", 1, true) then return nil, true end
    local P = ns.Words and ns.Words.P
    if not P then return nil, true end
    local whoUk = who
    if who == "You" then whoUk, tpl = P.Exact(who), YOU[k] elseif find(who, "%a") and not P.OneName(who) then whoUk = nil end
    if type(whoUk) ~= "string" or find(whoUk, "|", 1, true) then return nil, true end
    local xuk = P.Exact(x)
    if type(xuk) ~= "string" or xuk == "" or find(xuk, "|", 1, true) then return nil, true end
    local head = c .. "-|r  "
    if t then
        local tuk = t
        if find(t, "%a") then tuk = U.DateUk and U.DateUk(t) end
        if type(tuk) ~= "string" or find(tuk, "%a%a") then return nil, true end
        head = "|cff888888" .. tuk .. "|r  " .. head
    end
    local body = gsub(tpl, "%%s", function() return "|r" .. WHITE .. xuk .. "|r" .. col end)
    return head .. wc .. whoUk .. "|r " .. col .. body .. "|r", true
end

-- The whole feed text: each of our lines in Ukrainian, the rest as drawn; nil when no line is ours or a line is
-- not a feed line.
function ns.Feed(s)
    if type(s) ~= "string" or #s > MAXFEED or byte(s, 1) ~= 124 or not find(s, "-|r  ", 1, true) then return nil end
    local out, n, pos, len, any = {}, 0, 1, #s, false
    while pos <= len do
        local a = find(s, "\n", pos, true)
        local l = sub(s, pos, (a or len + 1) - 1)
        local uk, isFeed = Line(l)
        if not isFeed then return nil end
        if uk then any = true end
        n = n + 1
        if n > MAXLINES then return nil end
        out[n] = uk or l
        if not a then break end
        pos = a + 1
    end
    return any and concat(out, "\n") or nil
end

-- True when a line of the text is a feed line whose name has letters (a player's, or the addon's "You"): that name
-- position is this file's (lesson 13), so Words.lua asks only ns.Feed for the text, never its pieces, which would look
-- a name named like a row of ours up. A name with no letters ("?") leaves Words.lua's tries as they were.
function ns.FeedNamed(s)
    if type(s) ~= "string" or byte(s, 1) ~= 124 or not find(s, "-|r  ", 1, true) then return false end
    local pos, len, n = 1, #s, 0
    while pos <= len and n < MAXLINES do
        local a = find(s, "\n", pos, true)
        local _, c, rest = Head(sub(s, pos, (a or len + 1) - 1))
        local who = c and match(rest, "^|c%x%x%x%x%x%x%x%x([^|]*)|r ")
        if who and find(who, "%a") then return true end
        if not a then break end
        pos, n = a + 1, n + 1
    end
    return false
end

ns.FeedLine = Line         -- for the checks
