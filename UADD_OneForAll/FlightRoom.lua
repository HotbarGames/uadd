-- UADD - OneForAll: the room of its flight bar's line below (Flights.lua `paint`, `bar.next`) when no time stands under
-- its clock (the destination's zone alone, "Landing at <stop>"). Called by Cards.lua W.FlightNext. Nothing of
-- OneForAll's is written but that label's width, and only while ours shows on it.
--
-- The owner's shot of 2026-12-20: the zone line stayed English under «Каплиця Надії С…». OneForAll gives both lines
-- the room its time column leaves (`room` = its width less the icon, the button and the clock's width, set each second
-- after the texts), so a zone of ours wider than its English by more than 5% never fit (ClassicUA's «Східні Зачумлені
-- землі», about 101 px at size 10, in about 98). Only its next stop's time (`bar.ntime`) stands under the clock, and it
-- is empty on these lines: there the line may run on under the clock, up to its button (the room with the clock's width
-- given back). Words never shrink (lesson 5); a line that does not fit even there stays English.
-- Each second OneForAll sets its width again after the text: a SetWidth post-hook puts the wider room back while ours
-- shows and its time is empty; a SetText post-hook does it at once when ours comes back (the key's release, "on"), and
-- gives OneForAll's room back when ours leaves (held, off). Hooks per object (lesson 12), a cheap first test, their
-- work in U.SafeCall (lesson 49).

local _, ns = ...
local U = UADD
local R = {}
ns.Words.FlightRoom = R

-- bar.next -> { uk = ours, bar = its bar, w = the width we set }; its one bar is made once and kept (Flights.lua
-- makeBar), so plain tables (no metatables in this module: test_ofa_text Guards)
local wide, hooked = {}, {}
local busy = false                                 -- our own SetWidth runs the hook again

local function Num(f, m)                           -- f:m() as a plain number, else nil (lesson 98)
    if type(f) ~= "table" then return nil end
    local fn = f[m]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, f)
    if not ok or U.Secret(v) or type(v) ~= "number" then return nil end
    return v
end

-- The room up to its button: OneForAll's own room (its place line's width, set with the same value) with the clock's
-- width given back. nil: not its bar (no place line or clock), or no width set yet.
function R.Room(bar)
    if type(bar) ~= "table" then return nil end
    local base = Num(rawget(bar, "dest"), "GetWidth")
    local tw = Num(rawget(bar, "text"), "GetStringWidth")
    if not base or base <= 0 or not tw or tw < 0 then return nil end
    return base + tw
end

local function NoTime(bar)                         -- its next stop's time is empty now
    local nt = rawget(bar, "ntime")
    if type(nt) ~= "table" or type(nt.GetText) ~= "function" then return false end
    local ok, t = pcall(nt.GetText, nt)
    if not ok then return false end
    if t == nil then return true end
    return U.Plain(t) == ""
end

local function Set(fs, w)
    busy = true
    local ok, err = pcall(fs.SetWidth, fs, w)
    busy = false
    if not ok then error(err, 0) end
end

local function Check(fs)
    local e = wide[fs]
    if not e then return end
    local ok, t = pcall(fs.GetText, fs)
    local now = ok and U.Plain(t) or nil
    if now == e.uk and ns.On() and NoTime(e.bar) then
        local room = R.Room(e.bar)
        if room and room ~= Num(fs, "GetWidth") then Set(fs, room) e.w = room end
    elseif e.w and e.w == Num(fs, "GetWidth") then  -- ours left: OneForAll's room back (its place line's)
        local base = Num(rawget(e.bar, "dest"), "GetWidth")
        e.w = nil
        if base and base > 0 then Set(fs, base) end
    end
end

local function OnWidth(fs) if not busy and wide[fs] then U.SafeCall(Check, fs) end end
local function OnText(fs) if wide[fs] then U.SafeCall(Check, fs) end end

-- ours (uk) takes the wider room on bar.next (fs) of its bar; installed only from W.FlightNext, so only while on
function R.Note(fs, bar, uk)
    local e = wide[fs]
    wide[fs] = { uk = uk, bar = bar, w = e and e.w }
    if not hooked[fs] and type(hooksecurefunc) == "function" then
        hooked[fs] = true
        hooksecurefunc(fs, "SetWidth", OnWidth)
        hooksecurefunc(fs, "SetText", OnText)
    end
end
