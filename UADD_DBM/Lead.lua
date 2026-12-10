-- UADD - Deadly Boss Mods: a game name anywhere in a line, with players and numbers around it (lesson 50). Loaded
-- after Words.lua, whose Whole asks ns.Lead(s) when the core's tries (U.Shapes) found no template. No English of
-- Deadly Boss Mods is stored here.
-- A warning puts the spell first, in the middle or last, with a player's name or a count around it; the core's tries
-- cut one slot, at an end only. Here: each name the addon recolours (|r, a colour, the name, |r, a colour; a raid icon
-- before it; several joined by ", ") is one slot, the game name is one more slot (words from a start, see Lead), the
-- numbers outside are value slots. A recoloured slot: f keeps the names with their codes (each one name, nothing glued
-- on); n puts the source's word between its codes. Any other slot: the core's rules (a name no source has: nil, the
-- whole line stays English).

local _, ns = ...
local find, sub, match = string.find, string.sub, string.match
local unpack = unpack or table.unpack
local P = ns.Words.P

local RUN = "|r|c%x%x%x%x%x%x%x%x([^|]*)|r|c%x%x%x%x%x%x%x%x"
local MAXRUNS, MAXSTART, MAXNAME, MAXLEAD, BUDGET = 4, 12, 5, 160, 40   -- 40 keys: under 3 ms on a 160-byte miss

local function InRun(runs, at)
    for _, r in ipairs(runs) do if at >= r.a and at <= r.b then return true end end
    return false
end

local function Runs(s)
    local out, i = {}, 1
    while #out < MAXRUNS do
        local a, b, name = find(s, RUN, i)
        if not a then break end
        local at = sub(s, a - 2, a - 1) == "|t" and match(sub(s, 1, a - 1), "()|T[^|]*|t$") or a
        local last = out[#out]
        if last and sub(s, last.b + 1, at - 1) == ", " then
            last.b, last.names[#last.names + 1] = b, name
        else
            out[#out + 1] = { a = at, b = b, names = { name }, pre = sub(s, at, a + 11), post = sub(s, a + 12 + #name, b) }
        end
        i = b + 1
    end
    for _, r in ipairs(out) do r.en = sub(s, r.a, r.b) end
    return out
end

local function Resolve(base)
    return function(letter, sl)
        if not sl.names then return base(letter, sl) end
        if letter == "f" then
            for _, x in ipairs(sl.names) do if not P.OneName(x) then return nil end end
            return sl.en
        end
        if letter ~= "n" or #sl.names ~= 1 or not find(sl.names[1], "%a") then return nil end
        local ua = P.N(sl.names[1]) or P.Names(sl.names[1])
        return ua and (sl.pre .. ua .. sl.post) or nil
    end
end

-- Where a name may start: the text's start and after each space outside codes, at a capital letter.
local function Starts(s, codes)
    local out, i = {}, 1
    if find(s, "^%u") then out[1] = 1 end
    while #out < MAXSTART do
        local p = find(s, " ", i, true)
        if not p then break end
        if not P.InCode(codes, p, p) and find(s, "^%u", p + 1) then out[#out + 1] = p + 1 end
        i = p + 1
    end
    return out
end

-- The name slots to try from one start: up to MAXNAME words (a mark after it left out), never into a recoloured name.
local function Spans(s, runs, a)
    local out, j, stop = {}, a, #s + 1
    for _, r in ipairs(runs) do if r.a >= a and r.a < stop then stop = r.a end end
    for _ = 1, MAXNAME do
        if InRun(runs, a) then break end
        local p = find(s, " ", j, true)
        local e = (p and p < stop) and p - 1 or stop - 1
        while e >= a and sub(s, e, e) == " " do e = e - 1 end
        local ends = { e }
        if e > a and find(sub(s, e, e), "[:,;%.!]") then ends[2] = e - 1 end
        for _, b in ipairs(ends) do
            if b >= a and not (a == 1 and b == #s) then out[#out + 1] = { a = a, b = b, en = sub(s, a, b) } end
        end
        if not p or p >= stop - 1 then break end
        j = p + 1
    end
    return out
end

-- One name slot, the recoloured names and the numbers outside (a dotted number "2.5" is one slot); then the same with
-- one more plain slot of one capitalised word (a player's name the addon does not recolour). At most BUDGET keys.
function ns.Lead(s)
    if type(s) ~= "string" or #s > MAXLEAD then return nil end
    local runs, codes = Runs(s), P.Codes(s)
    local res, budget = Resolve(P.Resolver()), BUDGET
    local skip = {}
    for _, r in ipairs(runs) do skip[#skip + 1] = { r.a, r.b } end
    local base = P.Base(s, codes, skip, true)     -- links and numbers outside the recoloured names, read once
    local function Try(list)                      -- the answer, nil (no key), or false (the budget is spent)
        local slots, nums = { unpack(list) }, 0
        for _, x in ipairs(base) do
            local out = true
            for _, y in ipairs(list) do if x.a <= y.b and x.b >= y.a then out = false end end
            if out then
                slots[#slots + 1] = x
                if x.kind == "num" and x.d then nums = nums + 1 end
            end
        end
        for _, r in ipairs(runs) do slots[#slots + 1] = r end
        budget = budget - 1 - (nums > 0 and nums <= 2 and 2 ^ nums - 1 or 0)
        if budget < 0 then return false end
        return P.FillWith(s, slots, res) or P.Flips(s, slots, res, 2)
    end
    local starts = Starts(s, codes)
    local words = {}
    for _, a in ipairs(starts) do
        local e = (find(s, " ", a, true) or #s + 1) - 1
        while e > a and find(sub(s, e, e), "[:,;%.!]") do e = e - 1 end
        if not InRun(runs, a) and not InRun(runs, e) then words[#words + 1] = { a = a, b = e, en = sub(s, a, e) } end
    end
    for _, a in ipairs(starts) do                 -- start by start (the spell first spends least): alone, then paired
        local spans = Spans(s, runs, a)
        for _, x in ipairs(spans) do
            local uk = Try({ x })
            if uk ~= nil then return uk or nil end
        end
        for _, x in ipairs(spans) do
            for _, w in ipairs(words) do
                if w.a > x.b then                 -- the player after the game name, as the addon's warnings put it
                    local uk = Try({ x, w })
                    if uk ~= nil then return uk or nil end
                end
            end
        end
    end
    return nil
end
