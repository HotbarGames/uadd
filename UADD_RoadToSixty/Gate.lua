-- UADD: Road to Sixty module. The tooltip gate (W.Maybe): split from Words.lua to keep each file short.
local _, ns = ...
local U = UADD
local W = ns.Words
local find, sub = string.find, string.sub
local CYR, MAXLEN, MAXLINES, PLACE = W.CYR, W.MAXLEN, W.MAXLINES, W.PLACE

local function Key(s) return "Code." .. U.Hash(s) end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash, or a few hashes of the shapes
-- Tips.lua reads (its numbers, dates, heads; lessons 50, 56): no fill, no route, no cache growth.
local function MaybeOne(s)
    if ns.RTS[Key(s)] ~= nil then return true end
    -- a head piece of ours and a number glued after it (a map marker's title: Glued reads it)
    local a = find(s, " [%d,]+$")
    if a and ns.RTS[Key(sub(s, 1, a))] ~= nil then return true end
    local T = ns.Tips
    return T ~= nil and T.Maybe(s) == true
end

-- A text of several lines (the map's details): each lettered line passes, or is a bare place (W.PLACE; Lines asks
-- the route), and at least one line passes by its hash.
local function MaybeLines(s)
    local pos, n, hit = 1, 0, false
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return false end
        if find(one, "%a") then
            if MaybeOne(one) then
                hit = true
            elseif #one > 80 or not find(one, PLACE) then
                return false
            end
        end
        pos = e + 1
    end
    return hit
end

function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if MaybeOne(s) then return true end
    return find(s, "\n", 1, true) ~= nil and MaybeLines(s)
end
