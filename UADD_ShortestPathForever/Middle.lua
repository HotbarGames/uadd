-- UADD - Shortest Path Forever: a slot in the middle of a template, and a duration the game formats itself.
-- Loaded after Words.lua, which calls these (W.Age, W.Mid, W.Middle) when it runs, never at load.

local _, ns = ...
local W = ns.Words
local find, sub, byte = string.find, string.sub, string.byte
local MAXHEAD, MAXTAIL = 4, 8
local Key, Ours = W.Key, W.Ours

-- The first words of the addon's middle-slot templates: only a line that starts with one is walked pair by pair.
-- A new middle template needs its first word here (flow_spf4.lua step 19 fails for it).
local FIRST = { Or = true, Last = true, No = true }

-- A duration the game formats itself ("Last seen 10 |4Day:Days; ago": a `u` slot): one unit, ours, the number kept; a
-- unit we lack leaves the whole line English. Its colour code (lead, "|r") is kept as it is.
local UNITS = { sec = "с", min = "хв", hr = "год", hrs = "год", day = "д", days = "д" }
function W.Age(s)
    local lead = s:match("^|c%x%x%x%x%x%x%x%x") or ""
    local core = sub(s, #lead + 1)
    local tail = sub(core, -2) == "|r" and "|r" or ""
    core = sub(core, 1, #core - #tail)
    local a, b, n, unit = find(core, "(%d+) |4(%a+):%a+;")
    local u = a and UNITS[string.lower(unit)]
    if not u then return nil end
    local k = Key(sub(core, 1, a - 1) .. "%s" .. sub(core, b + 1))
    local t = ns.SPF[k]
    if type(t) ~= "string" or ns.SORT[k] ~= "u" or find(t, "{", 1, true) then return nil end
    local ok, out = pcall(string.format, t, n .. " " .. u)
    return ok and (lead .. out .. tail) or nil
end

-- A slot in the middle of a template ("Or choose %s in the journey tracker menu."): Shapes cuts only at the ends. A head
-- of 1..MAXHEAD words and a tail of up to MAXTAIL words from the end, a hash each pair (a line of up to 120 bytes, its
-- colour code off); fn(key, a, p) is asked per pair and stops the walk with a result. Plain finds, bounded (lesson 22).
function W.Middle(s, fn)
    local lead = s:match("^|c%x%x%x%x%x%x%x%x") or ""
    local core = sub(s, #lead + 1)
    local tail = sub(core, -2) == "|r" and "|r" or ""
    core = sub(core, 1, #core - #tail)
    if #core > 120 then return nil end
    local sp = find(core, " ", 1, true)          -- the gate: one plain find, one table read, no hash (lessons 12, 22)
    if not sp or not FIRST[sub(core, 1, sp - 1)] then return nil end
    local heads, tails, at = {}, {}, 1
    for _ = 1, MAXHEAD do
        local a = find(core, " ", at, true)
        if not a then break end
        heads[#heads + 1], at = a, a + 1
    end
    if not heads[1] then return nil end
    for j = #core, heads[1] + 2, -1 do
        if byte(core, j) == 32 then
            tails[#tails + 1] = j
            if #tails >= MAXTAIL then break end
        end
    end
    for _, a in ipairs(heads) do
        for _, p in ipairs(tails) do
            if p > a + 1 then
                local r = fn(Key(sub(core, 1, a) .. "%s" .. sub(core, p)), core, a, p)
                if not r and byte(core, p - 1) == 46 and p > a + 2 then      -- a full stop right after the slot
                    r = fn(Key(sub(core, 1, a) .. "%s" .. sub(core, p - 1)), core, a, p - 1)
                end
                if r then return r, lead, tail end
            end
        end
    end
    return nil
end

-- One slot of ours (`t`) in the middle: the template's Ukrainian with our text in it, colour kept.
function W.Mid(s)
    local uk, lead, tail = W.Middle(s, function(k, core, a, p)
        local t = ns.SPF[k]
        if type(t) ~= "string" or ns.SORT[k] ~= "t" or find(t, "{", 1, true) then return nil end
        local x = Ours(sub(core, a + 1, p - 1))
        if not x then return nil end
        local ok, out = pcall(string.format, t, x)
        return ok and out or nil
    end)
    return uk and (lead .. uk .. tail) or nil
end
