-- UADD - Speedy AutoLoot: our Ukrainian for one of its texts (Module.lua uses it). Loads before Module.lua.

local _, ns = ...
local U = UADD

ns.AL = ns.AL or {}
ns.SORT = ns.SORT or {}
local T, S = ns.AL, ns.SORT

-- A text's shape: each number outside a colour code is a %s slot (a % is %%), and the numbers in order.
local function Shape(s)
    local parts, vals, i = {}, {}, 1
    while i <= #s do
        local a, b = s:find("|c%x%x%x%x%x%x%x%x", i)
        local seg = s:sub(i, (a or #s + 1) - 1)
        seg = seg:gsub("%%", "%%%%"):gsub("%d+", function(d) vals[#vals + 1] = d return "%s" end)
        parts[#parts + 1] = seg
        if not a then break end
        parts[#parts + 1] = s:sub(a, b)
        i = b + 1
    end
    return table.concat(parts), vals
end

-- Our Ukrainian for one of its texts, or nil (the line stays English). A template is filled only when each
-- of its slots holds a value (tools/sal_rules.py SORTS).
local function Lookup(s)
    s = U.Plain(s)
    if not s or s == "" then return nil end
    local k = "Code." .. U.Hash(s)
    if T[k] and not S[k] then return T[k] end
    if not s:find("%d") then return nil end
    local shape, vals = Shape(s)
    k = "Code." .. U.Hash(shape)
    local uk, sorts = T[k], S[k]
    if not uk or type(sorts) ~= "string" or #sorts ~= #vals or sorts:find("[^v]") then return nil end
    local ok, out = pcall(string.format, uk, (unpack or table.unpack)(vals))
    return ok and out or nil
end
ns.Lookup = Lookup

-- Words left once colour codes and slash commands are gone: a line with none is no text to translate.
local function Words(s)
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("/%w+", ""):find("%a%a")) ~= nil
end
ns.HasWords = Words

local function Translate(s)
    local uk = Lookup(s)
    if not uk and U.MissedOn() and type(s) == "string" and Words(s) then U.Missed("sal", s) end
    return uk
end
ns.Translate = Translate
