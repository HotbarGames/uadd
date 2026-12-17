-- UADD names core: game names (items, NPCs, zones, spells, quests) read from a module's text, one shared path
-- (local/names-core.md "Results"; the cells that use it: NameCells.lua). Every name comes from the routes
-- (UADD.UALL: ClassicUA first, then UALL Forever, uall_cua.lua; lessons 20, 25): nothing here writes a name.
--   U.NameText(en, kinds [, opts]) -> uk or nil, wait   pure: touches no frame. wait true: "not now", ask later.
--   U.NameFill(uk, kinds, ...)      -> our format string, each value a name (U.NameText), digits or already
--                                      Ukrainian (no Latin); or nil, wait
--   U.NameKinds(kinds)              -> the kinds' key ("npc,zone"), or nil when none is known
--   U.NameForget()                  every kept answer goes
-- kinds: "item", "npc", "zone", "spell", "quest" (a title), "text" (the quest-title route: UI words, items, NPCs,
-- quests), or a list of them tried in order. A link's own kind decides its route (item, spell, enchant, quest); a
-- player's link stays as it is (lesson 13). opts: whole (true: one name or links, no counts, no lists), maxlen (300).
-- Shapes NameText reads: a name; links (|c..|H..|h[Name]|h|r, several, every byte outside the brackets kept); counts
-- "3x Name", "3 Name", "Name x3", "Name (3)"; joiners (a line break, a tab, a wide gap: split at once, never asked;
-- " — ", " – ", " - ", ", ": the whole asked first, a name may hold one); colour codes kept. All or nothing: one
-- part unknown, and the line stays English (lessons 6, 7); a route answer with Latin left is no answer (lesson 68).
-- Cheap gates first (lessons 12, 22): empty, Cyrillic, too long or no letter: nil, no pattern run over the line.
-- Answers kept by text (U.TextMemo, lesson 53); a "not now" is never kept (lessons 34, 40), nor a route's error.
-- With no name source at all a "not now" is a plain miss: no wait flag, not kept (lesson 34 again).
-- A module template's `n` slots: U.Shapes(T, SORT, { names = kinds }) reads them here (Shapes.lua).

local U = UADD
local find, sub, byte, match, gsub, concat = string.find, string.sub, string.byte, string.match, string.gsub,
    table.concat
local unpack = unpack or table.unpack
local CYR = "[\208-\210]"
local MAXLEN, NAMELEN, MAXASK, MAXSTEP = 300, 120, 16, 80  -- names asked, parts read per line: past it English
local ROUTE = { item = "Item", npc = "Npc", zone = "Zone", spell = "Spell", quest = "Quest", text = "Text" }
local LINK = { item = "item", spell = "spell", enchant = "spell", quest = "quest" }
local KEEP = { player = true, BNplayer = true }
local HARD = { "\13\n", "\n", "\t", "  " }                -- never inside a name, never asked (lesson 25)
local J = { "\13\n", "\n", "\t", "  ", " \226\128\148 ", " \226\128\147 ", " - ", ", " }
local NH = #HARD
local COUNT = {              -- { pattern, the name's capture }; "Name x3" needs its space: "Rx2" may be a whole name
    { "^(%d+ ?[xX] ?)(.+)$", 2 }, { "^(%d+ ?\195\151 ?)(.+)$", 2 }, { "^(.+)( [xX]%d+)$", 1 },
    { "^(.+)( ?\195\151%d+)$", 1 }, { "^(.+)( %(%d+%))$", 1 }, { "^(%d+ )(%D.*)$", 2 },
}

local st              -- the line being read: { asks, steps, kinds, whole, wait, bad, stop (wait, bad or over budget) }

-- A route's answer: Cyrillic, and no Latin letter left but a Roman numeral ("II").
local function Good(uk)
    if type(uk) ~= "string" or not find(uk, CYR) then return nil end
    if find(uk, "%a") and find((gsub(uk, "[IVXL]+", "")), "%a") then return nil end
    return uk
end

-- A name may be asked: never text with [ ( | a control code or edge spaces (lesson 25); one more of MAXASK a line.
local function Spend(x)
    if #x > NAMELEN or find(x, "[%[%(|%c]") or byte(x, 1) == 32 or byte(x, -1) == 32 or not find(x, "%a") then
        return false
    end
    st.asks = st.asks + 1
    if st.asks > MAXASK then st.stop = true return false end   -- no name line has this many parts: English
    return true
end
-- No name source at all (neither ClassicUA nor UALL Forever), logged in: the routes' "not now" lasts for good,
-- so it is a miss, never a wait (a module would ask again on every walk; lesson 34 again). Not kept: one may turn on.
local function NoSource(R)
    local f = R.IsAvailable
    if type(f) ~= "function" or (IsLoggedIn and not IsLoggedIn()) then return false end
    local ok, on = pcall(f)
    return ok and not on
end
local function Ask(kind, x, id)                          -- one name (Spend first) of one route
    local R = U.UALL
    local f = type(R) == "table" and R[ROUTE[kind]]
    if type(f) ~= "function" then return nil end
    local ok, uk, wait
    if kind == "quest" then ok, uk, wait = pcall(f, id, x) else ok, uk, wait = pcall(f, x, id) end
    if not ok then st.bad, st.stop = true, true pcall(U.ReportError, tostring(uk)) return nil end
    if uk == nil and wait then
        if NoSource(R) then st.none, st.stop = true, true return nil end
        st.wait, st.stop = true, true return nil
    end
    return Good(uk)
end
local function AskAll(x)
    if not Spend(x) then return nil end
    local kinds = st.kinds
    for i = 1, #kinds do
        local uk = Ask(kinds[i], x)
        if uk or st.stop then return uk end
    end
    return nil
end

-- No name in it: no letter but a count's "x" beside its digits.
local function GlueOnly(s)
    if not find(s, "%a") then return true end
    if not find(s, "%d") then return false end
    return not find((gsub(gsub(s, "%d+ ?[xX]", ""), "[xX] ?%d+", "")), "%a")
end

local Unit
local function Join(s, k)                                -- s cut at joiner J[k]: each piece a name or glue
    local sep, out, i = J[k], {}, 1
    while true do
        local a, b = find(s, sep, i, true)
        local uk = Unit(sub(s, i, a and a - 1 or -1), k + 1)
        if uk == nil then return nil end
        out[#out + 1] = uk
        if not a then return concat(out) end
        out[#out + 1], i = sep, b + 1
    end
end
local function Core(c, k)                                -- c: no space at its edges, a letter in it
    st.steps = st.steps + 1                              -- an odd line ("1x 1x .. x1 x1") never branches on
    if st.steps > MAXSTEP then st.stop = true end
    if st.stop then return nil end
    if st.whole then return AskAll(c) end
    for j = k, NH do if find(c, J[j], 1, true) then return Join(c, j) end end
    if find(c, "%d") then
        for _, p in ipairs(COUNT) do
            local x, y = match(c, p[1])
            if x then
                local uk = Unit(p[2] == 2 and y or x, k)
                if uk then return p[2] == 2 and x .. uk or uk .. y end
                if st.stop then return nil end
            end
        end
    end
    local uk = AskAll(c)
    if uk or st.stop then return uk end
    for j = k > NH and k or NH + 1, #J do if find(c, J[j], 1, true) then return Join(c, j) end end
    return nil
end
Unit = function(s, k)
    if GlueOnly(s) then return s end
    local a, b = 1, #s
    while byte(s, a) == 32 do a = a + 1 end
    while byte(s, b) == 32 do b = b - 1 end
    local uk = Core(sub(s, a, b), k)
    return uk and sub(s, 1, a - 1) .. uk .. sub(s, b + 1) or nil
end

local codesOf
local function Link(code)                                -- one whole link, its colour and |r with it
    local kind = match(code, "|H(%a+):")
    if KEEP[kind] then return code end
    local o = find(code, "|h[", 1, true)
    local e = o and find(code, "]|h", o + 3, true)
    if not (e and LINK[kind]) then return nil end
    local name = sub(code, o + 3, e - 1)
    if sub(name, -3) == "..." then return nil end        -- cut short: never asked
    -- A quest's or an item's id goes with its name (ClassicUA's word for that very one); a spell's does not: some
    -- spell ids are Forever's own spells now, so ClassicUA's word for the id can name another spell.
    local id = (kind == "quest" or kind == "item") and tonumber(match(code, "|H%a+:(%d+)")) or nil
    local uk = Spend(name) and Ask(LINK[kind], name, id)
    return uk and sub(code, 1, o + 2) .. uk .. sub(code, e) or nil
end
local function Line(s)
    if not find(s, "|", 1, true) then return Unit(s, 1) end
    if not codesOf then codesOf = U.CodeText({}, {}).Codes end
    local out, at = {}, 1
    for _, c in ipairs(codesOf(s)) do
        local g = Unit(sub(s, at, c[1] - 1), 1)
        local x = sub(s, c[1], c[2])
        if c[3] then x = g and Link(x) end
        if g == nil or x == nil then return nil end
        out[#out + 1], out[#out + 2], at = g, x, c[2] + 1
    end
    local g = Unit(sub(s, at), 1)
    if g == nil then return nil end
    out[#out + 1] = g
    return concat(out)
end

local keyOf = setmetatable({}, { __mode = "k" })         -- a kinds table -> its key ("npc,zone")
local listOf, memos = {}, {}                             -- key -> the known kinds in order; key -> U.TextMemo
function U.NameKinds(kinds)
    local key = type(kinds) == "string" and kinds or type(kinds) == "table" and keyOf[kinds] or nil
    if key and listOf[key] then return key end
    local src, list = type(kinds) == "table" and kinds or { kinds }, {}
    for i = 1, #src do if ROUTE[src[i]] then list[#list + 1] = src[i] end end
    if #list == 0 then return nil end
    key = concat(list, ",")
    if type(kinds) == "table" then keyOf[kinds] = key end
    listOf[key] = list
    return key
end

function U.NameText(en, kinds, opts)
    en = U.Plain(en)
    if not en or en == "" then return nil end
    local o = type(opts) == "table" and opts or nil
    if #en > (o and o.maxlen or MAXLEN) or find(en, CYR) or not find(en, "%a") then return nil end
    local key = U.NameKinds(kinds)
    if not key then return nil end
    local whole = o and o.whole == true
    local mk = whole and key .. "!" or key
    local memo = memos[mk]
    if not memo then memo = U.TextMemo(1000) memos[mk] = memo end
    local hit = memo.Get(en)
    if hit ~= nil then return hit or nil end
    local was, now = st, { asks = 0, steps = 0, kinds = listOf[key], whole = whole }
    st = now
    local ok, uk = pcall(Line, en)
    st = was
    if not ok then pcall(U.ReportError, tostring(uk)) return nil end
    if now.wait then return nil, true end                -- not now: never kept (lessons 34, 40)
    if now.bad or now.none then return nil end           -- a route threw, or no source: English, not kept
    if uk == en then uk = nil end
    memo.Put(en, uk or false)
    return uk
end
function U.NameForget() for _, m in pairs(memos) do m.Wipe() end end

function U.NameFill(uk, kinds, ...)
    if type(uk) ~= "string" then return nil end
    local vals, n = {}, select("#", ...)
    for i = 1, n do
        local x = select(i, ...)
        if type(x) == "number" or (type(x) == "string" and (find(x, "^%d+$") or Good(x))) then vals[i] = x
        else
            local v, wait = U.NameText(x, kinds)
            if not v then return nil, wait end
            vals[i] = v
        end
    end
    local ok, out = pcall(string.format, uk, unpack(vals, 1, n))
    return ok and out or nil
end
