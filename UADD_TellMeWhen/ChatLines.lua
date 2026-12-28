-- UADD - TellMeWhen: words of ours still inside its chat lines, while the chat's font surely has no Ukrainian letters
-- (docs/LESSONS18.md lesson 114). Turned in what TMW:Print gets, each line whole:
--
--   * A line made BEFORE the font changed. TellMeWhen keeps the warnings of its setup and prints them about 3 s later
--     (TMW:Warn, DoInitialWarn): by then our words are in the text, and its table no longer matters.
--   * A group's name, a group with its icon and the word for a global group. They are printed, and they also fill the
--     lines of its windows ("Copy the conditions of ..."). English in the table would make those lines half and half, so
--     the three stay ours there ("slot" in ChatKeys.lua). The player's own name in them stays as typed.

local _, ns = ...
local U = UADD
local CYR = "[\208\209\210][\128-\191]"
local KEYS = { "GROUPICON", "fGROUP", "DOMAIN_GLOBAL" }  -- the longer one first: the 2nd is its start
-- A warning glued from two keys around the names: "<what of> <an icon's name> <is invalid>".
local ENDS, STARTS = "VALIDITY_ISINVALID", { "VALIDITY_CONDITION_DESC", "VALIDITY_CONDITION2_DESC", "VALIDITY_META_DESC" }

local function Escape(s) return (s:gsub("%p", "%%%0")) end

-- "Група: %s, ..." -> its fixed parts and its codes in a row ("s"); nil for a template with %% or %1$s.
local function Parts(s)
    if s:find("%%%%") or s:find("%%%d+%$") then return nil end
    local out, codes, at = {}, "", 1
    while true do
        local i, j = s:find("%%[%-+#]?%d*%.?%d*[sdiuqfgxc]", at)
        if not i then break end
        out[#out + 1], codes, at = s:sub(at, i - 1), codes .. s:sub(j, j), j + 1
    end
    out[#out + 1] = s:sub(at)
    return out, codes
end

-- A slot name inside a line: the words around its slots turned, the rest of the line as it is.
local function Turn(text, uk, en)
    local a, b = Parts(uk), Parts(en)
    if not a or not b or #a ~= #b or a[1] == "" then return text end
    if #a > 1 and a[#a] == "" then
        if b[#a] ~= "" then return text end
        a[#a] = nil
    end
    for i = 1, #a do a[i] = Escape(a[i]) end
    return (text:gsub(table.concat(a, "(.-)"), function(...)
        local out = { b[1] }
        for i = 2, #a do
            out[#out + 1] = select(i - 1, ...)
            out[#out + 1] = b[i]
        end
        return table.concat(out)
    end))
end

-- The printed templates, the most fixed text first: { parts of ours, parts of its English, length }.
local lines, known
local function Add(uk, en)
    if type(uk) ~= "string" or type(en) ~= "string" then return end
    local a, ac = Parts(uk)
    local b, bc = Parts(en)
    local fixed = a and table.concat(a) or ""
    if b and ac == bc and fixed:find(CYR) then lines[#lines + 1] = { a, b, #fixed } end
end
local function Learn()
    local S = ns.Swap
    if lines and known == S.English(ENDS) then return end          -- read once its English is known
    lines, known = {}, S.English(ENDS)
    for k, how in pairs(ns.chatKeys) do if how == true then Add(S.Ours(k), S.English(k)) end end
    local uk, en = S.Ours(ENDS), S.English(ENDS)
    for _, k in ipairs(STARTS) do
        local a, b = S.Ours(k), S.English(k)
        if a and b and uk and en then Add(a .. " %s " .. uk, b .. " %s " .. en) end
    end
    table.sort(lines, function(x, y) return x[3] > y[3] end)
end

-- The whole text as one filled template: its English with the same things in the slots, or nil. Plain finds, no pattern.
local function Whole(text, e)
    local a, b = e[1], e[2]
    local n, last = #a, a[#a]
    if text:sub(1, #a[1]) ~= a[1] then return nil end
    if n == 1 then return text == a[1] and b[1] or nil end
    local stop = #text - #last                                     -- where the last slot ends
    if last ~= "" and text:sub(-#last) ~= last then return nil end
    local out, at = { b[1] }, #a[1] + 1
    for i = 2, n - 1 do
        local x, y = text:find(a[i], at, true)
        if not x or y > stop then return nil end
        out[#out + 1], out[#out + 2], at = text:sub(at, x - 1), b[i], y + 1
    end
    if at > stop + 1 then return nil end
    out[#out + 1], out[#out + 2] = text:sub(at, stop), b[n]
    return table.concat(out)
end

local function Text(v)
    if not U.Plain(v) or not v:find(CYR) then return v end
    Learn()
    for i = 1, #lines do
        local en = Whole(v, lines[i])
        if en then v = en break end
    end
    for _, k in ipairs(KEYS) do
        local uk, en = ns.Swap.Ours(k), ns.Swap.English(k)
        if type(uk) == "string" and type(en) == "string" then v = Turn(v, uk, en) end
    end
    return v
end

local print1 = U.ChatCall(function() return rawget(_G, "TMW") end, "Print", function(orig, ...)
    local n, args = select("#", ...), { ... }
    for i = 1, n do
        local ok, v = U.SafeCall(Text, args[i])
        if ok then args[i] = v end
    end
    return orig(unpack(args, 1, n))
end)
ns.ChatLines = { Text = Text, Start = print1.Start, Stop = print1.Stop }
