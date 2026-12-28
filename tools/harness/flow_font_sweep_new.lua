-- Lua helpers for flow_font_sweep.py, part 7 (docs/LESSONS18.md lesson 114): what the addon does with its text or its font
-- object after our look (UADD/OwnFontNew.lua, OwnFont.lua): a window shown later in the same click, a Ukrainian text set
-- after its font went Latin, a new size or a new font after ours was lent. Run after flow_font_sweep_obj.lua, before the
-- game starts. Every text and file name is made up. Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Pump = M.h.Bad, M.h.Pump
local HasCyr, Start = M.s.HasCyr, M.s.Start
local LATIN, CYRFILE, FRAME = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF", 1 / 60

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Object(name, file, size)
    local o = CreateFont(name)
    o:SetFont(file, size or 13, "")
    return o
end
local function Window()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetPoint("CENTER")
    f:SetSize(100, 40)
    return f
end
local function Texts(o, n, parent, t)
    local list = {}
    for i = 1, n do
        local fs = (parent or FlowSweep):CreateFontString(nil, "OVERLAY")
        fs:SetFontObject(o)
        fs:SetText(t or M.UK)
        UADD.OwnCyr(fs)
        list[i] = fs
    end
    return list
end
local function Left(list, test)
    local n = 0
    for _, fs in ipairs(list) do if (test or Boxes)(fs) then n = n + 1 end end
    return n
end
local function Font(fs)
    local p, s, f = fs:GetFont()
    return ("%s %s %s"):format(tostring(p), tostring(s), tostring(f))
end
local function Is(fs, file, size, flags)
    local p, s, f = fs:GetFont()
    return p == file and math.abs(s - size) < 0.05 and (f or "") == (flags or "")
end

-- ── 32 the addon hides its window, sets the font, shows the window again: one click ──────────────────────────
function M.newShown()
    local bad = {}
    Start()
    Pump(1)
    local own, win = Object("FlowSweepNewShown", CYRFILE), Window()
    local list = Texts(own, 250, win)
    local shown = Texts(own, 30)
    win:Hide()
    own:SetFont(LATIN, 13, "")
    win:Show()
    Bad(bad, Left(list) == 0, "its window shown later in the same click: boxes on " .. Left(list) .. " of 250 texts")
    Bad(bad, Left(shown) == 0, "the ones that were shown: boxes on " .. Left(shown) .. " of 30")
    return bad
end

-- ── 33 a text empty or English when its font went Latin, Ukrainian later ──────────────────────────────────────
function M.newText()
    local bad, U = {}, UADD
    Start()
    Pump(1)
    local own = Object("FlowSweepNewText", CYRFILE)
    local empty, en = Texts(own, 1, nil, "")[1], Texts(own, 1, nil, M.EN)[1]
    local form, twice = Texts(own, 1, nil, "")[1], Texts(own, 1)[1]
    rawset(form, "SetFormattedText", function(self, f, ...) H.Widget.SetText(self, f:format(...)) end)     -- runs no SetText, as the client's
    local btn = CreateFrame("Button", nil, FlowSweep)
    btn:SetText(M.EN)
    btn:SetNormalFontObject(own)
    local label = btn:GetFontString()
    label:SetFontObject(own)                                     -- as the client puts its state's object on it
    U.OwnCyr(label)
    local byhand = Texts(own, 1, nil, M.EN)[1]
    Bad(bad, Is(empty, CYRFILE, 13) and Is(label, CYRFILE, 13), "the setup: not on its own font")
    byhand:SetFont(LATIN, 16, "")
    own:SetFont(LATIN, 13, "")
    Bad(bad, Is(empty, LATIN, 13) and Is(en, LATIN, 13), "no Ukrainian on it: its font was changed")
    empty:SetText(M.UK)
    en:SetText(M.UK)
    form:SetFormattedText("%s", M.UK)
    btn:SetText(M.UK)
    byhand:SetText(M.UK)
    Bad(bad, not Boxes(empty), "an empty text, Ukrainian later: boxes")
    Bad(bad, not Boxes(en), "an English text, Ukrainian later: boxes")
    Bad(bad, not Boxes(form), "a text set by its format: boxes")
    Bad(bad, not Boxes(label), "a button's text: boxes")
    Bad(bad, not Boxes(byhand), "a Latin file by hand on an English text, Ukrainian later: boxes")

    -- ours lent, then English till its own font is back, then Ukrainian again
    Bad(bad, not Boxes(twice), "the setup: boxes")
    twice:SetText(M.EN)
    byhand:SetText(M.EN)
    Pump(1.2)
    Bad(bad, Is(twice, LATIN, 13), "English again: not its own font: " .. Font(twice))
    Bad(bad, Is(byhand, LATIN, 16), "English again: not its own file by hand: " .. Font(byhand))
    twice:SetText(M.UK)
    byhand:SetText(M.UK)
    Bad(bad, not Boxes(twice) and not Boxes(byhand), "Ukrainian again after its font went back: boxes")

    -- a module of ours writes its Ukrainian there first, then looks at the font: it still finds the addon's own
    twice:SetText(M.EN)
    Pump(1.2)
    local put = loadstring("local fs, t = ... fs:SetText(t) return (fs:GetFont())", "@AddOns/UADD_FlowSweep/Texts.lua")
    Bad(bad, put(twice, M.UK) == LATIN, "a module's text, its font not saved yet: ours put on before the module could")
    H.step(FRAME)
    Bad(bad, not Boxes(twice), "a module's text, and the module did nothing for its font: boxes after a frame")

    -- its object draws again, then not
    twice:SetText(M.EN)
    Pump(1.2)
    own:SetFont(CYRFILE, 13, "")
    twice:SetText(M.UK)
    Bad(bad, Is(twice, CYRFILE, 13) and twice:GetFontObject() == own, "its object draws again: not on it")
    own:SetFont(LATIN, 13, "")
    Bad(bad, not Boxes(twice), "its object Latin once more: boxes")

    -- 300 English ones on a Latin object: no look at each of them every second
    local many = Texts(Object("FlowSweepNewMany", CYRFILE), 300, nil, M.EN)
    FlowSweepNewMany:SetFont(LATIN, 13, "")
    Pump(1.2)
    local reads = 0
    for _, fs in ipairs(many) do
        rawset(fs, "GetText", function(self) reads = reads + 1 return H.Widget.GetText(self) end)
    end
    Pump(3)
    Bad(bad, reads <= 400, "300 English texts: " .. reads .. " of them looked at in 3 s")
    return bad
end

-- ── 34 a new size, outline or font after ours was lent ────────────────────────────────────────────────────────
function M.newFont()
    local bad, U = {}, UADD
    Start()
    Pump(1)
    local own, win = Object("FlowSweepNewFont", CYRFILE), Window()
    local list = Texts(own, 40, win)
    local fs = list[1]
    own:SetFont(LATIN, 13, "")
    Bad(bad, Left(list) == 0, "the setup: boxes")
    own:SetFont(LATIN, 22, "OUTLINE")
    local function Not(size, flags)
        return Left(list, function(x)
            local p, s, f = x:GetFont()
            return not (U.IsCyrFont(p) and math.abs(s - size) < 0.05 and (f or "") == flags)
        end)
    end
    Bad(bad, Not(22, "OUTLINE") == 0, "its object at 22 with an outline: " .. Not(22, "OUTLINE") .. " of 40 texts not: " .. Font(fs))
    local made = U.FontMade() + U.ButtonFonts()
    for size = 10, 49 do own:SetFont(LATIN, size, "") end
    Bad(bad, Not(49, "") == 0, "40 sizes of a slider: not at the last one: " .. Font(fs))
    Bad(bad, U.FontMade() + U.ButtonFonts() == made, "40 sizes made " .. (U.FontMade() + U.ButtonFonts() - made)
        .. " font objects")
    H.Widget.SetFont(own, LATIN, 18, "")                         -- past our hook on it: the look once a second
    Pump(1.2)
    Bad(bad, Not(18, "") == 0, "a size no hook saw: not ours at it in a second: " .. Font(fs))
    for _, x in ipairs(list) do x:SetText(M.EN) end
    Pump(1.2)
    Bad(bad, Left(list, function(x) return x:GetFontObject() ~= own or not Is(x, LATIN, 18) end) == 0,
        "off: not its object at its last size: " .. Font(fs))

    -- Latin, then a Cyrillic file of its own choice, by hand and by an object
    local two, three = Texts(Object("FlowSweepNewTwo", CYRFILE), 1)[1], Texts(FlowSweepNewTwo, 1)[1]
    two:SetFont(LATIN, 15, "")
    three:SetFontObject(own)
    Bad(bad, not Boxes(two) and not Boxes(three), "a Latin font put on one text: boxes")
    two:SetFont(CYRFILE, 20, "")
    local cyr = Object("FlowSweepNewCyr", CYRFILE, 21)
    three:SetFontObject(cyr)
    two:SetText(M.EN)
    three:SetText(M.EN)
    Pump(1.2)
    Bad(bad, Is(two, CYRFILE, 20), "Latin, then a Cyrillic file by hand; off: not the newest: " .. Font(two))
    Bad(bad, three:GetFontObject() == cyr and Is(three, CYRFILE, 21), "the same by an object; off: not the newest: " .. Font(three))
    three:SetText(M.UK)
    cyr:SetFont(LATIN, 21, "")
    Bad(bad, not Boxes(three), "that newest object Latin after it: boxes")
    local next = Object("FlowSweepNewNext", CYRFILE, 21)         -- and with no English, no second between the two
    three:SetFontObject(next)
    next:SetFont(LATIN, 21, "")
    Bad(bad, not Boxes(three), "a newest object, Latin in the same moment: boxes")
    return bad
end
