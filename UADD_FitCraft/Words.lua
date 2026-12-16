-- UADD - FitCraft: our Ukrainian for one whole English text of FitCraft. data/text*.lua knows ours by the hash of
-- each text (T, in ns.FCR) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text, u an English unit: that line stays English). No English of FitCraft is stored here.
-- FitCraft runs in a private environment: its tables and functions are out of reach, so every text is read where it
-- shows (a window's label, a chat line, a tooltip line, a popup), whole.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values; game names only through the names core, ClassicUA and
--      UALL Forever; free names as typed, never one with small letters or glue: lesson 7), then the plural marks
--      {one|few|many} after its number (U.Plural): a count drawn as "25 <exercise>" is the template "%d <exercise>";
--   2d. a reminder title of parts joined by " + ": each part as above (a stacked one "<part> x<n>"), all or nothing;
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27). A game name a route asked to wait for: nil, not
-- kept (lesson 34), asked again on the next walk.
-- W.Popup reads a popup's text the game formatted itself (its %s filled with a name) against the dialog's own
-- template (StaticPopupDialogs), so a typed workout name stays as typed inside our words.

local _, ns = ...
local U = UADD
local find, sub, gsub = string.find, string.sub, string.gsub
local unpack = unpack or table.unpack

ns.FCR = ns.FCR or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE, MAXCOUNT = 400, 12, 400, 120
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

-- An `n` slot: a zone, a boss, an item, a spell or a quest by the names core (UADD/Names.lua), all or nothing.
local NAMES = { "zone", "npc", "item", "spell", "quest" }
P = U.Shapes(ns.FCR, ns.SORT, { key = "fcr", Line = Ours, names = NAMES })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- 2b. One capitalised word of ours inside the line (a workout type: "... on <type>; ..."), its numbers as %d: no
-- try of the core cuts a word out of a line's middle. At most MAXWORD words looked at.
local MAXWORD = 8
local function Word(s)
    local codes, pos, n = P.Codes(s), 1, 0
    while n < MAXWORD do
        local a, b = find(s, "%u[%a'%-]*", pos)
        if not a then return nil end
        n = n + 1
        local x = sub(s, a, b)
        if not P.InCode(codes, a, b) and P.Exact(x) then
            local uk = P.Fill(s, P.With(P.Base(s, codes, { { a, b } }), { a = a, b = b, en = x }))
            if uk then return uk end
        end
        pos = b + 1
    end
    return nil
end

-- 2c. One number as the slot, the other numbers kept as written ("day <n> of 7"): the core's tries make every number
-- a slot. As %s, then as %d; at most MAXNUM numbers looked at.
local MAXNUM = 4
local function OneNum(s)
    local codes, pos, n = P.Codes(s), 1, 0
    while n < MAXNUM do
        local a, b = find(s, "%d+", pos)
        if not a then return nil end
        n = n + 1
        if not P.InCode(codes, a, b) then
            for _, d in ipairs({ false, true }) do
                local uk = P.Fill(s, { { a = a, b = b, kind = "num", d = d, en = sub(s, a, b) } })
                if uk then return uk end
            end
        end
        pos = b + 1
    end
    return nil
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s) or Word(s) or OneNum(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- 2d. A reminder title made of parts (a cause and its extras: "<cause> + <extra>"), each part ours, a stacked part as
-- "<part> x<n>"; one part not ours: the whole title stays English (lesson 6). At most MAXPARTS parts, plain finds.
local JOIN, MAXPARTS = " + ", 12
local function Part(p)
    local uk = Whole(p)
    if uk then return uk end
    local a = find(p, " x%d+$")
    if not a or a == 1 then return nil end
    uk = Whole(sub(p, 1, a - 1))
    return uk and uk .. sub(p, a) or nil
end
local function Parts(s)
    if not find(s, JOIN, 1, true) then return nil end
    local out, pos = {}, 1
    while true do
        if #out >= MAXPARTS then return nil end
        local a = find(s, JOIN, pos, true)
        local uk = Part(sub(s, pos, (a or #s + 1) - 1))
        if not uk then return nil end
        out[#out + 1] = uk
        if not a then break end
        pos = a + #JOIN
    end
    return table.concat(out, JOIN)
end

-- 3. Several lines: each one ours, or one with no words at all.
local function Lines(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = Whole(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

local function Look(s)
    local uk = Whole(s) or Parts(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil. W.Waited(): the last nil came from a game name a route asked to
-- wait for (ClassicUA not ready yet): the caller keeps no answer.
local waited = false
function W.Waited() return waited end
function W.Translate(en)
    waited = false
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "fcr", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    waited = uk == nil and P.asked == true
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? Hashes only, no fill, no cache growth: the whole text,
-- or, for a short line with a number, its count shape (each number as %d, then as %s): "25 <exercise>" in a double line.
-- A short line also tries one slot (U.TipLines keeps each answer by text, lesson 53): a capitalised word that is a
-- whole text of ours (a workout type: "Current: <type>", "Active (<type>)", "... on <type>; ..."), each number alone,
-- the rest after ": " or after the last space. Never more than MAXWORDS words or MAXNUMS numbers.
local MAXPROBE, MAXWORDS, MAXNUMS = 160, 8, 4
local function Has(s) return ns.FCR[Key(s)] ~= nil end
local function Counts(s) return Has((gsub(s, "%d+", "%%d"))) or Has((gsub(s, "%d+", "%%s"))) end
local function OneSlot(s)
    local pos, n = 1, 0
    while n < MAXWORDS do
        local a, b = find(s, "%u[%a'%-]*", pos)
        if not a then break end
        n = n + 1
        if Has(sub(s, a, b)) then
            local t = sub(s, 1, a - 1) .. "%s" .. sub(s, b + 1)
            if Has(t) or (find(t, "%d") and Counts(t)) then return true end
        end
        pos = b + 1
    end
    pos, n = 1, 0
    while n < MAXNUMS do
        local a, b = find(s, "%d+", pos)
        if not a then break end
        n = n + 1
        local head, tail = sub(s, 1, a - 1), sub(s, b + 1)
        if Has(head .. "%s" .. tail) or Has(head .. "%d" .. tail) then return true end
        pos = b + 1
    end
    local c = find(s, ": ", 1, true)
    if c and Has(sub(s, 1, c + 1) .. "%s") then return true end
    local sp = find(s, " [^ ]+$")
    return sp ~= nil and Has(sub(s, 1, sp) .. "%s")
end
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if Has(s) then return true end
    if #s <= MAXCOUNT and find(s, "%d") and Counts(s) then return true end
    return #s <= MAXPROBE and OneSlot(s)
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.FCR[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- A template's pieces around its slots (%s or %d); nil for one with a literal "%" or no slot.
local function Pieces(t)
    if find(t, "%%[^sd]") then return nil end
    local out, i = {}, 1
    while true do
        local a, b = find(t, "%%[sd]", i)
        if not a then break end
        out[#out + 1], i = sub(t, i, a - 1), b + 1
    end
    if #out == 0 then return nil end
    out[#out + 1] = sub(t, i)
    return out
end

-- The slots' texts of s by the template's pieces (plain finds only, lesson 22); nil when s does not fit it.
local function Slots(s, pieces)
    local head, tail = pieces[1], pieces[#pieces]
    if sub(s, 1, #head) ~= head or #s < #head + #tail or sub(s, #s - #tail + 1) ~= tail then return nil end
    local args, pos, stop = {}, #head + 1, #s - #tail
    for j = 2, #pieces - 1 do
        local mid = pieces[j]
        if mid == "" then return nil end                  -- two slots side by side: no way to tell them apart
        local a = find(s, mid, pos, true)
        if not a or a + #mid - 1 > stop then return nil end
        args[#args + 1], pos = sub(s, pos, a - 1), a + #mid
    end
    args[#args + 1] = sub(s, pos, stop)
    return args
end

-- A popup's formatted text: our Ukrainian, when it fits one of the templates (the dialogs' own English) whose slots
-- are each a value or a free name (one name as typed, nothing glued on); else nil.
function W.Popup(en, templates)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or type(templates) ~= "table" then return nil end
    for _, t in ipairs(templates) do
        local pieces = type(t) == "string" and Pieces(t)
        local args = pieces and Slots(s, pieces)
        local k = args and Key(t)
        local uk, sorts = k and ns.FCR[k], k and ns.SORT[k]
        if type(uk) == "string" and type(sorts) == "string" and #sorts == #args and not find(sorts, "[^vf]") then
            local ok = true
            for i = 1, #args do
                local x = args[i]
                if sub(sorts, i, i) == "f" then x = P.OneName(x) else x = find(x, "^[%d%.,]+$") and x or P.Val(x) end
                if not x then ok = false break end
                args[i] = x
            end
            if ok then
                local fine, out = pcall(string.format, uk, unpack(args))
                if fine and type(out) == "string" then return U.Plural(out, true) end
            end
        end
    end
    return nil
end

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
    if U.NameForget then pcall(U.NameForget) end      -- the names core's kept answers too (a route's state changed)
end
function W.CacheSize() return ncache end
