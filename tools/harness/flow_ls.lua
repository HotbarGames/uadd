-- Lua helpers and steps for flow_ls.py, on the Leatrix Sounds stand-in (tools/harness/ls) with the real UADD_LeatrixSounds.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run; the steps with a game of their own are in flow_ls2.lua (run after this file). HARNESS.ls: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.LS by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Leatrix Sounds here: the stand-in's texts are read from Leatrix_SoundsStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.ls, M.R = M, R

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
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end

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

-- ours by role (a made-up Ukrainian for each made-up English of the stand-in)
local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", hid = "Прихована сторінка хитання",
    child = "Хитка пізня мітка", cvs = "Хитка лінія полотна",
    h1 = "Хитні факти", b1 = "Плонкніть гаджет двічі.", h2 = "Поради щодо гаджетів", b2 = "Хитайте, коли готово.",
    h3 = "Правила штуковин", b3 = "Ніколи не плонкайте самі.", role1 = "Хитання", role2 = "Плонк",
    head = "Група плонку", track1 = "Хитка доріжка" }
-- templates: the English with %s for each number, our text with %s; the sorts: v a value
local TPL = { { "resultsT", "%s wobbles", "%s результатів", "v" }, { "result1", "%s wobble", "%s результат", "v" },
    { "kitT", "Wobble kit %s (%s plonks)", "Хитка добірка %s (%s плонків)", "vv" } }
M.UK = UK
local S, U, ns, T

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("ls " .. cmd) M.wait(0.3) end
local GOLD = "|cffffd200"
local function Help(h, b)            -- the help string with each piece given (English or ours)
    return GOLD .. h[1] .. "|r|n" .. b[1] .. "|n|n" .. GOLD .. h[2] .. "|r|n" .. b[2] .. "|n|n"
        .. GOLD .. h[3] .. "|r|n" .. b[3]
end
local function HelpUk() return Help({ UK.h1, UK.h2, UK.h3 }, { UK.b1, UK.b2, UK.b3 }) end
local function HelpEn() return Help({ T.h1, T.h2, T.h3 }, { T.b1, T.b2, T.b3 }) end
-- the texts of the main panel, in a fixed order
local function Texts()
    return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText(), S.results:GetText(), S.roles:GetText(),
        S.head:GetText(), S.help:GetText() }
end
local function Wanted(uk)
    if uk then
        return { UK.title, UK.tab, UK.button, "|cffffffaa3 результатів", UK.role1 .. ", " .. UK.role2,
            GOLD .. UK.head, HelpUk() }
    end
    return { T.title, T.tab, T.button, "|cffffffaa3 " .. T.results, T.role1 .. ", " .. T.role2, GOLD .. T.head, HelpEn() }
end
local function Is(list, want)
    for i = 1, #want do if list[i] ~= want[i] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end

local function Setup()
    S, U, ns = Leatrix_SoundsStandIn, UADD, H.ns.UADD_LeatrixSounds
    T = S.T
    if M.onEnv then M.onEnv(S, U, ns, T) end
end
-- the helpers flow_ls2.lua takes (it runs after this file)
M.lib = { CyrFont = CyrFont, Res = Res, Key = Key, Texts = Texts, Wanted = Wanted, Is = Is, Show = Show, Setup = Setup }
function M.inject()
    Setup()
    for k, uk in pairs(UK) do ns.LS[Key(T[k])] = uk end
    for _, t in ipairs(TPL) do
        local k = Key(t[2])
        ns.LS[k], ns.SORT[k] = t[3], t[4]
    end
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.LS[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    M.wait(0.2)
    return S.title:GetText(), want
end

-- 1 the walk is ours, in a Cyrillic font; another addon's window with the same English, the track rows are left alone
R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: title, tab, button, results header, role line, heading row and help are ours", Is(t, Wanted(true)), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button)
        and CyrFont(S.results) and CyrFont(S.roles) and CyrFont(S.head) and CyrFont(S.help), "")
    Res(out, "another addon's window (in UISpecialFrames) with the same English is left alone",
        S.otherText:GetText() == T.title, S.otherText:GetText())
    Res(out, "track rows (sound paths) are never changed, even with a text of ours for the path",
        S.rows[1]:GetText() == T.track1 and S.rows[2]:GetText() == T.track2 and not CyrFont(S.rows[1]),
        S.rows[1]:GetText())
    return out
end

-- 2 the hold key
R[2] = function()
    M.key(true)
    local held, out = Texts(), {}
    local heldrows = S.rows[1]:GetText()
    M.key(false)
    Res(out, "hold key: English while held", Is(held, Wanted(false)), Show(held))
    Res(out, "hold key: ours again on release", Is(Texts(), Wanted(true)), Show(Texts()))
    Res(out, "hold key: track rows the same", heldrows == T.track1 and S.rows[1]:GetText() == T.track1, heldrows)
    return out
end

-- 3 off, on
R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.title) or CyrFont(S.help)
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

-- 4 windows made or shown later: a panel with its own random name, a nameless child made later, a hidden menu shown
R[4] = function()
    local out = {}
    local fs = S.Late()
    M.wait(0.2)
    Res(out, "a panel made later (random name, in UISpecialFrames) is ours, in a Cyrillic font",
        fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
    local child = S.LateChild()
    M.wait(0.3)
    Res(out, "a nameless child made later under the main panel is ours, in a Cyrillic font",
        child:GetText() == UK.child and CyrFont(child), child:GetText())
    local before = S.menu.title:GetText()
    local title = S.ShowMenu()
    M.wait(0.3)
    Res(out, "a hidden child (menu) is English while hidden, ours and in a Cyrillic font when shown",
        before == T.hid and title:GetText() == UK.hid and CyrFont(title), tostring(before) .. " | " .. title:GetText())
    return out
end

-- 5 chat: its Print (no prefix) is ours, the same line from another addon is left alone; kit line; track path line
R[5] = function()
    local out = {}
    local n = #H.chat
    S.Print(T.say)
    local mine = H.chat[n + 1]
    S.Print("Wibble plonk")
    local unknown = H.chat[n + 2]
    local other = M.other(T.say)
    S.PrintTrack("wobble/plonk/zzz.ogg #5")
    local path = H.chat[#H.chat]
    Res(out, "its own print is ours", mine == UK.say, mine)
    Res(out, "its print of an unknown text is left alone", unknown == "Wibble plonk", unknown)
    Res(out, "the same text and colour from another addon is left alone", other == T.say, other)
    Res(out, "a track path line is never ours", path == "wobble/plonk/zzz.ogg #5", path)
    return out
end

-- 6 glued lines: help (pieces, re-set on SetText), roles joined by ", ", results header with a number
R[6] = function()
    local out = {}
    S.SetHelp()
    Res(out, "help set again (a click): ours again, each piece with its colour and line breaks", S.help:GetText() == HelpUk(), S.help:GetText())
    local b2 = ns.LS[Key(T.b2)]
    ns.LS[Key(T.b2)] = nil
    ns.Words.Forget() ns.Screen.W.Forget()
    S.SetHelp()
    Res(out, "help with one piece unknown is whole English", S.help:GetText() == HelpEn(), S.help:GetText())
    ns.LS[Key(T.b2)] = b2
    ns.Words.Forget() ns.Screen.W.Forget()
    S.SetHelp()
    Res(out, "the piece known again: ours", S.help:GetText() == HelpUk(), S.help:GetText())
    M.key(true)
    S.SetHelp()
    local held = S.help:GetText()
    M.key(false)
    Res(out, "held: help set again stays whole English", held == HelpEn(), held)
    S.Roles(T.role1, T.role2)
    Res(out, "role labels joined by a comma are each ours", S.roles:GetText() == UK.role1 .. ", " .. UK.role2, S.roles:GetText())
    S.Roles(T.role1, "Doohickey")
    Res(out, "role labels with one unknown are whole English", S.roles:GetText() == T.role1 .. ", Doohickey", S.roles:GetText())
    S.Roles(T.role1, T.role2)
    S.SetResults(12)
    Res(out, "results header with a number: the colour and number kept, the word ours",
        S.results:GetText() == "|cffffffaa12 результатів", S.results:GetText())
    S.SetResults(1)
    Res(out, "results header with one: the singular", S.results:GetText() == "|cffffffaa1 результат", S.results:GetText())
    S.SetResults(3)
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
    local mt = getmetatable(ns.LS)
    setmetatable(ns.LS, { __index = function() error("ls: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.LS, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), Wanted(false)),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end

-- steps 13, 14, 10 and 11 (each in a game of its own): flow_ls2.lua
