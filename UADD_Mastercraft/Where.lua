-- UADD - Mastercraft: two rows of its item tooltip built in code (Mastercraft 2.3.9 Tooltip.lua): a source row
-- "<who> - <zone>, <money>" (OwnSourceRows, SourceRows; Places.lua writes its kind, Vendor or Trainer, for an NPC
-- with no name) and the professions that use an item, joined with ", " (PARTS.profs). Rows.lua calls the readers;
-- Glue.lua takes the profession words from here. Every part ours, a game name (ClassicUA first) or money as it
-- is; one part with no Ukrainian leaves the whole row English (lessons 6, 31). Plain finds only (lesson 22).

local _, ns = ...
local W = {}
ns.Where = W

-- the glossary's profession words (UALL Forever's, lesson 17), by Mastercraft's English name
local PROFS = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
    "jewelcrafting", "inscription", "mining", "herbalism", "skinning", "cooking", "first_aid", "fishing" }
local byName
function W.Prof(name)
    if not byName then
        byName = {}
        local G = UADD.Glossary
        for _, id in ipairs(PROFS) do
            local e = type(G) == "table" and type(G.entries) == "table" and G.entries["prof." .. id]
            local en, uk = type(e) == "table" and e.en, type(e) == "table" and e.uk
            if type(en) == "string" then en = { en } end   -- G.Add keeps en as a list
            if type(en) == "table" and type(uk) == "string" and uk:find("[\208-\210]") then
                for _, w in ipairs(en) do if type(w) == "string" then byName[w] = uk end end
            end
        end
    end
    return byName[name]
end

-- an NPC with no name in its data: Places.lua NpcPlace writes the kind instead (our word for it, never a name)
local KIND = { Vendor = true, Trainer = true }
local MARK = "^|T[^|]*|t ?"                 -- its eye mark before a source one player's game showed (SoloMark)

local function Last(s, mark)
    local p, from = nil, 1
    while true do
        local a = s:find(mark, from, true)
        if not a then return p end
        p, from = a, a + 1
    end
end

-- money as the addon writes it: its data's "20g" / "1g 50s", or GetMoneyString's numbers with coin icons
local function Money(v)
    local bare, any = v:gsub("|T[^|]*|t", ""), false
    for w in bare:gmatch("%S+") do
        if not w:find("^%d[%d,%.]*[gsc]?$") then return false end
        any = true
    end
    return any
end

-- Tooltip.lua's cheap gate (through R.Could): the first part a profession, or a source row's shape
function W.Could(s)
    if #s > 200 then return false end
    local a = s:find(", ", 2, true)
    if a and W.Prof(s:sub(1, a - 1)) then return true end
    local d = s:find(" - ", 2, true)
    if not d then return false end
    return KIND[(s:sub(1, d - 1):gsub(MARK, ""))] ~= nil or s:find(", %d", d) ~= nil
end

-- H: Translate(s), HasLatin(s), Zone(z), Npc(v) (Rows.lua)
function W.New(H)
    local Translate, HasLatin, Zone, Npc = H.Translate, H.HasLatin, H.Zone, H.Npc

    -- "<profession>, <profession>, ...": each the glossary's word, else nil (at most 14, a short line)
    local function Profs(s)
        if #s > 200 or not s:find(", ", 2, true) then return nil end
        local out = {}
        for part in (s .. ", "):gmatch("(.-), ") do
            local uk = #out < 14 and W.Prof(part)
            if not uk then return nil end
            out[#out + 1] = uk
        end
        return table.concat(out, ", ")
    end

    -- "[mark]<who> - <zone>[, <money>][ - <our words>]": who our word for its kind, or an NPC (only with money:
    -- a bare "<name> - <place>" may be anyone's); the zone through the Zone route; the money kept as it is
    local function Source(s)
        if #s > 200 then return nil end
        local mark = s:match(MARK) or ""
        local body = s:sub(#mark + 1)
        local d = body:find(" - ", 2, true)
        if not d then return nil end
        local who, rest, tail = body:sub(1, d - 1), body:sub(d + 3), ""
        local t = Last(rest, " - ")
        if t then                                       -- its note on a source one player saw: our words, whole
            local u = Translate(rest:sub(t + 3))
            if not u or HasLatin(u) then return nil end
            rest, tail = rest:sub(1, t - 1), " - " .. u
        end
        local c, price = Last(rest, ", "), ""
        if c then
            if not Money(rest:sub(c + 2)) then return nil end
            rest, price = rest:sub(1, c - 1), rest:sub(c)
        end
        local head
        if KIND[who] then
            head = Translate(who)
            if head and HasLatin(head) then head = nil end
        elseif c then
            head = Npc(who)
        end
        local zone = head and rest ~= "" and Zone(rest)
        return zone and (mark .. head .. " - " .. zone .. price .. tail) or nil
    end

    return function(s) return Source(s) or Profs(s) end
end
