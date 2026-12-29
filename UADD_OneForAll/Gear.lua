-- UADD - OneForAll: its gear tooltip (UI/GearValue.lua, 6.5.0), lines its code glues around our words (lesson 31):
--   a value line  "|c<colour><label>:|r <arrow>+4.0%[ (overall 2.0%)]", "<arrow> -4.0%", "<arrow> (slot empty)",
--                 "<label>:|r About the same value as your worn item"
--   a set line    "    |cffb0b0b0(set bonus lost)|r <arrow> -1.5%" (or "(with set bonus)")
--   a note line   "      |cffb0b0b0(replaces <item>)|r", the two-hander notes ("(with <item> in the main hand, ...)"),
--                 its other grey notes whole
-- The label, by its source (lesson 13, 52): a weight profile or a Pawn scale the player named stays as typed; a spec
-- of its own set (GEAR_WEIGHTS) takes the sources' word (ClassicUA, then UALL Forever: UADD.UALL.Text; NO_WORD,
-- SENSE as in UADD_GearQuestForever/Specs.lua); "OneForAll" kept; anything else (a Pawn scale of its own, a word
-- no source has) keeps the whole line English. An item goes through the Item route (ClassicUA first); one unknown
-- keeps the whole line English. Ours, false (its form, a part unknown), or nil (not one of these lines).
-- Loaded after Readers.lua: Gear at the end of W.ROUTED, and its heads added to W.Headed (the cheap tooltip gate).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match
local W = ns.Words
local P = W.P
local ROUTED = W.ROUTED
local CYR = "[\208-\210]"

local NO_WORD = { Subtlety = true, ["Beast Mastery"] = true,  -- a source's word in another sense (lesson 9)
                  Elemental = true, Discipline = true }
local SENSE = { Frost = "spec.frost" }           -- the route gives the spell «Іній»: the spec's word (glossary)
local SAME = "About the same value as your worn item"
local SET, NOTE = "    |cffb0b0b0", "      |cffb0b0b0"
local REPL, BANK = "(replaces ", " from your bank"
local HANDS = { " in the main hand, against your two-hander)", " in the off hand, against your two-hander)" }
local words, nwords = {}, 0

local function Ours(en, sort)                      -- our template for en, while its slots hold what we think
    local k = "Code." .. U.Hash(en)
    local uk = ns.OFA[k]
    if type(uk) ~= "string" or ns.SORT[k] ~= sort then return nil end
    return uk
end

local function Gloss(id)
    local G = U.Glossary
    local ok, w = pcall(G and G.Text, id)
    return ok and type(w) == "string" and w:find(CYR) and not w:find("[%a|\n]") and w or nil
end

-- The sources' word for one spec name of its set; nil when there is none now (lesson 52, 55).
local function Word(en)
    if NO_WORD[en] then return nil end
    if SENSE[en] then return Gloss(SENSE[en]) end
    if find(en, "[%[%(|\n]") or find(en, "^%s") or find(en, "%s$") then return nil end   -- lesson 25
    local hit = words[en]
    if hit ~= nil then return hit or nil end
    local R = U.UALL
    P.asked = true                                 -- a game name: a miss now may be an answer later
    if not (R and type(R.Text) == "function") then return nil end
    local ok, uk, later = pcall(R.Text, en)
    if ok and later then P.late = true end         -- "not now": its label is asked again (Later.lua)
    if not ok or later then return nil end
    local good = type(uk) == "string" and find(uk, CYR) and not find(uk, "%a") and not find(uk, "[|\n]") and uk or false
    if nwords >= 200 then words, nwords = {}, 0 end
    words[en], nwords = good, nwords + 1
    return good or nil
end
W.SpecWord = Word                                  -- for Bis.lua: its BiS rows name the same specs

-- A name the player gave (lesson 13): one of its weight profiles, or a Pawn scale of the player's own.
local function Typed(name)
    local db = rawget(_G, "OneForAllCharDB")
    local list = type(db) == "table" and rawget(db, "gearProfiles")
    if type(list) == "table" then
        for i = 1, 100 do
            local p = rawget(list, i)
            if p == nil then break end
            if type(p) == "table" and rawget(p, "name") == name then return true end
        end
    end
    local pc = rawget(_G, "PawnCommon")
    local scales = type(pc) == "table" and rawget(pc, "Scales")
    if type(scales) ~= "table" then return false end
    local ok, loc = pcall(UnitClass, "player")
    for _, k in ipairs({ name, ok and type(loc) == "string" and (loc .. ": " .. name) or name }) do
        local e = rawget(scales, k)
        if type(e) == "table" and rawget(e, "Provider") == nil then return true end
    end
    return false
end
W.GearTyped = Typed                                -- for Sets.lua: such a name on its Gear Sets page stays as typed

local function Spec(name)                        -- a spec name of its own set (Data/GearWeights.lua)
    local F = rawget(_G, "OneForAll")
    local all = type(F) == "table" and rawget(F, "GEAR_WEIGHTS")
    if type(all) ~= "table" then return false end
    for _, c in pairs(all) do
        local specs = type(c) == "table" and rawget(c, "specs")
        if type(specs) == "table" then
            for i = 1, 8 do
                local sp = rawget(specs, i)
                if type(sp) ~= "table" then break end
                if rawget(sp, "name") == name then return true end
            end
        end
    end
    return false
end

local function Label(name)
    if name == "" or #name > 60 or find(name, "[|\n]") then return nil end
    if Typed(name) then return name end
    if name == "OneForAll" then return name end
    if Spec(name) then return Word(name) end
    -- its own names: no profile made yet; no talents spent (GearValue.lua: spec nil, 240+ tooltips in one evening)
    if name == "Custom weights" or name == "Leveling" then return P.Exact(name) end
    return nil
end
W.GearLabel = Label                                -- for Sets.lua: the Gear Planner's set choice names the same specs

local function Arrow(b)                           -- "|A...|a" or "|T...|t" at its start: its end, or nil
    local two = sub(b, 1, 2)
    local e = (two == "|A" and find(b, "|a", 3, true)) or (two == "|T" and find(b, "|t", 3, true)) or nil
    return e and e + 1 or nil
end

-- The part after a label: an arrow and a percent (its "(overall ...)" ours), an arrow and a note of ours, or the
-- same-value text. Ours, false (its form, the note unknown), or nil (not its form).
local function Value(b)
    if b == SAME then return P.Exact(b) or false end
    local e = Arrow(b)
    if not e then return nil end
    local arrow, rest = sub(b, 1, e), sub(b, e + 1)
    local num, more = match(rest, "^(%+[%d%.,]+%%)(.*)$")
    if not num then num, more = match(rest, "^( %-[%d%.,]+%%)(.*)$") end
    if num then
        if more == "" then return arrow .. num end
        if sub(more, 1, 1) ~= " " or #more > 40 then return false end
        local uk = W.Atom(sub(more, 2))
        return uk and (arrow .. num .. " " .. uk) or false
    end
    if sub(rest, 1, 1) ~= " " or #rest > 60 then return nil end
    local uk = P.Exact(sub(rest, 2))
    return uk and (arrow .. " " .. uk) or false
end

local function Head(s)
    if #s > 200 or not find(s, "^|c%x%x%x%x%x%x%x%x") then return nil end
    local e = find(s, ":|r ", 11, true)
    if not e or e > 140 then return nil end          -- 6.11: a gear set's grey note may follow the label
    local v = Value(sub(s, e + 4))
    if v == nil then return nil end
    local name = sub(s, 11, e - 1)
    local lab = v and (Label(name) or (W.SetPair and W.SetPair(name, Label)))   -- Sets.lua
    if not lab then return false end
    return sub(s, 1, 10) .. lab .. ":|r " .. v
end

local function Bonus(s)
    if sub(s, 1, #SET) ~= SET or #s > 160 then return nil end
    local e = find(s, ")|r ", #SET + 1, true)
    if not e then return nil end
    local word = P.Exact(sub(s, #SET + 1, e))
    local v = Value(sub(s, e + 4))
    if v == nil then return nil end
    return word and v and (SET .. word .. "|r " .. v) or false
end

local function Item(p)                             -- an item, maybe "<item> from your bank": ours or nil
    if p == "" or #p > 90 then return nil end
    local bank
    if sub(p, -#BANK) == BANK then
        p, bank = sub(p, 1, -#BANK - 1), Ours("%s from your bank", "n")
        if not bank then return nil end
    end
    if p == "" or find(p, "[|%[%(%)\n]") or find(p, "^%s") or find(p, "%s$") or find(p, "^item:") then return nil end
    P.asked = true                                 -- a game name, as in Zone
    local uk = P.Item(p)
    if type(uk) ~= "string" or uk == p or not find(uk, CYR) then return nil end
    return uk, bank
end

local function Filled(t, p)                        -- a template of ours with its one item slot
    if not t then return nil end
    local uk, bank = Item(p)
    if not uk then return nil end
    if bank then
        local ok, b = pcall(string.format, bank, uk)
        if not ok then return nil end
        uk = b
    end
    local ok, out = pcall(string.format, t, uk)
    return ok and out or nil
end

local function Note(s)
    if sub(s, 1, #NOTE) ~= NOTE or sub(s, -3) ~= ")|r" or #s > 200 then return nil end
    local inner = sub(s, #NOTE + 1, -3)
    if sub(inner, 1, 1) ~= "(" or find(inner, "|", 1, true) then return nil end
    local uk = P.Exact(inner)
    if not uk and sub(inner, 1, #REPL) == REPL then
        uk = Filled(Ours("(replaces %s)", "n"), sub(inner, #REPL + 1, -2))
    elseif not uk and sub(inner, 1, 6) == "(with " then
        for i = 1, #HANDS do
            local tail = HANDS[i]
            if sub(inner, -#tail) == tail then
                uk = Filled(Ours("(with %s" .. tail, "n"), sub(inner, 7, -#tail - 1))
                break
            end
        end
    end
    return uk and (NOTE .. uk .. "|r") or false
end

local function Gear(s)
    local c = sub(s, 1, 2)
    if c == "|c" then return Head(s) end
    if c == "  " then return Note(s) or Bonus(s) end
    return nil
end
ROUTED[#ROUTED + 1] = Gear

-- Cheap (lesson 12): its first bytes, then one plain find in its first 80 bytes.
local function Gated(s)
    local c = sub(s, 1, 2)
    if c == "  " then return sub(s, 1, #NOTE) == NOTE or sub(s, 1, #SET) == SET end
    if c ~= "|c" then return false end
    local e = find(sub(s, 1, 144), ":|r ", 11, true)
    if not e then return false end
    local n = sub(s, e + 4, e + 5)
    return n == "|A" or n == "|T" or sub(s, e + 4) == SAME
end
local headed = W.Headed
function W.Headed(s) return (headed ~= nil and headed(s)) or Gated(s) end
