-- UADD - PriceHead: its window measures some widgets once, on the English it wrote first (UI/Kit.lua, 0.32.0). After
-- ours goes in, and after the English comes back (the hold key, off), they are measured again on what is drawn now:
--   * a choice (7D | 30D | All), the tabs, a button, the line over the corner: here, by its own formula and its own
--     placing function (lesson 106: the same sum on both texts, so the English gets its own width back);
--   * the header's plates, the counters, the table's cells and the samples of the settings measure at each redraw of the
--     window: one redraw is asked for, by the window's own timer script. It changes no page, tab, search or scroll and
--     takes no focus (lesson 67).
-- Screen.lua calls F.Meet(fs) for each text the walker looks up, F.All() when ours goes in or out. The work is done once,
-- on the next frame, when text and font are both in place: never every frame, nothing in a closed window but a width.

local _, ns = ...
local U = UADD
local ceil = math.ceil

local F = {}
ns.Fit = F

local WINDOW, MORE = "PriceHeadWindow", 26         -- the room it leaves around a label
local AGES = 3600                                  -- more seconds than its timer waits between two redraws
local weak = { __mode = "k" }

local known = setmetatable({}, weak)               -- a label -> its widget, "redraw", or false: no width of its
local widgets = setmetatable({}, weak)             -- widget -> what it is
local todo, all, redraw, soon, busy = setmetatable({}, weak), false, false, false, false

local Parent = U.ParentOf                          -- nil for one that addons may not read (lesson 98)
local function Kind(f) return f and rawget(f, "kitKind") or nil end

-- What a label belongs to, by its frame's fields. Second: its width is taken at each redraw.
local function Class(fs)
    local f = Parent(fs)
    if not f then return nil end
    local up = Parent(f)
    if rawget(f, "label") == fs then
        if Kind(f) == "Button" then return f, "Button" end
        local kind = Kind(up)
        if (kind == "Choice" or kind == "Tabs") and type(up.Offer) == "function" then return up, kind end
        if type(rawget(f, "Set")) == "function" and rawget(f, "fill") then return nil, "redraw" end   -- a plate
        if Kind(f) == nil and Kind(up) == "Window" and rawget(f, "edge") then return f, "Hint" end
        return nil
    end
    if Kind(f) == "Sample" or Kind(up) == "Sample" or (Kind(f) == "Counter" and rawget(f, "note") == fs) then
        return nil, "redraw"
    end
    local cells = rawget(f, "cells")
    return nil, U.CanRead(cells) and cells[1] == fs and "redraw" or nil
end

local function Wide(label) return ceil(label:GetStringWidth()) end

local function Again(f, kind)
    if kind == "Button" then
        f:SetWidth(Wide(f.label) + MORE)
    elseif kind == "Hint" then
        f:SetWidth(Wide(f.label) + 24)
    else
        local b
        for _, one in ipairs(f.buttons) do
            b = one
            if kind == "Choice" then
                b.wide = Wide(b.label) + MORE
                b:SetWidth(b.wide)
            end
        end
        if b then f:Offer(b.id, b.there) end       -- its own placing, with nothing offered anew
    end
end

local function Run()
    soon = false
    local list = todo
    if all then list, all = widgets, false end
    for f in pairs(list) do
        local ok, err = pcall(Again, f, widgets[f])
        if not ok then U.ReportError(tostring(err)) end
    end
    todo = setmetatable({}, weak)
    if not redraw then return end
    redraw = false
    local win = rawget(_G, WINDOW)
    local tick = type(win) == "table" and win:IsShown() and win:GetScript("OnUpdate")
    if not tick then return end                    -- closed: it draws anew when it opens
    busy = true
    local ok, err = pcall(tick, win, AGES)
    busy = false
    if not ok then U.ReportError(tostring(err)) end
end
local Guarded = ns.Guard and ns.Guard(Run) or function() U.SafeCall(Run) end

local function Soon()
    if soon then return end
    soon = true
    if C_Timer and C_Timer.After then C_Timer.After(0, Guarded) else Guarded() end
end

-- A text the walker looks up now. The first time a label is met its place is found; later a label of a widget asks for
-- that widget alone, and one that its redraw measures asks for nothing (the redraw that wrote it has measured it).
function F.Meet(fs)
    local f = known[fs]
    if f == nil then
        local ok, w, kind = pcall(Class, fs)
        if not ok then w, kind = nil, nil end
        f = w or false
        known[fs] = f
        if w then widgets[w] = kind end
        if kind == "redraw" and not busy then redraw = true Soon() end
    end
    if f then todo[f] = true Soon() end
end

-- Ours went in or out everywhere: all of them.
function F.All()
    if next(widgets) == nil then return end
    all, redraw = true, true
    Soon()
end

function F.Count()                                 -- for the checks
    local n = 0
    for _ in pairs(widgets) do n = n + 1 end
    return n
end
