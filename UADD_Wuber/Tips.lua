-- UADD - Wuber: words Wuber keeps in a table (a hover tip, a Settings row, a row's own copy), turned to ours and back.
-- Its tips are kept as strings on their frames (wuberTip). Labels: Labels.lua. All at once: Screen.lua.

local _, ns = ...

local type, pairs = type, pairs
local weak = { __mode = "k" }
local tips = setmetatable({}, weak)       -- frame -> { { table, field, en, uk } } it was turned with, or true
local made = setmetatable({}, weak)       -- a tip's table -> { its text = the source of it }
ns.TipFrames = tips

-- t[field] turned; list remembers what it was, for the way back. from: a text's source, noted when it was made; without
-- one any true English of it will do, for the way back is known.
local function Slot(list, t, field, ours, how, from)
    local v = t[field]
    if type(v) ~= "string" or v == "" then return end
    local new
    if ours then
        if ns.Cyr(v) then return end
        for i = 1, #list do
            local r = list[i]
            if r[1] == t and r[2] == field and r[3] == v then new = r[4] end
        end
        new = new or ns.Ukrainian(v) or how and ns.FromKey(v)
        if new and from then from[new] = from[new] or v end
    elseif ns.Cyr(v) then
        new = ns.English(v, from and from[v], true)
        if new then list[#list + 1] = { t, field, new, v } end
    end
    if new and new ~= v then t[field] = new end
end
ns.TurnSlot = Slot

local function Each(tip, fn)
    fn(tip, "title")
    fn(tip, "text")
    for i, line in pairs(type(tip.text) == "table" and tip.text or {}) do
        if type(line) == "table" then fn(line, 1) else fn(tip.text, i) end
    end
end

function ns.TurnTip(frame, ours, how)
    local tip = frame.wuberTip
    if type(tip) ~= "table" then return end
    local was = type(tips[frame]) == "table" and tips[frame] or {}
    local list = ours and was or {}
    made[tip] = made[tip] or {}
    Each(tip, function(t, field) Slot(list, t, field, ours, how, made[tip]) end)
    tips[frame] = not ours and list[1] and list or (not ours and was[1] and was) or true
end

-- The body of our T.TipHook field: Wuber has just made this frame's tip, its texts were read this moment, so their
-- English is known for sure.
function ns.TipMade(_, frame)
    if type(frame) ~= "table" then return false end
    tips[frame] = tips[frame] or true
    local tip = frame.wuberTip
    if type(tip) == "table" and not made[tip] and ns.Wanted() then
        local from = {}
        made[tip] = from
        Each(tip, function(t, field)
            local v = t[field]
            if type(v) == "string" and ns.Cyr(v) then from[v] = ns.Source(v) end
        end)
    end
    return false
end
function ns.TipOf(frame) ns.TipMade(nil, frame) end
