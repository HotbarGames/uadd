-- UADD - OneForAll: the room of its gold buttons' words (UI/Widgets.lua GoldButton: `_label`, `plate`,
-- `SetLabel`). Called by Screen.lua's Lookup for each label ours goes on. Nothing of OneForAll's is written but the
-- button's width, the place of its words and where the name beside it ends, by its own functions, and only while ours shows.
--
-- The owner's shot of 2026-12-28 (lesson 5 again): «Інструменти» on a tool's page ran past the button's right edge.
-- GoldButton puts its icon (an arrow, a map, a coin) and its words side by side in the middle by the words' width at
-- that moment, and grows for longer words, but only in its own SetLabel and at its making. Ours comes by SetText, so
-- both kept the English width: the place was wrong for every button with an icon, the width for each longer word.
--   * Ours on it: its words, icon and gap with less than PAD left over: as wide as its own rule asks (words + 18 + icon +
--     gap), never past its parent; placed again by its own SetLabel (its placing itself is a local we cannot reach),
--     which may also widen it by that rule: our width goes on after it.
--   * Ours gone (held, off, words with none of ours): the width it had back, while it is still the one we set; placed again.
--   * Its font may be set after the words (ours is), and OneForAll may set the button's width after them (its rows):
--     looked at again then. Hooks per button (lesson 12), a cheap first test, their work in U.SafeCall (lesson 49).

local _, ns = ...
local U = UADD
local R = {}
ns.Words.ButtonRoom = R

local PAD, OWN, EDGE = 8, 18, 4                    -- least room left over; OneForAll's own; to its parent's edge
-- label -> { b = its button, uk = ours, w = the width we set, base = its own }; its buttons are kept (plain tables)
local st = {}
local busy = false                                 -- our own SetWidth and SetLabel run the hooks again

local function Num(f, m)                           -- f:m() as a plain number, else nil (lesson 98)
    local fn = U.CanRead(f) and f[m]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, f)
    if not ok or U.Secret(v) or type(v) ~= "number" then return nil end
    return v
end

-- fs's button when it is a GoldButton: its tabs and its map button (its words are hidden) have no `plate`
local function Gold(fs)
    local b = U.ParentOf(fs)
    if not b or rawget(b, "_label") ~= fs or type(rawget(b, "plate")) ~= "table" then return nil end
    if type(rawget(b, "SetLabel")) ~= "function" then return nil end
    return b
end

local function Icon(b)                             -- its icon and the gap to its words, 0 while there is none
    local ic = rawget(b, "icon")
    if type(ic) ~= "table" then return 0 end
    local ok, shown = pcall(ic.IsShown, ic)
    if not ok or not U.Yes(shown) then return 0 end
    return (Num(ic, "GetWidth") or 14) + (tonumber(rawget(b, "iconGap")) or 5)
end

local function Parent(b) return Num(U.ParentOf(b), "GetWidth") end     -- its parent's width

-- The width ours needs on b, now w wide with its own width base: nil, it fits as it is
function R.Need(words, icon, base, parent)
    if words + icon + PAD <= base then return nil end
    local need = math.ceil(words + icon + OWN)
    if parent and parent >= base then need = math.min(need, math.floor(parent - EDGE)) end
    return need > base and need or nil
end

-- A material row's «Craft» button (UI/CraftList.lua: `craftBtn`, the material's `name`, `c2`): the name ends where the
-- English button starts, so a wider one would cover its end. While ours is wider the name ends at the button, as
-- OneForAll itself puts it in the rows above; GAP tells our anchor from its own there.
local GAP = -5
local function Name(b, e, wider)
    local row = U.ParentOf(b)
    local n = row and rawget(row, "craftBtn") == b and rawget(row, "name")
    if type(n) ~= "table" then return end
    for i = 1, Num(n, "GetNumPoints") or 0 do
        local at, rel, to, x, y = n:GetPoint(i)
        if at == "RIGHT" then
            if wider and rel == rawget(row, "c2") then
                e.name = { rel, to, x, y }
                n:SetPoint("RIGHT", b, "LEFT", GAP, 0)
            elseif not wider and e.name and rel == b and x == GAP then
                n:SetPoint("RIGHT", unpack(e.name, 1, 4))
            end
            break
        end
    end
    if not wider then e.name = nil end
end

local function Check(fs)
    local e = st[fs]
    local b = e.b
    local w, words = Num(b, "GetWidth"), Num(fs, "GetStringWidth")
    if not w or not words then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() and U.WalkFrames.Protected(b) then return end
    local base = (e.w and math.abs(e.w - w) < 0.5) and e.base or w
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    local ours = t == e.uk and ns.On()
    local need = ours and R.Need(words, Icon(b), base, Parent(b)) or nil
    e.w, e.base = need, need and base or nil
    if t then b:SetLabel(t) end
    if math.abs((need or base) - (Num(b, "GetWidth") or w)) >= 0.5 then b:SetWidth(need or base) end
    Name(b, e, need ~= nil)
end

local function Look(fs)
    if busy or not st[fs] then return end
    busy = true
    U.SafeCall(Check, fs)
    busy = false
end

-- ours (uk) for its English s goes on fs now (the walker sets it, then its font). false: wider than the button may ever
-- be (its parent's room): the English, and why (Fit.Room).
function R.Note(fs, s, uk)
    local e = st[fs]
    if not e and (not U.CanRead(fs) or type(fs.GetParent) ~= "function") then return true end
    local b = e and e.b or Gold(fs)
    if not b then return true end
    local w, pb = Num(b, "GetWidth"), Parent(b)
    if w and pb and w > 0 and pb >= w and not ns.Fit.Room(fs, s, uk, math.max(pb - EDGE, w) - Icon(b)) then return false end
    if e then e.uk = uk return true end
    st[fs] = { b = b, uk = uk }
    for _, m in ipairs({ "SetText", "SetFont", "SetFontObject" }) do
        if type(fs[m]) == "function" then hooksecurefunc(fs, m, Look) end
    end
    hooksecurefunc(b, "SetWidth", function() Look(fs) end)
    return true
end
