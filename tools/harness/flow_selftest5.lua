-- Lua step 11 for flow_selftest.py, after flow_selftest4.lua (its HARNESS.st, helpers) and family_member.lua.
-- 11: the owner's run of 2026-12-11 failed DeleteCheapestItem's and OneForAll's labels "held, English not in UADD's
--     font": labels on a game family object that UADD never fonted. The client draws their Ukrainian in the family's
--     Cyrillic member and reports that file with no object (family_member.lua), so the self-test took the game's
--     member for UADD's font. Such a label held is counted as never fonted, no failure; one UADD fonted still is.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD

local fm = { on = true }
local function FmOn() return fm.on end

local function Setup()
    if fm.frame then fm.frame:Show() H.step(0.05) return end
    U.RegisterModule("stmember", { title = "stmember", Status = function() return "on" end,
        Command = function(word) if word == "off" then fm.on = false elseif word == "on" then fm.on = true end end })
    U.MissedModule("stmember", { roots = { "StMemberFrame" }, test = function(t) return t == "Member gizmo" end })
    local f = CreateFrame("Frame", "StMemberFrame", UIParent)
    f:SetSize(300, 200)
    f:Show()
    fm.frame = f
    fm.fs = M.Driven(f, "Гаджет родини", "Member gizmo", "both", nil, "member", FmOn)
    H.step(0.05)
end

R[11] = function()
    local out = {}
    H.MemberOn()
    Setup()
    local fs = fm.fs
    local o = fs:GetFontObject()
    local drawn = fs:GetFont() == "Fonts\\FRIZQT___CYR.TTF" and o == nil
    local rec = M.Run("stmember")
    local m = rec.modules.stmember or {}
    local h = m.hold or {}
    Res(out, "st 11 a label its game family draws in its Cyrillic member: held, counted as never fonted, no failure",
        drawn and m.how == "sweep" and h.result ~= "fail" and (h.never or 0) >= 1 and fm.on,
        ("%s %s %s never %s: %s"):format(tostring(drawn), tostring(m.how), tostring(h.result), tostring(h.never),
        M.Lines(h.lines)))
    H.MemberOff()
    fm.frame:Hide()
    H.step(0.016)
    return out
end
