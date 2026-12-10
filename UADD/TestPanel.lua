-- /uadd test: the tester's one window (owner, 2026-12-10: the commands were too many to remember). The tester turns
-- the recording on, plays, runs the two automatic checks when asked, and at the end presses «Готово — зберегти»:
-- ReloadUI writes the saved data, which Claude reads after «перевірив». No live numbers here: nobody reads them.
-- Recording is the missed recorder (Missed.lua, U.MissedCommand); the CPU record follows it (Perf.lua).
-- The old commands stay as hidden aliases (Core.lua): /uadd missed on|off|clear, /uadd selftest, /uadd perf,
-- /uadd cpu, and /uadd test fonts for the glyph window alone (TestWindow.lua).
-- Safe by design (lessons 19, 39, 45, 46): only frames and texts of its own (UADD/WinKit.lua), every label in a
-- Cyrillic font read back, no button state fonts (each label is a text of the window); any error: the window closes
-- and UADD reports it, never the game's handler; it opens again next time.

local U = UADD
local K = U.WinKit
local P = {}
U.TestPanel = P

local NAME, W, H, SURE_S = "UADD_TestPanel", 330, 232, 5
local PAD = K.PAD
local GREEN, GREY = { 0.4, 1, 0.4 }, { 0.62, 0.62, 0.62 }
-- Every text of the window. Each label fits its button (tools/test_testpanel.py measures them, lesson 5).
local L = {
    title = "Перевірка UADD",
    on = "Запис увімкнено", off = "Запис вимкнено",
    start = "Увімкнути", stop = "Вимкнути",
    clear = "Почати заново", sure = "Точно очистити?",
    fonts = "Символи у шрифтах", selftest = "Самоперевірка вікон",
    done = "Готово — зберегти",
    hint = "Грай як завжди. Наприкінці натисни «Готово — зберегти» і скажи Claude «перевірив».",
}
-- Button widths and heights, and the font of their labels.
local BOX = {
    toggle = { 110, 22 }, clear = { 150, 22 }, fonts = { 150, 22 }, selftest = { 150, 22 },
    done = { W - 2 * PAD, 34, "GameFontNormalLarge" },
}
P.L, P.BOX = L, BOX                                -- for the checks

local win, sure, token = nil, false, 0
local kept = setmetatable({}, { __mode = "k" })    -- U.CyrFix records of the window's own Ukrainian

function P.Frame() return win end
-- Recording: the recorder's saved switch (Missed.lua reads it when a module joins, Perf.lua at load), so the line
-- says what this session and the next one after /reload do; the live flag counts too.
function P.Recording()
    local db = rawget(_G, "UADD_DB")
    local m = type(db) == "table" and db.missed
    if type(m) == "table" and m.on == true then return true end
    return U.MissedOn ~= nil and U.MissedOn() == true
end
function P.Sure() return sure end

local function Say(fs, s) K.Say(fs, s, kept) end
local function Now() local ok, t = pcall(GetTime) return ok and type(t) == "number" and t or 0 end

-- Any error inside: the window closes and is built again next time; UADD reports it (never the game's handler).
function P.Fail(err)
    if win then
        pcall(win.Hide, win)
        if not win.built then win = nil end        -- a half-built window is made again; a whole one is kept
    end
    sure = false
    pcall(U.ReportError, "/uadd test: " .. tostring(err))
end

local function Button(key, fn)
    local box = BOX[key]
    return K.Button(win, L[key], box[1], box[2], fn, P.Fail, kept, box[3])
end

-- The state line and the toggle's label follow the recorder, whoever switched it (here or /uadd missed).
local function Sync()
    if not (win and win.built) then return end
    local on = P.Recording()
    local k = on and GREEN or GREY
    Say(win.state, on and L.on or L.off)
    win.state:SetTextColor(k[1], k[2], k[3])
    Say(win.toggle.label, on and L.stop or L.start)
end

local function Unsure()
    sure = false
    token = token + 1
    if win and win.built then Say(win.clear.label, L.clear) end
end

local function Toggle()
    if not U.MissedCommand then error("no missed recorder", 0) end
    U.MissedCommand(P.Recording() and "off" or "on")
    Sync()
end

-- «Почати заново»: the first press asks in the window itself, the second within SURE_S seconds clears.
local function Clear()
    if sure and Now() <= sure then
        Unsure()
        if not U.MissedCommand then error("no missed recorder", 0) end
        U.MissedCommand("clear")
        Sync()
        return
    end
    sure = Now() + SURE_S
    token = token + 1
    local mine = token
    Say(win.clear.label, L.sure)
    if C_Timer and type(C_Timer.After) == "function" then
        pcall(C_Timer.After, SURE_S, function() if token == mine and sure then pcall(Unsure) end end)
    end
end

local function Fonts() if U.TestCommand then U.TestCommand() end end
local function SelfTest() if U.SelfTestCommand then U.SelfTestCommand("") end end
local function Done()
    local reload = rawget(_G, "ReloadUI")
    if type(reload) ~= "function" then error("no ReloadUI", 0) end
    reload()                                       -- writes UADD_DB: the recorded data for Claude
end

local function Make()
    win = K.Shell(NAME, L.title, kept, P.Fail)
    win:SetSize(W, H)
    win:SetPoint("RIGHT", UIParent, "RIGHT", -60, 40)
    win.state = K.Text(win, "GameFontHighlight")
    win.state:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -46)
    win.toggle = Button("toggle", Toggle)
    win.toggle:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -40)
    win.clear = Button("clear", Clear)
    win.clear:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -72)
    win.fonts = Button("fonts", Fonts)
    win.fonts:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -104)
    win.selftest = Button("selftest", SelfTest)
    win.selftest:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -104)
    win.hint = K.Text(win, "GameFontHighlightSmall")
    win.hint:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -138)
    win.hint:SetWidth(W - 2 * PAD)
    win.hint:SetJustifyH("LEFT")
    win.hint:SetWordWrap(true)
    Say(win.hint, L.hint)
    win.save = Button("done", Done)               -- the main button: biggest, at the bottom
    win.save:SetPoint("BOTTOM", win, "BOTTOM", 0, PAD)
    win:HookScript("OnShow", function() local ok, err = pcall(Sync) if not ok then P.Fail(err) end end)
    win:HookScript("OnHide", function() pcall(Unsure) end)
    win.built = true
end

local function Open()
    if not (win and win.built) then Make() end
    Sync()
    win:Show()
end

-- After /uadd missed on|off|clear typed with the window open (Core.lua): the state line follows.
function P.Sync()
    if not (win and win.built) then return end
    local ok, err = pcall(Sync)
    if not ok then P.Fail(err) end
end

function P.Open()
    local ok, err = pcall(Open)
    if not ok then P.Fail(err) end
    return ok
end

-- /uadd test: opens the window (again: brought up as it is; the state read anew).
function U.TestPanelCommand() P.Open() end
