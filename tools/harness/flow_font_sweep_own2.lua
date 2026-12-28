-- Lua helpers for flow_font_sweep.py, part 4 (docs/LESSONS18.md lesson 114): texts on the ADDON'S own font (OwnFont.lua)
-- beside the box guard, in a window opened right after a sweep, with a file by hand like the object's, and a font changed
-- again and again. Run after flow_font_sweep_own.lua, before the game starts. Every text and file name is made up. Each
-- M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Pump = M.h.Bad, M.h.Pump
local S = M.s
local HasCyr, Sweep, Start, Face = S.HasCyr, S.Sweep, S.Start, S.Face
local LATIN, CYRFILE, FRAME = "Interface\\AddOns\\FlowSweep\\Letters.ttf", "Fonts\\ARIALN.TTF", 1 / 60

local function Boxes(fs) return HasCyr(fs:GetText()) and not H.drawsCyr(fs) end
local function Fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
-- `n` Ukrainian texts of the addon's on its own Cyrillic object, noted.
local function Texts(n, parent)
    local list = {}
    for i = 1, n do
        local fs = (parent or FlowSweep):CreateFontString(nil, "OVERLAY")
        fs:SetFontObject(FlowSweepCyrFont)
        fs:SetText(M.UK)
        UADD.OwnCyr(fs)
        list[i] = fs
    end
    return list
end
local function Count(list, test)
    local n = 0
    for _, fs in ipairs(list) do if test(fs) then n = n + 1 end end
    return n
end
-- Frames till test() is true, `most` at most (then most + 1).
local function Till(test, most)
    for i = 0, most do
        if test() then return i end
        H.step(FRAME)
    end
    return most + 1
end

-- ── 19 the box guard comes first on such a text: its own font still comes back with the English ───────────────
function M.ownGuard()
    local bad = {}
    Start()
    local own = FlowSweepCyrFont
    local list = Texts(60)
    local repairs = UADD.BoxRepairs()
    for turn = 1, 6 do                                           -- each at another moment of the second
        Face(own, LATIN)
        Pump(2.5)
        Bad(bad, Count(list, Boxes) == 0, "the setup: boxes at turn " .. turn)
        Face(own, CYRFILE)
        Till(function() return Count(list, function(fs) return fs:GetFontObject() ~= own end) == 0 end, 90)
        Face(own, LATIN)
        for _ = 1, 9 * turn do H.step(FRAME) end
    end
    UADD.OwnFonts(false)
    -- the guard's own look, before the core's: every text in turn
    Pump(2.5)
    Face(own, CYRFILE)
    Pump(2.5)
    Face(own, LATIN)
    for _, fs in ipairs(list) do UADD.BoxCheck(fs) end
    Bad(bad, UADD.BoxRepairs() > repairs, "the setup: the box guard repaired none")
    Bad(bad, Count(list, Boxes) == 0, "the guard left boxes")
    for _, fs in ipairs(list) do fs:SetText(M.EN) end            -- off
    Pump(3)
    local left = Count(list, function(fs) return fs:GetFontObject() ~= own or fs:GetFont() ~= LATIN end)
    Bad(bad, left == 0, "off: " .. left .. " of 60 texts keep our font")
    return bad
end

-- ── 20 a closed window with 300 texts, opened a frame or two after the first sweep, outside a fight ───────────
function M.ownOpened()
    local bad = {}
    M.opened = {}
    Start()
    for after = 1, 2 do
        local win = CreateFrame("Frame", nil, UIParent)
        win:SetPoint("CENTER")
        win:SetSize(100, 100)
        Face(FlowSweepCyrFont, CYRFILE)
        local list = Texts(300, win)
        win:Hide()
        Pump(90)                                                 -- calm: the redraw comes at once
        Sweep()
        for _ = 1, after do H.step(FRAME) end
        win:Show()
        local most = Count(list, Boxes)
        local frames = Till(function() return Count(list, Boxes) == 0 end, 120)
        M.opened[after] = frames
        -- 1: ours in the frame it opens in, before it is drawn
        Bad(bad, frames <= 1, "opened " .. after .. " frames after a sweep: boxes on " .. most .. " of 300 texts, for "
            .. frames .. " frames")
        for _, fs in ipairs(list) do fs:SetText(M.EN) end        -- out of the next window's queue
        win:Hide()
    end
    return bad
end

-- ── 21 the object's own file and size set by hand, then a Latin file by hand ──────────────────────────────────
function M.ownSame()
    local bad = {}
    Start()
    local list = Texts(3)
    local file, size, flags = FlowSweepCyrFont:GetFont()
    for _, fs in ipairs(list) do
        fs:SetFont(file, size, flags)
        UADD.OwnCyr(fs)
    end
    Pump(1.2)
    local function Latin(fs, at) H.Widget.SetFont(fs, LATIN, at, "") end     -- past the font hook (Hooks.lua; steps 23-26)
    for i, fs in ipairs(list) do if i < 3 then Latin(fs, size) end end
    Bad(bad, Count(list, Boxes) == 2, "the setup: no boxes")
    Pump(1.05)
    Bad(bad, Count(list, Boxes) == 0, "a Latin file by hand: boxes for over a second")
    Bad(bad, list[3]:GetFont() == file and not UADD.OurObject(list[3]:GetFontObject()), "a text that draws was changed")
    list[1]:SetText(M.EN)
    Pump(1.2)
    Bad(bad, list[1]:GetFont() == LATIN, "off: not its own file by hand: " .. tostring((list[1]:GetFont())))

    -- the object turns Latin first, the text keeps its file by hand; then a Latin one by hand
    local fs = list[3]
    Face(FlowSweepCyrFont, LATIN)
    Pump(1.2)
    Bad(bad, fs:GetFont() == file, "the setup: the file by hand is gone")
    Latin(fs, size)
    Pump(1.05)
    Bad(bad, not Boxes(fs), "the object Latin first, then a Latin file by hand: boxes")

    -- another size or another file by hand, many: all of them in the frames after a sweep, not some a second
    Face(FlowSweepCyrFont, CYRFILE)
    for name, by in pairs({ size = { CYRFILE, 20 }, file = { "Fonts\\FRIZQT___CYR.TTF", size } }) do
        local many = Texts(200)
        for _, t in ipairs(many) do
            t:SetFont(by[1], by[2], "")
            UADD.OwnCyr(t)
        end
        Pump(90)
        for _, t in ipairs(many) do Latin(t, by[2]) end
        Face(S.mod.texts[1].fs:GetFontObject(), LATIN)           -- an object of ours hit: a sweep; the addon's is not
        for _ = 1, 8 do H.step(FRAME) end
        Bad(bad, Count(many, Boxes) == 0, "another " .. name .. " by hand, then Latin and a sweep: boxes on "
            .. Count(many, Boxes) .. " of 200")
    end
    return bad
end

-- ── 22 3000 texts, the font changed at several moments while their own font goes back: how long till the last ──
M.LIMIT = 2                                                      -- seconds: the look once a second, then 60 a frame
M.turnAt = { 0, 12, 49, 70 }                                     -- frames into the give-back (50 frames and a bit)
function M.ownTurn()
    local bad, own, worst, never = {}, nil, 0, 0
    Start()
    own = FlowSweepCyrFont
    local list = Texts(3000)
    for i, fs in ipairs(list) do if i % 5 == 0 then fs:Hide() end end
    local function None() return Count(list, Boxes) == 0 end
    local said = {}
    for _, how in ipairs({ "face", "sweep", "fight", "fight in it" }) do
        for _, at in ipairs(never > 0 and {} or M.turnAt) do
            Face(own, CYRFILE)
            Pump(3)
            if how == "fight" then Fight(true) end
            Face(own, LATIN)
            Till(None, 300)
            Pump(1.5)
            Face(own, CYRFILE)
            Till(function() return list[1]:GetFontObject() == own or list[2]:GetFontObject() == own
                or Count(list, function(fs) return fs:GetFontObject() == own end) > 0 end, 90)     -- the give-back began
            for _ = 1, at do H.step(FRAME) end
            if how == "fight in it" then Fight(true) end
            if how == "sweep" then Sweep() else Face(own, LATIN) end
            local n = Till(None, 480)
            if n > 480 then never = never + 1 end
            worst = math.max(worst, n * FRAME)
            said[#said + 1] = how .. " " .. at .. ": " .. ("%.2f"):format(n * FRAME)
                .. (n > 480 and " left " .. Count(list, Boxes) or "")
            if H.combat then Fight(false) end
        end
    end
    M.turn = worst
    M.turns = table.concat(said, ", ")
    Bad(bad, never == 0, never .. " times texts stayed boxes for 8 s and more: " .. M.turns)
    Bad(bad, never > 0 or worst <= M.LIMIT, ("the last text readable after %.2f s: "):format(worst) .. M.turns)
    return bad
end
