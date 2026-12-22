-- UADD - What's Training?: its nameless windows (12.1.1's recipe sources). Loads after Own.lua, before Screen.lua.
--
-- The pins window, the gamepad pins window and the map pane are nameless frames on UIParent, so Own.lua's
-- name test never sees them, and the core's CreateFrame hook gives us the call's arguments, not the frame (no
-- stack route, lesson 66). Each shows a text only What's Training? shows: the pins windows their title
-- (RECIPE_SOURCE_PINS_TITLE), the map pane its "no map art" line (RECIPE_SOURCE_MAP_UNAVAILABLE). Screen.lua's
-- Flush asks O.MarkUnnamed for a frame that is not ours and has a parent (out of combat: Flush waits for that).
-- We walk up to the top nameless child of UIParent (a named frame on the way: not one of these, leave), then
-- read the font strings of that top and of its direct children, once per top (a weak set). A text of the right
-- length whose key (length and hash, as our data keys it) is one of the two marks the top as ours
-- (Own.lua O.Mark); rows made later find it through Own.lua's ancestor test.
-- Cheap first (lesson 12): a parent chain and a length compare before any hash. Each foreign frame and each
-- region read in its own pcall; a count read before any list, capped (lesson 73).

local _, ns = ...
local U = UADD
local O = ns.Own

local MARKS = { ["14:b5b83767"] = true, ["37:2c0b15b3"] = true }   -- the pins title, the map pane's line
local LENS = { [14] = true, [37] = true }
local MAX_KIDS = 40                         -- a pins window or map pane has a handful
local looked = O.Weak()                     -- top -> true: read once (its texts are set where it is made)

local function Marked(fs)
    if not O.Is(fs, "FontString") then return false end
    local t = U.Plain(fs:GetText())
    if type(t) ~= "string" or not LENS[#t] then return false end
    local k = #t .. ":" .. (U.Hash(t) or "")
    return MARKS[k] == true and type(ns.WT) == "table" and ns.WT.exact[k] ~= nil   -- only while our data has it
end

local function HasMark(f)
    if not f.GetNumRegions or f:GetNumRegions() > MAX_KIDS then return false end
    for _, r in ipairs(U.Regions(f)) do
        local ok, yes = pcall(Marked, r)
        if ok and yes then return true end
    end
    return false
end

local function Look(f)
    local ui = rawget(_G, "UIParent")
    if not ui then return nil end
    local p, top, n = f, nil, 0
    while type(p) == "table" and n < 15 do
        if p == ui then break end
        if p.GetName and p:GetName() ~= nil then return nil end   -- named: Own.lua's test, not ours here
        top = p
        p = p.GetParent and p:GetParent() or nil
        n = n + 1
    end
    if p ~= ui or not top or looked[top] then return nil end
    looked[top] = true
    if (top.IsForbidden and top:IsForbidden()) or O.Is(top, "GameTooltip") then return nil end
    local found = HasMark(top)
    if not found and top.GetNumChildren and top:GetNumChildren() <= MAX_KIDS then
        for _, c in ipairs(U.Children(top)) do
            local ok, yes = pcall(HasMark, c)
            if ok and yes then found = true break end
        end
    end
    if not found then return nil end
    O.Mark(top)
    return top
end

-- The top frame now marked as What's Training?'s, or nil (also when the frame throws: skipped, silent).
function O.MarkUnnamed(f)
    if type(f) ~= "table" then return nil end
    local ok, top = pcall(Look, f)
    return ok and top or nil
end
