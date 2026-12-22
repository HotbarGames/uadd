-- UADD - Mastercraft: a line that is only an item's or a spell's name on a tooltip of Mastercraft's window (its Gold
-- rows, an alt's bags, the spells of a shared cooldown; the owner's check 2026-12-21, docs/LESSONS18.md lesson 110).
-- Tooltip.lua's cheap test asks only our words, which hold no game names (lesson 9), so such a line never got to a
-- name route. Asked from Tooltip.lua's Redo only for a line no cheap test took. Loads before Tooltip.lua.

local _, ns = ...
local U = UADD

-- Whether the tooltip's owner sits in Mastercraft's window: its parents up to MastercraftFrame, at most 12, kept
-- by owner (weak). Only asked for a line no cheap test took, so a bag's item tooltip pays one table look a line.
local owned = setmetatable({}, { __mode = "k" })
local function Owned(tip)
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or U.Secret(owner) or type(owner) ~= "table" then return false end
    local v = owned[owner]
    if v ~= nil then return v end
    v = false
    local f = owner
    for _ = 1, 12 do
        if type(f) ~= "table" or type(f.GetName) ~= "function" or type(f.GetParent) ~= "function" then break end
        local okn, name = pcall(f.GetName, f)
        if okn and not U.Secret(name) and name == "MastercraftFrame" then v = true break end
        local okp, p = pcall(f.GetParent, f)
        if not okp or U.Secret(p) then break end
        f = p
    end
    owned[owner] = v
    return v
end

-- The name source's word (Ask: Tooltip.lua's one-route asker, ClassicUA first, lesson 25): the Item route, then
-- the Spell route; never the Npc route and never a word alone (players' names, lesson 13). nil: as it is.
-- Owned's answer per tooltip for this fill, forgotten at each clear (Tooltip.lua's Cleared; SetOwner clears too):
-- a fill's other lines pay one table look in Tooltip.lua's Redo (lesson 84 again, 2026-12-22: the bag's item
-- filled 20 times with every module, test_tip_fan, cost 32k steps more with the owner asked on each line).
local fill = setmetatable({}, { __mode = "k" })
ns.TipLoneFill = fill
function ns.TipLone(tip, s, Ask)
    local own = fill[tip]
    if own == nil then own = Owned(tip) fill[tip] = own end
    if not own or type(s) ~= "string" or #s > 80 or not s:find(" ", 1, true) or s:find("[|%[%(\n]")
        or not s:find("^%u") then return nil end
    return (Ask(s, "Item")) or (Ask(s, "Spell"))
end
