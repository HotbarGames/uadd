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
    -- 11d (2026-12-16): the core pinned our file by hand, then an object went on and the client drew the game family
    -- again (model: the hand-set file dropped, no hook sees it); the member draws the Ukrainian in our file, no object.
    -- The old mark (`hand`, cleared only by SetFont) took that label for ours: "held, English not in UADD's font".
    local st = fm.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    st:SetText("Застарілий знак")
    H.MemberOn()
    pcall(U.SetFontSelf, st, U.CyrFontPath(), 12, "")
    local was = U.FontWatched(st)
    st:SetFontObject(GameFontNormal)
    H.Widget.SetFont(st, "Fonts\\FRIZQT__.TTF", 12, "")   -- the client's own drop, past every hook
    rawset(st, "__hand", nil)
    local drawn = st:GetFont() == "Fonts\\FRIZQT___CYR.TTF" and st:GetFontObject() == nil
    Res(out, "st 11d an object put on since our hand-set file, the member draws it: not UADD's font",
        was == true and drawn and U.FontWatched(st) == false,
        ("pinned %s drawn %s watched %s"):format(tostring(was), tostring(drawn), tostring(U.FontWatched(st))))
    H.MemberOff()
    st:Hide()
    -- 11e: the same through a take (U.CyrOnOwn): the label's one SetFontObject hook is U.Hooks' (a frame later),
    -- which ends the mark too; FontReadBack puts no second hook on (ALF's off/on x100 memory, step 11).
    local tk = fm.frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    tk:SetText("Знак через узяття")
    H.MemberOn()
    local took = U.CyrOnOwn(tk, { own = true, size = 12, flags = "" }) == true
    H.step(0.05)
    local was2, hooked = U.FontWatched(tk), U.Hooks.Hooked(tk)
    tk:SetFontObject(GameFontNormal)
    H.Widget.SetFont(tk, "Fonts\\FRIZQT__.TTF", 12, "")
    rawset(tk, "__hand", nil)
    Res(out, "st 11e a take's hand-set file, then an object: U.Hooks' one hook ends the mark, not UADD's font",
        took and was2 == true and hooked and U.FontWatched(tk) == false,
        ("took %s pinned %s hooked %s watched %s"):format(tostring(took), tostring(was2), tostring(hooked),
        tostring(U.FontWatched(tk))))
    H.MemberOff()
    tk:Hide()
    fm.frame:Hide()
    H.step(0.016)
    return out
end
