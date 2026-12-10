-- /uadd test's window (UADD/TestPanel.lua) in the offline client, for flow_testpanel.py. Loaded after the game of
-- flow_testwin.py (its fonts, its screen, its cuts). Each step returns ok, detail; a click goes through H.call, so an
-- error that leaves our code reaches the harness's error list as it would reach the game's handler.
local H = HARNESS
local M = {}
H.testpanel = M

local function P() return UADD.TestPanel end
local function L() return UADD.TestPanel.L end
local function Win() return P() and P().Frame() end
local function Shown() local w = Win() return w and w:IsShown() and true or false end
local function Glyph() local w = UADD.TestWindow.Frame() return w and w:IsShown() and true or false end
local function Out(t) return table.concat(t, "; ") end
local function Slash(s) H.call("/uadd " .. s, SlashCmdList.UADD, s) end
local function Click(b) H.call("click", b:GetScript("OnClick"), b, "LeftButton") end
local function Wait(sec) H.pump(math.floor(sec / 0.05), function() return false end, 0.05) end
local function Mods() local m = (UADD_DB or {}).missed return m and m.mods end
local function Rec() return UADD.MissedOn() == true end
local function State() return Win().state:GetText() end

-- Every text of the window: its own and its buttons' labels.
local function Texts()
    local w = Win()
    return { title = w.title, state = w.state, hint = w.hint, x = w.x.label, toggle = w.toggle.label,
             clear = w.clear.label, fonts = w.fonts.label, selftest = w.selftest.label, done = w.save.label }
end

-- Runs step n under pcall: a throw is a failed step, never a dead flow.
function M.run(n)
    local ok, a, b = pcall(M["step" .. n])
    if not ok then return false, "threw: " .. tostring(a) end
    return a, b
end

-- 1: /uadd test shows the panel (not the glyph window): its labels, all in a Cyrillic font, no number anywhere,
-- Esc closes it, it is movable and on the screen; the save button is the biggest and at the bottom.
function M.step1()
    Slash("test")
    if not Shown() then return false, "panel not shown" end
    local bad, w, l = {}, Win(), L()
    if Glyph() then bad[#bad + 1] = "the glyph window opened too" end
    local want = { title = l.title, state = l.off, hint = l.hint, x = "X", toggle = l.start, clear = l.clear,
                   fonts = l.fonts, selftest = l.selftest, done = l.done }
    for k, fs in pairs(Texts()) do
        local t = fs:GetText()
        if t ~= want[k] then bad[#bad + 1] = ("%s: %q"):format(k, tostring(t)) end
        if not UADD.IsCyrFont((fs:GetFont())) then bad[#bad + 1] = k .. " not in a Cyrillic font" end
        if type(t) == "string" and t:find("%d") then bad[#bad + 1] = k .. " has a number" end
        if not fs:IsShown() then bad[#bad + 1] = k .. " hidden" end
    end
    local esc = false
    for _, name in ipairs(UISpecialFrames or {}) do esc = esc or name == "UADD_TestPanel" end
    if not esc then bad[#bad + 1] = "not in UISpecialFrames (Esc)" end
    if not (w:GetScript("OnDragStart") and w:GetScript("OnDragStop")) then bad[#bad + 1] = "not draggable" end
    if w:GetHeight() > UIParent:GetHeight() or w:GetWidth() > UIParent:GetWidth() then bad[#bad + 1] = "past the screen" end
    for _, k in ipairs({ "toggle", "clear", "fonts", "selftest" }) do
        local b = w[k]
        if b:GetWidth() >= w.save:GetWidth() or b:GetHeight() >= w.save:GetHeight() then bad[#bad + 1] = k .. " not smaller than save" end
    end
    local p = { w.save:GetPoint(1) }
    if p[1] ~= "BOTTOM" then bad[#bad + 1] = "save not at the bottom: " .. tostring(p[1]) end
    return #bad == 0, Out(bad)
end

-- 2: the toggle turns the missed recorder on and off; the state line and the label follow; so does
-- /uadd missed on|off typed with the window open.
function M.step2()
    local w, l, bad = Win(), L(), {}
    local function Is(on, how)
        local r, g = w.state:GetTextColor()
        local ok = Rec() == on and State() == (on and l.on or l.off) and w.toggle.label:GetText() == (on and l.stop or l.start)
            and ((UADD_DB.missed or {}).on == true) == on and (on and g > 0.9 and r < 0.5 or not on and g < 0.7)
        if not ok then
            bad[#bad + 1] = ("%s: rec %s state %q label %q colour %.2f,%.2f"):format(how, tostring(Rec()),
                tostring(State()), tostring(w.toggle.label:GetText()), r or -1, g or -1)
        end
    end
    Is(false, "start")
    Click(w.toggle) Is(true, "toggle on")
    Click(w.toggle) Is(false, "toggle off")
    Slash("missed on") Is(true, "/uadd missed on")
    Slash("missed off") Is(false, "/uadd missed off")
    return #bad == 0, Out(bad)
end

-- 3: «Почати заново» asks first in the window; the ask ends after 5 s; Esc ends it too; only a second press
-- within 5 s clears the records.
function M.step3()
    local w, l, bad = Win(), L(), {}
    Click(w.toggle)
    local function Plant() Mods().planted = { texts = { a = { n = 1 } } } end
    local function Has() return Mods() and Mods().planted ~= nil end
    Plant()
    Click(w.clear)
    if w.clear.label:GetText() ~= l.sure or not Has() then bad[#bad + 1] = "first press: " .. tostring(w.clear.label:GetText()) .. " kept " .. tostring(Has()) end
    Wait(7)
    if w.clear.label:GetText() ~= l.clear or not Has() then bad[#bad + 1] = "after 7 s: " .. tostring(w.clear.label:GetText()) .. " kept " .. tostring(Has()) end
    Click(w.clear)
    if not Has() then bad[#bad + 1] = "a press after the ask ended cleared at once" end
    w:Hide() Slash("test")
    if w.clear.label:GetText() ~= l.clear then bad[#bad + 1] = "Esc kept the ask: " .. tostring(w.clear.label:GetText()) end
    Click(w.clear) Click(w.clear)
    if Has() or next(Mods() or {}) ~= nil then bad[#bad + 1] = "two presses did not clear" end
    if w.clear.label:GetText() ~= l.clear then bad[#bad + 1] = "label after clear: " .. tostring(w.clear.label:GetText()) end
    if not Rec() or State() ~= l.on then bad[#bad + 1] = "clear changed the recording" end
    Click(w.toggle)
    return #bad == 0, Out(bad)
end

-- 4: «Символи у шрифтах» opens the glyph window; «Самоперевірка вікон» runs the selftest.
function M.step4()
    local w, bad = Win(), {}
    Click(w.fonts)
    if not Glyph() then bad[#bad + 1] = "glyph window not shown" end
    UADD.TestWindow.Frame():Hide()
    local st, got = UADD.SelfTestCommand, nil
    UADD.SelfTestCommand = function(a) got = a end
    Click(w.selftest)
    UADD.SelfTestCommand = st
    if got == nil then bad[#bad + 1] = "selftest not run" end
    return #bad == 0, Out(bad)
end

-- 5: «Готово — зберегти» reloads the UI (that writes the saved data).
function M.step5()
    H.reloadRequested = nil
    Click(Win().save)
    return H.reloadRequested == true, "reload asked " .. tostring(H.reloadRequested)
end

-- 6: the hidden aliases still work: test fonts, missed on|clear|off, selftest.
function M.step6()
    local bad = {}
    Win():Hide()
    Slash("test fonts")
    if not Glyph() or Shown() then bad[#bad + 1] = ("test fonts: glyph %s panel %s"):format(tostring(Glyph()), tostring(Shown())) end
    UADD.TestWindow.Frame():Hide()
    Slash("test   FONTS  ")
    if not Glyph() then bad[#bad + 1] = "test FONTS: no glyph window" end
    UADD.TestWindow.Frame():Hide()
    Slash("missed on")
    if not Rec() then bad[#bad + 1] = "missed on" end
    Mods().planted = { texts = { a = { n = 1 } } }
    Slash("missed clear")
    if next(Mods()) ~= nil then bad[#bad + 1] = "missed clear" end
    Slash("missed off")
    if Rec() then bad[#bad + 1] = "missed off" end
    local st, got = UADD.SelfTestCommand, nil
    UADD.SelfTestCommand = function(a) got = a end
    Slash("selftest")
    UADD.SelfTestCommand = st
    if got == nil then bad[#bad + 1] = "selftest alias" end
    return #bad == 0, Out(bad)
end

-- 7: chaos (lesson 21): odd arguments, 100 toggles and opens, combat, UADD off, our own code throwing, no ReloadUI.
-- Each error is UADD's report, never the game's handler; the window opens again after.
function M.step7()
    local bad, l = {}, L()
    for _, s in ipairs({ "test x", "test  ", "TEST", "test fonts extra", "test " .. ("ж"):rep(3000), "test \0" }) do
        Slash(s)
        if UADD.TestWindow.Frame() then UADD.TestWindow.Frame():Hide() end
    end
    local w = Win()
    for _ = 1, 100 do Slash("test") end
    if Win() ~= w or not Shown() then bad[#bad + 1] = "100 opens: a new frame or hidden" end
    for _ = 1, 100 do Click(w.toggle) end
    if Rec() or State() ~= l.off then bad[#bad + 1] = "100 toggles: not off" end
    for _ = 1, 51 do Click(w.clear) end
    H.combat = true
    w:Hide() Slash("test")
    Click(w.toggle)
    local inFight = Shown() and Rec() and State() == l.on
    Click(w.fonts)
    local glyphInFight = Glyph()
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    if not inFight or glyphInFight or not Glyph() then
        bad[#bad + 1] = ("combat: panel %s glyph in fight %s after %s"):format(tostring(inFight), tostring(glyphInFight), tostring(Glyph()))
    end
    UADD.TestWindow.Frame():Hide()
    Click(w.toggle)
    Slash("all off") w:Hide() Slash("test") Click(w.toggle)
    if not Shown() or not Rec() then bad[#bad + 1] = "UADD off: panel or toggle dead" end
    Click(w.toggle) Slash("all on")
    local mc = UADD.MissedCommand
    UADD.MissedCommand = function() error("panel boom") end
    Click(w.toggle)
    UADD.MissedCommand = mc
    if Shown() or not tostring(UADD.lastError):find("panel boom", 1, true) then bad[#bad + 1] = "a throw: not closed or not reported" end
    local reload = ReloadUI
    ReloadUI = nil
    Slash("test") Click(w.save)
    ReloadUI = reload
    if Shown() or not tostring(UADD.lastError):find("no ReloadUI", 1, true) then bad[#bad + 1] = "no ReloadUI: not closed or not reported" end
    Slash("test")
    if not Shown() or State() ~= (Rec() and l.on or l.off) then bad[#bad + 1] = "not back after the errors" end
    return #bad == 0, Out(bad)
end

-- For step 8 (after /reload): recording on, kept in the saved data.
function M.recordOn() Slash("missed on") return Rec() end
function M.afterReload()
    Slash("test")
    local saved = ((UADD_DB or {}).missed or {}).on == true      -- the switch the recorder reads when a module joins
    return Shown() and saved and State() == L().on,
        ("shown %s saved on %s state %q"):format(tostring(Shown()), tostring(saved), tostring(Win() and State()))
end
