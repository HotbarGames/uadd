-- UADD - Road to Sixty: the lines of its Stats screen's Life page that no whole text of ours reads (Screen.lua asks
-- L.Read after Words.lua), and the lines whose plural is an English "s" glued in a slot (Words.lua asks L.Plural).
--   * The Life page is known by where the text is, never by what it says (lesson 13): the font string's parent (the
--     page's body) has as its parent the pane whose title shows the page's name (its hash, Code.7c888885) or our
--     word for it. A body proven once is kept (weak keys); one proven not is asked again only 5 s later (weak keys).
--   * On that body only: a profession on a left text (the glossary's prof.* word, lesson 17: UALL Forever's), its
--     gain after it kept as it is (a colour and a number); a standing on a right text (the glossary's rep.* word,
--     ClassicUA's), in its colour, maybe after the gain mark. A name no glossary entry has: the English stays.
--   * Plural-s templates (the code puts "" or "s" after a word): the number becomes %d, the "s" (or nothing) %s; the
--     template's hash picks our Ukrainian here (rts_rules2.STAY keeps them out of data/), its plural mark picked by
--     the number (U.Plural). Also a number first in a colour (|cffRRGGBB then digits and commas): the template with
--     its %s, only when data/ sorts that slot v. Any other shape: nil, the English stays.
-- No English of Road to Sixty is kept here: only hashes and our Ukrainian. Plain finds only (lesson 22).

local _, ns = ...
local U = UADD
local find, sub, byte, lower = string.find, string.sub, string.byte, string.lower

local L = {}
ns.Life = L

local TITLE = "Code.7c888885"                    -- the Life page's title
local GAIN, MARK = " |cff40e060+", "|cff40e060+|r "   -- a profession's gain; a standing reached in the window
local MAXLEN = 80

-- Plural-s templates (Code.<hash of the English template>) -> our Ukrainian, %d the number.
local PLURALS = {
    ["Code.e05483e2"] = "|cff999999%d {група|групи|груп}|r",       -- Life: groups with a player
    ["Code.525d2448"] = "Гравців убито: %d",                       -- Life: world PvP kills
    ["Code.4733fd91"] = "%d {поле бою|поля бою|полів бою}",        -- Stats: a tile's battlegrounds
}
L.PLURALS = PLURALS

local proven = setmetatable({}, { __mode = "k" })
local refused = setmetatable({}, { __mode = "k" })      -- a body proven not the Life page: when (asked again 5 s on)
local AGAIN = 5

local function Key(s) return "Code." .. U.Hash(s) end
local function Now() return type(GetTime) == "function" and GetTime() or 0 end

local function Text(r)
    if type(r) ~= "table" or type(r.GetObjectType) ~= "function" or type(r.GetText) ~= "function" then return nil end
    local okK, kind = pcall(r.GetObjectType, r)
    if not okK or kind ~= "FontString" then return nil end
    local okT, t = pcall(r.GetText, r)
    return okT and type(t) == "string" and t or nil
end

-- The Life page's body holding fs, or nil.
local function Body(fs)
    if type(fs) ~= "table" or type(fs.GetParent) ~= "function" then return nil end
    local okP, body = pcall(fs.GetParent, fs)
    if not okP or type(body) ~= "table" then return nil end
    if proven[body] then return body end
    local seen = refused[body]
    if seen and Now() - seen < AGAIN then return nil end
    if type(body.GetParent) ~= "function" then return nil end
    local okB, box = pcall(body.GetParent, body)
    if not okB or type(box) ~= "table" then return nil end
    local ours = ns.RTS and ns.RTS[TITLE]
    for _, r in ipairs(U.Regions(box)) do
        local t = Text(r)
        if t and #t <= 24 and (t == ours or Key(t) == TITLE) then
            proven[body] = true
            refused[body] = nil
            return body
        end
    end
    refused[body] = Now()
    return nil
end

local function Justify(fs)
    if type(fs) ~= "table" or type(fs.GetJustifyH) ~= "function" then return nil end
    local ok, j = pcall(fs.GetJustifyH, fs)
    return ok and j or nil
end

-- A glossary word by its id, only when the entry's English is exactly the name shown.
local function Word(prefix, name)
    if #name > 40 or not find(name, "^%a[%a ]*%a$") then return nil end
    local G = U.Glossary
    local e = G and type(G.entries) == "table" and G.entries[prefix .. lower(name):gsub(" ", "_")]
    if type(e) ~= "table" or type(e.uk) ~= "string" or type(e.en) ~= "table" then return nil end
    for _, en in ipairs(e.en) do
        if en == name then return e.uk end
    end
    return nil
end

-- A left text: a profession, maybe with its gain after it.
local function Profession(s)
    local name, tail = s, ""
    local a = find(s, GAIN, 1, true)
    if a then
        name, tail = sub(s, 1, a - 1), sub(s, a)
        if not find(tail, "^ |cff40e060%+%d+|r$") then return nil end
    end
    local uk = Word("prof.", name)
    return uk and (uk .. tail) or nil
end

-- A right text: a standing in its colour, maybe after the gain mark.
local function Standing(s)
    local head = ""
    if sub(s, 1, #MARK) == MARK then head, s = MARK, sub(s, #MARK + 1) end
    if not find(s, "^|c[fF][fF]%x%x%x%x%x%x") or sub(s, -2) ~= "|r" then return nil end
    local uk = Word("rep.", sub(s, 11, -3))
    return uk and (head .. sub(s, 1, 10) .. uk .. "|r") or nil
end

-- Our Ukrainian for a text on the Life page's body that Words.lua does not read, or nil.
function L.Read(en, fs)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, "[\208-\210]") then return nil end
    local j = Justify(fs)                                    -- the cheap test first (lesson 12), then the body
    if (j ~= "LEFT" and j ~= "RIGHT") or not Body(fs) then return nil end
    if j == "LEFT" then return Profession(s) end
    return Standing(s)
end

-- A plural-s line: our Ukrainian by its template's hash, or nil.
function L.Plural(s)
    if type(s) ~= "string" or #s > MAXLEN then return nil end
    local pre, inner, post = "", s, ""
    if find(s, "^|c%x%x%x%x%x%x%x%x") then pre, inner = sub(s, 1, 10), sub(s, 11) end
    if sub(inner, -2) == "|r" then post, inner = "|r", sub(inner, 1, -3) end
    -- a number with commas first in a colour (its %s, sort v): the colour's digits hide it from the template reader
    local va, vb = find(inner, "^%d[%d,]*")
    if va and pre ~= "" and not find(inner, "^[%.%d]", vb + 1) then
        local k = Key(pre .. "%s" .. sub(inner, vb + 1) .. post)
        local uk = ns.SORT[k] == "v" and ns.RTS[k]
        if type(uk) == "string" then
            local ok, out = pcall(string.format, uk, sub(inner, va, vb))
            if ok then return U.Plural(out, true) end
        end
    end
    local a, b = find(inner, "%d+")
    if not a or (a > 1 and find(sub(inner, a - 1, a - 1), "[%w%.,]")) or find(inner, "^[%.,]%d", b + 1) then
        return nil
    end
    local n = sub(inner, a, b)
    local wa, we = find(inner, "^ %a+", b + 1)
    if not wa then return nil end
    local word = sub(inner, wa, we)
    if n ~= "1" then
        if byte(word, -1) ~= 115 then return nil end   -- "s"
        word = sub(word, 1, -2)
    end
    local uk = PLURALS[Key(pre .. sub(inner, 1, a - 1) .. "%d" .. word .. "%s" .. sub(inner, we + 1) .. post)]
    if not uk then return nil end
    local ok, out = pcall(string.format, uk, tonumber(n))
    if not ok then return nil end
    return U.Plural(out, true)
end
