-- UADD - BetterBlizzFrames: the reader for the lines the addon glues together (decision 6 of its hand-off). One text as
-- drawn goes in, whole Ukrainian or nil comes out; a line with one unknown piece stays English as it was.
--   Look(s): the whole text, a template, then the pieces, in this order:
--     1. codes round it: spaces, a picture before or after, one colour, a lone colour end (Piece)
--     2. a known beginning: a text of the addon's that it puts straight before another (HEADS, by its own keys)
--     3. several lines: the longest run of lines that is one text of ours, then the next run
--     4. "label: value", "label:", "label X", "label 12", "label (3)", "label - label", a comma list of labels
--     5. a row of its settings search (Row): "<place> <label>", then in grey the setting it hangs on
--   A piece that is Ukrainian of ours already (the addon read its own label from the screen) counts as known.
--   Two(s): two texts with one space between (chat only), and a list line: a spell, its IDs, then our words.
-- Cheap first and bounded (lessons 12, 22): each step is a hash or a plain compare, at most BUDGET of them a text.

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match
local concat = table.concat

local T = {}
ns.Turn = T

local W = ns.Words
local Exact, Blank, Template = W.Exact, W.Blank, W.Template
local MAXDEPTH, MAXLINES, MAXCOLON, MAXLIST, MAXSPACES, BUDGET = 6, 26, 5, 14, 40, 260
local steps = 0

-- { key, what stands between }: texts the addon puts another one behind.
local HEADS = {
    { "Select", " " }, { "Icon_Tweaks_Need_Party", " " }, { "Tooltip_Classic_Frames_Desc", "" },
    { "Tooltip_Show_Spec_Name_Tip_Prefix", "" }, { "Tooltip_Spell_ID", "" }, { "Chat_QueueTimer_Prefix", "" },
    { "Error_Decompressing", "" }, { "Icon_Tweaks_PlayerFrame", " " }, { "Icon_Tweaks_TargetFocusFrame", " " },
}
-- Race names the game gives its race list (the client's own words): the shared glossary's; one it lacks stays English.
local RACES = { Human = "human", Orc = "orc", Dwarf = "dwarf", ["Night Elf"] = "night_elf", Undead = "undead",
    Tauren = "tauren", Gnome = "gnome", Troll = "troll" }
local function Race(s)
    local id = RACES[s]
    return id and U.Glossary and U.Glossary.Text("race." .. id) or nil
end

local function Tick()
    steps = steps + 1
    return steps > BUDGET
end

-- One layer of codes off s: what stood before, the rest, what stood after; nil when there is none.
local function Peel(s)
    local a = match(s, "^%s+")
    if a then return a, sub(s, #a + 1), "" end
    local b = match(s, "\n([^%S\n]+)$") or match(s, "%s+$")     -- a row may end in its own line break
    if b then return "", sub(s, 1, -#b - 1), b end
    local c2 = sub(s, 1, 2)
    if c2 == "|A" or c2 == "|T" then
        local _, e = find(s, c2 == "|A" and "|a" or "|t", 3, true)
        if e then return sub(s, 1, e), sub(s, e + 1), "" end
    end
    local e2 = sub(s, -2)
    if e2 == "|a" or e2 == "|t" then
        local open, p, at = e2 == "|a" and "|A" or "|T", 1, nil
        while true do
            local q = find(s, open, p, true)
            if not q then break end
            at, p = q, q + 2
        end
        if at then return "", sub(s, 1, at - 1), sub(s, at) end
    end
    if c2 == "|c" and find(s, "^|c%x%x%x%x%x%x%x%x") then
        local r = find(s, "|r", 11, true)
        if r == nil then return sub(s, 1, 10), sub(s, 11), "" end
        if r == #s - 1 then return sub(s, 1, 10), sub(s, 11, r - 1), "|r" end
        return nil
    end
    if e2 == "|r" and not find(s, "|c", 1, true) then return "", sub(s, 1, -3), "|r" end
    return nil
end

-- A single text of ours: as it is, already Ukrainian, a template, or that inside its codes.
local function Piece(s, d)
    d = d or 0
    if s == "" or d > MAXDEPTH or Tick() then return nil end
    if W.Back(s) then return s end
    local uk = Exact(s) or Race(s) or Template(s, d)
    if uk then return uk end
    local pre, core, post = Peel(s)
    if not pre or core == "" then return nil end
    uk = Piece(core, d + 1)
    return uk and (pre .. uk .. post) or nil
end
T.Piece = Piece

local One                                          -- one line, any glued form (below)

local function Heads(s, d)
    for i = 1, #HEADS do
        local h = HEADS[i]
        local v = W.Value(h[1])
        if v then
            local n = #v + #h[2]
            if #s > n and sub(s, 1, n) == v .. h[2] then
                local uk, rest = Exact(v), sub(s, n + 1)
                local tail = uk and (Blank(rest) and rest or One(rest, d + 1))
                if tail then return uk .. h[2] .. tail end
            end
        end
    end
end

local Tail                                         -- "label X", "label 12" (below)

-- "label: value": the last colon first; the value has no words, or is ours too. A slider's label may be "label X".
local function Colon(s, d)
    local at, p = {}, 1
    while #at < MAXCOLON do
        local q = find(s, ": ", p, true)
        if not q then break end
        at[#at + 1], p = q, q + 2
    end
    for i = #at, 1, -1 do
        local q = at[i]
        local tail = sub(s, q + 2)
        local v = Blank(tail) and tail or Piece(tail, d + 1)
        local first = v and tail ~= "" and sub(s, 1, q - 1)
        local head = first and (Piece(first, d + 1) or Tail(first, d + 1))
        if head then return head .. ": " .. v end
    end
end

local function Split(s, by, d)                     -- every part ours
    if not find(s, by, 1, true) then return nil end
    local out, p = {}, 1
    while true do
        local q = find(s, by, p, true)
        local x = sub(s, p, (q or #s + 1) - 1)
        local uk = #out < MAXLIST and Piece(x, d + 1)
        if not uk then return nil end
        out[#out + 1] = uk
        if not q then break end
        p = q + #by
    end
    return concat(out, by)
end

local TAILS = { "^(.*%S)(:)$", "^(.*%S)( [XY]:?)$", "^(.*%S)( %(%d+%))$", "^(.*%S)( %d+%%?)$", "^(.*[^%d%.])(%d[%d%.]*%%?)$" }
function Tail(s, d)
    for i = 1, #TAILS do
        local head, tail = match(s, TAILS[i])
        if head then
            local uk = Piece(head, d + 1)
            if uk then return uk .. tail end
        end
    end
end

function One(s, d)
    if d > MAXDEPTH then return nil end
    local uk = Piece(s, d) or Heads(s, d) or Colon(s, d) or Tail(s, d) or Split(s, " - ", d) or Split(s, ", ", d)
    if uk then return uk end
    local pre, core, post = Peel(s)
    if not pre or core == "" then return nil end
    uk = One(core, d + 1)
    return uk and (pre .. uk .. post) or nil
end

-- Several lines: from the first, the longest run that is one text of ours; a run of one line, any glued form.
local function Lines(s, d)
    local list, p = {}, 1
    while true do
        local q = find(s, "\n", p, true)
        list[#list + 1] = sub(s, p, (q or #s + 1) - 1)
        if #list > MAXLINES then return nil end
        if not q then break end
        p = q + 1
    end
    local out, i, n = {}, 1, #list
    while i <= n do
        local got
        for j = n, i + 1, -1 do
            if not (i == 1 and j == n) and not Blank(list[j]) then      -- the whole text was asked already
                local uk = Piece(concat(list, "\n", i, j), d + 1)
                if uk then got = j out[#out + 1] = uk break end
            end
        end
        if not got then
            local x = list[i]
            local uk = Blank(x) and x or One(x, d + 1)
            if not uk then return nil end
            out[#out + 1], got = uk, i
        end
        i = got + 1
    end
    return concat(out, "\n")
end

-- The profile strip's text with its first space made a line break (a long profile list): known by undoing it.
local function Broken(s)
    local p = find(s, "\n", 1, true)
    if not p or p > 40 or find(sub(s, 1, p - 1), " ", 1, true) then return nil end
    local uk = Exact(sub(s, 1, p - 1) .. " " .. sub(s, p + 1))
    return uk and (uk:gsub(" ", "\n", 1)) or nil
end

-- A row of its settings search. The places ("Focus Name") are what its own widgets say (Search.lua), never a guess:
-- two known words in a row are no proof of two texts. All its parts are ours, or the row stays English.
local GREY = "  |cff909090("
local function Place(s)
    local places, at, uk = ns.Search and ns.Search.places, 1, nil
    if not places then return nil end
    for _ = 1, MAXSPACES do
        local q = find(s, " ", at, true)
        if not q or Tick() then break end
        at = q + 1
        local head = places[sub(s, 1, q - 1)] and places[sub(s, 1, q - 1)]()
        local tail = head and One(sub(s, q + 1), 1)
        if tail then uk = head .. ": " .. tail end        -- the longest place wins
    end
    return uk
end
local function Row(s)
    local g = find(s, GREY, 1, true)
    if not g then return Place(s) end
    if sub(s, -3) ~= ")|r" then return nil end
    local core, on = sub(s, 1, g - 1), One(sub(s, g + #GREY, -4), 1)
    local uk = on and (One(core, 1) or Place(core))
    return uk and (uk .. GREY .. on .. ")|r") or nil
end
-- That row in whole English: its code reads the setting's name from the screen, where ours stands by then.
function T.Mixed(s)
    local g = find(s, GREY, 1, true)
    if not g or sub(s, -3) ~= ")|r" then return nil end
    local core, on = sub(s, 1, g - 1), sub(s, g + #GREY, -4)
    if find(core, "[\208-\210]") then return nil end
    on = T.English(on)
    return on and (core .. GREY .. on .. ")|r") or nil
end
-- A place in Ukrainian: two or three of its texts with a space between ("Player" "Health text" "Mana").
function T.Glued(s, d)
    d = d or 0
    local at, uk = 1, Piece(s, d)
    if uk or d > 2 then return uk end
    for _ = 1, 8 do
        local q = find(s, " ", at, true)
        if not q then break end
        at = q + 1
        local head = Piece(sub(s, 1, q - 1), d)
        local tail = head and T.Glued(sub(s, q + 1), d + 1)
        if tail then uk = head .. ", " .. tail end
    end
    return uk
end

function T.Look(s)
    steps = 0
    local uk = Piece(s, 0)
    if uk then return uk end
    if find(s, "\n", 1, true) then return Broken(s) or Heads(s, 0) or Lines(s, 0) end
    uk = One(s, 0) or Row(s)
    if uk or W.Templates() > 0 then return uk end
    return W.Shape(s)                              -- the addon's table is not there (a check): by hash alone
end

-- Chat: text, a space, text ("could not import X: ... reason"); or a list line: icon and spell and IDs, our words.
function T.Two(s)
    if #s > 400 or find(s, "\n", 1, true) then return nil end
    steps = 0
    local close, p = nil, 1
    while true do
        local q = find(s, ")", p, true)
        if not q then break end
        close, p = q, q + 1
    end
    if close and close < #s then
        local uk = Piece(sub(s, close + 1), 1)
        local pre, head = match(sub(s, 1, close), "^(%s*)(.*)$")      -- cut first: close is a place in s
        local name = uk and W.GameName(head)
        if name then return pre .. name .. uk end
    end
    local at, n = 1, 0
    while n < MAXSPACES do
        local q = find(s, " ", at, true)
        if not q or q == #s then return nil end
        n, at = n + 1, q + 1
        local head = Piece(sub(s, 1, q - 1), 1)
        local tail = head and One(sub(s, q + 1), 1)
        if tail then return head .. " " .. tail end
    end
end

-- The English of a line we gave (a window's title the addon read from its own checkbox); nil when not all ours.
function T.English(uk)
    local en = W.Back(uk)
    if en then return en end
    local p = find(uk, " - ", 1, true)
    local a, b = p and W.Back(sub(uk, 1, p - 1)), p and W.Back(sub(uk, p + 3))
    return a and b and (a .. " - " .. b) or nil
end
