-- UADD - GearQuest Forever: the room of a button's label (lesson 5 again, 2026-12-20). Split out of Window.lua.
--   * Ours is taken inside its button's width as drawn, or when no wider than its English x1.05 + 2 (never worse
--     than the English).
--   * A room it cannot tell yet (before its layout: width nil or 0) is never a final no: asked again a little
--     later, 5 times at most, not in combat.
--   * Each final no says why while /uadd missed on (U.Lost, lesson 108).

local _, ns = ...
local U = UADD
local G = ns.Glued

local R = {}
ns.Room = R

local PAD = 16                                      -- a button's label: its width less this (as its own layout)
local waitN, waiting = 0, false

function R.StrWidth(fs)
    local ok, s = pcall(fs.GetStringWidth, fs)
    return ok and type(s) == "number" and s or nil
end

local function Later()
    if waiting or waitN >= 5 or not C_Timer or not C_Timer.After then return end
    waiting, waitN = true, waitN + 1
    local function Again()
        if U.AfterCombat(Again) then return end
        waiting = false
        if ns.On() and G.InForce() and ns.Window then U.SafeCall(ns.Window.Sync, true) end
    end
    C_Timer.After(2, Again)
end

-- true: ours fits; false: too wide (final); nil: the room is not known yet (asked again). enW: the English as drawn,
-- when known.
function R.Fits(fs, box, enW)
    if not box then return true end
    local s = R.StrWidth(fs)
    if not s then return nil end
    local okW, w = pcall(box.GetWidth, box)
    local room = okW and type(w) == "number" and w > 0 and w - PAD or nil
    if room and s <= room then waitN = 0 return true end
    if enW and s <= enW * 1.05 + 2 then return true end
    if room then waitN = 0 return false end
    Later()
    return nil
end

-- Ours did not fit: its English stays, and the record says why. Nothing is said for a room not known yet.
function R.Lost(fs, en, fit)
    if fit == false then U.Lost("gq", en, "width", fs) end
end
