-- Lua helpers for flow_font_sweep.py, part 8 (docs/LESSONS18.md lesson 114): a font WITH our letters picked for all, seconds
-- later one without. Our redraw between the two gives each text its own font back, which draws Cyrillic then: a record of
-- the font it had before is stale (UADD/FontReadBack.lua U.FontStale), and the text is noted (U.OwnCyr). The walker's
-- texts, AceFont's, U.CyrFix's. Run after flow_font_sweep_new.lua, before the game starts. Every text and file name is
-- made up. Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Pump = M.h.Bad, M.h.Name, M.h.Pump
local HasCyr, Sweep, Start = M.s.HasCyr, M.s.Sweep, M.s.Start
local LATIN, CYRFILE = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF"

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function Hold(on)
    H.keys.SHIFT = on
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", on and 1 or 0)
    Pump(on and 2.2 or 1.2)
end
local function Uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end

-- A second stand-in module: one text of each core way to put our font on, all on one Latin object of the addon's.
local function Module()
    local U, on, kept = UADD, false, {}
    local own = CreateFont("FlowTurnFont")
    own:SetFont(LATIN, 13, "")
    local win = CreateFrame("Frame", "FlowTurn", UIParent)
    win:SetPoint("CENTER")
    win:SetSize(200, 100)
    win:Show()
    rawset(win, "AddLine", false)                                -- the stand-in gives it to every frame: no tooltip
    local other = CreateFrame("Frame", nil, UIParent)
    other:SetPoint("CENTER")
    other:SetSize(200, 100)
    other:Show()
    local function Text(parent)
        local fs = parent:CreateFontString(nil, "OVERLAY")
        fs:SetFontObject(own)
        fs:SetText(M.EN)
        return fs
    end
    local all = {}
    local function Fresh() all.walker, all.ace, all.fix = Text(win), Text(other), Text(other) end
    Fresh()
    local W = U.Walk({ key = "flowturn", title = "FlowTurn", font = true, roots = function() return { win } end,
        On = function() return on end, Lookup = function(t) return t == M.EN and M.UK or nil end })
    local function Words(uk)
        if uk then
            U.AceFont.Set(all.ace, "FlowTurn")
            all.ace:SetText(M.UK)
            if U.CyrFix(all.fix, kept) then all.fix:SetText(M.UK) end
        else
            all.ace:SetText(M.EN)
            U.AceFont.Stop("FlowTurn")
            all.fix:SetText(M.EN)
            U.CyrUnfix(all.fix, kept)
        end
    end
    U.RegisterModule("flowturn", { title = "FlowTurn", Command = function(arg)
        if arg ~= "on" and arg ~= "off" then return end
        on = arg == "on"
        Words(on)
        W.Sync()
        if not on then W.Remove() end
    end })
    U.OnOriginal(function(show) if on then Words(not show) end end, "flowturn")
    Uadd("flowturn on")
    Pump(0.2)
    return all, own, kept, other, Fresh
end

local function Look(bad, all, what, t)
    for name, fs in pairs(all) do
        Bad(bad, not Boxes(fs), what .. ": boxes on the text of " .. name .. ", " .. Name(fs:GetFontObject()))
        Bad(bad, fs:GetText() == (t or M.UK), what .. ": the text of " .. name .. " is " .. tostring(fs:GetText()))
    end
end
local function Own(bad, all, own, file, what, but)
    for name, fs in pairs(all) do
        Bad(bad, name == but or fs:GetFontObject() == own and fs:GetFont() == file,what .. ": not its own font on the text of " .. name
            .. ": " .. Name(fs:GetFontObject()) .. " " .. tostring((fs:GetFont())))
    end
end

-- ── 35 picks 3 s apart, two rounds, the last one in a fight, the key held over one ───────────────────────────
function M.turnPicks()
    local bad = {}
    Start()
    local all, own = Module()
    Look(bad, all, "the setup")
    for round = 1, 3 do
        local what = "round " .. round
        Sweep(CYRFILE)
        Look(bad, all, what .. ", a font with our letters")
        Pump(12)                                                 -- the redraw between, late in the later rounds
        Look(bad, all, what .. ", 12 s later")
        if round == 1 then Pump(3) end
        if round == 3 then Fight(true) end
        Sweep()
        Look(bad, all, what .. ", then a Latin one, at once")
        Pump(3)
        Look(bad, all, what .. ", 3 s later")
    end
    Pump(20)
    Look(bad, all, "20 s more in the fight")
    Fight(false)
    Pump(12)
    Look(bad, all, "after the fight")

    Sweep(CYRFILE)                                               -- the key down over the Latin pick, then up
    Pump(12)
    Hold(true)
    Look(bad, all, "held", M.EN)
    Sweep()
    Pump(1)
    Look(bad, all, "held, a Latin one", M.EN)
    Hold(false)
    Look(bad, all, "the key up")
    Uadd("flowturn off")
    Pump(1.2)
    Look(bad, all, "off", M.EN)
    Own(bad, all, own, LATIN, "off")

    Uadd("flowturn on")                                          -- off after the pick with our letters: that font
    Pump(12)
    Sweep(CYRFILE)
    Pump(12)
    Uadd("flowturn off")
    Pump(1.2)
    Own(bad, all, own, CYRFILE, "off on the font with our letters")
    return bad
end

-- A button of the addon's: its normal state's font has our letters, the one under the mouse has not.
local function Button(parent, normal, over)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("CENTER")
    b:SetSize(120, 22)
    b:SetText(M.EN)
    b:SetNormalFontObject(normal)
    b:SetHighlightFontObject(over)
    b:Show()
    rawset(b, "AddLine", false)                                  -- no tooltip, as `win` in Module
    b:GetFontString():SetFontObject(normal)                      -- as the client puts its state's object on it
    return b
end

-- ── 37 the key held while ours is on over a font with our letters: the record stays with ours, for a later off ──
function M.turnHeld()
    local bad = {}
    Start()
    local all, own, _, other = Module()
    local function KeyThenOff(what, file)
        Hold(true)
        Look(bad, all, what .. ", held", M.EN)
        Hold(false)
        Look(bad, all, what .. ", the key up")
        Hold(true)
        Hold(false)
        Uadd("flowturn off")
        Pump(1.2)
        Look(bad, all, what .. ", off", M.EN)
        Own(bad, all, file, CYRFILE, what .. ", off")
    end
    Sweep(CYRFILE)
    Hold(true)                                                   -- held at off too
    Uadd("flowturn off")
    Hold(false)
    Own(bad, all, own, CYRFILE, "off while held")
    Uadd("flowturn on")
    KeyThenOff("a font with our letters", own)

    -- the walker and AceFont put ours over such a font only on a button with another state in a Latin one
    local normal, over = CreateFont("FlowHeldNormal"), CreateFont("FlowHeldOver")
    normal:SetFont(CYRFILE, 12, "")
    over:SetFont(LATIN, 12, "")
    local win, buttons = _G.FlowTurn, {}
    for name, parent in pairs({ walker = win, ace = other, fix = other }) do
        buttons[name] = Button(parent, normal, over)
        all[name] = buttons[name]:GetFontString()
    end
    Uadd("flowturn on")
    Pump(0.2)
    for name, b in pairs(buttons) do
        Bad(bad, b:GetHighlightFontObject() ~= over, "the setup: no copy of ours under the mouse on the button of " .. name)
    end
    KeyThenOff("a button", normal)
    for name, b in pairs(buttons) do
        Bad(bad, b:GetHighlightFontObject() == over and b:GetNormalFontObject() == normal, "off: our copy is left on the button of "
            .. name .. ": " .. Name(b:GetHighlightFontObject()) .. " " .. Name(b:GetNormalFontObject()))
    end
    return bad
end

-- ── 36 a font with our letters by hand over a record of a Latin one by hand; one state of a button ───────────
function M.turnHand()
    local bad, U = {}, UADD
    Start()
    local all, _, kept, other, fresh = Module()
    Uadd("flowturn off")
    for _, fs in pairs(all) do fs:SetFont(LATIN, 17, "") end
    Uadd("flowturn on")
    Pump(0.2)
    Look(bad, all, "a Latin file by hand")
    for _, fs in pairs(all) do fs:SetFont(CYRFILE, 18, "") end
    Uadd("flowturn off")
    Pump(1.2)
    for name, fs in pairs(all) do
        local p, s = fs:GetFont()
        Bad(bad, p == CYRFILE and math.abs(s - 18) < 0.05, "off: not its newest file by hand on the text of " .. name
            .. ": " .. tostring(p) .. " " .. tostring(s))
    end

    -- another object of the addon's put on over ours, with our letters till it changes; the module drew again between
    fresh()
    Uadd("flowturn on")
    Pump(0.2)
    local new = CreateFont("FlowTurnNew")
    new:SetFont(CYRFILE, 14, "")
    for _, fs in pairs(all) do fs:SetFontObject(new) end
    Uadd("flowturn on")
    Pump(0.2)
    Own(bad, all, new, CYRFILE, "the setup, a new object", "fix")
    new:SetFont(LATIN, 14, "")
    Look(bad, all, "a new object, drawn again, then Latin, at once")
    Uadd("flowturn off")
    Pump(1.2)
    Own(bad, all, new, LATIN, "off after a new object")

    -- a button: its normal state's font has our letters, the one under the mouse has not
    local normal, over = CreateFont("FlowTurnNormal"), CreateFont("FlowTurnOver")
    normal:SetFont(CYRFILE, 12, "")
    over:SetFont(LATIN, 12, "")
    local b = Button(other, normal, over)
    local label = b:GetFontString()
    Bad(bad, U.CyrFix(label, kept) and U.CyrFix(label, kept), "the setup: no font on the button")
    label:SetText(M.UK)
    Bad(bad, b:GetHighlightFontObject() ~= over, "the setup: no copy of ours under the mouse")
    normal:SetFont(LATIN, 12, "")
    Bad(bad, not Boxes(label), "a button's normal state Latin: boxes")
    label:SetText(M.EN)
    U.CyrUnfix(label, kept)
    Pump(1.2)
    Bad(bad, b:GetHighlightFontObject() == over and b:GetNormalFontObject() == normal, "off: our copy is left on a button: "
        .. Name(b:GetHighlightFontObject()) .. " " .. Name(b:GetNormalFontObject()))
    return bad
end
