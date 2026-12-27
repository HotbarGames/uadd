-- UADD - BetterBlizzFrames: our Ukrainian for one English text of BetterBlizzFrames. data/text*.lua knows ours by the
-- hash of each text (ns.BBF) and what each slot of a template holds (ns.SORT: v value, f free name, n game name,
-- t our text, u a duration). No English of BetterBlizzFrames is stored here.
--   * A row is one whole value of the addon's text table, line breaks and colours inside. Turn.lua reads the lines
--     the addon glues from several of them; this file knows the single text and the template.
--   * Templates are matched against the addon's own table at run time (BBF.L, read only): its values with a slot,
--     cut at the slots, plain finds (lesson 22). A slot we cannot give whole Ukrainian: the line stays English.
--   * W.Back(uk): the English of a text we gave. The addon reads its own labels back from the screen (a window's
--     title from a checkbox), so a piece of ours inside a new line counts as known, and a whole one can be undone.
-- Anything else: nil, the English stays (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub, byte, gsub, match = string.find, string.sub, string.byte, string.gsub, string.match

ns.BBF = ns.BBF or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXCACHE = 1200, 500
local P

-- A `t` slot in the core's own reader (used only for the texts its code builds, W.Shape).
P = U.Shapes(ns.BBF, ns.SORT, {
    key = "bbf", names = { "spell" }, maxlen = 200,
    Line = function(x) return type(x) == "string" and #x <= 60 and P.Exact(x) or nil end,
})
W.P = P

-- The addon's text table, or nil. Its missing keys answer with the key itself: always rawget.
function W.L()
    local b = rawget(_G, "BBF")
    local l = type(b) == "table" and rawget(b, "L") or nil
    return type(l) == "table" and l or nil
end
function W.Value(key)
    local l = W.L()
    local v = l and rawget(l, key)
    return type(v) == "string" and v ~= "" and v or nil
end

-- ── A whole text ─────────────────────────────────────────────────────────────────────────────

local back = {}                                    -- ours -> its English; at most one a row of the data
local function Exact(s)
    local uk = P.Exact(s)
    if type(uk) ~= "string" or uk == "" then return nil end
    if back[uk] == nil and uk ~= s then back[uk] = s end
    return uk
end
W.Exact = Exact
function W.Back(uk) return back[uk] end

-- No letter outside its codes (a number, a mark, a picture): the same in both languages.
local function Blank(x)
    if not find(x, "%a") then return true end
    x = gsub(x, "|c%x%x%x%x%x%x%x%x", "")
    x = gsub(x, "|r", "")
    x = gsub(x, "|A[^|]*|a", "")
    x = gsub(x, "|T[^|]*|t", "")
    return not find(x, "%a") and not find(x, CYR)
end
W.Blank = Blank

-- ── Slots ────────────────────────────────────────────────────────────────────────────────────

local CLASS = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    DEATHKNIGHT = "Death Knight", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", MONK = "Monk",
    DRUID = "Druid", DEMONHUNTER = "Demon Hunter", EVOKER = "Evoker" }
local STAY = { FOREVER = true }                    -- page names that stay as they are (decision 5)
local UNITS = { sec = "с", secs = "с", second = "с", seconds = "с", min = "хв", mins = "хв", minute = "хв",
    minutes = "хв", hr = "год", hrs = "год", hour = "год", hours = "год", day = "дн", days = "дн" }

-- The profiles and streamers the addon ships (its own table): a name we may keep, also in small letters.
local people, peopleOf
local function Person(x)
    local b = rawget(_G, "BBF")
    local list = type(b) == "table" and rawget(b, "ProfileData") or nil
    if type(list) ~= "table" then return false end
    if peopleOf ~= list then
        people, peopleOf = {}, list
        for i = 1, 200 do
            local p = list[i]
            if type(p) ~= "table" then break end
            if type(p.name) == "string" then people[p.name] = true end
            if type(p.twitchName) == "string" then people[p.twitchName] = true end
        end
    end
    return people[x] == true
end
W.Person = Person

local function Duration(x)
    if #x > 60 then return nil end
    local bad = false
    local function One(n, unit)
        local uk = UNITS[unit:lower()]
        if not uk then bad = true return nil end
        return n .. " " .. uk
    end
    local out = gsub(x, "(%d+) |4(%a+):%a+;", One)
    out = gsub(out, "(%d+) (%a+)", One)
    if bad or find(out, "%a") then return nil end
    return out
end

-- A game name: a class (its token or its word: our own class rows), else a spell through UALL Forever or ClassicUA,
-- an icon before it and an ID after it kept.
local function GameName(x)
    local pre, core = match(x, "^(|T[^|]*|t%s*)(.*)$")
    if not pre then pre, core = "", x end
    local class = CLASS[core] or CLASS[(gsub(core, " ", "")):upper()]
    if class then
        local uk = Exact(class)
        return uk and (pre .. uk) or nil
    end
    local name, id = match(core, "^(.-)( %([%d, ]+%))$")
    if not name then name, id = core, "" end
    if name == "" or not U.NameText then return nil end
    local uk, wait = U.NameText(name, "spell")
    if wait then P.asked = true end
    return uk and (pre .. uk .. id) or nil
end
W.GameName = GameName

local function Slot(sort, x, d)
    if x == "" then return sort == "t" and "" or nil end
    if sort == "v" then return Blank(x) and x or P.Val(x)
    elseif sort == "u" then return Duration(x)
    elseif sort == "f" then return (Person(x) and x) or P.OneName(x)
    elseif sort == "n" then return GameName(x)
    elseif sort == "t" then
        if STAY[x] or Blank(x) then return x end
        return ns.Turn and ns.Turn.Piece(x, d + 1) or Exact(x)
    end
    return nil
end

-- ── Templates, from the addon's own table ────────────────────────────────────────────────────

local SPEC = "%%(%d*%$?)[%-%.%d]*[sdif]"
local function Cut(v)                              -- the words between the slots, "%%" as the game draws it
    local lits, i = {}, 1
    local from = 1
    local out = ""
    while true do
        local p = find(v, "%", i, true)
        if not p then break end
        if sub(v, p + 1, p + 1) == "%" then
            out, i = out .. sub(v, from, p), p + 2
            from = i
        else
            local a, b, at = find(v, "^" .. SPEC, p)
            if not a or at ~= "" and sub(at, -1) ~= "$" and not find(at, "^%d+$") then return nil end
            lits[#lits + 1] = out .. sub(v, from, p - 1)
            out, i, from = "", b + 1, b + 1
        end
    end
    if #lits == 0 then return nil end
    lits[#lits + 1] = out .. sub(v, from)
    for k = 2, #lits - 1 do if lits[k] == "" then return nil end end
    return lits
end

local shapes, shapesOf
local function Templates()
    local l = W.L()
    if shapes and shapesOf == l then return shapes end
    shapes, shapesOf = {}, l
    if not l then return shapes end
    local seen = {}
    for _, v in pairs(l) do
        if type(v) == "string" and find(v, "%", 1, true) and not seen[v] then
            seen[v] = true
            local k = "Code." .. U.Hash(v)
            local uk, sorts = ns.BBF[k], ns.SORT[k]
            local lits = type(uk) == "string" and type(sorts) == "string" and Cut(v) or nil
            if lits and #lits == #sorts + 1 then
                shapes[#shapes + 1] = { lits = lits, b = byte(lits[1], 1), uk = uk, sorts = sorts, n = #lits[1] }
            end
        end
    end
    -- the longest first words first: "A B %s" before "A %s"
    table.sort(shapes, function(x, y) if x.n ~= y.n then return x.n > y.n end return x.uk < y.uk end)
    return shapes
end
function W.Templates() return #Templates() end

local function Put(uk, vals)
    local n = 0
    local out = gsub(uk, "%%(%d*%$?)([%-%.%d]*)([%%sdif])", function(at, _, kind)
        if kind == "%" then return "%" end
        n = n + 1
        local i = tonumber(match(at, "^(%d+)%$$")) or n
        return vals[i] or "\0"
    end)
    if find(out, "\0", 1, true) then return nil end
    return U.Plural and U.Plural(out, true) or out
end

local function Try(t, s, d)
    local lits, vals = t.lits, {}
    local pos, last = t.n + 1, #lits
    for i = 2, last do
        local lit, a, b = lits[i], nil, nil
        if i == last then
            a, b = #s - #lit + 1, #s
            if a < pos or sub(s, a) ~= lit then return nil end
        else
            a, b = find(s, lit, pos, true)
            if not a then return nil end
        end
        local v = Slot(sub(t.sorts, i - 1, i - 1), sub(s, pos, a - 1), d)
        if not v then return nil end
        vals[i - 1], pos = v, b + 1
    end
    return Put(t.uk, vals)
end

-- A line one of the addon's templates made, its slots in Ukrainian; else nil.
function W.Template(s, d)
    local list, b = Templates(), byte(s, 1)
    for i = 1, #list do
        local t = list[i]
        if (t.b == nil or t.b == b) and (t.n == 0 or sub(s, 1, t.n) == t.lits[1]) then
            local uk = Try(t, s, d or 0)
            if uk then return uk end
        end
    end
    return nil
end

-- A text its code builds round a name (the kick lines): the core's reader, by hash.
function W.Shape(s)
    if #s > 120 then return nil end
    local uk = P.Shapes(s)
    return type(uk) == "string" and uk ~= "" and U.Plural(uk, true) or nil
end

-- ── The answers ──────────────────────────────────────────────────────────────────────────────

local cache, ncache = {}, 0
local MISS = false

local function Ask(s, fn)
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(fn, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "bbf", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                      -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

local function Usable(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or not (find(s, "%a") or find(s, CYR)) then return nil end
    return s
end

-- Our Ukrainian for one English text as drawn, or nil. A text all ours already: nil (nothing to change).
function W.Translate(en)
    local s = Usable(en)
    return s and Ask(s, ns.Turn.Look) or nil
end
-- One line of chat after the addon's name: also two texts glued with a space.
function W.Message(en)
    local s = Usable(en)
    if not s then return nil end
    return Ask(s, ns.Turn.Look) or ns.Turn.Two(s)
end

-- May this line be ours? The same reader, but nothing is kept (lesson 12) and no game name is asked for.
function W.Maybe(en)
    local s = Usable(en)
    if not s then return false end
    if cache[s] then return true end
    local ok, uk = pcall(ns.Turn.Look, s, true)
    return ok and type(uk) == "string" and uk ~= ""
end

function W.Forget()
    cache, ncache, shapes, shapesOf, people, peopleOf = {}, 0, nil, nil, nil, nil
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
