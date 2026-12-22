-- UADD - What's Training?: which frames are the addon's own (used by Screen.lua). Loads before Screen.lua.

local _, ns = ...
local O = {}
ns.Own = O

function O.Weak() return setmetatable({}, { __mode = "k" }) end
local owned = O.Weak()      -- frame -> true: it is What's Training?'s

function O.Is(f, kind) return f.IsObjectType and f:IsObjectType(kind) end
local Is = O.Is

-- What's Training?'s frame: a name starting "WhatsTraining" on it or above it, or a frame above it already
-- marked (a nameless window of its own, Unnamed.lua); never a tooltip, never a forbidden frame. Only a yes is
-- remembered (a frame can get its parent later).
function O.Owned(f)
    if type(f) ~= "table" then return false end
    if owned[f] then return true end
    local p, n = f, 0
    while type(p) == "table" and n < 15 do
        if (p.IsForbidden and p:IsForbidden()) or Is(p, "GameTooltip") then return false end
        if owned[p] then                                -- an ancestor already known (rows made later)
            owned[f] = true
            return true
        end
        local name = p.GetName and p:GetName()
        if type(name) == "string" and name:find("^WhatsTraining") then
            owned[f] = true
            return true
        end
        p = p.GetParent and p:GetParent() or nil
        n = n + 1
    end
    return false
end

-- Unnamed.lua: a nameless window found to be What's Training?'s (by a title only it shows).
function O.Mark(f) owned[f] = true end
