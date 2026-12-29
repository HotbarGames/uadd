-- UADD - PriceHead: our Ukrainian for the texts PriceHead draws. data/text*.lua knows ours by the hash of each text
-- (T, in ns.PH) and what each slot of a template holds (S, in ns.SORT). PriceHead builds its lines from pieces, so
-- each kind of line has its own reader here; ChatWords.lua has the chat lines', WindowWords.lua its window's.
--   W.Left(a), W.Right(b)   the two sides of a tooltip row ("PH ..."); W.Row(a, b) both, or nothing
--   W.Craft(s)              the line of the profession window
--   W.Translate(s)          any whole text of its: a label, a button, a tooltip text, a chat line, the above
-- A line is all Ukrainian or all English: a word no reader knows leaves the whole line as it came (lesson 27). A name
-- of an item comes from ClassicUA or UALL Forever (U.NameText). An answer that waits for a name is not kept: W.Waited().

local _, ns = ...
local U = UADD
local find, sub, byte, match, gsub = string.find, string.sub, string.byte, string.match, string.gsub

ns.PH = ns.PH or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MARK = "PH "                                 -- the start of each of its tooltip rows
local MAXLEN, MAXCACHE = 700, 400
local TIMES = "(|cff%x%x%x%x%x%x\195\151[%d,]+|r)"  -- the stack: a colour, the times sign, a count
local DOT = " \194\183 "                           -- a middle dot between spaces

-- "base" alone: numbers as slots. What else a line holds is found by the readers, never guessed.
local P = U.Shapes(ns.PH, ns.SORT, { key = "ph", order = { "base" } })
W.P = P

local waited = false
function W.Waited() return waited end
function W.Fresh() waited = false end              -- before a reader is asked without W.Translate

local function Tpl(en) return ns.PH[P.Key(en)] end
W.Tpl = Tpl

-- A whole text, or a template whose slots are numbers.
local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = find(s, "%d") and P.Shapes(s) or nil
    return uk and U.Plural(uk, true) or nil
end
W.Whole = Whole

-- An item's name, or several with ", " between; a bare id ("#12345") stays as it is.
local function Items(x)
    if not find(x, "%a") then return find(x, "%d") and x or nil end
    local uk, wait = U.NameText(x, "item")
    if wait then waited = true end
    return uk
end
W.Items = Items

-- "<our words> <items>": the items start after one of the first spaces. The template and where they start.
local function Reagents(s)
    local at = 1
    for _ = 1, 6 do
        local p = find(s, " ", at, true)
        if not p then return nil end
        local tpl = Tpl(gsub(sub(s, 1, p), "%%", "%%%%") .. "%s")
        if tpl then return tpl, p + 1 end
        at = p + 1
    end
end
local function NoPrice(s)
    local tpl, at = Reagents(s)
    local names = tpl and Items(sub(s, at))
    return names and (gsub(tpl, "%%s", function() return names end)) or nil
end

-- A material's row: spaces, its icon, its name in its colour. A name with no Ukrainian: the row as it is.
local function Material(a, i)
    i = find(a, "[^ ]", i)
    if i and sub(a, i, i + 1) == "|T" then
        local _, e = find(a, "|t", i, true)
        i = e and find(a, "[^ ]", e + 1)
    end
    if not i then return nil end
    local e = #a
    if sub(a, -2) == "|r" then                      -- "|cffRRGGBB", or a colour by its name: "|cnIQ3:"
        local _, c = find(a, "^|c%x%x%x%x%x%x%x%x", i)
        if not c then _, c = find(a, "^|cn[^:|]+:", i) end
        if c then i, e = c + 1, e - 2 end
    end
    local name = sub(a, i, e)
    if name == "" or find(name, "|", 1, true) then return nil end
    local uk = Items(name)
    if uk then return sub(a, 1, i - 1) .. uk .. sub(a, e + 1) end
    return not waited and a or nil
end

local function Left(a)
    if sub(a, 1, 3) ~= MARK then return nil end
    if byte(a, 4) == 32 then return Material(a, 4) end
    local label, tail = sub(a, 4), ""
    local rest, n, words = match(label, "^(.*) %((%d+) (%a+ %a+)%)$")
    if rest then                                    -- how old the price is
        local age = Tpl("%d " .. words)
        if not age then return nil end
        label, tail = rest, " (" .. gsub(age, "%%d", n) .. ")"
    end
    local plain, times = match(label, "^(.*) " .. TIMES .. "$")
    if plain then label, tail = plain, " " .. times .. tail end
    local uk = P.Exact(label) or NoPrice(label)
    return uk and MARK .. uk .. tail or nil
end

-- No words: money, a range, a percent, a count of pieces ("2x").
local function Bare(b)
    if find(b, "|", 1, true) then
        b = gsub(gsub(gsub(b, "|T.-|t", ""), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
    end
    return not find((gsub(b, "%dx", "")), "[%a|]")
end

local function Rate(b)                              -- "42+/day"
    local n, word = match(b, "^([%d,%.]+)%+/(%a+)$")
    local tpl = n and Tpl("%s+/" .. word)
    return tpl and (gsub(tpl, "%%s", n)) or nil
end

local function Right(b)
    if b == "" or Bare(b) then return b end
    local uk = Rate(b)
    if uk then return uk end
    local value, n, word = match(b, "^(.*)" .. DOT .. "(%d[%d,]*) (%a+)$")
    local tpl = value and Tpl("%s" .. DOT .. "%s " .. word)
    if not tpl then return nil end
    value = Bare(value) and value or Rate(value)
    if not value or value == "" then return nil end
    local fill, i = { value, n }, 0
    return (gsub(tpl, "%%s", function() i = i + 1 return fill[i] end))
end

-- Kept by text: a shown tooltip is filled again several times a second (lesson 53).
local lefts, rights = U.TextMemo(500), U.TextMemo(500)
local function Kept(memo, fn, s)
    local uk = memo.Get(s)
    if uk ~= nil then return uk or nil end
    waited = false
    uk = fn(s)
    if not waited then memo.Put(s, uk or false) end
    return uk
end
function W.Left(a) return Kept(lefts, Left, a) end
function W.Right(b) return Kept(rights, Right, b) end

-- Both sides of a row (b nil: a line with one side), or nil when a word of it has no Ukrainian.
function W.Row(a, b)
    waited = false
    local l = W.Left(a)
    if not l then return nil end
    if b == nil then return l end
    local r = W.Right(b)
    if not r then return nil end
    return l, r
end

-- "<label>: <money>", one or two lines, or the reagents with no price.
function W.Craft(s)
    local uk = NoPrice(s)
    if uk or waited then return uk end
    local out = {}
    for line in string.gmatch(s .. "\n", "([^\n]*)\n") do
        local label, value = match(line, "^([^:|]+): (.+)$")
        local ours = label and P.Exact(label)
        if not ours or not Bare(value) or #out >= 3 then return nil end
        out[#out + 1] = ours .. ": " .. value
    end
    return out[1] and table.concat(out, "\n") or nil
end
-- Is this text that line, also when a name in it has no Ukrainian (yet)?
function W.IsCraft(s)
    if Reagents(s) then return true end
    local label = match(s, "^([^:|\n]+): ")
    return label ~= nil and P.Exact(label) ~= nil
end

local function Look(s)
    if sub(s, 1, 3) == MARK then return Left(s) end
    local uk = Whole(s)
    if uk then return uk end
    uk = W.Craft(s)
    if uk or waited then return uk end
    uk = Right(s)
    if uk then return uk end
    return ns.ChatWords and ns.ChatWords.Line(s) or ns.WindowWords and ns.WindowWords.Line(s) or nil
end

local cache, ncache = {}, 0

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or not find(s, "%a") then return nil end
    if find(s, CYR) then return ns.WindowWords and ns.WindowWords.Tail(s) or nil end       -- the game's loot line, its price in English
    waited = false
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "ph", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not waited then
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or false, ncache + 1
    end
    return uk
end

function W.Forget()
    cache, ncache = {}, 0
    lefts.Wipe()
    rights.Wipe()
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
