-- UADD - Pawn: the scale name in Pawn's tooltip lines is ours, or the whole line goes English (lessons 6, 13, 15).
--
-- Pawn builds each tooltip line of a scale from our template (PawnLocal, Swap.lua) and its first slot: the scale's
-- colour, an optional spec icon, the scale's name, ":" and its values. That name is Pawn's own English when Pawn
-- made the scale (its spec names, "Class: Spec" plugin names) and the player's own text when the player made it.
--   * The slot's sort is "c" (tools/pawn_rules.py): a scale name this file reads. Which scale it is comes from
--     PawnCommon.Scales (by source, never by its words): a scale with a Provider is Pawn's, any other the player's.
--   * The player's name stays as typed (lesson 13). Pawn's name needs a game word from the sources (ClassicUA, then
--     UALL Forever, through UADD.UALL.Text; SENSE: the route's word is in another sense, the spec's word is UALL
--     Forever's, from the glossary); a "Class: Spec" name needs both. A name we cannot place, one that
--     two scales share, a word missing or "not now": the whole line in Pawn's English template, with its values.
--   * The values may hold Pawn's word for the unenchanted value (baked once by Pawn): ours in our line, English in
--     an English one; any other letters left there keep the line English.
-- It wraps the global PawnAddTooltipLine only while the module is on (lesson 37); a newer wrapper over ours is
-- left alone, and ours then passes every line as it is while the module is off. An error of ours gives the line in
-- Pawn's English template (lessons 19, 39 again). A line with no Cyrillic costs one find (lesson 12).

local _, ns = ...
local U = UADD
local W = {}
ns.Scales = W

local CYR = "[\208-\210]"
local MAX = 600                                   -- longer: not a line Pawn builds
local NO_WORD = { Subtlety = true, ["Beast Mastery"] = true,   -- a source's word in another sense (lesson 9)
                  Elemental = true, Discipline = true }
local SENSE = { Frost = "spec.frost" }            -- the route gives the spell «Іній»: the spec's word (glossary)
local words, nwords = {}, 0                       -- English -> ours, or false (a real miss); never "not now"
local patterns = {}                               -- template -> { Lua pattern, kinds }
local cpaths                                      -- the paths whose first slot is a scale name (sort "c")

-- ── Templates ─────────────────────────────────────────────────────────────────────────────────

local MAGIC = "[%^%$%(%)%%%.%[%]%*%+%-%?]"
local CAPTURE = { s = "(.-)", d = "(%-?%d+)", i = "(%-?%d+)", f = "(%-?[%d%.]+)", x = "(%x+)" }

-- A pattern that reads a text `t` made (anchored), and the sort of each capture ("s", "d", ...).
local function Pattern(t)
    local p = patterns[t]
    if p then return p[1], p[2] end
    local out, kinds, i = { "^" }, {}, 1
    while i <= #t do
        local a, b, conv = t:find("^%%[-+#0]*%d*%.?%d*([sdifx%%])", i)
        if a then
            if conv == "%" then out[#out + 1] = "%%" else
                out[#out + 1] = CAPTURE[conv]
                kinds[#kinds + 1] = conv
            end
            i = b + 1
        else
            local c = t:sub(i, i)
            out[#out + 1] = c:find(MAGIC) and "%" .. c or c
            i = i + 1
        end
    end
    out[#out + 1] = "$"
    p = { table.concat(out), kinds }
    patterns[t] = p
    return p[1], p[2]
end
W.Pattern = Pattern

local function Fill(t, vals, n)
    local ok, s = pcall(format, t, unpack(vals, 1, n))
    return ok and s or nil
end

-- The values of `text` made from template `t` (only when the template gives the same text back), and how many.
local function Read(t, text)
    local lit = t:match("^%%s(  [^%%]+)")                             -- the words right after the name: cheap test
    if lit and not text:find(lit, 1, true) then return nil end
    local pat, kinds = Pattern(t)
    local got = { text:match(pat) }
    if #got ~= #kinds or #kinds == 0 then return nil end
    for k, conv in ipairs(kinds) do
        if conv ~= "s" then
            got[k] = tonumber(got[k], conv == "x" and 16 or 10)
            if got[k] == nil then return nil end
        end
    end
    if Fill(t, got, #kinds) ~= text then return nil end
    return got, #kinds
end

-- ── Names ─────────────────────────────────────────────────────────────────────────────────────

-- Ours for one name Pawn made, from the sources; nil when there is none now.
local function Word(en)
    if type(en) ~= "string" or en == "" or NO_WORD[en] then return nil end
    if SENSE[en] then
        local G = U.Glossary
        local ok, w = pcall(G and G.Text, SENSE[en])
        return ok and type(w) == "string" and w:find(CYR) and not w:find("[%a|\n]") and w or nil
    end
    if en:find(CYR) and not en:find("%a") then return en end         -- a name already Ukrainian
    if en:find("[%[%(|\n]") or en:find("^%s") or en:find("%s$") then return nil end   -- lesson 25
    local hit = words[en]
    if hit ~= nil then return hit or nil end
    local R = UADD.UALL
    if not (R and type(R.Text) == "function") then return nil end
    local ok, uk, later = pcall(R.Text, en)
    if not ok or later then return nil end                            -- "not now": ask again next line
    local good = type(uk) == "string" and uk:find(CYR) and not uk:find("%a") and not uk:find("[|\n]") and uk or false
    if nwords >= 200 then wipe(words); nwords = 0 end
    words[en], nwords = good, nwords + 1
    return good or nil
end
W.Word = Word

local function Name(en)
    local w = Word(en)
    if w then return w end
    local a, b = en:match("^([^:]+): ([^:]+)$")                       -- a plugin's "Class: Spec"
    local wa, wb = a and Word(a), b and Word(b)
    return wa and wb and wa .. ": " .. wb or nil
end

-- The name Pawn shows for a scale (PawnAddValuesToTooltip), and whether Pawn made it.
local function Shown(key, sc, class)
    local name = sc.LocalizedName or key
    if not sc.Provider then return name, false end
    if sc.ClassID == class and sc.SpecID and type(PawnGetSpecializationInfoForClassID) == "function" then
        local ok, _, spec = pcall(PawnGetSpecializationInfoForClassID, class, sc.SpecID)
        if ok and type(spec) == "string" then name = spec end
    end
    return name, true
end

-- The scale whose name starts `body` ("<name>:" and nothing, or two spaces and its values): the name, the rest
-- after ":", and "player", "pawn", or "both" (two scales of each kind with that name); nil when none.
local function Scale(body)
    local common = rawget(_G, "PawnCommon")
    local scales = type(common) == "table" and common.Scales
    if type(scales) ~= "table" then return nil end
    local class = select(3, UnitClass("player"))
    local found, rest, kind
    for key, sc in pairs(scales) do
        if type(sc) == "table" then
            local name, pawn = Shown(key, sc, class)
            if type(name) == "string" and name ~= "" and body:sub(1, #name + 1) == name .. ":" then
                local r = body:sub(#name + 2)
                if r == "" or r:sub(1, 2) == "  " then
                    local k = pawn and "pawn" or "player"
                    if found and (found ~= name or kind ~= k) then return nil end   -- two scales: no knowing which
                    found, rest, kind = name, r, k
                end
            end
        end
    end
    return found, rest, kind
end

-- The values after the name, with Pawn's word for the unenchanted value in our words (toUk) or Pawn's; nil when
-- other letters stay there.
local function Rest(r, toUk)
    local en, uk = ns.Swap.English("BaseValueWord"), ns.AL.BaseValueWord
    if type(en) == "string" and type(uk) == "string" then
        r = r:gsub("(%(%-?[%d%.]+ )([^%)]*)(%))", function(a, w, c)
            if w == en or w == uk then return a .. (toUk and uk or en) .. c end
        end)
    end
    local probe = r:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if toUk and probe:find("%a") or not toUk and probe:find(CYR) then return nil end
    return r
end

-- The first slot as ours (Ukrainian), Pawn's English, or the same (nil, nil, true: the player's, kept).
local function Inner(inner)
    local col, body = inner:match("^(|c%x%x%x%x%x%x%x%x)(.*)$")
    if not col then col, body = "", inner end
    local icon, after = body:match("^(|T[^|]*|t )(.*)$")
    if icon then body = after else icon = "" end
    local name, r, kind = Scale(body)
    if not name then
        local nm, r2 = body:match("^([^:|]+):(.*)$")                  -- our word already in (a line fixed once)
        if nm and nm:find(CYR) and not nm:find("%a") and Rest(r2, true) then return inner, nil end
        return nil, nil
    end
    local en = col .. icon .. name .. ":" .. (Rest(r, false) or r)
    local uk = kind == "player" and name or kind == "pawn" and Name(name)
    local ur = uk and Rest(r, true)
    if ur then return col .. icon .. uk .. ":" .. ur, en, kind == "player" end
    return nil, en
end

-- A line of one of our "c" templates in PawnLocal now: ours with the name ours, else Pawn's English template with
-- the same values. plain (after an error of ours): no scale is looked at, the line goes English as it came.
local function Fix(text, plain)
    if type(text) ~= "string" or #text > MAX or not text:find(CYR) then return text end
    if not cpaths then
        cpaths = {}
        for path, sort in pairs(ns.SORT) do
            if type(sort) == "string" and sort:sub(1, 1) == "c" then cpaths[#cpaths + 1] = path end
        end
        table.sort(cpaths)
    end
    for _, path in ipairs(cpaths) do
        do
            local t, leaf = ns.Swap.Where(path)
            local cur, en = t and rawget(t, leaf), ns.Swap.English(path)
            if type(cur) == "string" and type(en) == "string" and cur ~= en then
                local vals, n = Read(cur, text)
                if vals then
                    if plain then return Fill(en, vals, n) or text end
                    local uk, eng = Inner(vals[1])
                    if uk then
                        vals[1] = uk
                        return Fill(cur, vals, n) or text
                    end
                    vals[1] = eng or vals[1]                          -- no scale has that name: as it is
                    return Fill(en, vals, n) or text
                end
            end
        end
    end
    -- A line of the scale alone (no template of ours): ours while our words are wanted, else Pawn's English
    -- (its word for the unenchanted value back).
    if plain then return text end
    local uk, eng = Inner(text)
    if uk and ns.WordsWanted() then return uk end
    return eng or text
end
W.Fix = Fix

-- ── The wrapper ───────────────────────────────────────────────────────────────────────────────

-- Each wrap of ours remembers the function right under it (lesson 37 again). A line already fixed by an outer
-- wrap of ours (one left under a later wrapper) passes the inner one as it is.
local under = setmetatable({}, { __mode = "k" })
local passing                                     -- the line an outer wrap of ours is handing down now

local function After(...)
    passing = nil
    return ...
end

local function Make()
    local mine
    mine = function(tip, text, ...)
        local fixed = text
        if text ~= passing and ns.On() and type(text) == "string" then
            local ok, out = pcall(Fix, text)
            if ok then fixed = out else
                U.ReportError(out); U.Fault("pawn", out)
                local ok2, eng = pcall(Fix, text, true)                   -- lesson 39 again: Pawn's English
                fixed = ok2 and eng or text
            end
        end
        passing = fixed
        return After(under[mine](tip, fixed, ...))
    end
    return mine
end

-- On: wrap again whenever ours is not on top; never save a wrap of ours as the function under it.
function W.Install()
    if not ns.On() then return end
    local cur = rawget(_G, "PawnAddTooltipLine")
    if type(cur) ~= "function" or under[cur] then return end
    local mine = Make()
    under[mine] = cur
    _G.PawnAddTooltipLine = mine
end

-- Off: exactly the function under each wrap of ours on top goes back; a later wrapper stays (ours under it then
-- passes every line while the module is off).
function W.Restore()
    local cur = rawget(_G, "PawnAddTooltipLine")
    while under[cur] do
        cur = under[cur]
        _G.PawnAddTooltipLine = cur
    end
end
W.Ours = function(fn) return under[fn] ~= nil end
