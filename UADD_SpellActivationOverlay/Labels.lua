-- UADD - SpellActivationOverlay 3.1.5: the class option labels of its settings page (lessons 6, 7, 31).
-- Each class option is a CheckButton on its page whose label the addon glues in code, once per draw:
--   alert: " " icon name [" (" part ")"]...
--   glow:  " " [icon name [" (" part ")"] " +"] " " icon name [" (" part ")"]...
-- where icon is "|T<file>:0|t " and name a spell name (a game name). A part is one of its words (Words.lua, ours by
-- hash), a game global it formats itself (stacks, a health threshold, a role), a spell or item name, or a few of
-- those joined by ", ". The reader swaps the whole label only when every name and every part has Ukrainian:
--   * a spell or item name only through UADD.UALL routes (ClassicUA first, then UALL Forever; lessons 9, 20, 25, 40);
--   * its words from our data; a game global's part from the glossary, only while that global is English and says
--     the glossary's meaning (lesson 55); a part the game already shows in Cyrillic stays as it is.
-- One unknown part, a name no source has, or a "not now" from a route: the whole label stays English (no half lines).
-- No English of SpellActivationOverlay is stored here; nothing is written into its tables or the game's globals.

local _, ns = ...
local U = UADD
local find, sub, format, gsub = string.find, string.sub, string.format, string.gsub

local L = {}
ns.Labels = L

local CYR = "[\208-\210]"
local MAXLEN, MAXCHUNKS, MAXPARTS = 300, 2, 6
local NA, NB = 918273, 817263                   -- stand-in numbers to read a global's layout

local waited = false

-- ── Game names: only through UADD.UALL (lesson 20) ───────────────────────────────────────────

local function Route(kind, en)
    local R = U.UALL and U.UALL[kind]
    if type(R) ~= "function" or type(en) ~= "string" or en == "" or #en > 80 then return nil end
    -- never ask text with [ ( | a line break or spaces at its edges (lesson 25)
    if find(en, "[%[%(|\n]") or find(en, "^%s") or find(en, "%s$") then return nil end
    local ok, ua, wait = pcall(R, en)
    if not ok then return nil end
    if type(ua) == "string" and ua ~= "" and ua ~= en and find(ua, CYR) then return ua end
    if wait then waited = true end
    return nil
end

-- ── Game globals it formats into a part ──────────────────────────────────────────────────────

local function Global(name)
    local v = rawget(_G, name)
    return type(v) == "string" and v ~= "" and v or nil
end
-- The global says the glossary's meaning: its English holds one of the entry's English words, and no Cyrillic.
local function Sense(en, id)
    local G = U.Glossary
    local e = type(en) == "string" and not find(en, CYR) and G and type(G.entries) == "table" and G.entries[id]
    if type(e) ~= "table" or type(e.en) ~= "table" then return false end
    for _, x in ipairs(e.en) do
        if type(x) == "string" and x ~= "" and find(en, x, 1, true) then return true end
    end
    return false
end
local function Esc(s) return (gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end
-- An anchored pattern of a formatted English text, each stand-in number made a capture of digits.
local function Pat(en)
    local p = Esc(en)
    p = gsub(p, tostring(NA), "(%%d+)")
    p = gsub(p, tostring(NB), "(%%d+)")
    return "^" .. p .. "$"
end

local function StacksUA(n) return U.Plural(n .. " {стак|стаки|стаків}", true) end

-- Built from the globals as the game has them now; built again when one of them changes.
local shapes, shapeSig
local function Shapes()
    local st, cal, hp, healer = Global("STACKS"), Global("CALENDAR_TOOLTIP_DATE_RANGE"), Global("HEALTH_COST_PCT"),
        Global("HEALER")
    local trinket = Global("INVTYPE_TRINKET")
    local sig = tostring(st) .. "\1" .. tostring(cal) .. "\1" .. tostring(hp) .. "\1" .. tostring(healer)
        .. "\1" .. tostring(trinket)
    if shapes and sig == shapeSig then return shapes end
    local s = {}
    if st and Sense(st, "game.stacks") then
        local ok, one = pcall(format, st, NA)
        if ok and type(one) == "string" and find(one, tostring(NA), 1, true) then
            s.stacks = Pat(one)
            -- a range: the game's own range layout around its stacks line, used only when it has no words
            if cal and not find((gsub(cal, "%%[%d%$]*[sd]", "")), "%a") then
                local okR, range = pcall(format, cal, tostring(NB), one)
                if okR and type(range) == "string" then
                    local a, b = find(range, tostring(NB), 1, true), find(range, tostring(NA), 1, true)
                    if a and b and a < b then s.range, s.cal = Pat(range), cal end
                end
            end
        end
    end
    if hp and Sense(hp, "game.health") then
        local ok, inner = pcall(format, hp, "<%s%")
        local ok2, one = false, nil
        if ok and type(inner) == "string" then ok2, one = pcall(format, inner, NA) end
        if ok2 and type(one) == "string" and find(one, tostring(NA), 1, true) then s.health = Pat(one) end
    end
    if healer and Sense(healer, "role.healer") then s.healer = healer end
    if trinket and Sense(trinket, "gear.trinket") then s.trinket = trinket end
    shapes, shapeSig = s, sig
    return s
end

local function GameGlobal(p)
    local s = Shapes()
    if s.stacks then
        local n = p:match(s.stacks)
        if n then return StacksUA(n) end
    end
    if s.range then
        local a, b = p:match(s.range)
        if a and b then
            local ok, uk = pcall(format, s.cal, a, StacksUA(b))
            if ok then return uk end
        end
    end
    if s.health then
        local n = p:match(s.health)
        if n then return "<" .. n .. "% " .. "здоров'я" end
    end
    if s.healer and p == s.healer then
        local G = U.Glossary
        return G and G.Text("role.healer") or nil
    end
    if s.trinket and p == s.trinket then
        local G = U.Glossary
        return G and G.Text("gear.trinket") or nil
    end
    return nil
end

-- ── One part ─────────────────────────────────────────────────────────────────────────────────

local function Bare(p)
    if p == "" then return nil end
    if find(p, CYR) or not find(p, "%a") then return p end      -- the game's Cyrillic, or no words: as it is
    local uk = ns.Words.Translate(p)
    if uk then return uk end
    uk = GameGlobal(p)
    if uk then return uk end
    return Route("Spell", p) or Route("Item", p)
end

-- A part in one colour ("|cffRRGGBB...|r") keeps its colour round ours.
local function Part(p)
    if sub(p, 1, 2) == "|c" and #p > 12 and sub(p, -2) == "|r" and find(sub(p, 3, 10), "^%x%x%x%x%x%x%x%x$") then
        local uk = Bare(sub(p, 11, -3))
        return uk and (sub(p, 1, 10) .. uk .. "|r") or nil
    end
    if find(p, "|", 1, true) then return nil end
    return Bare(p)
end

-- A part may be a few joined by ", " (its stack counts and the like).
local function Parts(p)
    if not find(p, ", ", 1, true) then return Part(p) end
    local out, pos, n = {}, 1, 0
    while pos <= #p do
        local e = find(p, ", ", pos, true)
        local one = sub(p, pos, (e or (#p + 1)) - 1)
        n = n + 1
        if n > MAXPARTS then return nil end
        local uk = Part(one)
        if not uk then return nil end
        out[n] = uk
        if not e then break end
        pos = e + 2
    end
    return table.concat(out, ", ")
end

-- ── The label ────────────────────────────────────────────────────────────────────────────────

-- One chunk at pos: an icon (kept), a name, then its parts. Returns ours and the next pos, or nil.
local function Chunk(s, pos)
    local head = ""
    if sub(s, pos, pos + 1) == "|T" then
        local e = find(s, "|t", pos + 2, true)
        if not e then return nil end
        local stop = e + 2
        while sub(s, stop, stop) == " " do stop = stop + 1 end
        head, pos = sub(s, pos, stop - 1), stop
    end
    local a, b = find(s, " (", pos, true), find(s, " +", pos, true)
    local e = #s + 1
    if a and a < e then e = a end
    if b and b < e then e = b end
    local name = sub(s, pos, e - 1)
    if name == "" then return nil end
    local ua = find(name, CYR) and name or Route("Spell", name)
    if not ua then return nil end
    local out = { head, ua }
    pos = e
    local n = 0
    while sub(s, pos, pos + 1) == " (" do
        local close = find(s, ")", pos + 2, true)
        if not close then return nil end
        n = n + 1
        if n > MAXPARTS then return nil end
        local uk = Parts(sub(s, pos + 2, close - 1))
        if not uk then return nil end
        out[#out + 1] = " (" .. uk .. ")"
        pos = close + 1
    end
    return table.concat(out), pos
end

local function Read(s)
    local pos = 1
    while sub(s, pos, pos) == " " do pos = pos + 1 end
    if pos == 1 or pos > #s then return nil end
    local out = { sub(s, 1, pos - 1) }
    for i = 1, MAXCHUNKS do
        local uk, nxt = Chunk(s, pos)
        if not uk then return nil end
        out[#out + 1] = uk
        pos = nxt
        if pos > #s then return table.concat(out) end
        if i == MAXCHUNKS or sub(s, pos, pos + 1) ~= " +" then return nil end
        local stop = pos + 2
        while sub(s, stop, stop) == " " do stop = stop + 1 end
        out[#out + 1] = sub(s, pos, stop - 1)
        pos = stop
        if pos > #s then return nil end
    end
    return nil
end

-- Is fs the label of one of its class option CheckButtons (by where it is, never by its words: lesson 13)?
function L.IsLabel(fs)
    if type(fs) ~= "table" or type(fs.GetParent) ~= "function" then return false end
    local ok, cb = pcall(fs.GetParent, fs)
    if not ok or type(cb) ~= "table" or rawget(cb, "Text") ~= fs then return false end
    local okT, kind = pcall(cb.GetObjectType, cb)
    if not okT or kind ~= "CheckButton" then return false end
    local okP, p = pcall(cb.GetParent, cb)
    return okP and p ~= nil and p == rawget(_G, "SpellActivationOverlayOptionsPanel")
end

-- Ours for one whole label, or nil; the second value is true when a name source said "not now" (never kept).
function L.Read(en)
    if type(en) ~= "string" or en == "" or #en > MAXLEN or find(en, "\n", 1, true) then return nil, false end
    waited = false
    local ok, uk = pcall(Read, en)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "sao", tostring(uk)) end
        return nil, false
    end
    if type(uk) ~= "string" or uk == en then return nil, waited end
    return uk, false
end

function L.Forget() shapes, shapeSig = nil, nil end
