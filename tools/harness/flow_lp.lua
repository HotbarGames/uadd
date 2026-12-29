-- Lua helpers and steps for flow_lp.py, on the Leatrix Plus stand-in (tools/harness/lp) with the real UADD_LeatrixPlus.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.lp: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.LP by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Leatrix Plus here: the stand-in's texts are read from Leatrix_PlusStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.lp, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works.
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLineRaw = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
    tip.AddLine = tip.AddLineRaw
    tip.AddDoubleLine = function(_, l, r) tip:AddLineRaw(l) _G[name .. "TextRight" .. n]:SetText(r) end
end
local function Tip1() return GameTooltipTextLeft1:GetText() end

-- The game's table of windows the Escape key closes: some names are the game's before Leatrix makes its own.
UISpecialFrames = UISpecialFrames or {}
if #UISpecialFrames == 0 then table.insert(UISpecialFrames, "GameMenuFrame") end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end
function M.other(text)           -- another addon's chat line, the same text and colour as Leatrix's Print
    local n = #H.chat
    DEFAULT_CHAT_FRAME:AddMessage(text, 1, .85, 0)
    return H.chat[n + 1]
end

local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    cb = "Вихитати штуковину", note = "Потрібне перезавантаження гаджета.", hid = "Прихована сторінка хитання",
    info = "Хитка картка", cvs = "Хитка лінія полотна", quest = "Вихитано.", card = "Хитка лінія картки",
    label = "Хитка ставка", reload = "Потрібне перезавантаження хитання." }
M.UK = UK
local S, U, ns, T

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("lp " .. cmd) M.wait(0.3) end
local function Tipglue(a, b) return a .. "|n|n* " .. b end
-- the texts of the main panel, in a fixed order
local function Texts()
    return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText(), S.cb.f:GetText(), S.infoText:GetText() }
end
local function Wanted(uk)
    if uk then return { UK.title, UK.tab, UK.button, UK.cb .. "*", UK.info } end
    return { T.title, T.tab, T.button, T.cb .. "*", T.info }
end
local function Is(list, want)
    for i = 1, #want do if list[i] ~= want[i] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end

function M.inject()
    S, U, ns = Leatrix_PlusStandIn, UADD, H.ns.UADD_LeatrixPlus
    T = S.T
    for k, uk in pairs(UK) do ns.LP[Key(T[k])] = uk end
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Card()
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.LP[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    M.wait(0.2)
    return S.title:GetText(), want
end

-- 1 the walk is ours, in a Cyrillic font; another addon's window with the same English is left alone
R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: title, tab, button, checkbox (glued *) and a fixed-name frame are ours", Is(t, Wanted(true)), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button)
        and CyrFont(S.cb.f) and CyrFont(S.infoText), "")
    Res(out, "another addon's window (in UISpecialFrames) with the same English is left alone",
        S.otherText:GetText() == T.title, S.otherText:GetText())
    Res(out, "its info card (game names) stays English even with a text of ours for it",
        S.cardText:GetText() == T.card and not CyrFont(S.cardText), S.cardText:GetText())
    return out
end

-- 2 the hold key
R[2] = function()
    M.key(true)
    local held, out = Texts(), {}
    M.key(false)
    Res(out, "hold key: English while held", Is(held, Wanted(false)), Show(held))
    Res(out, "hold key: ours again on release", Is(Texts(), Wanted(true)), Show(Texts()))
    return out
end

-- 3 off, on
R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.title) or CyrFont(S.cb.f)
    S.Redraw() M.wait(0.1)
    local again = Texts()
    S.Print(T.say)
    local line = H.chat[#H.chat]
    Uadd("on")
    Res(out, "off: English back", Is(off, Wanted(false)), Show(off))
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw and a print stay English", Is(again, Wanted(false)) and line == T.say, Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), Wanted(true)), Show(Texts()))
    return out
end

-- 4 a config panel made after login (its own random name)
R[4] = function()
    local fs = S.Late()
    M.wait(0.2)
    return Res({}, "a panel made later (random name, in UISpecialFrames) is ours, in a Cyrillic font",
        fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
end

-- 5 chat: a print of its own (no prefix); the same line from another addon is left alone; a game-name line stays English
R[5] = function()
    local out = {}
    local n = #H.chat
    S.Print(T.say)
    local mine = H.chat[n + 1]
    S.Print("Wibble plonk")
    local unknown = H.chat[n + 2]
    local other = M.other(T.say)
    local quest_line = "Zorp the Wibbler (123):|cffffffff " .. T.quest
    S.PrintQuest("Zorp the Wibbler", 123)
    local quest = H.chat[#H.chat]
    S.PrintValue("42")
    local num = H.chat[#H.chat]
    S.PrintValue("Zorp the Wibbler")
    local named = H.chat[#H.chat]
    Res(out, "a status line with a number in white is ours", num == UK.label .. ": |cffffffff42", num)
    Res(out, "a status line with a name in white stays whole English", named == T.label .. ": |cffffffffZorp the Wibbler", named)
    Res(out, "its own print is ours", mine == UK.say, mine)
    Res(out, "its print of an unknown text is left alone", unknown == "Wibble plonk", unknown)
    Res(out, "the same text and colour from another addon is left alone", other == T.say, other)
    Res(out, "a line with a game name in it stays whole English", quest == quest_line, quest)
    return out
end

-- 6 tooltip lines: the glued tip (text, "|n|n* ", note) whole ours, whole English when a piece is missing,
-- the same line from other code, held, off
R[6] = function()
    local out = {}
    local en, uk = Tipglue(T.tip, T.note), Tipglue(UK.tip, UK.note)
    S.Hover(S.cb)
    Res(out, "a glued tip (with the reload note) is whole ours", Tip1() == uk, Tip1())
    GameTooltip:Hide()
    S.Hover(S.cb2)
    Res(out, "a plain tip is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:Hide()
    local note = ns.LP[Key(T.note)]
    ns.LP[Key(T.note)] = nil
    ns.Words.Forget()
    S.Hover(S.cb)
    Res(out, "a glued tip with a piece that has no Ukrainian is whole English", Tip1() == en, Tip1())
    GameTooltip:Hide()
    ns.LP[Key(T.note)] = note
    ns.Words.Forget()
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    M.key(true)
    S.Hover(S.cb)
    local held = Tip1()
    GameTooltip:Hide()
    M.key(false)
    Res(out, "held: its tip is whole English", held == en, held)
    Uadd("off")
    S.Hover(S.cb)
    local off = Tip1()
    GameTooltip:Hide()
    Uadd("on")
    Res(out, "off: its tip is whole English", off == en, off)
    S.Hover(S.cb)
    Res(out, "on again: ours", Tip1() == uk, Tip1())
    GameTooltip:Hide()
    return out
end

-- 7 combat: a panel made in a fight is walked when the fight ends; turned on in a fight, ours when it ends
R[7] = function()
    local out, fight = {}, InCombatLockdown
    InCombatLockdown = function() return true end
    local fs = S.Panel()
    M.wait(1.5)
    local during = fs:GetText()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.2)
    Res(out, "a panel made in a fight stays English until the fight ends, then is ours",
        during == T.late and fs:GetText() == UK.late, tostring(during) .. " | " .. tostring(fs:GetText()))
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), Wanted(true)), Show(Texts()))
    return out
end

-- 8 five errors turn the module off
R[8] = function()
    local mt = getmetatable(ns.LP)
    setmetatable(ns.LP, { __index = function() error("lp: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.LP, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), Wanted(false)),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end

-- 11 a hidden page walked when it is shown; the settings canvas (nameless) walked when it is shown
function R.pages()
    M.inject()
    local out = {}
    local title, cb = S.ShowPage()
    M.wait(0.3)
    Res(out, "a hidden page walked when it is shown: title and checkbox (glued *) are ours",
        title:GetText() == UK.hid and cb.f:GetText() == UK.cb .. "*", title:GetText() .. " | " .. cb.f:GetText())
    Res(out, "the page's checkbox tip is whole ours", (function() S.Hover(cb) local t = Tip1() GameTooltip:Hide()
        return t == Tipglue(UK.tip, UK.note) end)(), "")
    S.canvas:Show()
    M.wait(0.3)
    -- the canvas holds only the addon's names and a web address: the module leaves it alone (Screen.lua)
    Res(out, "the settings canvas (names and an address) is left alone", S.canvasText:GetText() == T.cvs, S.canvasText:GetText())
    return out
end

-- 10 its own language set to another one: the module is off, its English stays
function R.lang()
    S, U, ns = Leatrix_PlusStandIn, UADD, H.ns.UADD_LeatrixPlus
    T = S.T
    for k, uk in pairs(UK) do ns.LP[Key(T[k])] = uk end
    ns.Words.Forget()
    S.Redraw()
    M.wait(0.3)
    local out = {}
    Res(out, "its language is another one: the module is off and its texts stay English",
        not ns.On() and Is(Texts(), Wanted(false)), tostring(ns.On()) .. " | " .. Show(Texts()))
    Res(out, "its language is another one: not in our font", not CyrFont(S.title), "")
    local said = false
    for _, line in ipairs(H.chat) do if tostring(line):find("Leatrix Plus: ", 1, true) then said = true end end
    Res(out, "its language is another one: the module says so in the chat", said, "")
    return out
end

-- 12 its language is "Automatic" (1): the module is on
function R.auto()
    M.inject()
    return Res({}, "its language is Automatic (1): ours", ns.On() and Is(Texts(), Wanted(true)), Show(Texts()))
end
