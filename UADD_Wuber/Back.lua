-- UADD - Wuber: from a shown Ukrainian text back to its English (the hold key, off, what goes to other players).
--
-- Wuber keeps finished lines, not keys, so the module remembers how each line was made:
--   * ns.Read(uk, en): a text read whole from its word table (the last English behind each Ukrainian);
--   * ns.Made(...): a filled line and its parts, the last 1000 to 2000 lines (two generations);
--   * the table turned around (Rev), for a text read long ago. Built once, at the first need.
-- A line glued of several texts is cut at its joiners. Every Ukrainian part must have its English, else the answer is
-- nil and the text stays as it is: Wuber's own refresh draws it anew. One Ukrainian with two English keys is a nil too
-- (only what the label itself was last given counts), but not in what is sent: there any true English will do.

local _, ns = ...

local type, pcall, find, sub, concat = type, pcall, string.find, string.sub, table.concat
local unpack = unpack

local CYR = "[\208-\211]"
local function Cyr(s) return find(s, CYR) ~= nil end
ns.Cyr = Cyr

-- ── What was made ─────────────────────────────────────────────────────────────────────────────

local ukOf, enOf = {}, {}                -- the last pair of a whole text, both ways (never more than the word table)
local LINES = 1000
local new, old, count = {}, {}, 0        -- shown line -> rec

function ns.Read(uk, en)
    enOf[uk] = en
end

-- English read while the hold key is held: its Ukrainian, for the release.
function ns.ReadHeld(en, uk)
    ukOf[en] = uk
end

local function Line(text)
    local r = new[text]
    if r then return r end
    r = old[text]
    if r then new[text] = r end
    return r
end

local function Keep(text, rec)
    count = count + 1
    if count > LINES then new, old, count = {}, new, 1 end
    new[text] = rec
end

-- text was made from the English format en and these values. The parts' own records are kept with it: an old part is
-- still known while its line is.
function ns.Made(text, en, n, ...)
    local r = Line(text)
    if r and r.en == en then return end
    r = { en = en, n = n, ... }
    for i = 1, n do
        local a = r[i]
        if type(a) == "string" and (Cyr(a) or find(a, "%d,%d")) then
            local s = r.src
            if not s then s = {}; r.src = s end
            s[i] = Line(a) or enOf[a]
        end
    end
    Keep(text, r)
end

-- text is exactly this English (a decimal comma, "free").
function ns.Same(text, english)
    local r = Line(text)
    if r and r.done == english then return end
    Keep(text, { done = english, n = 0 })
end

-- A line made while the key is held: the call that makes it, to make ours on release. first: where its values begin.
function ns.MadeHeld(text, field, first, n, ...)
    local r = Line(text)
    if r and r.field == field and r[1] == (...) then return end
    Keep(text, { field = field, first = first, n = n, ... })
end

-- What a label was given just now (a record, or the English), to keep beside the label.
function ns.Source(text)
    return Line(text) or enOf[text]
end

-- ── The table turned around ───────────────────────────────────────────────────────────────────

-- The contexts of Wuber's W.LC (its key is "context: text"). A key that begins with one of these is the text after it.
local CTX = {}
for _, c in ipairs({ "short month", "button", "auto-accept", "tips", "minimap", "menu", "map pins", "heat map key",
    "flight offers", "badges", "advert", "zone", "wide pages", "usual hours, 24-hour clock", "test heading",
    "short date", "key", "hours open", "hint", "gratuity", "gold the driver took", "gold received", "effects level",
    "driver state", "driver name", "caster toggle", "pay to" }) do CTX[c] = true end
ns.CONTEXTS = CTX

local rev, heads = nil, {}
local function Rev()
    if rev then return rev end
    rev = {}
    for key, uk in pairs(ns.T or {}) do
        if type(key) == "string" and type(uk) == "string" and not find(uk, "%%[%d%.sdfiq]")
            and sub(key, 1, 12) ~= "plural few: " then
            local at = find(key, ": ", 1, true)
            local en = at and CTX[sub(key, 1, at - 1)] and sub(key, at + 2) or key
            local was = rev[uk]
            if was == nil then rev[uk] = en elseif was ~= en then rev[uk] = false end
            -- a Settings heading: Wuber draws "Driving: the rest" without the page's name (Rows.lua headingText)
            at = sub(key, 1, 9) == "Driving: " and find(uk, ": ", 1, true)
            if at then heads[sub(key, 10):gsub("^%l", string.upper)] = sub(uk, at + 2) end
        end
    end
    for en, uk in pairs(heads) do
        if rev[uk] == nil then rev[uk] = en end
    end
    return rev
end

-- ── To English ────────────────────────────────────────────────────────────────────────────────

local left = 0                            -- how many looks this question may still cost
local loose = false                       -- for a send: the first English will do
local ToEn

local function FromRec(r, depth)
    if r.done then return r.done end
    if not r.en or depth > 6 then return nil end
    local args, typed = {}, false
    for i = 1, r.n do
        local a, named = ns.NameSlot(r.en, i, r[i], r[1])
        local s = r.src and r.src[i]
        if not named and (s or type(a) == "string" and Cyr(a)) then
            if type(s) == "table" then a = FromRec(s, depth + 1) else a = s or ToEn(a, depth + 1) end
            -- in a send a value never read as ours is a player's own name: it stays in the English line
            if not a and loose and not s then a, typed = r[i], true end
            if not a then return nil end
        end
        args[i] = a
    end
    local ok, text = pcall(ns.Fill, r.en, unpack(args, 1, r.n))
    if not ok or type(text) ~= "string" then return nil end
    if not typed then r.done = text end
    return text
end

local function Whole(text, depth)
    left = left - 1
    if left < 0 then return nil end
    local r = Line(text)
    if r then
        local en = FromRec(r, depth)
        if en then return en end
    end
    local en = Rev()[text]
    if en then return en end
    if en == nil or loose then return enOf[text] end
    return nil
end

-- Never a single space: word by word is a guess.
local SEPS = { "\n", "  \194\183  ", " \194\183 ", " × ", " — ", " - ", ". ", "! ", "? ", "; ", ": ", ", ", " (", "  " }
local STOPS = { [". "] = ".", ["! "] = "!", ["? "] = "?" }
local PARTS = 24

local function Trimmed(text, depth)
    local en = Whole(text, depth)
    if en then return en end
    local a, b = #text < 200 and find(text, " %d[%dgsc ]*$") or nil, nil      -- a place and its price: "... 5g 20s"
    en = a and Whole(sub(text, 1, a - 1), depth)
    if en then return en .. sub(text, a) end
    a, b = find(text, "^[%s%(]+")
    local from = a and b + 1 or 1
    local to = #text
    while to > from and find(sub(text, to, to), "[%s%.,:;!%?%)]") do to = to - 1 end
    if from == 1 and to == #text then return nil end
    en = Whole(sub(text, from, to), depth)
    return en and sub(text, 1, from - 1) .. en .. sub(text, to + 1) or nil
end

local function Pieces(text, sep)
    local out, from = {}, 1
    while true do
        local a, b = find(text, sep, from, true)
        if not a then break end
        out[#out + 1] = sub(text, from, a - 1)
        if #out >= PARTS then return nil end
        from = b + 1
    end
    out[#out + 1] = sub(text, from)
    return out
end

-- Longest run of pieces first: a joiner may stand inside one of the texts too.
local function Cut(text, level, depth)
    if not Cyr(text) then                 -- "1,5" is known by its line
        local r = Line(text)
        return r and r.done or text
    end
    local en = Trimmed(text, depth)
    if en then return en end
    if left < 0 or depth > 6 then return nil end
    for s = level, #SEPS do
        local sep = SEPS[s]
        local list = find(text, sep, 1, true) and Pieces(text, sep)
        if list then
            local out, i, k = {}, 1, #list
            while i <= k do
                local got, stop
                for j = k, i, -1 do
                    if left < 0 then return nil end
                    if j == i then
                        got, stop = Cut(list[i], s + 1, depth + 1), i
                    else
                        local run = concat(list, sep, i, j)
                        if Cyr(list[i]) and Cyr(list[j]) then got, stop = Trimmed(run, depth), j end
                    end
                    if not got and j < k and STOPS[sep] then      -- the joiner took the sentence's own end
                        local whole = Whole(concat(list, sep, i, j) .. STOPS[sep], depth)
                        if whole and sub(whole, -1) == STOPS[sep] then got, stop = sub(whole, 1, -2), j end
                    end
                    if got then break end
                end
                if not got then out = nil break end
                out[#out + 1] = got
                i = stop + 1
            end
            if out then return concat(out, sep) end
        end
    end
    return nil
end

-- The colour codes, icons and links of a line stay where they are; only the words between them are looked up.
local function Coded(text, depth)
    local out, from, len = {}, 1, #text
    while from <= len do
        local at = find(text, "|", from, true)
        local words = sub(text, from, at and at - 1 or len)
        local en = Cut(words, 1, depth)
        if not en then return nil end
        out[#out + 1] = en
        if not at then break end
        local c, stop = sub(text, at + 1, at + 1), nil
        if c == "c" then
            stop = at + 9
        elseif c == "T" or c == "A" then
            local _, e = find(text, "|" .. (c == "T" and "t" or "a"), at + 2, true)
            stop = e or len
        elseif c == "H" then
            local _, e = find(text, "|h", at + 2, true)
            stop = e or len
        else
            stop = at + 1
        end
        out[#out + 1] = sub(text, at, stop)
        from = stop + 1
    end
    return concat(out)
end

ToEn = function(text, depth)
    if not Cyr(text) then return text end
    if #text > 4000 then return nil end
    local en = Whole(text, depth)
    if en then return en end
    if find(text, "|", 1, true) then return Coded(text, depth) end
    return Cut(text, 1, depth)
end

-- The English of a shown text, or nil. src: what ns.Source said of it when its label got it. any: for a send.
function ns.English(text, src, any)
    if type(text) ~= "string" then return nil end
    if not Cyr(text) then return text end
    left, loose = 300, any == true
    if type(src) == "string" then return src end
    if type(src) == "table" then
        local en = FromRec(src, 1)
        if en then return en end
    end
    return ToEn(text, 1)
end

-- The Ukrainian of an English text made while the key was held (whole texts and whole lines only), or nil.
function ns.Ukrainian(text, depth)
    depth = depth or 0
    if type(text) ~= "string" or Cyr(text) then return nil end
    if ukOf[text] then return ukOf[text] end
    local r = Line(text)
    if not (r and r.field) then return Rev() and heads[text] end
    local fn = ns.W and ns.W[r.field]
    if type(fn) ~= "function" then return nil end
    local args = {}
    for i = 1, r.n do
        local a = r[i]
        if i >= r.first and type(a) == "string" then         -- a value may be such a line itself: "up to 4g"
            a = ukOf[a] or depth < 4 and Line(a) and ns.Ukrainian(a, depth + 1) or a
        end
        args[i] = a
    end
    local ok, uk = pcall(fn, unpack(args, 1, r.n))
    return ok and type(uk) == "string" and Cyr(uk) and uk or nil
end
