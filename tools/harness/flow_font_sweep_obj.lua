-- Lua helpers for flow_font_sweep.py, part 6 (docs/LESSONS18.md lesson 114): the addon's OWN font object. Which object is
-- a game family with a Cyrillic member (UADD/Glue.lua FamilyCyr), and one such object changed alone (UADD/OwnFont.lua
-- OnObj): its texts are ours in the same call. Run after flow_font_sweep_hand.lua, before the game starts. Every text and
-- file name is made up. Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Pump = M.h.Bad, M.h.Name, M.h.Pump
local S = M.s
local HasCyr, Start, Face = S.HasCyr, S.Start, S.Face
local LATIN, CYRFILE, FRAME = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF", 1 / 60
local FRIZ = M.h.FRIZ

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Object(name, file, size)
    local o = CreateFont(name)
    o:SetFont(file, size or 13, "")
    return o
end
local function Text(o, parent)
    local fs = (parent or FlowSweep):CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(o)
    fs:SetText(M.UK)
    return fs
end
local function Closed()                                          -- a window of the addon's that is not open
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetPoint("CENTER")
    f:SetSize(100, 40)
    f:Hide()
    return f
end
-- `n` texts of ours left on the addon's own Cyrillic object `o`, their font sets counted in `sets`.
local sets = 0
local function Noted(o, n, parent)
    local list = {}
    for i = 1, n do
        local fs = Text(o, parent)
        UADD.OwnCyr(fs)
        rawset(fs, "SetFontObject", function(self, x) sets = sets + 1 return H.Widget.SetFontObject(self, x) end)
        list[i] = fs
    end
    return list
end
local function Left(list)
    local n = 0
    for _, fs in ipairs(list) do if Boxes(fs) then n = n + 1 end end
    return n
end

-- ── 28 the game's Latin file: a family of the game's draws our letters, an addon's own object does not ───────
function M.objFamily()
    local bad, G = {}, UADD.Glue
    Start()
    Pump(1)
    local n = 0
    local function File() return FRIZ, 12, "" end
    for name in M.families:gmatch("[^\n]+") do                   -- the client's names (client_facts.py), ClassicUA's list
        n = n + 1
        local o = { GetFont = File, GetName = function() return name end }
        local fs = { GetFont = File, GetFontObject = function() return o end }
        Bad(bad, G.FamilyCyr(fs, M.UK), "the game's " .. name .. ": taken for an addon's own")
    end
    Bad(bad, n >= 40, "the setup: only " .. n .. " names")

    local child = Object("FlowSweepChild", FRIZ, 12)             -- inherits a game font: its members too
    child:SetFontObject(GameFontNormal)
    Bad(bad, G.FamilyCyr(Text(child), M.UK), "an object that inherits a game font: taken for an addon's own")
    -- the game's Latin file set on such an object after it: no member any more. It shows by the size only (or the outline)
    local kid, big = {}, Object("FlowSweepChildBig", FRIZ, 12)
    big:SetFontObject(GameFontNormal)
    local k = Text(big)
    UADD.CyrFix(k, kid)
    Pump(0.1)
    big:SetFont(FRIZ, 20, "OUTLINE")
    k:SetFontObject(big)
    Bad(bad, UADD.OurObject(k:GetFontObject()), "a Latin file set on an object that inherits a game font: not ours")
    k:SetFontObject(child)
    Bad(bad, k:GetFontObject() == child, "that object put back untouched: ours on a family that draws")

    local own, seen = FlowSweepCyrFont, Object("GameFontFlowSweep", CYRFILE)
    local a, b = Noted(own, 1)[1], Noted(seen, 1)[1]             -- b: an addon's object with a name like the game's
    Bad(bad, not Boxes(a) and not Boxes(b), "the setup: boxes before")
    Face(own, FRIZ)
    Bad(bad, not Boxes(a), "an addon's own object given the game's Latin file: boxes at once")
    Face(seen, FRIZ)
    Bad(bad, UADD.OurObject(b:GetFontObject()), "one named like the game's, seen with Cyrillic of its own: not ours")

    local kept, t, s = {}, Text(GameFontNormal), Text(GameFontNormal)     -- ours on them, then the addon's own Latin object
    UADD.CyrFix(t, kept)
    UADD.CyrFix(s, kept)
    Pump(0.1)
    s:SetFontObject(seen)
    Bad(bad, UADD.OurObject(s:GetFontObject()), "a text of ours put on that one: not ours")
    t:SetFontObject(FlowSweepFont)
    Bad(bad, FlowSweepFont:GetFont() == FRIZ and not Boxes(t), "an addon's object with the game's Latin file put on a text "
        .. "of ours: boxes at once")
    t:SetText(M.EN)
    UADD.CyrUnfix(t, kept)
    Bad(bad, t:GetFontObject() == FlowSweepFont, "off: not that object: " .. Name(t:GetFontObject()))
    return bad
end

-- ── 29 one object of the addon's changed alone (no sweep, so no redraw): its own font picker ─────────────────
function M.objAlone()
    local bad, U = {}, UADD
    Start()
    Pump(1)
    local own = FlowSweepCyrFont
    local shut = Closed()
    local shown, hidden = Noted(own, 10), Noted(own, 100, shut)
    local latin = Object("FlowSweepLatin", LATIN, 15)
    local ways = {
        SetFont = function() own:SetFont(LATIN, 13, "") end,
        SetFontObject = function() own:SetFontObject(latin) end,
        CopyFontObject = function() own:CopyFontObject(latin) end,
    }
    for _, way in ipairs({ "SetFont", "SetFontObject", "CopyFontObject" }) do
        Bad(bad, Left(shown) == 0 and shown[1]:GetFontObject() == own, way .. ", the setup: not on its own font")
        sets = 0
        ways[way]()
        Bad(bad, Left(shown) == 0, way .. ": boxes at once on " .. Left(shown) .. " of 10 shown texts")
        Bad(bad, sets == 110, way .. ": " .. sets .. " fonts set in the addon's call, not all 110")
        for _ = 1, 4 do H.step(FRAME) end
        Bad(bad, Left(hidden) == 0, way .. ": 4 frames later no font of ours on " .. Left(hidden) .. " of 100 hidden texts")
        own:SetFont(CYRFILE, 13, "")                             -- our letters again: its texts follow it again
        Pump(1.2)
        for _, l in ipairs({ shown, hidden }) do
            for _, fs in ipairs(l) do
                Bad(bad, #bad > 5 or fs:GetFontObject() == own, way .. ": its own font is not back")
                U.OwnCyr(fs)
            end
        end
    end

    -- many texts: 200 shown ones among 600 hidden, all ours in the call; two objects: the limits (500 shown, 300 hidden)
    -- are a frame's, not a call's, and the hidden ones take no room of the shown ones
    local two = Object("FlowSweepCyrTwo", CYRFILE)
    local many, rest = Noted(two, 200), Noted(own, 400)
    Noted(two, 600, shut)
    Pump(0.1)
    sets = 0
    two:SetFont(LATIN, 13, "")
    Bad(bad, Left(many) == 0, "200 texts shown: boxes at once on " .. Left(many))
    own:SetFont(LATIN, 13, "")
    Bad(bad, sets <= 800, "two objects in one frame: " .. sets .. " fonts set in the addon's calls")
    Bad(bad, Left(rest) <= 200, "600 texts shown, 600 hidden: boxes at once on " .. Left(rest))
    many = rest
    local most, frames = 0, 0
    while Left(many) > 0 and frames < 30 do
        sets, frames = 0, frames + 1
        H.step(FRAME)
        most = math.max(most, sets)
    end
    M.alone = { sets = most, frames = frames }
    Bad(bad, most <= 130, most .. " fonts set in one frame")
    Bad(bad, frames <= 4, "600 texts shown: boxes for " .. frames .. " frames")

    -- the addon's own hook on each text sets its object's font again inside our call
    local three = Object("FlowSweepCyrThree", CYRFILE)
    local crashes, calls = #H.crashes, 0
    local odd = Noted(three, 12)
    for _, fs in ipairs(odd) do
        hooksecurefunc(fs, "SetFontObject", function()
            calls = calls + 1
            if calls < 500 then three:SetFont(LATIN, 13, "") end
        end)
    end
    Pump(1)
    three:SetFont(LATIN, 13, "")
    H.step(FRAME)
    H.step(FRAME)
    Bad(bad, #H.crashes == crashes, "its hook sets the font inside our call: nested too deep: " .. tostring(H.crashes[#H.crashes]))
    Bad(bad, Left(odd) == 0 and calls <= 60, "its hook sets the font inside our call: " .. calls .. " calls, boxes on " .. Left(odd))
    return bad
end

-- ── 30 many sizes by hand: none makes a font object of ours (all of UADD has 64) ─────────────────────────────
function M.handObjects()
    local bad, U, kept = {}, UADD, {}
    Start()
    Pump(1)
    local n, t = Noted(FlowSweepCyrFont, 1)[1], Text(GameFontNormal)
    UADD.CyrFix(t, kept)
    Pump(0.1)
    local made = U.FontMade()
    for i = 1, 90 do
        n:SetFont(LATIN, 8 + i, "")
        t:SetFont(LATIN, 108 + i, "")
        Bad(bad, #bad > 3 or not Boxes(n) and not Boxes(t), "size " .. i .. " by hand: boxes")
        H.step(FRAME)
    end
    Bad(bad, U.FontMade() - made <= 2, "180 sizes by hand made " .. (U.FontMade() - made) .. " font objects")
    local new = 0
    for i = 1, 10 do
        local fs = FlowSweep:CreateFontString(nil, "OVERLAY")
        fs:SetFontObject(Object("FlowSweepSize" .. i, FRIZ, 30 + i))
        if U.CyrFix(fs, kept) then new = new + 1 end
    end
    Bad(bad, new == 10, "after them our font took on " .. new .. " of 10 new texts")
    return bad
end

-- ── 31 a module's own font hook after the core's: ours, put on first, is not the addon's choice ──────────────
-- M.modFonts: the modules' real Fonts.lua (flow_font_sweep.py MODULES), each with a stand-in of the rest of its module.
function M.modOrder()
    local bad, U, got = {}, UADD, 0
    Start()
    Pump(1)
    local function Yes() return true end
    local function No() return false end
    for name, code in pairs(M.modFonts) do
        got = got + 1
        local own = Object("FlowSweepOrder" .. got, CYRFILE)
        local fs = Noted(own, 1)[1]                              -- so the core's hook is on it before the module's
        local ns = { On = Yes, WordsWanted = Yes, Lang = { Wants = Yes }, Screen = { WaitCombat = No } }
        assert(loadstring(code, "@Interface/AddOns/" .. name .. "/Fonts.lua"))(name, ns)
        fs:SetText(M.EN)
        fs:SetFontObject(Object("FlowSweepOrderLatin" .. got, LATIN, 15))
        own:SetFont(LATIN, 13, "")
        local function Ours()                                    -- its module takes it before the core hears the text (step 33)
            H.Widget.SetText(fs, M.UK)
            ns.Fonts.Fix(fs)
        end
        Ours()
        Bad(bad, ns.Fonts.Original(fs) and not Boxes(fs), name .. ", the setup: its module did not take it")
        Pump(1.2)
        local function Off(what, file, at)
            fs:SetText(M.EN)
            U.FontsForced(ns.Fonts.Restore)
            Pump(1.2)
            local p, size = fs:GetFont()
            Bad(bad, p == file and size == at, name .. ", " .. what .. ", off: not the font it set last: " .. tostring(p)
                .. " " .. tostring(size))
        end
        fs:SetFont(LATIN, 17, "")
        Bad(bad, not Boxes(fs), name .. ": a file by hand: boxes at once")
        Off("a Latin file by hand", LATIN, 17)

        -- a Latin file by hand, then a Cyrillic one of its own choice
        Ours()
        fs:SetFont(LATIN, 15, "")
        Bad(bad, not Boxes(fs), name .. ": Latin again: boxes at once")
        fs:SetFont(CYRFILE, 20, "")
        Off("then a Cyrillic one", CYRFILE, 20)
    end
    Bad(bad, got == 4, "the setup: " .. got .. " modules")
    return bad
end
