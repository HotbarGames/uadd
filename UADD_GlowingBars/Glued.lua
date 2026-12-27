-- UADD - Glowing Bars: lines it glues from its own texts (lesson 6). Each part has our Ukrainian, the joined line has no
-- hash of its own, so Words.lua finds nothing for it. One reader per shape, asked last (after the whole text and its
-- lines). Every part ours, or nil: the whole line stays English (no half lines, lesson 27).
--   "<text>. <text>"                     the hint under the table's add row: one per type, then how to drag in
--   "<bullet>  |cXXXXXXXX<label>|r: <help>"   the table's Help tab. Our joiner is "—": our font may lack "•" (lesson 51)
--   "|T<icon>|t <text>"                  a warning with its icon
--   "|T<icon>|t <name> (<type>)"         a row of the Added spells window: the name by the routes (lesson 9)
--   "CDM: |cXXXXXXXX<label>|r"           a rule's note
--   "|cXXXXXXXX<choice> (<reason>)|r"    a choice of a list that cannot be picked now
--   "<Automatic> (<name>)"               the weapon buff picked by itself: the name by the routes
--   "<sample>, <sample>"                 the two sample messages on one line
-- Left English on purpose: "<spell> (<group>)" in the table (its group names are saved words, STAY in gb_rules).
-- Pure: touches no frame. Plain finds and capped splits only (lesson 22).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local G = {}
ns.Glued = G

local BULLET, OURS = "•  ", "—  "
local AUTO = "Code.6c07470c"                              -- OPT_AUTOMATIC
local SAMPLE = "Code.71b85e8c"                            -- TEXT_MESSAGE_SAMPLE
local KINDS, NAMEOPT = { "spell", "item" }, { whole = true }
local MAXCUTS = 8

-- Exact(s): our whole text; Whole(s): that or a template's; Wait(): a name said "not now" (Words.lua keeps no answer).
local Exact, Whole, Wait

local function Is(key, s) return "Code." .. U.Hash(s) == key end

local function Name(s)
    if find(s, "^#%d+$") then return s end                -- a spell the game does not know: its ID, as the addon shows it
    if s == "" or find(s, "[%[%(|\n]") then return nil end
    local uk, wait = U.NameText(s, KINDS, NAMEOPT)
    if wait then Wait() end
    return uk
end

-- "|cXXXXXXXX<inner>|r<rest>": the colour, inner, rest; nil when it does not start so.
local function Coloured(s)
    if not find(s, "^|c%x%x%x%x%x%x%x%x") then return nil end
    local e = find(s, "|r", 11, true)
    if not e then return nil end
    return sub(s, 1, 10), sub(s, 11, e - 1), sub(s, e + 2)
end

-- "<a> (<b>)": a and b, cut at each " (" in turn; read(a, b) answers or the next cut is tried.
local function Parens(s, read)
    if sub(s, -1) ~= ")" then return nil end
    local pos = 1
    for _ = 1, MAXCUTS do
        local a = find(s, " (", pos, true)
        if not a then return nil end
        local uk = read(sub(s, 1, a - 1), sub(s, a + 2, -2))
        if uk then return uk end
        pos = a + 2
    end
end
local function Both(a, b)
    local ua = Exact(a)
    local ub = ua and Exact(b)
    return ub and ua .. " (" .. ub .. ")" or nil
end
local function Named(a, b)
    local ub = Exact(b)
    local ua = ub and Name(a)
    return ua and ua .. " (" .. ub .. ")" or nil
end
local function Auto(a, b)
    if not Is(AUTO, a) then return nil end
    local ua = Exact(a)
    local ub = ua and Name(b)
    return ub and ua .. " (" .. ub .. ")" or nil
end

-- "5 s, 10 s, 30 s": the choices of a time in one label, each read as a whole text of its own.
local function Times(s)
    if not find(s, "^%d") then return nil end
    local out, pos = {}, 1
    for n = 1, MAXCUTS do
        local a = find(s, ", ", pos, true)
        local uk = Whole(sub(s, pos, (a or #s + 1) - 1))
        if not uk then return nil end
        out[n] = uk
        if not a then return table.concat(out, ", ") end
        pos = a + 2
    end
end

local function Bullet(s)
    local colour, label, rest = Coloured(sub(s, #BULLET + 1))
    if not colour or sub(rest, 1, 2) ~= ": " then return nil end
    local uh = Exact(sub(rest, 3))
    local ul = uh and (#label == 1 and label or Exact(label) or Times(label))    -- one letter: a button's mark ("X")
    return ul and OURS .. colour .. ul .. "|r: " .. uh or nil
end

local function Icon(s)
    local e = find(s, "|t ", 3, true)
    if not e then return nil end
    local text = sub(s, e + 3)
    local uk = Exact(text) or Parens(text, Named)
    return uk and sub(s, 1, e + 2) .. uk or nil
end

local function Note(s)
    local colour, label, rest = Coloured(sub(s, 6))
    local uk = colour and rest == "" and Exact(label)
    return uk and sub(s, 1, 5) .. colour .. uk .. "|r" or nil
end

local function Choice(s)
    local colour, text, rest = Coloured(s)
    if not colour or rest ~= "" then return nil end
    local uk = Exact(text) or Parens(text, Both)
    return uk and colour .. uk .. "|r" or nil
end

-- Two whole texts of ours, joined where a sentence ends.
local function Pair(s)
    local pos = 1
    for _ = 1, MAXCUTS do
        local a = find(s, ". ", pos, true)
        if not a then return nil end
        local ua = Exact(sub(s, 1, a))
        local ub = ua and Exact(sub(s, a + 2))
        if ub then return ua .. " " .. ub end
        pos = a + 2
    end
end

local function Sample(s)
    local a = find(s, ", ", 1, true)
    if not a or not Is(SAMPLE, sub(s, 1, a - 1)) then return nil end
    local ua, ub = Exact(sub(s, 1, a - 1)), Exact(sub(s, a + 2))
    return ua and ub and ua .. ", " .. ub or nil
end

function G.Read(s, exact, whole, wait)
    Exact, Whole, Wait = exact, whole, wait
    if sub(s, 1, #BULLET) == BULLET then return Bullet(s) end
    if sub(s, 1, 2) == "|T" then return Icon(s) end
    if sub(s, 1, 2) == "|c" then return Choice(s) end
    if sub(s, 1, 7) == "CDM: |c" then return Note(s) end
    return Pair(s) or Parens(s, Auto) or Sample(s)
end
