-- UADD - Leatrix Maps: our Ukrainian for one drawn line of its map pins' tooltips or of its discovery area label
-- (Pins.lua puts it on screen). A line is ours only when:
--   * it is one of our rows (ns.Words.Translate: a whole text or a template), or
--   * it is glued from game names and our pieces, and every game name comes from ClassicUA or UALL Forever
--     (UADD.UALL.Zone, then UADD.UALL.Npc) and every other piece is one of our rows.
-- One unknown piece keeps the whole line English (lessons 6, 9, 20, 34; lead decision 7). A "wait" answer is never
-- kept (lessons 22, 53). Shapes it glues (known here only by hashes and marks, no English of it):
--   * a pin's title: a name, then a level range in its own colour (|cffRRGGBB (N-M)|r or (N)|r), kept as it is;
--   * a travel pin: a head of two words (four kinds, by hash), then one leg, or two legs with a word pair (by hash);
--   * places joined by ", "; groups of them joined by ", |n" or "|n"; a name with " (N)" after it (a level);
--   * two of our sentences joined by two spaces;
--   * the label: an optional gold number, the area's name (C_Map.GetAreaInfo, its only source), an optional grey
--     word in brackets (by hash).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local T = {}
ns.PinText = T

local CYR = "[\208\209]"
local MAXPARTS = 12

-- Hashes (U.Hash) of the addon's English pieces we look for; our words for them are rows of data/text*.lua.
local HEADS = { e64b614e = true, ["1bbb67cf"] = true, ["56df4a1c"] = true, ["26a7b8ba"] = true }  -- travel heads
local JOINER = "fff0be98"       -- the word pair between two legs of a long trip
local GREYWORD = "d41bae88"     -- the label's grey word in brackets
local GREY = " |cff999999("     -- the label's grey bracket opens
local GOLD = "^(|cffffd100%d+%.|r )"

local asked = false             -- a route or a template said "wait" during this look: the answer is not kept
local memoTip, memoLabel = U.TextMemo(1000), U.TextMemo(400)

-- One of our rows for a whole text, or nil.
local function Ours(en)
    local W = ns.Words
    if type(W) ~= "table" or type(W.Translate) ~= "function" then return nil end
    local uk = W.Translate(en)
    if type(uk) ~= "string" or uk == "" or uk == en then
        if type(W.P) == "table" and W.P.asked then asked = true end
        return nil
    end
    return uk
end

-- A text we may ask a route for (lesson 25): one line, no [ ( |, no edge spaces, some letters.
local function Clean(en)
    return type(en) == "string" and en ~= "" and #en <= 120 and not find(en, "[%[%(|\n]")
        and not find(en, "^%s") and not find(en, "%s$") and find(en, "%a") ~= nil
end

local function Ask(route, en)
    if type(route) ~= "function" or not Clean(en) then return nil end
    local ok, uk, wait = pcall(route, en)
    if not ok then return nil end
    if type(uk) ~= "string" or uk == "" or uk == en or not find(uk, CYR) or U.HasLatin(uk) then
        if wait then asked = true end
        return nil
    end
    return uk
end

local function Zone(en) return Ask(UADD.UALL and UADD.UALL.Zone, en) end
local function Npc(en) return Ask(UADD.UALL and UADD.UALL.Npc, en) end

-- One game name: a place first, else a person (the spirit healer, a boss); with " (N)" after it too (a level).
local function Spot(s)
    local base, num = match(s, "^(.-) %((%d+)%)$")
    if base then
        local uk = Zone(base) or Npc(base)
        return uk and (uk .. " (" .. num .. ")") or nil
    end
    return Zone(s) or Npc(s)
end

-- Parts joined by `sep` (plain): each one through `each`; one unknown: nil.
local function Joined(s, sep, each)
    local out, n, pos = {}, 0, 1
    while true do
        local a, b = find(s, sep, pos, true)
        local uk = each(sub(s, pos, (a or (#s + 1)) - 1))
        if not uk then return nil end
        n = n + 1
        if n > MAXPARTS then return nil end
        out[n] = uk
        if not a then break end
        pos = b + 1
    end
    return table.concat(out, sep)
end

local function Row(s) return Joined(s, ", ", Spot) end
local function Group(s) return Joined(s, "|n", Row) end
local function Names(s) return Joined(s, ", |n", Group) end

-- A travel pin: a head (one of four, by hash) and one leg, or two legs with the word pair between.
local function Travel(s)
    local a = find(s, " ", 1, true)
    local b = a and find(s, " ", a + 1, true)
    if not b then return nil end
    local head = sub(s, 1, b - 1)
    if not HEADS[U.Hash(head) or ""] then return nil end
    local ukHead = Ours(head)
    if not ukHead then return nil end
    local rest = sub(s, b + 1)
    local sp, n, p = {}, 0, 0
    while n < 30 do
        p = find(rest, " ", p + 1, true)
        if not p then break end
        n = n + 1
        sp[n] = p
    end
    for k = 1, n - 2 do
        local pair = sub(rest, sp[k] + 1, sp[k + 2] - 1)
        if U.Hash(pair) == JOINER then
            local ukJoin = Ours(pair)
            local one = ukJoin and Names(sub(rest, 1, sp[k] - 1))
            local two = one and Names(sub(rest, sp[k + 2] + 1))
            return two and (ukHead .. " " .. one .. " " .. ukJoin .. " " .. two) or nil
        end
    end
    local legs = Names(rest)
    return legs and (ukHead .. " " .. legs) or nil
end

-- A pin's title: a name, then its level range in a colour of its own (kept as it is).
local function Title(s)
    local a = find(s, "|c", 1, true)
    if not a then return nil end
    local tail = sub(s, a)
    if not match(tail, "^|c%x%x%x%x%x%x%x%x %(%d+%)|r$") and not match(tail, "^|c%x%x%x%x%x%x%x%x %(%d+%-%d+%)|r$") then
        return nil
    end
    local name = sub(s, 1, a - 1)
    local uk = Travel(name) or Names(name)
    return uk and (uk .. tail) or nil
end

-- Two of our sentences joined by two spaces.
local function Pair(s)
    local a = find(s, "  ", 1, true)
    if not a then return nil end
    local one = Ours(sub(s, 1, a - 1))
    local two = one and Ours(sub(s, a + 2))
    return two and (one .. "  " .. two) or nil
end

-- One drawn tooltip line.
local function Look(s)
    local uk = Ours(s)
    if uk then return uk end
    if find(s, "|c", 1, true) then return Title(s) end
    return Pair(s) or Travel(s) or Names(s)
end

-- The label: [gold number] area [grey word in brackets]; the area through the place route.
local function Label(s)
    local pre, rest, post = match(s, GOLD), s, ""
    if pre then rest = sub(s, #pre + 1) else pre = "" end
    local a = find(rest, GREY, 1, true)
    if a then
        local mid = sub(rest, a + #GREY)
        if sub(mid, -3) ~= ")|r" then return nil end
        local word = sub(mid, 1, -4)
        if U.Hash(word) ~= GREYWORD then return nil end
        local ukWord = Ours(word)
        if not ukWord then return nil end
        post = GREY .. ukWord .. ")|r"
        rest = sub(rest, 1, a - 1)
    end
    local uk = Zone(rest)
    return uk and (pre .. uk .. post) or nil
end

-- An answer kept by its text (lesson 53); false: none. A "wait" answer is never kept.
local function Cached(memo, s, fn)
    local hit = memo.Get(s)
    if hit ~= nil then return hit or nil end
    asked = false
    local uk = fn(s)
    if uk == s then uk = nil end
    if not asked then memo.Put(s, uk or false) end
    return uk
end

function T.Tip(s) return Cached(memoTip, s, Look) end
function T.Label(s) return Cached(memoLabel, s, Label) end
function T.Wipe() memoTip.Wipe() memoLabel.Wipe() end

-- For the checks (tools/harness): the readers, not kept.
T.Look, T.Hover = Look, Label
