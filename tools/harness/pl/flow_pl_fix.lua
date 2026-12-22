-- Steps 18-21 of flow_pl.py (the review fixes of 2026-12-12, the fan cost of 2026-12-13), each on a fresh game: the
-- Search results built again on Enter (labels reused), a prompt whose message cannot show ours, the player's own texts
-- in options and cooltips, no walker of ours on new frames before Plater's windows exist.
local H = HARNESS
local M, R = H.pl, H.pl.R
local h = M.h
local CyrFont, Res, Show, Uadd, Cyr, Drawn, UK = h.CyrFont, h.Res, h.Show, h.Uadd, h.Cyr, h.Drawn, h.UK
local S, ns, T

-- Each pooled result label: a header shows whole Ukrainian in a Cyrillic font or whole English; nothing else Cyrillic.
local function Results(labels)
    local bad = {}
    for i, fs in ipairs(labels) do
        local t = fs:GetText()
        if Cyr(t) and not CyrFont(fs) then bad[#bad + 1] = i .. " font: " .. t end
    end
    for _, d in ipairs(Drawn()) do bad[#bad + 1] = d end
    return bad
end

R[18] = function()
    M.inject()
    local out = {}
    S.OpenOptions() M.wait(0.6)
    S.Select(4) M.wait(0.5)
    local bad = Results(S.Search(1))
    Res(out, "search Enter, round 1 (a header on a new label): no Cyrillic in a Latin font, at once", #bad == 0, Show(bad))
    M.wait(0.5)
    bad = Results(S.Search(2))
    Res(out, "search Enter again (a header on the label a setting had, one on a new label): none at once", #bad == 0, Show(bad))
    M.wait(0.5)
    local labels = S.Search(2)
    local t1, t3 = labels[1]:GetText(), labels[3]:GetText()
    Res(out, "the reused label's header: whole Ukrainian in a Cyrillic font, or whole English",
        (t1 == UK.tab2 and CyrFont(labels[1])) or t1 == T.tab2, tostring(t1))
    Res(out, "the new label's header: whole Ukrainian in a Cyrillic font, or whole English",
        (t3 == UK.tab3 and CyrFont(labels[3])) or t3 == T.tab3, tostring(t3))
    Uadd("off")
    bad = Results(S.Search(1))
    Res(out, "off: a search draws no Cyrillic in a Latin font", #bad == 0, Show(bad))
    Uadd("on")
    return out
end

-- The prompt's message is a Plater text, but its font cannot take ours (both font helpers fail on it): the message stays
-- English, and so must the buttons and title.
R[19] = function()
    M.inject()
    local out, U = {}, UADD
    local onLocked, onOwn = U.CyrOnLocked, U.CyrOnOwn
    local function Msg(fs) return S.prompt and fs == S.prompt.prompt end
    U.CyrOnLocked = function(fs, ...) if Msg(fs) then return false end return onLocked(fs, ...) end
    U.CyrOnOwn = function(fs, ...) if Msg(fs) then return false end return onOwn(fs, ...) end
    S.PromptPlater() M.wait(0.3)
    local t = S.PromptTexts()
    U.CyrOnLocked, U.CyrOnOwn = onLocked, onOwn
    Res(out, "a Plater prompt whose message cannot be ours: message, buttons and title whole English",
        t[1] == T.promptPlater and t[2] == T.yes and t[3] == T.no and t[4] == T.promptTitle, Show(t))
    Res(out, "no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    S.PromptClose()
    S.PromptPlater() M.wait(0.3)
    t = S.PromptTexts()
    Res(out, "the same prompt with fonts that work: whole ours", t[1] == UK.promptPlater and t[2] == UK.yes and t[3] == UK.no
        and t[4] == UK.promptTitle, Show(t))
    S.PromptClose()
    return out
end

-- Lesson 13: a script's desc and its option's name and desc, typed exactly as texts of ours, stay as typed on its page
-- and in its row's cooltip; a script renamed to one of our texts stays as typed when the list is drawn again.
R[20] = function()
    M.inject()
    local out = {}
    S.OpenScripts() M.wait(0.8)
    local sc = S.opt.scripts
    Res(out, "a script's option name and desc stay as typed, in Plater's font",
        sc.optName:GetText() == T.dropdown and sc.optDesc:GetText() == T.tipLine and sc.optName:GetFont() == S.FRIZ
        and sc.optDesc:GetFont() == S.FRIZ, Show({ tostring(sc.optName:GetText()), tostring(sc.optDesc:GetText()) }))
    S.ScriptTip(1) M.wait(0.3)
    local tips = S.Tips()
    Res(out, "a script row's cooltip: its name and desc stay as typed", tips[1] == T.label and tips[2] == T.demandText, Show(tips))
    S.Cool:Hide()
    S.RenameScript(2, T.modeB) M.wait(0.1)
    S.RedrawScripts() M.wait(0.3)
    local name = sc.rows[2].name
    Res(out, "a script just renamed to a text of ours stays as typed", name:GetText() == T.modeB and name:GetFont() == S.FRIZ,
        tostring(name:GetText()))
    Res(out, "the same English elsewhere is still ours", S.opt.dropLabel.widget:GetText() == UK.dropdown, S.opt.dropLabel.widget:GetText())
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    -- Chaos idle (lesson 84): a walk with nothing changed (one put off by a fight ends later) asks no Translate, also
    -- for the player's names (never kept by the walker: a rename must be seen).
    local Wd, n = ns.Words, 0
    local tr = Wd.Translate
    Wd.Translate = function(...) n = n + 1 return tr(...) end
    ns.Screen.W.Later() M.wait(0.5)
    Wd.Translate = tr
    Res(out, "a walk again with nothing changed: no Translate (the player's names too)", n == 0, n .. " calls")
    Res(out, "after it, the renamed script still as typed", name:GetText() == T.modeB, tostring(name:GetText()))
    return out
end

-- Lesson 84 (fan cost, 2026-12-13): before a window of Plater's exists no walker of ours runs on the frames the game
-- makes (Wake.lua: the screen and prompt walkers wake at their first window, the cooltip's at its first Plater host).
-- Counted: line events in UADD/Walk.lua while other frames are made (nameless, named, one named Plater but no root).
local function WalkLines(fn)
    local n, gi, find = 0, debug.getinfo, string.find
    local hook, mask, count = debug.gethook()
    debug.sethook(function()
        local s = gi(2, "S").source
        if s and (find(s, "UADD/Walk.lua", 1, true) or find(s, "UADD/WalkFan.lua", 1, true)) then n = n + 1 end
    end, "l")
    local ok, err = pcall(fn)
    if hook then debug.sethook(hook, mask, count) else debug.sethook() end
    if not ok then error(err, 0) end
    return n
end
local function Others(k)
    for i = 1, k do
        local f = CreateFrame("Frame", (i % 4 == 0) and ("BenchOtherFrame" .. i) or nil, UIParent)
        f:CreateFontString(nil, "OVERLAY", "GameFontNormal"):SetText("Wobble row " .. i)
    end
    CreateFrame("Frame", "PlaterScanTooltipBench", UIParent)
end
R[21] = function()
    M.inject()
    local out, Wk = {}, ns.Wake
    local n = WalkLines(function() Others(200) end)
    Res(out, "no window of Plater's yet: 200 frames of others run no line of a walker", n == 0, n .. " lines")
    Res(out, "the screen and prompt walkers asleep", not Wk.Awake("screen") and not Wk.Awake("prompt"))
    S.OtherTip(T.tipLine) M.wait(0.3)
    n = WalkLines(function() Others(50) end)
    Res(out, "another addon's cooltip shown: still no line of a walker on new frames", n == 0, n .. " lines")
    S.Cool:Hide()
    S.OpenOptions() M.wait(0.6)
    Res(out, "its options window made: the screen walker awake, ours shown", Wk.Awake("screen") and ns.Screen.Count() > 0,
        tostring(ns.Screen.Count()))
    return out
end

for n = 18, 21 do
    local f = R[n]
    R[n] = function()
        if not M.S then M.inject() end
        S, ns, T = M.S, M.ns, M.T
        return f()
    end
end
