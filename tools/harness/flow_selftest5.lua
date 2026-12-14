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
    U.MissedModule("stmember", { roots = { "StMemberFrame" },
        test = function(t) return t == "Member gizmo" or t == "Member widget" end })
    local f = CreateFrame("Frame", "StMemberFrame", UIParent)
    f:SetSize(300, 200)
    f:Show()
    fm.frame = f
    fm.fs = M.Driven(f, "Гаджет родини", "Member gizmo", "both", nil, "member", FmOn)
    -- The owner's run of 2026-12-14: a label the core fonted once (our object, U.FontWatch), then its own game object
    -- put back while the text stays Ukrainian (the addon's SetFontObject): the member draws it, ours is gone.
    fm.back = M.Driven(f, "Віджет родини", "Member widget", "both", nil, "member", FmOn)
    fm.took = U.CyrOnLocked(fm.back) == true and U.OurObject(fm.back:GetFontObject())
    fm.back:SetFontObject(GameFontNormal)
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
    local back = fm.back
    local drawnBack = back:GetFont() == "Fonts\\FRIZQT___CYR.TTF" and back:GetFontObject() == nil
    Res(out, "st 11b a label ours left (its game object back, the member draws it): held, never fonted, no failure",
        fm.took and drawnBack and h.result ~= "fail" and (h.never or 0) >= 2,
        ("took %s drawn %s %s never %s: %s"):format(tostring(fm.took), tostring(drawnBack), tostring(h.result),
        tostring(h.never), M.Lines(h.lines)))
    H.MemberOff()
    -- 11c, lesson 48: the addon's SetFont(fs:GetFont()) pins our file on a label ours is on; should the client then
    -- report no object (unknown; wow_fontfam.lua models it on tip lines only), ours is still drawn: still UADD's font.
    local pin = fm.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    pin:SetText("Шпилька")
    local took = U.CyrOnLocked(pin) == true
    local okP = pcall(function() pin:SetFont(pin:GetFont()) end)
    rawset(pin, "__fontObject", nil)                -- as H.setFontClearsObject: the client reports no object
    local p = pin:GetFont()
    Res(out, "st 11c our file pinned by the addon's SetFont, no object reported: still UADD's font",
        took and okP and U.IsCyrFont(p) and pin:GetFontObject() == nil and U.FontWatched(pin) == true,
        ("took %s set %s %s %s watched %s"):format(tostring(took), tostring(okP), tostring(p),
        tostring(pin:GetFontObject()), tostring(U.FontWatched(pin))))
    pin:Hide()
    fm.frame:Hide()
    H.step(0.016)
    return out
end
