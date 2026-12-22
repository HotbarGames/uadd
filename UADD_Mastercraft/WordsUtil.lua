-- UADD - Mastercraft: plain text helpers of Words.lua (no state): HasLatin, Units and Upper. Loads after Split.lua.

local _, ns = ...
local P = ns.Split
local Strip = P.Strip
local V = {}
ns.WordsUtil = V

-- An English word: a run of Latin letters, but not a short unit right after a number ("5m", "10 sec")
-- nor "x" before one ("x3"). Colour codes, icons and links do not count.
function V.HasLatin(v)
    if type(v) ~= "string" or not v:find("%a") then return false end
    v = Strip(v, "|H", "|h", 2):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    v = Strip(v, "|T", "|t", 1)
    local from = 1
    while true do
        local a, b = v:find("%a+", from)
        if not a then return false end
        local before, after = v:sub(1, a - 1), v:sub(b + 1, b + 1)
        local unit = b - a < 3 and before:find("%d%s?$") ~= nil
        local times = b == a and v:sub(a, a):lower() == "x" and after:find("%d") ~= nil
        if not unit and not times then return true end
        from = b + 1
    end
end

-- A time with English units after its numbers ("37m", "2h 5m", "1d 3h", "10 sec"): HasLatin lets such a unit by,
-- so a value slot checks for it apart (the owner's check 2026-12-21: "37m тому"). No "s": money's silver ("12g 5s").
local UNITS = { d = true, h = true, m = true, sec = true, min = true, hr = true, hrs = true }
function V.Units(v)
    if #v > 40 then return false end
    for u in v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gmatch("%d ?(%a+)") do
        if UNITS[u] then return true end
    end
    return false
end

-- Ukrainian capitals where Mastercraft writes a heading in capitals (its own capitals lack і ї є ґ).
-- Latin letters too, when the text has no colour codes or icons (they must keep their case).
function V.Upper(s)
    if type(s) ~= "string" then return s end
    if not s:find("|", 1, true) then s = s:upper() end
    s = s:gsub("\208([\176-\191])", function(c) return "\208" .. string.char(c:byte() - 32) end)
    s = s:gsub("\209([\128-\143])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\209\148", "\208\132"):gsub("\209\150", "\208\134"):gsub("\209\151", "\208\135")
    return (s:gsub("\210\145", "\210\144"))
end
