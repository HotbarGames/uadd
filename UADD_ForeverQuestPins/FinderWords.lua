-- UADD_ForeverQuestPins: the readers of its Quest Finder's texts (Finder.lua draws them). Its words are never in L
-- (lesson 14: its sort compares the status words with L["In log"] ..., its search reads the English data): they
-- live in ns.UK_FINDER (data/uk_finder.lua). Game names (quest titles, zones, dungeons) come from UADD.UALL.Quest /
-- UADD.UALL.Zone (ClassicUA first, then UALL Forever: lessons 9, 20, 34). Each slot holds a name by the addon's own
-- code (MapName of a quest's map, a dungeon of its chains data), so its source tells it is a name; no U.Place (no
-- player's note there: lesson 34). One unknown name, or one piece we have no word for (a faction, "PvP"), keeps
-- that line whole English. A "wait" answer marks the read (Waited).
local _, ns = ...
local U = UADD
local Lc = ns.Locale
local W = {}
ns.FinderWords = W

local CYR = "[\208-\211]"
local DOT = "|cff6b6b6b\194\183|r"               -- its tag and header joiner
local DASH = "|cff6b6b6b\226\128\148|r"          -- ours
local DIM = " |cff9d9d9d("                       -- a grey "(N locations)" or "(<dungeon>)" after a piece
local MAXLINE = 1000

local T = ns.UK_FINDER or {}
local TABS = ns.UK_FINDER_TAB or {}
local FORMS = ns.UK_FINDER_FORMS or {}

-- ── Words ─────────────────────────────────────────────────────────────────────────────────────

local function Word(en, from)
    local uk = (from or T)[en]
    if uk and Lc.Usable(en, uk) then return uk end
    return nil
end

-- The Ukrainian plural form for n: 1 (21, 31 ...), 2-4 (22-24 ...), the rest.
local function Form(n, forms)
    if type(forms) ~= "table" or not n then return nil end
    local a, b = n % 10, n % 100
    if a == 1 and b ~= 11 then return forms[1] end
    if a >= 2 and a <= 4 and (b < 12 or b > 14) then return forms[2] end
    return forms[3]
end

-- ── Game names ────────────────────────────────────────────────────────────────────────────────

local waited = false                             -- a route said "not known yet" during this read
function W.Unwait() waited = false end
function W.Waited() return waited end

local function Fine(uk, en)
    return type(uk) == "string" and uk ~= "" and uk ~= en and uk:find(CYR) and not uk:find("[A-Za-z]") and true
end

-- A zone or dungeon name (one), Ukrainian or nil.
local function Zone(z)
    if type(z) ~= "string" or z == "" or #z > 80 or z:find("[|\n]") then return nil end
    if z:find(CYR) then return not z:find("[A-Za-z]") and z or nil end   -- ours already; mixed: not a name
    local A = U.UALL
    if type(A) ~= "table" or type(A.Zone) ~= "function" then return nil end
    local ok, uk, wait = pcall(A.Zone, z)
    if ok and wait then waited = true end
    return ok and Fine(uk, z) and uk or nil
end

-- A list of zone names joined by ", " (its start zones, "Leads to ..."): all known, or nil.
local function Zones(s)
    if type(s) ~= "string" or s == "" or #s > 400 then return nil end
    local out, at = {}, 1
    for _ = 1, 12 do
        local i = s:find(", ", at, true)
        local uk = Zone(s:sub(at, (i or 0) - 1))
        if not uk then return nil end
        out[#out + 1] = uk
        if not i then return table.concat(out, ", ") end
        at = i + 2
    end
    return nil
end

-- A quest title (its id when known), Ukrainian or nil.
local function Quest(id, t)
    if type(t) ~= "string" or t == "" or #t > 200 or t:find("[|\n]") or t:match("^%d+$") then return nil end
    if t:find(CYR) then return not t:find("[A-Za-z]") and t or nil end
    local A = U.UALL
    if type(A) ~= "table" or type(A.Quest) ~= "function" then return nil end
    local ok, uk, wait = pcall(A.Quest, type(id) == "number" and id or nil, t)
    if ok and wait then waited = true end
    return ok and type(uk) == "string" and uk ~= "" and uk ~= t and uk:find(CYR) and uk or nil
end

-- ── Templates with slots: v a number, r a level or range, z zone names, q a quest title, p the player's search ─────
-- p: what the player typed in its search box, in the straight quotes its code puts around it (QuestFinder.lua
-- EmptyEntries): the player's own text, kept as typed (lesson 13); anything else there keeps the line English.

local TPL = {
    { "Showing first %d of %d quests. Choose a zone or narrow the search.", "vv" },
    { "%s starts inside the dungeon, so a map pin is not available.", "q" },
    { "Required pre-quest %d of %d for %s.", "vvq" },
    { "No map location is available for %s.", "q" },
    { "Dungeon chain step %d of %d.", "vv" },
    { "%d available of %d in zone", "vv" },
    { "No available quests in %s.", "z" },
    { "No breadcrumbs lead to %s.", "z" },
    { "No breadcrumbs in %s.", "z" },
    { "No matches for %s.", "p" },
    { "Step %d of %d", "vv" },
    { "Map pin set for %s.", "q" },
    { "Chain #%d of %d", "vv" },
    { "Leads to %s.", "z" },
    { "Leads to %s", "z" },
    { "%d pre-quests", "v" },
    { "Level %s", "r" },
}
local SPEC = "%%[ds]"
for _, t in ipairs(TPL) do
    local p = t[1]:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%d", "(%%d+)"):gsub("%%%%s", "(.-)")
    t.pat = "^" .. p .. "$"
end

-- Our template with each slot filled in order.
local function Fill(uk, vals)
    local n = 0
    return (uk:gsub(SPEC, function() n = n + 1 return vals[n] or "" end))
end

local function Slot(kind, c)
    if kind == "v" then return c:match("^%d+$") and c or nil end
    if kind == "r" then return c:match("^%d+%-?%d*$") and c or nil end
    if kind == "z" then return Zones(c) end
    if kind == "q" then return Quest(nil, c) end
    if kind == "p" then return #c <= 102 and c:match('^"[^"|\n]+"$') and c or nil end
    return nil
end

-- The slot kinds of one of its templates (the halves check reads them), or nil.
function W.Kinds(en)
    for _, t in ipairs(TPL) do
        if t[1] == en then return t[2] end
    end
    return nil
end

-- ── Lines ─────────────────────────────────────────────────────────────────────────────────────

-- A piece with no colour code: a word, "[lvl]", a "+N" of its hidden tags, "(N locations)", a count, a
-- template, start zones, or "<zone or dungeon> (<level or range>)" (its window's context line, since 1.5.2).
local function Bare(p)
    local w = Word(p)
    if w then return w end
    if p:match("^%[[%d%-%+%?]*%]$") or p:match("^%+%d+$") then return p end
    local loc = p:match("^%((%d+) locations%)$")
    if loc then
        local f = Form(tonumber(loc), FORMS.locations)
        return f and ("(" .. loc .. " " .. f .. ")") or nil
    end
    local n, what = p:match("^(%d+) (%a+)$")
    if n then
        if what == "quest" or what == "quests" then
            local f = Form(tonumber(n), FORMS.quest)
            return f and (n .. " " .. f) or nil
        end
        if what == "available" or what == "remaining" then
            w = Word(what)
            return w and (n .. " " .. w) or nil
        end
        return nil
    end
    for _, t in ipairs(TPL) do
        local caps = { p:match(t.pat) }
        if caps[1] then
            local uk = Word(t[1])
            if not uk then return nil end
            local vals = {}
            for i = 1, #t[2] do
                vals[i] = caps[i] and Slot(t[2]:sub(i, i), caps[i])
                if not vals[i] then return nil end
            end
            return Fill(uk, vals)
        end
    end
    local name, range = p:match("^(.-) %((%d+%-?%d*)%)$")
    if name then
        local uk = Zone(name)
        return uk and (uk .. " (" .. range .. ")") or nil
    end
    return Zones(p)
end

local Piece

-- Its tags: coloured words joined by its grey dot; ours join with a dash.
local function Tags(p)
    local out, at = {}, 1
    local sep = " " .. DOT .. " "
    for _ = 1, 12 do
        local i = p:find(sep, at, true)
        local uk = Piece(p:sub(at, (i or 0) - 1))
        if not uk then return nil end
        out[#out + 1] = uk
        if not i then return table.concat(out, " " .. DASH .. " ") end
        at = i + #sep
    end
    return nil
end

-- One part of a line (the parts are joined by two spaces).
Piece = function(p)
    if p == "" then return p end
    if p == DOT then return DASH end
    if p:find(" " .. DOT .. " ", 1, true) then return Tags(p) end
    local i = p:find(DIM, 1, true)
    if i and i > 1 and p:sub(-3) == ")|r" then           -- "<piece> (N locations)" / "Chain #a of b (<dungeon>)"
        local inner = p:sub(i + #DIM, -4)
        local n = inner:match("^(%d+) locations$")
        local ui
        if n then
            local f = Form(tonumber(n), FORMS.locations)
            ui = f and (n .. " " .. f)
        else
            ui = Zone(inner)
        end
        local head = ui and Piece(p:sub(1, i - 1))
        return head and (head .. DIM .. ui .. ")|r") or nil
    end
    local c, inner = p:match("^|c(%x%x%x%x%x%x%x%x)(.*)|r$")
    if c then
        if inner:find("|", 1, true) then return nil end
        local uk = Bare(inner)
        return uk and ("|c" .. c .. uk .. "|r") or nil
    end
    if p:find("|", 1, true) then return nil end
    return Bare(p)
end

-- A whole line of its window (a subtitle, a tooltip part, the count, the status): Ukrainian or nil.
local function Line(t)
    if type(t) ~= "string" or t == "" or #t > MAXLINE then return nil end
    if t:find("\n", 1, true) then
        local out = {}
        for part in (t .. "\n"):gmatch("([^\n]*)\n") do
            if #out >= 8 then return nil end
            local uk = part == "" and part or Line(part)
            if not uk then return nil end
            out[#out + 1] = uk
        end
        return table.concat(out, "\n")
    end
    -- "[lvl] " glued before a tooltip line; since 1.5.2 its rows join "[lvl]" with "  ·  " (a piece of its own)
    local pre, rest = t:match("^(%[[%d%-%+%?]*%] )([^ ].*)$")
    if not pre then pre, rest = "", t end
    local out, at = {}, 1
    for _ = 1, 16 do
        local i = rest:find("  ", at, true)
        local uk = Piece(rest:sub(at, (i or 0) - 1))
        if not uk then return nil end
        out[#out + 1] = uk
        if not i then
            local s = pre .. table.concat(out, "  ")
            return s ~= t and s or nil
        end
        at = i + 2
    end
    return nil
end
W.Line = Line

-- A row's title: a quest's title, a dungeon's name, or a header (a zone, "All zones", an empty list's line).
function W.Title(t, entry)
    if type(entry) == "table" then
        if entry.kind == "quest" then return Quest(entry.questID, t) end
        if entry.dungeon then return Zone(t) end
    end
    return Line(t)
end

-- Its drop-downs' shown text: a word, "Current zone: <zone> (range)", "<zone> (range)", "<dungeon> (level)".
local function Label(s)
    local i = s:find(" (", 1, true)
    if i and s:sub(-1) == ")" then
        local name, range = s:sub(1, i - 1), s:sub(i + 2, -2)
        if not range:match("^%d+%-?%d*$") then return nil end
        local uk = Zone(name)
        return uk and (uk .. " (" .. range .. ")") or nil
    end
    return Zone(s)
end
function W.Drop(t)
    local w = Word(t)
    if w then return w end
    local i = t:find(": ", 1, true)
    if i then
        local head = Word(t:sub(1, i - 1))
        local rest = head and Label(t:sub(i + 2))
        return rest and (head .. ": " .. rest) or nil
    end
    return Label(t)
end

function W.Tab(t) return Word(t, TABS) end
