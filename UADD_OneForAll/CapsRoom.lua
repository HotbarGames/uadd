-- UADD - OneForAll: the room of a small-caps title (Caps.lua), where its caller placed it.
-- Lesson 5 again, 2026-12-20: held to "no wider than its English", 16 of its 28 titles stayed English for good, with
-- hundreds of pixels free beside many. Caps.lua takes Fit.lua's one rule on this room. Room:
--   * left-aligned: its parent's width less its offset, a pad, and what stands shown at its parent's right on the
--     same row (its setup window's close button);
--   * centred (UI.ColumnHeader, its list's centred heads): its parent's width less a pad; ours centred again;
--   * right-aligned: from its parent's left edge; its dungeon list's right-aligned heads (Dungeons.lua headerCol:
--     `room = 999`, "it has the free space on its left") as its own rule;
--   * its list's column heads (Dungeons.lua headerCol: a Button as wide as its column, the owner's shot of
--     2026-12-11): its sort arrow (16) only on a column that has one (`b.arrow`, a sortable column), while shown.
-- nil: not placed yet (no point, no width), or placed in a way not read here: Caps.lua asks again, never a final no.

local _, ns = ...
local U = UADD
local find = string.find
local R = {}
ns.CapsRoom = R

local ARROW, PAD, OPEN = 16, 4, 999

local function Num(f, m)
    local ok, v = pcall(f[m], f)
    return ok and tonumber(v) or 0
end
R.Num = Num

-- its first point as SetPoint takes it: (point, x, y) is (point, its parent, point, x, y)
local function Point(f)
    local ok, p, rel, rp, x, y = pcall(f.GetPoint, f, 1)
    if not ok or type(p) ~= "string" then return nil end
    if type(rel) == "number" then rel, rp, x, y = nil, p, rel, rp end
    if type(rp) ~= "string" then rp = p end
    return p, rel, rp, tonumber(x) or 0, tonumber(y) or 0
end
R.Point = Point

local function Arrow(parent)                        -- its sort arrow beside a column head, only while shown
    local a = rawget(parent, "arrow")
    if type(a) ~= "table" or type(a.IsShown) ~= "function" then return 0 end
    local ok, shown = pcall(a.IsShown, a)
    return (ok and shown) and ARROW or 0
end

local function Button(f)
    local ok, t = pcall(f.GetObjectType, f)
    return ok and t == "Button"
end

-- what stands shown at the parent's right edge on the title's row (top: a TOP point at y), with its offset and a pad
local function Beside(parent, holder, top, y)
    local most, h = 0, Num(holder, "GetHeight")
    for _, k in ipairs(U.Children(parent)) do
        if k ~= holder then
            local p, rel, rp, x, ky = Point(k)
            local oks, shown = pcall(k.IsShown, k)
            if p and oks and shown and (rel == nil or rel == parent)
                and find(p, "RIGHT") and find(rp, "RIGHT") and (find(p, "TOP") ~= nil) == top
                and math.abs(ky - y) < math.max(h, Num(k, "GetHeight")) then
                local share = Num(k, "GetWidth") - x + PAD
                if share > most then most = share end
            end
        end
    end
    return most
end

-- the room, and true when centred; nil: not placed (yet), or placed in a way not read here
function R.Room(holder)
    local okn, n = pcall(holder.GetNumPoints, holder)
    if not okn or n ~= 1 then return nil end
    local point, rel, rp, x, y = Point(holder)
    local okp, parent = pcall(holder.GetParent, holder)
    if not point or not okp or type(parent) ~= "table" then return nil end
    if rel ~= nil and rel ~= parent then return nil end
    local pw = Num(parent, "GetWidth")
    if pw <= 0 then return nil end
    local head = Button(parent)
    local arrow = head and Arrow(parent) or 0
    if find(point, "RIGHT") then
        if head then return OPEN end
        return find(rp, "RIGHT") and pw + x - PAD or nil
    end
    if not find(point, "LEFT") then return nil end
    if rp == "CENTER" then return pw - PAD - arrow, true end
    if not find(rp, "LEFT") then return nil end
    return pw - x - PAD - arrow - Beside(parent, holder, find(point, "TOP") ~= nil, y)
end
