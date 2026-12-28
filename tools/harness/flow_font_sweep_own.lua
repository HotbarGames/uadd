-- Lua helpers for flow_font_sweep.py, part 3 (docs/LESSONS18.md lesson 114): a text of ours on the ADDON'S own font,
-- which had Cyrillic till the sweep (UADD/OwnFont.lua U.OwnCyr, U.OwnFonts), and our objects' odd cases: a SetFont
-- that throws, no flags read back. Run after flow_font_sweep_more.lua, before the game starts. Every text and file name
-- is made up. Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Pump = M.h.Bad, M.h.Name, M.h.Pump
local S = M.s
local HasCyr, Sweep, Start, Face, Look, mod = S.HasCyr, S.Sweep, S.Start, S.Face, S.Look, S.mod
local LATIN, CYRFILE = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF"

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function Uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end

-- A text of the addon's on its own object `o`, drawn by a module that leaves its Cyrillic font on (`raw`: not yet).
local function Text(o, parent, text, raw)
    local fs = (parent or FlowSweep):CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(o)
    fs:SetText(text or M.UK)
    return fs, not raw and UADD.OwnCyr(fs)
end

-- ── 14 the first sweep in a fight ─────────────────────────────────────────────────────────────────────────────
function M.ownFight()
    local U, bad = UADD, {}
    Start()
    local own = FlowSweepCyrFont
    local safe = CreateFrame("Button", nil, FlowSweep)           -- a secure button's text
    rawset(safe, "IsProtected", function() return true, true end)
    safe:Show()
    local sfs, noted = Text(own, safe)
    Bad(bad, noted, "the setup: OwnCyr says no")
    local byhand = Text(GameFontNormal, nil, M.EN)               -- the addon's Cyrillic file by hand on one text
    byhand:SetFont(CYRFILE, 12, "")
    byhand:SetText(M.UK)
    U.OwnCyr(byhand)
    local hidden = Text(own)
    hidden:Hide()
    local ace = Text(own, nil, M.EN, true)                           -- the core's own places: AceFont, the walker, a tooltip
    U.AceFont.Set(ace, "FlowSweep")
    ace:SetText(M.UK)
    local box = CreateFrame("Frame", "FlowSweepWalk", UIParent)
    box:SetPoint("CENTER")
    box:SetSize(100, 40)
    box:Show()
    local walked = Text(own, box, M.EN, true)
    U.Walk({ key = "flowsweep", font = true, On = function() return true end,
        Lookup = function(t) return t == M.EN and M.UK or nil end }).Apply(walked)
    Bad(bad, walked:GetText() == M.UK, "the setup: the walker drew " .. tostring(walked:GetText()))
    local n = 0
    local tip = CreateFrame("GameTooltip", "FlowSweepOwnTip", UIParent)
    tip:SetPoint("CENTER")
    tip:Show()
    FlowSweepOwnTipTextLeft1 = tip:CreateFontString("FlowSweepOwnTipTextLeft1")
    FlowSweepOwnTipTextLeft1:SetFontObject(own)
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) n = n + 1 FlowSweepOwnTipTextLeft1:SetText(t) end
    U.TipLines({ tips = {}, own = { "FlowSweepOwnTip" }, from = "FlowSweep", wanted = function() return true end,
        words = { Translate = function(s) return s == M.EN and M.UK or nil end } }).Install()
    tip:AddLine(M.EN)
    Bad(bad, FlowSweepOwnTipTextLeft1:GetText() == M.UK, "the setup: the tooltip's line is English")
    local all = { ["the module's"] = mod.own, ["AceFont's"] = ace, ["the walker's"] = walked,
        ["the tooltip's"] = FlowSweepOwnTipTextLeft1 }
    for name, fs in pairs(all) do Bad(bad, fs:GetFontObject() == own, "the setup: ours is on " .. name .. " text") end

    Fight(true)
    Pump(1.2)
    local draws = mod.draws
    Sweep()
    if M.ownDead then                                            -- the look a frame later does the work, not the object's hook
        Bad(bad, Boxes(mod.own), "the setup: no boxes after the sweep")
    else
        for name, fs in pairs(all) do Bad(bad, not Boxes(fs), "the fight's sweep, at once: boxes on " .. name .. " text") end
    end
    Pump(0.1)
    for name, fs in pairs(all) do Bad(bad, not Boxes(fs), "a moment later in the fight: boxes on " .. name .. " text") end
    Look(bad, "a moment later in the fight")
    hidden:Show()                                                -- a window opened right after it: no frame of boxes
    Bad(bad, not Boxes(hidden), "a text hidden at the sweep, shown a moment later: boxes")
    Bad(bad, mod.draws == draws, "a redraw in the fight")
    Bad(bad, sfs:GetFontObject() == own, "a secure button's text changed in the fight")
    H.Widget.SetFont(byhand, LATIN, 12, "")                      -- past the font hook (Hooks.lua)
    Pump(1.05)                                                  -- the look once a second
    Bad(bad, not Boxes(byhand), "a file set by hand: boxes for over a second")
    Bad(bad, H.drawsCyr(sfs) == false, "a secure button's text changed in the fight, by the tick")
    Fight(false)
    Pump(1.2)
    Bad(bad, not Boxes(sfs), "a secure button's text: boxes after the fight")
    Look(bad, "after the fight")

    -- held: the English in our font; off: the addon's own object, with the file it has now
    H.keys.SHIFT = true
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    Pump(2.2)
    Bad(bad, mod.own:GetText() == M.EN and U.FontOursOn(mod.own), "held: not the English in our font: "
        .. tostring(mod.own:GetText()) .. " " .. tostring((mod.own:GetFont())))
    H.keys.SHIFT = false
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    Pump(1.2)
    Look(bad, "the key up")
    Uadd("flowsweep off")
    Pump(1.2)
    Bad(bad, mod.own:GetText() == M.EN and mod.own:GetFontObject() == own and mod.own:GetFont() == LATIN,
        "off: not the addon's own font: " .. Name(mod.own:GetFontObject()) .. " " .. tostring((mod.own:GetFont())))
    byhand:SetText(M.EN)
    Pump(1.2)
    Bad(bad, byhand:GetFont() == LATIN, "off: a file set by hand is not back: " .. tostring((byhand:GetFont())))
    -- a module that saves the font while the core's loan is on gets the addon's font, not ours
    Fight(true)
    Face(own, CYRFILE)
    local late = Text(own)
    Sweep()
    Pump(1.2)
    Bad(bad, U.OurObject(late:GetFontObject()), "the setup: no loan on the late text")
    local kept = {}
    Bad(bad, U.CyrFix(late, kept), "a module's own U.CyrFix over the loan fails")
    late:SetText(M.EN)
    U.CyrUnfix(late, kept)
    Bad(bad, late:GetFontObject() == own and late:GetFont() == LATIN, "a module's record holds our font as the addon's: "
        .. Name(late:GetFontObject()) .. " " .. tostring((late:GetFont())))
    Fight(false)
    return bad
end

-- ── 15 a new text after 7 font changes: the redraw waits for minutes, the text does not ──────────────────────
function M.ownLater()
    local bad = {}
    Start()
    for _ = 1, 7 do
        Sweep()
        Pump(11)
    end
    local own = FlowSweepCyrFont
    Face(own, CYRFILE)                                           -- a font with our letters picked, a window opened
    local fs, noted = Text(own)
    Bad(bad, noted, "the setup: not noted")
    local draws = mod.draws
    Sweep()
    Pump(0.1)
    Bad(bad, mod.draws == draws, "the setup: a redraw at once")
    Bad(bad, not Boxes(fs), "a new text after 7 changes: boxes")
    Look(bad, "after 8 changes")
    return bad
end

-- ── 16 a SetFont that throws: lost, said once, tried again later; no flags read back: the same font ──────────
function M.ownOdd()
    local bad, tries = {}, 0
    Start()
    local o = mod.game:GetFontObject()
    local set, get, broken = o.SetFont, o.GetFont, false
    o.SetFont = function(self, path, ...)
        if broken and path ~= LATIN then tries = tries + 1 error("FlowSweep: no font now", 0) end
        return set(self, path, ...)
    end
    o.GetFont = function(self) local p, s, f = get(self) return p, s, f ~= "" and f or nil end
    UADD.KeepFont(o, UADD.CyrFontPath(), select(2, get(o)), "")
    local sets = 0
    local count = o.SetFont
    o.SetFont = function(...) sets = sets + 1 return count(...) end
    Pump(10)
    Bad(bad, sets == 0, "no flags read back: set again " .. sets .. " times in 10 s")
    broken = true
    local said, report = 0, UADD.ReportError
    UADD.ReportError = function() said = said + 1 end
    Sweep()
    Pump(20)
    UADD.ReportError = report
    Bad(bad, tries >= 1 and tries <= 5, "a SetFont that throws: " .. tries .. " tries in 20 s")
    Bad(bad, said >= 1 and said <= 5, "a SetFont that throws: said " .. said .. " times in 20 s")
    broken = false
    Pump(31)
    Bad(bad, UADD.IsCyrFont((o:GetFont())), "not tried again")
    Look(bad, "it works again")
    return bad
end

-- ── 18 a file set by hand over the addon's Cyrillic object; a loan while that object is Latin ─────────────────
function M.ownHand()
    local bad = {}
    Start()
    local own = FlowSweepCyrFont
    local big, file = Text(own, nil, nil, true), Text(own, nil, nil, true)
    big:SetFont(CYRFILE, 20, "")                                 -- the object's file at another size
    file:SetFont("Fonts\\FRIZQT___CYR.TTF", 13, "")              -- another Cyrillic file at its size
    for _, fs in ipairs({ big, file }) do Bad(bad, UADD.OwnCyr(fs), "the setup: OwnCyr says no") end
    Pump(1.2)
    Bad(bad, big:GetFont() == CYRFILE and file:GetFont() == "Fonts\\FRIZQT___CYR.TTF", "a font that draws was changed")
    -- its owner's Latin file by hand, past the font hook (Hooks.lua; steps 23-26); the object stays Cyrillic
    H.Widget.SetFont(big, LATIN, 20, "")
    H.Widget.SetFont(file, LATIN, 13, "")
    Bad(bad, Boxes(big) and Boxes(file), "the setup: no boxes")
    Pump(1.05)
    Bad(bad, not Boxes(big), "another size by hand, then Latin: boxes")
    Bad(bad, not Boxes(file), "another file by hand, then Latin: boxes")
    big:SetText(M.EN)
    Pump(1.05)
    Bad(bad, big:GetFont() == LATIN and select(2, big:GetFont()) == 20, "off: not its own file by hand: "
        .. tostring((big:GetFont())))

    -- the addon's object has our letters again, at a new size: its text follows it again, still Ukrainian
    Sweep()
    Pump(0.1)
    Bad(bad, mod.own:GetFontObject() ~= own, "the setup: no loan")
    Pump(12)                                                     -- past the redraw: the module's own record by then, or not
    local fs = Text(own)
    own:SetFont(CYRFILE, 13, "")
    fs:SetFontObject(own)
    UADD.OwnCyr(fs)
    Fight(true)
    Face(own, LATIN)
    Pump(1.05)
    Bad(bad, UADD.OurObject(fs:GetFontObject()), "the setup: no loan on the text")
    own:SetFont(CYRFILE, 17, "")
    Pump(1.05)
    Bad(bad, fs:GetFontObject() == own and select(2, fs:GetFont()) == 17 and not Boxes(fs), "its object draws again: ours "
        .. "stays at the old size: " .. Name(fs:GetFontObject()) .. " " .. tostring(select(2, fs:GetFont())))
    Face(own, LATIN)                                             -- and lost once more: noted again
    Pump(1.05)
    Bad(bad, not Boxes(fs), "its object lost them again: boxes")
    Fight(false)
    return bad
end

-- ── 17 the cost: 4000 texts on one object of the addon's, 2500 of them shown; 1000 whose object tells nothing ──
function M.ownCost()
    local bad, own, reads, sets = {}, nil, 0, 0
    Start()
    own = FlowSweepCyrFont
    local list = {}
    for i = 1, 5000 do
        local fs = Text(i <= 4000 and own or GameFontNormal, nil, M.EN)
        if i > 4000 then fs:SetFont(CYRFILE, 12, "") end         -- no sweep reaches these: only their looks cost
        if i % 8 >= 5 then fs:Hide() end                         -- 1500 of the 4000, all through the list
        fs:SetText(M.UK)
        UADD.OwnCyr(fs)
        rawset(fs, "GetFont", function(self) reads = reads + 1 return H.Widget.GetFont(self) end)
        rawset(fs, "SetFontObject", function(self, o) sets = sets + 1 return H.Widget.SetFontObject(self, o) end)
        list[i] = fs
    end
    local function Ms(n) local t = os.clock() for _ = 1, n do UADD.OwnFonts(false) end return (os.clock() - t) * 1000 / n end
    local quiet = Ms(20)
    Pump(1)
    reads = 0
    Pump(10)                                                     -- the game's own ticks, with the frames between them
    local each = reads / 10
    Bad(bad, each <= 110, "nobody sets a font: " .. each .. " texts read a second of 5000")
    Fight(true)
    local t = os.clock()
    Sweep()
    local swept = os.clock()
    M.own = { quiet = quiet, reads = each, sweep = (swept - t) * 1000, frame = 0, sets = 0 }
    -- frame by frame at 60 a second: no frame does more than its part, the shown texts come first
    local function Left(vis)
        local n = 0
        for _, fs in ipairs(list) do if fs:IsShown() == vis and Boxes(fs) then n = n + 1 end end
        return n
    end
    local function Frames(n)
        for _ = 1, n do
            sets = 0
            local at = os.clock()
            H.step(1 / 60)
            M.own.frame, M.own.sets = math.max(M.own.frame, (os.clock() - at) * 1000), math.max(M.own.sets, sets)
        end
    end
    Frames(30)
    local half = Left(true)
    Bad(bad, half < 1500, "half a second after a sweep: boxes on " .. half .. " of 2500 shown texts")
    Frames(15)
    M.own.shown, M.own.hidden = Left(true), Left(false)
    Bad(bad, M.own.shown == 0, "0.75 s after a sweep: boxes on " .. M.own.shown .. " of 2500 shown texts")
    Frames(45)
    Bad(bad, Left(false) == 0, "1.5 seconds after a sweep: " .. Left(false) .. " of 1500 hidden texts have no font")
    Bad(bad, M.own.sets <= 130, M.own.sets .. " fonts set in one frame")
    M.own.after = Ms(5)
    Fight(false)
    return bad
end
