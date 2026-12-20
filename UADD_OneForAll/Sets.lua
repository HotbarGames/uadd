-- UADD - OneForAll: its gear sets (6.11.0: UI/GearSets.lua, the set lines of UI/GearValue.lua's tooltip; lessons 6,
-- 13, 20, 31, 56). Each reader: ours, false (its line, a part no source knows: the whole line English) or nil.
--   W.SetText (Screen.lua's Lookup): a name the player gave, known by its frame (lesson 13): a set's row name, the
--     set's name under the character (one of OneForAllCharDB.gearSets, a list of { name = ... }, or its old form
--     name -> set), a weight profile or Pawn scale of the player's (Gear.lua W.GearTyped) as a set's spec: as typed;
--     its info bar's worn set (BarCell) and set picker rows (Picked): the set as typed, by their frames.
--   A slot's tooltip line "<ours:> <item>" (its owned better item for the set): the item through the Item route
--     (ClassicUA first); unknown, still loading ("?") or not a plain name: the whole line English. W.Headed lets it in.
--   W.SetPair, for Gear.lua's head: "<spec>|r |cffb0b0b0(<set: name>)|r|c<colour>" (GearValue nameLine), the spec as
--     Gear.lua's Label decides, the set's name as typed, only a set the player has.
--   Its texts with a set's name in their slot (Named), the head "Level <n> |c..<class>|r" (Head) and the Gear
--     Planner's set choice "<spec>  |cffb0b0b0<set>|r" (Option): below, each with its source.
-- Its data files (Data/ItemNames.lua, Data/RealRewards.lua) and Reals.lua show no text of their own: their item,
-- vendor and zone names reach the screen through the Armory's and the Gear Planner's readers (game names: routes).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local ROUTED = W.ROUTED
local CYR = "[\208-\210]"

local function Template(en, sort)                  -- our text for one of its templates, while its slot is that sort
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    return type(t) == "string" and ns.SORT[k] == sort and t or nil
end

local function IsSet(s)                            -- one of the player's gear sets is named s
    if type(s) ~= "string" or s == "" then return false end
    local db = rawget(_G, "OneForAllCharDB")
    local t = type(db) == "table" and rawget(db, "gearSets")
    if type(t) ~= "table" then return false end
    if type(rawget(t, s)) == "table" then return true end   -- its old form (6.11.0 betas): name -> set
    for i = 1, 200 do
        local e = rawget(t, i)
        if e == nil then break end
        if type(e) == "table" and rawget(e, "name") == s then return true end
    end
    return false
end

W.IsSet = IsSet                                     -- for Menus.lua: a set's name in its menus stays as typed
local function Typed(s) return W.GearTyped ~= nil and W.GearTyped(s) or false end

-- The set's name under the character: a label beside the set's icon (a texture of the same frame, GearSets.lua
-- refreshHead), the icon under its level line (a text of that frame).
local function Kind(x, p)                          -- x's widget kind when it is a child of p, else nil
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" or type(x.GetParent) ~= "function" then return nil end
    local ok, kind = pcall(x.GetObjectType, x)
    local ok2, parent = pcall(x.GetParent, x)
    return ok and ok2 and parent == p and kind or nil
end
local function Beside(fs, p)
    local ok, pt, tex = pcall(fs.GetPoint, fs, 1)
    if not ok or pt ~= "LEFT" or Kind(tex, p) ~= "Texture" then return false end
    local ok2, _, line = pcall(tex.GetPoint, tex, 1)
    return ok2 and Kind(line, p) == "FontString"
end

-- Its info bar's gear set cell (InfoBar.lua :733-737; the cell :1073-1079, c.key, c.text): its text is the worn set's
-- name (set.name: as typed) or its own grey "Gear Sets" (ours, Words.lua Dressed). By the cell, never by the words.
local GREYED = "|cff9d9d9d"
local function BarCell(p, fs, s)
    if rawget(p, "key") ~= "gearsets" or rawget(p, "text") ~= fs then return nil end
    if sub(s, 1, #GREYED) == GREYED and sub(s, -2) == "|r" then return nil end
    return false
end
-- Its set picker (InfoBar.lua :756-759, a row of UI.OpenDropDown: r.text, r.check): "|T<icon><PICK><set>[  |cff9a9a9a
-- (<spec>)|r]", an icon code only this list draws. The set as typed, one of the player's; "<set> (<spec>)": the spec as
-- Gear.lua's Label decides, else the whole row English (lesson 55); no spec: nothing of ours.
local PICK, SPEC = ":16:16:0:0:64:64:5:59:5:59|t ", "  |cff9a9a9a("
local function Picked(p, fs, s)
    if rawget(p, "text") ~= fs or rawget(p, "check") == nil or sub(s, 1, 2) ~= "|T" or #s > 300 then return nil end
    local _, b = find(s, PICK, 3, true)
    if not b then return nil end
    local rest = sub(s, b + 1)
    local c = find(rest, SPEC, 1, true)
    if not c or sub(rest, -3) ~= ")|r" then return false end
    local set, spec = sub(rest, 1, c - 1), sub(rest, c + #SPEC, -4)
    local lab = IsSet(set) and W.GearLabel and W.GearLabel(spec)
    if not lab or lab == spec then return false end
    return sub(s, 1, b) .. set .. SPEC .. lab .. ")|r"
end

-- Its Gear Sets page by its frames (lesson 13): false keeps the text as typed, nil leaves it to the other readers.
--   a set's row (row.set, its name line row.name): the set's name; its spec line (row.sub): a weight profile or a
--   Pawn scale of the player's; the spec button's green label (GearSets.lua, the one text in that green): the same;
--   the set's name under the character, while it is one of the player's sets.
local GREEN = "|cff7dff8a"
function W.SetText(fs, s)
    local ok, p = pcall(fs.GetParent, fs)
    if not ok or type(p) ~= "table" then return nil end
    if type(rawget(p, "set")) == "table" and rawget(p, "sub") ~= nil then
        if rawget(p, "name") == fs then return false end
        if rawget(p, "sub") == fs and Typed(s) then return false end
        return nil
    end
    local bar = BarCell(p, fs, s)
    if bar == nil then bar = Picked(p, fs, s) end
    if bar ~= nil then return bar end
    if sub(s, 1, #GREEN) == GREEN and sub(s, -2) == "|r" and Typed(sub(s, #GREEN + 1, -3)) then return false end
    if IsSet(s) and Beside(fs, p) then return false end
    return nil
end

-- "<head:> <item>" (UI/GearSets.lua, a slot's OnEnter): its head ours, the item by the Item route.
local BETTER = "You own a better item for this set:"
local function Better(s)
    if #s > 200 or sub(s, 1, #BETTER + 1) ~= BETTER .. " " then return nil end
    local head = P.Exact(BETTER)
    if not head then return nil end
    local name = sub(s, #BETTER + 2)
    if name == "" or name == "?" or #name > 90 or find(name, "[|%[%(\n]") or find(name, "^%s") or find(name, "%s$") then
        return false
    end
    P.asked = true                                 -- a game name: a miss now may be an answer later
    local uk = P.Item(name)
    if type(uk) ~= "string" or uk == name or not find(uk, CYR) then return false end
    return head .. " " .. uk
end
ROUTED[#ROUTED + 1] = Better

-- Its texts with a set's name in their one slot, known by the player's sets (GearSets.lua :468, :535; Core.lua
-- :485-486): the delete box, the macro note ("/ofa set <name>", or its "setname" while none is picked), the set list
-- in chat (names joined with ", "), the name the player typed after /ofa set (as typed, lowercase: the start of more
-- than one set; one that starts none is any text, so that line stays English).
local function Slot(s, en)                          -- the slot's text when s is en around its one %s, else nil
    local a = find(en, "%s", 1, true)
    local head, tail = sub(en, 1, a - 1), sub(en, a + 2)
    if #s <= #head + #tail or sub(s, 1, #head) ~= head or sub(s, #s - #tail + 1) ~= tail then return nil end
    return sub(s, #head + 1, #s - #tail)
end
local function Start(x)                             -- x starts the name of a set of the player's (any case), or is one
    if x == "" or #x > 60 then return false end
    local db = rawget(_G, "OneForAllCharDB")
    local t = type(db) == "table" and rawget(db, "gearSets")
    if type(t) ~= "table" then return false end
    x = string.lower(x)
    for i = 1, 200 do
        local e = rawget(t, i)
        if e == nil then break end
        local name = type(e) == "table" and rawget(e, "name")
        if type(name) == "string" and string.lower(sub(name, 1, #x)) == x then return true end
    end
    return false
end
local function Sets(x)                             -- "a, b": each one a set of the player's
    if #x > 300 then return false end
    for name in string.gmatch(x .. ", ", "(.-), ") do
        if not IsSet(name) then return false end
    end
    return true
end
local CMD = "/ofa set "
local NAMED = {
    { "Delete the gear set \"%s\"?", IsSet },
    { "You can change your gear on the info bar or with this macro: %s", function(x)
        return sub(x, 1, #CMD) == CMD and (IsSet(sub(x, #CMD + 1)) or sub(x, #CMD + 1) == "\"setname\"") end },
    { "Your gear sets: %s. Put one on with /ofa set <name>.", Sets },
    { "No gear set (or more than one) for \"%s\".", Start },   -- typed text no set starts with: English
}
local function Named(s)
    if #s > 400 then return nil end
    for i = 1, #NAMED do
        local x = Slot(s, NAMED[i][1])
        if x then
            local t = Template(NAMED[i][1], "f")
            if not t or not NAMED[i][2](x) then return false end
            local ok, out = pcall(string.format, t, x)
            return ok and out or false
        end
    end
    return nil
end
ROUTED[#ROUTED + 1] = Named

-- Its head over the character (GearSets.lua :139, the Gear Planner's :1204): "Level <n> |c<colour><class>|r", the
-- class the glossary's (Joined.lua's Class); its colour kept.
local function Head(s)
    if #s > 80 or sub(s, 1, 6) ~= "Level " then return nil end
    local n, colour, cls = s:match("^Level (%d+) (|c%x%x%x%x%x%x%x%x)(%u[%a ]-)|r$")
    if not n then return nil end
    local t = Template("Level %s", "v")
    local uk = t and W.Pieces.Class(cls)
    if not uk then return false end
    local ok, out = pcall(string.format, t, n)
    return ok and (out .. " " .. colour .. uk .. "|r") or false
end
ROUTED[#ROUTED + 1] = Head

-- The Gear Planner's choice of a set to plan for (UI/GearPlanner.lua :1001): "<spec>  |cffb0b0b0<set>|r", the spec as
-- Gear.lua's Label decides, the set as typed; a grey part that is no set of the player's is not this line.
local GREY = "  |cffb0b0b0"
local function Option(s)
    if #s > 160 or sub(s, -2) ~= "|r" then return nil end
    local a = find(s, GREY, 1, true)
    if not a or a < 2 then return nil end
    local set = sub(s, a + #GREY, -3)
    if not IsSet(set) then return nil end
    local lab = W.GearLabel and W.GearLabel(sub(s, 1, a - 1))
    return lab and (lab .. GREY .. set .. "|r") or false
end
table.insert(ROUTED, 1, Option)                     -- before the readers that take a grey tail as ours

local MID = "|r |cffb0b0b0("
local SET = "set: "
function W.SetPair(name, Label)
    if #name > 160 then return nil end
    local a = find(name, MID, 1, true)
    if not a then return nil end
    local note, colour = sub(name, a + #MID):match("^(.-)%)|r(|c%x%x%x%x%x%x%x%x)$")
    if not note or sub(note, 1, #SET) ~= SET then return nil end
    local set = sub(note, #SET + 1)
    local t = Template(SET .. "%s", "f")
    if not t or not IsSet(set) then return nil end
    local lab = Label(sub(name, 1, a - 1))
    if not lab then return nil end
    local ok, uk = pcall(string.format, t, set)
    return ok and (lab .. MID .. uk .. ")|r" .. colour) or nil
end

local headed = W.Headed
function W.Headed(s)
    if sub(s, 1, #BETTER) == BETTER then return true end
    return headed ~= nil and headed(s) or false
end
