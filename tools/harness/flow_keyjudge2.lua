-- Lua steps for flow_keyjudge.py, part 2 (run after flow_keyjudge.lua, which has setup and the helpers M.*): steps
-- 7-12, the review's fixes (2026-12-10), and shake(seed), the chaos recipe (chaos_more.py).
local H = HARNESS
local M = H.kj
local R = M.R
local O = H.ofa
local Res = O.h.Res
local Key, Rec, Fails, Has, Count, Pin, HideAll = M.Key, M.Rec, M.Fails, M.Has, M.Count, M.Pin, M.HideAll
local LATIN = M.LATIN

-- 7: changes that are not the key's doing fail nothing (review, 2026-12-10: a FontString judged by identity only):
-- a live label that turns to another Ukrainian; a row the wheel reused (held English in a Latin file, then another
-- row's Ukrainian); a row left with another English we have words for; an English left that no module has words for
-- (a format line, lesson 71); the tooltip moved to another owner showing the same Ukrainian.
R[7] = function()
    local out, U = {}, UADD
    UADD_DB.health.keyjudge = nil
    M.Label(Pin("OneForAllMapPinKJv"), "Лічильник один", "Лічильник два", "swap")
    M.Label(Pin("OneForAllMapPinKJr"), "Рядок А", "Row A", "latin", "Рядок Б")
    M.Label(Pin("OneForAllMapPinKJp"), "Рядок В", "Row one", "swap", "Row two")
    M.Label(Pin("OneForAllMapPinKJw"), "Формат", "Format line 5", "stuck")
    local tipOwner = Pin("OneForAllMapPinKJo")
    GameTooltip:SetOwner(tipOwner, "ANCHOR_NONE")
    GameTooltip:AddLine("Тиха підказка")
    GameTooltipTextLeft1:SetFont(U.CyrFontPath(), 12, "")
    GameTooltip:Show()
    O.wait(0.1)
    Key(true)
    O.wait(0.3)                                             -- switched; the mouse moves to another addon's button
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    GameTooltip:AddLine("Тиха підказка")
    GameTooltipTextLeft1:SetFont(U.CyrFontPath(), 12, "")
    GameTooltip:Show()
    O.wait(1.5)
    Key(false)
    O.wait(2.5)
    M.gen = M.gen + 1
    Res(out, "kj 7 a live label turning to another Ukrainian is no fail", not Has("held-uk", "OneForAllMapPinKJv.FontString"),
        Fails())
    Res(out, "kj 7 a reused row (held English in a Latin file, another Ukrainian after) is no fail",
        not Has("held-font", "OneForAllMapPinKJr.FontString"), Fails())
    Res(out, "kj 7 a row left with another English is no fail", not Has("back-en", "OneForAllMapPinKJp.FontString"), Fails())
    Res(out, "kj 7 an English no module has words for is no fail", not Has("back-en", "OneForAllMapPinKJw.FontString"),
        Fails())
    Res(out, "kj 7 the tooltip moved to another owner is no fail", not Has("held-uk"), Fails())
    Res(out, "kj 7 nothing failed", Count() == 0, Fails())
    GameTooltip:Hide()
    HideAll({ "OneForAllMapPinKJv", "OneForAllMapPinKJr", "OneForAllMapPinKJp", "OneForAllMapPinKJw", "OneForAllMapPinKJo" })
    UADD_DB.health.keyjudge = nil
    return out
end

-- 8: tabs moved for a while, or by the player's click, are no fail.
R[8] = function()
    local out, U = {}, UADD
    UADD_DB.health.keyjudge = nil
    local t1 = Pin("OneForAllMapPinKJc")
    t1.selectedTab = 1
    local gen = M.gen
    local function Flick()                                  -- held: the tab moves; 1 s after the release it is back
        if gen ~= M.gen then return end
        if U.originalShown then t1.selectedTab = 2 end
        C_Timer.After(0.05, Flick)
    end
    Flick()
    M.press(1.5, 0.05)
    M.gen = M.gen + 1
    O.wait(0.95)
    t1.selectedTab = 1
    O.wait(2)
    Res(out, "kj 8 a tab back 1 s after the release is no fail (looked at again)", not Has("page"), Fails())
    t1:Hide()
    local t2 = Pin("OneForAllMapPinKJk")
    t2.selectedTab = 1
    Key(true)
    O.wait(0.6)
    H.fire("GLOBAL_MOUSE_DOWN", "LeftButton")               -- the player clicks the tab while holding the key
    t2.selectedTab = 3
    O.wait(1.0)
    Key(false)
    O.wait(3)
    Res(out, "kj 8 a tab the player clicked during the press is no fail", not Has("page"), Fails())
    t2:Hide()
    UADD_DB.health.keyjudge = nil
    return out
end

-- 9: a quick tap, then a press within 1 s: the press looks again (a label made after the tap is judged).
R[9] = function()
    local out = {}
    UADD_DB.health.keyjudge = nil
    Key(true)
    O.wait(0.1)
    Key(false)                                              -- a tap: no switch
    local f = Pin("OneForAllMapPinKJn")
    M.Label(f, "Новий гаджет", "New gizmo", "never")
    O.wait(0.1)
    M.press(1.8)
    M.gen = M.gen + 1
    Res(out, "kj 9 a press right after a tap looks again: a label made after the tap is judged",
        Has("held-uk", "OneForAllMapPinKJn.FontString") ~= nil, Fails())
    f:Hide()
    UADD_DB.health.keyjudge = nil
    return out
end

-- 10: a record of an older UADD version starts again; `/uadd missed clear` wipes it.
R[10] = function()
    local out = {}
    local old = { v = 1, ver = "0.0.1-old", presses = 9, looked = 9, held = 9, back = 9, short = 0, stopped = 0,
                  dropped = 3, fails = {} }
    for i = 1, 20 do old.fails[i] = { kind = "held-uk", path = "Old" .. i, n = 1, at = 0 } end
    UADD_DB.health.keyjudge = old
    local f = Pin("OneForAllMapPinKJu")
    M.Label(f, "Свіжий гаджет", "Fresh gizmo", "never")
    M.press(1.8)
    M.gen = M.gen + 1
    local r = Rec()
    Res(out, "kj 10 a new UADD version starts the record again", r.ver == UADD.version and r.presses == 1
        and Has("held-uk", "OneForAllMapPinKJu.FontString") ~= nil and not Has("held-uk", "Old1"),
        tostring(r.ver) .. " presses " .. tostring(r.presses) .. " " .. Fails())
    f:Hide()
    SlashCmdList.UADD("missed clear")
    Res(out, "kj 10 /uadd missed clear wipes the record", UADD_DB.health.keyjudge == nil, Fails())
    return out
end

-- 11: a fail in a chat frame keeps no text (another player's words), only its path and font.
R[11] = function()
    local out = {}
    UADD_DB.health.keyjudge = nil
    local f = Pin("OneForAllMapPinKJq")
    M.Label(Pin("ChatFrameKJ", f), "Чат гаджет", "Chat gizmo", "stuck")
    M.press(1.8)
    M.gen = M.gen + 1
    local e = Has("back-en")
    Res(out, "kj 11 a chat frame's fail: found, no text kept", e and tostring(e.path):find("ChatFrameKJ", 1, true)
        and e.text == nil, Fails())
    f:Hide()
    UADD_DB.health.keyjudge = nil
    return out
end

-- 12: the key going down while typing starts no look.
R[12] = function()
    local out = {}
    M.focus = {}
    Key(true)
    O.wait(0.1)
    local p = UADD.KeyJudgeParts.Press()
    Key(false)
    O.wait(0.3)
    M.focus = nil
    Res(out, "kj 12 typing: the key going down starts no look", p == nil, tostring(p))
    return out
end

-- 13: secret answers (lesson 98; UADD 1.6.1, 2026-12-16: an addon frame's IsVisible gave a secret boolean and
-- KeyJudgeLook's `ok and yes` threw). H.SecretValue() (wow_api2.lua) is truthy here, as no boolean test can throw in
-- plain Lua: a read that skips U.Secret / U.Yes takes it as "yes". Each read must take it as the safe "no".
R[13] = function()
    local out, J, F = {}, UADD.KeyJudgeParts, UADD.WalkFrames
    local Sv = H.SecretValue
    local odd = {
        IsVisible = function() return Sv() end, IsShown = function() return Sv() end,
        IsForbidden = function() return Sv() end, IsProtected = function() return Sv(), Sv() end,
        selectedTab = Sv(),
    }
    Res(out, "kj 13 a secret IsVisible: J.Visible says not shown", J.Visible(odd) == false, tostring(J.Visible(odd)))
    Res(out, "kj 13 a secret IsShown: J.Shown says not shown", J.Shown(odd) == false, tostring(J.Shown(odd)))
    Res(out, "kj 13 a secret selectedTab: J.Tab says none", J.Tab(odd) == nil, tostring(J.Tab(odd)))
    Res(out, "kj 13 a secret IsVisible: F.Visible says not shown", F.Visible(odd) == false, tostring(F.Visible(odd)))
    Res(out, "kj 13 a secret IsForbidden: F.Forbidden says forbidden", F.Forbidden(odd) == true, "")
    Res(out, "kj 13 a secret IsProtected: F.Protected says protected", F.Protected(odd) == true, "")
    local tip = { GetUnit = function() return Sv(), Sv() end, GetOwner = function() return Sv() end,
                  IsVisible = function() return true end }
    Res(out, "kj 13 a secret unit on the tooltip: J.TipUnit says a unit (no text kept)",
        J.TipUnit({ tipFrame = tip }) == true, "")
    local ok, same = pcall(J.TipSame, { tip = { true }, tipFrame = tip, tipOwner = Sv() }, 1)
    Res(out, "kj 13 a secret tooltip owner: J.TipSame says not the same, no error", ok and same == false, tostring(same))
    -- a press over a module window whose IsVisible is secret: not looked at, no fail, no error
    UADD_DB.health.keyjudge = nil
    local f = Pin("OneForAllMapPinKJs")
    M.Label(f, "Таємний гаджет", "Stuck gizmo", "stuck")
    f.IsVisible = function() return Sv() end
    local before, reported = #H.errors, UADD.ReportedCount()
    M.press(1.8)
    M.gen = M.gen + 1
    f.IsVisible = nil
    f:Hide()
    Res(out, "kj 13 a press over a window with a secret IsVisible: not looked at, no fail", Count() == 0, Fails())
    Res(out, "kj 13 a press over a window with a secret IsVisible: no error",
        #H.errors == before and UADD.ReportedCount() == reported, (H.errors[before + 1] or {}).msg)
    -- Guard.lua's keyboard look (Unseen): a typed-in box with no parent, no size, a secret IsVisible is seen
    local e = CreateFrame("EditBox")
    e:SetAutoFocus(false) e:SetSize(0, 0) e:SetFocus()
    e.IsVisible = function() return Sv() end
    O.wait(2.5)
    Res(out, "kj 13 a typed-in box with a secret IsVisible: the guard keeps its keyboard",
        GetCurrentKeyBoardFocus() == e, tostring(GetCurrentKeyBoardFocus()))
    e.IsVisible = nil
    e:ClearFocus() e:Hide()
    UADD_DB.health.keyjudge = nil
    return out
end

-- The chaos recipe (lesson 21): 300 random acts. Returns a problem text, or nil.
function M.shake(seed)
    local U = UADD
    math.randomseed(seed)
    local f = Pin("OneForAllMapPinKJx")
    local labels, held, fight = {}, false, false
    local big = string.rep("Гаджет ", 3000)
    local odd = { "", " ", big, "|cffff0000Червоний|r", "Half Гаджет", "\208\176", "\0", "%s %d", "|T:0|t" }
    local reported = U.ReportedCount()
    local acts = { "press", "release", "release", "wait", "wait", "label", "odd", "throw", "fight", "missed", "hide",
                   "tip", "kill", "tab", "click" }
    for _ = 1, 300 do
        local a = acts[math.random(#acts)]
        if a == "press" or a == "release" then
            held = a == "press"
            Key(held)
        elseif a == "wait" then O.wait(math.random() * 1.5)
        elseif a == "label" then
            local hows = { "never", "latin", "stuck", "late", "swap" }
            labels[#labels + 1] = M.Label(f, "Гаджет", ({ "Gizmo", "Stuck gizmo", "Гаджет два" })[math.random(3)],
                hows[math.random(5)], math.random() < 0.3 and "Row two" or nil)
        elseif a == "odd" and labels[1] then
            local fs = labels[math.random(#labels)]
            fs:SetText(odd[math.random(#odd)])
            if math.random() < 0.3 then fs:SetFont(LATIN, 12, "") end
        elseif a == "throw" and labels[1] then
            local fs = labels[math.random(#labels)]
            local m = ({ "GetText", "GetFont", "IsVisible", "GetParent", "GetFontObject" })[math.random(5)]
            rawset(fs, m, function() error("chaos: " .. m) end)
        elseif a == "fight" then
            fight = not fight
            H.combat = fight
            H.fire(fight and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        elseif a == "missed" then SlashCmdList.UADD(({ "missed off", "missed on", "missed clear" })[math.random(3)])
        elseif a == "hide" then
            if OneForAllFrame:IsShown() then OneForAllFrame:Hide() else OneForAllFrame:Show() end
        elseif a == "tip" then
            GameTooltip:SetOwner(math.random() < 0.5 and f or UIParent, "ANCHOR_NONE")
            GameTooltip:AddLine(odd[math.random(#odd)])
            GameTooltip:Show()
        elseif a == "kill" then UADD_DB.health.keyjudge = ({ nil, "x", { fails = "x" }, { v = 1, fails = 7 },
            { v = 1, ver = U.version, fails = 7 } })[math.random(5)]
        elseif a == "tab" then f.selectedTab = ({ 1, 2, "x", nil })[math.random(4)]
        elseif a == "click" then H.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
        end
        O.wait(0.02)
    end
    Key(false)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    SlashCmdList.UADD("missed on")
    O.wait(4)
    M.gen = M.gen + 1
    for _, fs in ipairs(labels) do pcall(fs.SetText, fs, "") end     -- the odd labels ("\208") leave no box behind
    f:Hide()
    local r = Rec()
    local n = 0
    for _, e in ipairs(type(r.fails) == "table" and r.fails or {}) do
        n = n + 1
        if type(e) ~= "table" or #tostring(e.text) > 60 or #tostring(e.path) > 120 then return "a fail too big: " .. Fails() end
    end
    if n > 20 then return "fails past the bound: " .. n end
    if U.ReportedCount() ~= reported then return ("%d errors reported"):format(U.ReportedCount() - reported) end
    if U.originalShown then return "the key still shown" end
    return nil
end
