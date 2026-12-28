-- Lua helpers for flow_font_sweep.py, part 5 (docs/LESSONS18.md lesson 114): a font the addon sets on ONE text of ours,
-- by hand or by its object, is ours again in the same call (UADD/Hooks.lua, UADD/OwnFont.lua U.OwnHand). Run after
-- flow_font_sweep_own2.lua, before the game starts. Every text and file name is made up. Each M.<step>() returns a list
-- of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Pump = M.h.Bad, M.h.Name, M.h.Pump
local S = M.s
local HasCyr, Start, Face = S.HasCyr, S.Start, S.Face
local LATIN, CYRFILE, FRAME = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF", 1 / 60
local FRIZ, SHORT = M.h.FRIZ, "Ні"                               -- under 3 Cyrillic letters: the box guard judges it not

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function Text(o, text, parent)
    local fs = (parent or FlowSweep):CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(o)
    fs:SetText(text or M.UK)
    return fs
end
-- A text of each road: `note`d on the addon's own Cyrillic object, or with our font on it (`kept`: its module's record).
local kept = {}
local function Noted(text)
    local fs = Text(FlowSweepCyrFont, text)
    return fs, UADD.OwnCyr(fs)
end
local function Taken(text, o)
    local fs = Text(o or GameFontNormal, M.EN)
    UADD.CyrFix(fs, kept)
    fs:SetText(text or M.UK)
    return fs
end
local function Off(fs)                                            -- as a module does: English, then its font
    fs:SetText(M.EN)
    UADD.CyrUnfix(fs, kept)
end
local function Is(fs, path, size)
    local p, s = fs:GetFont()
    return p == path and s == size
end

-- ── 23 a file by hand on one text: no box in the same call; off: that file is back ───────────────────────────
function M.handFile()
    local bad = {}
    Start()
    Pump(1)
    local fonts = { unknown = LATIN, known = FRIZ, ["one with Cyrillic we do not know"] = "Interface\\AddOns\\FlowSweep\\Own.ttf" }
    H.fontFiles[("Interface\\AddOns\\FlowSweep\\Own.ttf"):lower()] = true
    for name, file in pairs(fonts) do
        local n, t, same = Noted(), Taken(), Taken()
        local size = select(2, GameFontNormal:GetFont())
        Pump(0.1)
        n:SetFont(file, 13, "")                                  -- 13: its object's own size too
        t:SetFont(file, 14, "")
        for _ = 1, 2 do same:SetFont(file, size, "") end         -- twice the same: ours by hand (Hooks.lua H.Same)
        Bad(bad, not Boxes(same), "a file by hand at its object's size, " .. name .. ": boxes at once")
        Off(same)
        Bad(bad, Is(same, file, size), "off, " .. name .. ": the object's size, not its file: " .. tostring((same:GetFont())))
        Bad(bad, not Boxes(n) and not Boxes(t), "a file by hand, " .. name .. ": boxes at once")
        Bad(bad, HasCyr(n:GetText()) and HasCyr(t:GetText()), "a file by hand, " .. name .. ": English")
        n:SetText(M.EN)
        Off(t)
        Pump(1.2)
        Bad(bad, Is(n, file, 13), "off, " .. name .. ": a noted text has not its file: " .. tostring((n:GetFont())))
        Bad(bad, Is(t, file, 14), "off, " .. name .. ": a text of ours has not its file: " .. tostring((t:GetFont())))
    end
    local fs, _, at = Text(GameFontNormal, M.EN), GameFontNormal:GetFont()     -- a file by hand before us, then its object's
    fs:SetFont(FRIZ, 20, "")
    UADD.CyrFix(fs, kept)
    fs:SetText(M.UK)
    Pump(0.1)
    fs:SetFont(FRIZ, at, "")
    Bad(bad, not Boxes(fs), "its object's own file by hand: boxes at once")
    Off(fs)
    Bad(bad, Is(fs, FRIZ, at), "off: its object's own file by hand is not back: " .. tostring((fs:GetFont())))
    local by = Noted()                                           -- by an object, not a file
    local o = CreateFont("FlowSweepLatinFont")
    o:SetFont(LATIN, 15, "")
    by:SetFontObject(o)
    Bad(bad, not Boxes(by), "a Latin object put on a noted text: boxes")
    by:SetText(M.EN)
    Pump(1.2)
    Bad(bad, by:GetFontObject() == o, "off: not the object it was given: " .. Name(by:GetFontObject()))
    local again = Noted()                                        -- ours by its object first, then that same file by hand
    Face(FlowSweepCyrFont, LATIN)
    Pump(0.1)
    again:SetFont(LATIN, 13, "")
    Bad(bad, not Boxes(again), "its lost object's file by hand: boxes at once")
    again:SetText(M.EN)
    Pump(1.2)
    Bad(bad, Is(again, LATIN, 13), "off: its lost object's file by hand is not back: " .. tostring((again:GetFont())))
    return bad
end

-- ── 24 the game's Latin file by hand on a text of a game family: that drops the family's Cyrillic member ──────
function M.handFriz()
    local bad = {}
    Start()
    Pump(1)
    local t = Taken()
    Pump(0.1)
    Bad(bad, not Boxes(t), "the setup: boxes before")
    t:SetFont(FRIZ, 14, "")
    Bad(bad, not Boxes(t), "Friz by hand on a text of ours: boxes at once")
    local fs = Text(GameFontNormal)
    fs:SetFont(CYRFILE, 12, "")                                  -- noted by its own Cyrillic file
    Bad(bad, UADD.OwnCyr(fs), "the setup: not noted")
    local _, at = GameFontNormal:GetFont()
    fs:SetFont(FRIZ, at, "")
    Bad(bad, not Boxes(fs), "Friz by hand on a noted text: boxes at once")
    fs:SetText(M.EN)
    Pump(1.2)
    Bad(bad, Is(fs, FRIZ, at), "Friz by hand on a noted text, off: not back: " .. tostring((fs:GetFont())))
    return bad
end

-- ── 25 a size slider, and a font set between our take and the hook ───────────────────────────────────────────
function M.handSlider()
    local bad = {}
    Start()
    Pump(1)
    local n, t = Noted(), Taken(SHORT)
    Pump(0.1)
    for i = 1, 200 do
        n:SetFont(LATIN, 8 + i / 4, "")
        t:SetFont(LATIN, 8 + i / 4, "")
        Bad(bad, #bad > 3 or not Boxes(n) and not Boxes(t), "a slider, step " .. i .. ": boxes")
        H.step(FRAME)
    end
    Bad(bad, not UADD.BoxBad(n) and not UADD.BoxBad(t), "a slider: given up")
    n:SetText(M.EN)
    Off(t)
    Pump(1.2)
    Bad(bad, Is(n, LATIN, 58) and Is(t, LATIN, 58), "a slider, off: not the last size: " .. tostring(select(2, n:GetFont()))
        .. " " .. tostring(select(2, t:GetFont())))
    return bad
end
function M.handGap()
    local bad = {}
    Start()
    Pump(1)
    local early = {}
    for i, file in ipairs({ LATIN, FRIZ, LATIN }) do
        early[i] = Taken(SHORT)
        early[i]:SetFont(file, 14, "")                           -- in the frame of our take
    end
    Off(early[3])                                                -- and one given back in that frame
    H.step(FRAME)
    H.step(FRAME)
    for i = 1, 2 do Bad(bad, not Boxes(early[i]), "set in the frame of our take, text " .. i .. ": boxes for ever") end
    Bad(bad, not UADD.IsCyrFont((early[3]:GetFont())), "given back in that frame: ours again")
    return bad
end

-- ── 26 two sides fighting: inside one call, and every frame ──────────────────────────────────────────────────
-- An addon's own post-hook that sets its font back when it reads another: put on before our hook, or after it.
local function Theirs(fs, sets)
    hooksecurefunc(fs, "SetFont", function(self)
        if (self:GetFont()) == LATIN then return end
        sets.n = sets.n + 1
        if sets.n > 500 then error("FlowSweep: no end", 0) end
        self:SetFont(LATIN, 12, "")
    end)
end
function M.handFight()
    local bad = {}
    Start()
    Pump(1)
    local crashes = #H.crashes
    for _, first in ipairs({ true, false }) do
        for name, Make in pairs({ noted = Noted, ours = Taken }) do
            local what = name .. (first and ", their hook first" or ", their hook last")
            local fs, sets = nil, { n = 0 }
            if first then
                fs = Text(FlowSweepCyrFont, M.UK)
                Theirs(fs, sets)
                if name == "noted" then UADD.OwnCyr(fs) else fs:SetText(M.EN) UADD.CyrFix(fs, kept) fs:SetText(M.UK) end
                Pump(0.1)
            else
                fs = Make()
                Pump(0.1)                                        -- our hook is on by now
                Theirs(fs, sets)
            end
            fs:SetFont(LATIN, 12, "")
            Bad(bad, sets.n <= 30, what .. ": " .. sets.n .. " sets of theirs in one call")
            Bad(bad, not first or not Boxes(fs), what .. ": boxes at once")
            H.step(FRAME)
            H.step(FRAME)
            Bad(bad, not Boxes(fs), what .. ": boxes two frames later")
            for _ = 1, 20 do fs:SetFont(LATIN, 12, "") H.step(FRAME) H.step(FRAME) end
            Bad(bad, not Boxes(fs), what .. ": boxes after 20 more")
        end
    end
    Bad(bad, #H.crashes == crashes, "a hook nested too deep: " .. tostring(H.crashes[#H.crashes]))
    return bad
end

-- 100 texts, their font set by hand each frame: a bounded cost, no boxes in any frame.
function M.handEvery()
    local bad, list, saves = {}, {}, 0
    Start()
    Pump(1)
    for i = 1, 100 do list[i] = i % 2 == 0 and Noted() or Taken() end
    Pump(1)
    local save = UADD.SaveFont
    UADD.SaveFont = function(...) saves = saves + 1 return save(...) end
    local boxes, ours, plain = 0, 0, 0
    for _ = 1, 60 do
        local t = os.clock()
        for _, fs in ipairs(list) do fs:SetFont(LATIN, 12, "") end
        ours = ours + os.clock() - t
        for _, fs in ipairs(list) do if Boxes(fs) then boxes = boxes + 1 end end
        t = os.clock()
        for _, fs in ipairs(list) do H.Widget.SetFont(fs, CYRFILE, 12, "") end
        plain = plain + os.clock() - t
        H.step(FRAME)
    end
    UADD.SaveFont = save
    M.every = { ms = ours * 1000, plain = plain * 1000, saves = saves }
    Bad(bad, boxes == 0, "the font set each frame: boxes " .. boxes .. " times")
    Bad(bad, saves <= 200, "the font set each frame: the whole road " .. saves .. " times for 6000 sets")
    return bad
end

-- ── 27 a secure frame's text in a fight, a forbidden one, a secret text, a throw, off and on 100 times ───────
function M.handOdd()
    local bad = {}
    Start()
    Pump(1)
    local safe = CreateFrame("Button", nil, FlowSweep)
    rawset(safe, "IsProtected", function() return true, true end)
    safe:Show()
    local sfs = Text(GameFontNormal, M.UK, safe)
    sfs:SetFont(CYRFILE, 12, "")
    Bad(bad, UADD.OwnCyr(sfs), "the setup: not noted")
    Fight(true)
    sfs:SetFont(FRIZ, 12, "")
    Pump(1.2)
    Bad(bad, Is(sfs, FRIZ, 12), "a secure frame's text changed in the fight")
    Bad(bad, HasCyr(sfs:GetText()) and not UADD.BoxBad(sfs), "a secure frame's text given up in the fight")
    Fight(false)
    Pump(1.2)
    Bad(bad, not Boxes(sfs), "a secure frame's text: boxes a second after the fight")

    local no = Noted()
    rawset(no, "IsForbidden", function() return true end)
    local locked = Text(FlowSweepCyrFont)
    rawset(locked, "IsForbidden", function() return true end)
    UADD.OwnCyr(locked)
    Bad(bad, not UADD.Hooks.Hooked(locked), "a forbidden text hooked")

    local sec = Taken()                                          -- its text turns secret (a unit's name in a fight)
    Pump(0.1)
    local v = H.SecretValue()
    rawset(sec, "GetText", function() return v end)
    local faults = #H.errors
    sec:SetFont(LATIN, 12, "")
    Bad(bad, #H.errors == faults and Is(sec, LATIN, 12), "a secret text: read or changed")

    local thr, save = Taken(SHORT), UADD.SaveFont                -- one throw of ours: said once, ours a frame later
    Pump(0.1)
    local report, said = UADD.ReportError, 0
    UADD.ReportError = function() said = said + 1 end
    UADD.SaveFont = function() error("FlowSweep: no font now", 0) end
    thr:SetFont(LATIN, 15, "")
    UADD.SaveFont = save
    Bad(bad, said == 1, "the setup: a throw of ours said " .. said .. " times")
    H.step(FRAME)
    H.step(FRAME)
    UADD.ReportError = report
    Bad(bad, not Boxes(thr), "after a throw of ours: boxes")
    Off(thr)
    Bad(bad, Is(thr, LATIN, 15), "after a throw of ours, off: not its file: " .. tostring((thr:GetFont())))

    local n, t = Noted(), Taken()
    for i = 1, 100 do                                            -- off and on
        n:SetFont(LATIN, 12, "")
        t:SetFont(LATIN, 14, "")
        n:SetText(M.EN)
        Off(t)
        if i % 10 == 0 then
            Pump(1.1)
            Bad(bad, #bad > 5 or Is(n, LATIN, 12) and Is(t, LATIN, 14), "off, turn " .. i .. ": not its own font")
        end
        n:SetFont(CYRFILE, 12, "")
        n:SetText(M.UK)
        UADD.OwnCyr(n)
        UADD.CyrFix(t, kept)
        t:SetText(M.UK)
        Bad(bad, #bad > 5 or not Boxes(n) and not Boxes(t), "on, turn " .. i .. ": boxes")
        H.step(FRAME)
    end
    Bad(bad, not UADD.BoxBad(n) and not UADD.BoxBad(t), "off and on 100 times: given up")
    return bad
end
