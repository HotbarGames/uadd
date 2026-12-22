-- UADD - Mastercraft: shapes Mastercraft glues together in code (no key of their own). Words.lua hands in its
-- helpers (ns.Glue(H)) and gets back Code, Late and Owner. Each part is ours or a game name (UALL Forever,
-- ClassicUA first); a part with no Ukrainian leaves the whole line English (no half lines).
-- H: One, Name, Joined, HasLatin, Translate(s), Upper(s), Ours(s).

local _, ns = ...

function ns.Glue(H)
    local One, Name, Joined, HasLatin, Translate = H.One, H.Name, H.Joined, H.HasLatin, H.Translate
    local SPEC = { Armorsmith = true, Weaponsmith = true }   -- the two specialization cards: spell names
    local CAPS = { ["MERCHANT'S FAVOR"] = ns.Rows.FAVOR }   -- a heading in its code (the apostrophe)
    local KEYC = "|cff3dc773"                                -- the colour our "N of M recipes" key is bound to

    -- the first letter of a Cyrillic word in small letters ("Рівень" -> "рівень")
    local function Lower1(t)
        t = t:gsub("^\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
        return (t:gsub("^\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end))
    end

    -- the last " (" in a line, by plain find (no pattern with lazy runs)
    local function LastParen(s)
        local p, from = nil, 0
        while true do
            local a = s:find(" (", from + 1, true)
            if not a then return p end
            p, from = a, a
        end
    end

    local Row, Owner = ns.Rows.New({ One = One, Name = Name, HasLatin = HasLatin, Translate = Translate, Lower1 = Lower1 })

    -- a number in another colour than the key's ("|cff......58|r of 104 ..."): the key's colour, then the line's back
    local function Lead(s)
        local c, num, rest = s:match("^(|c%x%x%x%x%x%x%x%x)([%d%.,]+)|r(.+)$")
        if not c or c == KEYC then return nil end
        local t = Translate(KEYC .. num .. "|r" .. rest)
        if not t then return nil end
        local back = t:gsub(KEYC:gsub("%p", "%%%0"), (c:gsub("%%", "%%%%")))
        return back
    end

    -- "<text> (<duration> ago)": the text and the duration each alone
    local function Ago(s)
        if s:sub(-5) ~= " ago)" then return nil end
        local p = LastParen(s)
        if not p or p < 2 then return nil end
        -- the duration alone ("21h 24m" -> "21 год 24 хв"), then our "тому": never English units left
        local h, d = Translate(s:sub(1, p - 1)), Translate(s:sub(p + 2, -6))
        if not (h and d) or HasLatin(d) then return nil end
        return h .. " (" .. d .. " тому)"
    end

    -- "<text> about <money>": the text, our "приблизно", the value as it is (a proposal word, not in the glossary)
    local function About(s)
        local a = s:find(" about ", 1, true)
        if not a or a < 2 then return nil end
        local tail = s:sub(a + 7)
        if tail == "" or HasLatin(tail) then return nil end
        local h = Translate(s:sub(1, a - 1))
        return h and (h .. " приблизно " .. tail)
    end

    -- "<npc> (level 37, <zone>): 71%": the npc, the zone and "level" from UALL Forever / our words
    local function Level(s)
        local a = s:find(" (level ", 1, true)
        if not a or a < 2 then return nil end
        local n, zone, tail = s:sub(a + 8):match("^(%d+), ([^%)]+)%)(.*)$")
        if not n or HasLatin(tail) then return nil end
        local npc, z = One(s:sub(1, a - 1), { "Npc" }), One(zone, { "Zone" })
        local lv = Translate("Level " .. n)
        if not (npc and z and lv) then return nil end
        return npc .. " (" .. Lower1(lv) .. ", " .. z .. ")" .. tail
    end

    -- "<item> x4 (<profession>)"
    local function Suffix(s)
        local p = LastParen(s)
        if not p or p < 2 or s:sub(-1) ~= ")" then return nil end
        local prof = s:sub(p + 2, -2)
        if prof:find("[^%a ]") or prof:find("^level") then return nil end
        local head = Name(s:sub(1, p - 1), { "Item" }, true)
        local pu = Translate(prof)
        if not (head and pu and head ~= s:sub(1, p - 1)) then return nil end
        return head .. " (" .. pu .. ")"
    end

    -- "13 in bags, 5 in bank": counts joined with a comma, each alone
    local function Counts(s)
        if not s:find("^%d") or not s:find(", ", 1, true) then return nil end
        local out = Joined(s, ", ", ", ")
        -- after a comma our word goes on in small letters («у банку»)
        return out and (out:gsub(", \208([\144-\175])", function(c)
            local b = c:byte()
            return b < 160 and (", \208" .. string.char(b + 32)) or (", \209" .. string.char(b - 32))
        end))
    end

    -- "<text> / <text>" (2.3.2: its guide modes on one tooltip line): each part alone, by plain find; every part
    -- a whole text of ours (or no Latin), else the whole line English. A bare name is never asked: players may be
    -- named as NPCs (lesson 13). At most 8 parts, 400 bytes.
    local function Slash(s)
        if #s > 400 or not s:find(" / ", 1, true) then return nil end
        local out, from, any = {}, 1, false
        while true do
            local a = s:find(" / ", from, true)
            local part = s:sub(from, (a or 0) - 1)
            if #out >= 8 or part == "" then return nil end
            local t = H.Ours(part)
            if t then any = true elseif HasLatin(part) then return nil end
            out[#out + 1] = t or part
            if not a then break end
            from = a + 3
        end
        return any and #out > 1 and table.concat(out, " / ") or nil
    end

    -- "<text>   |cXXXXXXXX<text>|r" (2.3.2: a guide tip, three spaces, then this session's pace in grey): both ours
    local function Gap(s)
        if #s > 400 then return nil end
        local a = s:find("   |c", 1, true)
        if not a or a < 2 or s:find("   ", a + 3, true) then return nil end
        local c, inner = s:sub(a + 3):match("^(|c%x%x%x%x%x%x%x%x)(.+)|r$")
        if not c or inner:find("|", 1, true) then return nil end
        local h, t = Translate(s:sub(1, a - 1)), Translate(inner)
        if not (h and t) then return nil end
        return h .. "   " .. c .. t .. "|r"
    end

    -- the mini guide's numbered step (2.3.3 MiniGuide.lua: "1. " or "2. " before a text of ours): the number kept,
    -- the text ours whole; a bare game name after it is no step of ours (players are named as NPCs, lesson 13)
    local NAMES = { "Zone", "Npc", "Item", "Spell" }
    local function Step(s)
        local head, rest = s:match("^(%d%d?%. )(%S.*)$")
        if not head or #rest > 300 or rest:find("^%d") or One(rest, NAMES) then return nil end   -- one level
        local t = Translate(rest)
        return t and head .. t or nil
    end

    -- a value, then a whole text of ours in brackets: the recipe card's cost, "<money> (<you paid>)" (owner's shot,
    -- 2026-12-16). The value has no English; the brackets are ours as they are, else the whole line stays English.
    local function Paid(s)
        local p = LastParen(s)
        if not p or p < 2 or #s > 300 or s:sub(-1) ~= ")" then return nil end
        local head = s:sub(1, p - 1)
        if HasLatin(head) then return nil end
        local t = H.Ours(s:sub(p + 1))
        return t and (head .. " " .. t) or nil
    end

    local function Code(s)
        if SPEC[s] then return One(s, { "Spell" }) end
        return Lead(s) or Ago(s) or About(s) or Level(s) or Suffix(s) or Counts(s) or Row(s) or Slash(s) or Gap(s)
            or Step(s) or Paid(s)
    end

    -- "<X> to <Y>, <X> to <Y>": the transmutes' names, each as the spell "Transmute: <X> to <Y>"
    local function Transmutes(s)
        local out = {}
        for part in (s .. ", "):gmatch("(.-), ") do
            local t = part:find(" to ", 1, true) and One("Transmute: " .. part, { "Spell" })
            t = t and t:match(":%s*(.+)$")
            if not t then return nil end
            out[#out + 1] = t
        end
        return #out > 0 and table.concat(out, ", ") or nil
    end

    -- one part of a chip or row joined with two spaces ("Drop: <npc>" is a row of Rows.lua)
    local function Part(p)
        if not HasLatin(p) then return p end
        return Translate(p) or (#p < 200 and Transmutes(p)) or nil
    end

    local function Chip(s)
        if #s > 400 or s:find("   ", 1, true) or s:find("\n", 1, true) or not s:find("  ", 1, true) then return nil end
        local out = {}
        for part in (s .. "  "):gmatch("(.-)  ") do
            local t = part
            if part ~= "" then t = Part(part) end
            if not t then return nil end
            out[#out + 1] = t
        end
        return #out > 1 and table.concat(out, "  ") or nil
    end

    -- a heading Mastercraft writes in capitals ("NOW"): the word in small letters, then Ukrainian capitals
    local function Caps(s)
        if CAPS[s] then return H.Upper(CAPS[s]) end
        if #s > 40 or not s:find("^%u%u[%u ]*$") then return nil end
        local t = Translate(s:sub(1, 1) .. s:sub(2):lower())
        return t and H.Upper(t)
    end

    local function Late(s)
        return Caps(s) or Chip(s)
    end

    -- its line on a player's tooltip (lesson 56): its name, then up to 3 "<profession> <skill>", joined with its dot.
    -- Each profession the glossary's word (UALL Forever's, lesson 17), its skill kept; its name kept as it is (an
    -- addon's name); ours joins with « — » (lesson 51). A part that is no profession of the glossary: whole English.
    local DOT = " \194\183 "
    local HEAD, Prof = "Mastercraft" .. DOT, ns.Where.Prof       -- the glossary's profession words (Where.lua)
    local function NetTip(s)
        if #s > 160 or s:sub(1, #HEAD) ~= HEAD then return nil end
        local out, rest = { "Mastercraft" }, s:sub(#HEAD + 1)
        while rest ~= "" and #out < 5 do
            local a = rest:find(DOT, 1, true)
            if a and a + #DOT > #rest then return nil end
            local name, skill = (a and rest:sub(1, a - 1) or rest):match("^(%a[%a ]*%a) (%d+)$")
            local uk = name and Prof(name)
            if not uk then return nil end
            out[#out + 1] = uk .. " " .. skill
            rest = a and rest:sub(a + #DOT) or ""
        end
        return rest == "" and #out > 1 and table.concat(out, " — ") or nil
    end

    -- a recipe line built in code (2.3.3: Tooltip.lua's unknown recipes and its recipe item's row, the Codex):
    -- "<recipe> |cff8a93a6(<profession>[ <skill>])|r", maybe "  |cff5c6373<where>|r" after it. The recipe a game
    -- name (UALL Forever's item or spell, lesson 9), the profession the glossary's word (lesson 17), the skill
    -- kept, the where a text of ours; all or none (lesson 6), an answer with Latin left is none (lesson 68).
    -- No skill: the name needs a space and no ", " (the crafters' row holds players' names, lesson 13).
    local GREY, WHERE, SPELLS = " |cff8a93a6(", "  |cff5c6373", { "Item", "Spell" }
    local function Recipe(s)
        if #s > 300 then return nil end
        local a = s:find(GREY, 1, true)
        local b = a and a > 1 and s:find(")|r", a + #GREY, true)
        if not b then return nil end
        local name, inner, rest = s:sub(1, a - 1), s:sub(a + #GREY, b - 1), s:sub(b + 3)
        local prof, skill = inner:match("^(%a[%a ]*%a) (%d+)$")
        local uk = Prof(prof or inner)
        if not uk then return nil end
        if not skill and (not name:find(" ", 1, true) or name:find(", ", 1, true)) then return nil end
        local tail = ""
        if rest ~= "" then
            if #rest <= #WHERE + 2 or rest:sub(1, #WHERE) ~= WHERE or rest:sub(-2) ~= "|r"
                or rest:find(GREY, 1, true) then return nil end                    -- one level, no recipe inside
            local t = Translate(rest:sub(#WHERE + 1, -3))
            if not t or HasLatin(t) then return nil end
            tail = WHERE .. t .. "|r"
        end
        local rn = Name(name, SPELLS, true)
        if not rn or HasLatin(rn) then return nil end
        return rn .. GREY .. uk .. (skill and " " .. skill or "") .. ")|r" .. tail
    end

    -- a character's name in its class colour, two spaces, then a short tag of ours in capitals and a colour of its
    -- own (2.4.7 Cooldowns: the card of the character you play). The name is kept as it is (lesson 13; one name, no
    -- word in small letters), the tag must be a whole text of ours, else the whole line stays English (lesson 31).
    local function Tag(s)
        if #s > 200 then return nil end
        local c, who, tc, tag = s:match("^(|c%x%x%x%x%x%x%x%x)([^|]+)|r  (|c%x%x%x%x%x%x%x%x)(%u+)|r$")
        if not c or #tag > 12 or who:find("  ", 1, true) or who:find("%f[%a]%l%a") then return nil end
        local t = H.Ours(tag)
        if t and not HasLatin(t) then return c .. who .. "|r  " .. tc .. t .. "|r" end
    end

    return Code, Late, function(s) return NetTip(s) or Recipe(s) or Owner(s) or Tag(s) end
end
