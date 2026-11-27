-- UADD - What's Training?: the counters of Screen.lua (for /uadd and the harness). Loads after Screen.lua.

local _, ns = ...
local U = UADD
local S = ns.Screen
local t = S.t     -- hooked, kept, mine: Screen.lua's tables

function S.Count()
    local n = 0
    for fs in pairs(t.kept) do if t.mine[fs] and U.IsCyrFont((fs:GetFont())) then n = n + 1 end end
    return n
end

-- Records kept (U.SaveFont): for one font string, whether it has one; else how many are on lines that have ours on.
function S.Kept(fs)
    if fs then return t.kept[fs] ~= nil end
    local n = 0
    for f in pairs(t.kept) do if U.FontOursOn(f) then n = n + 1 end end
    return n
end

function S.Hooked()
    local n = 0
    for _ in pairs(t.hooked) do n = n + 1 end
    return n
end
