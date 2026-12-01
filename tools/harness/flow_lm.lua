-- Lua helpers and steps 1-6 for flow_lm.py, on the Leatrix Maps stand-in (tools/harness/lm) with the real UADD_LeatrixMaps;
-- steps 7-13 and the steps of their own games are in flow_lm2.lua (run after this file; it takes the helpers from M.lib).
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.lm: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.LM by
-- "Code."..UADD.Hash(en), as the real data is keyed (the pins' short real labels come in LeaMapsFeed, read from the
-- installed addon by flow_lm.py; none is written here); R[n]() runs step n and returns a list of {name, ok, detail}.
-- Game names: made-up zones and NPCs behind stubs of UADD.UALL.Zone / UADD.UALL.Npc (lesson 20).
local H = HARNESS
local M, R = {}, {}
H.lm, M.R = M, R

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
    cb = "Вихитати штуковину", hid = "Прихована сторінка хитання", hint = "Гаджету потрібне перезавантаження.",
    cvs = "Хитка лінія полотна", panel = "Хитка панель налаштувань" }
M.UK = UK
-- the pins' labels (real English fed by flow_lm.py) and made-up Ukrainian for them
local FED = { reloadNote = "Потрібне перезавантаження гаджета.", enter = "Введіть", orClick = "або клацніть кнопку мінікарти.",
    boat = "Човен до", dungeon = "Підземелля", raid = "Рейд", view = "Клацніть, щоб переглянути цю мапу.",
    level = "Клацніть, щоб показати цей рівень.", rare = "Рідкісний", boss = "Бос",
    discTitle = "Області відкриття", disc1 = "Клацніть, щоб показати області відкриття.",
    disc2 = "Зайдіть у кожну область, щоб повністю дослідити зону.", explored = "досліджено" }
M.FED = FED
-- made-up game names: zones (UADD.UALL.Zone) and NPCs (UADD.UALL.Npc)
local ZONES = { ["Zorpwood Hollow"] = "Зорпвудська лощина", ["Fizzle Marsh"] = "Болото Фізл", ["Gribble Post"] = "Пост Грибл",
    ["Blatter Core"] = "Серце Блаттера", ["Glork Spire"] = "Шпиль Глорка", ["Zorp Depths"] = "Глибини Зорпа",
    ["Wibble Keep"] = "Фортеця Вибла", ["Zorp Gardens"] = "Сади Зорпа", ["Gloop Lair"] = "Лігво Глупа" }
local NPCS = { ["Gloop the Wobbler"] = "Глуп Хитун" }
local YEL = "|cffffd100"
local S, U, ns, T, F
M.waiting = false

-- S the stand-in, U UADD, ns the module's namespace, T its made-up texts, F the fed labels: here and in flow_lm2.lua.
function M.setEnv(s, u, n)
    S, U, ns = s, u, n
    T, F = S.T, S.F
    if M.onEnv then M.onEnv(S, U, ns, T, F) end
end

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("lm " .. cmd) M.wait(0.3) end
local function Tipglue(a, b) return a .. "|n|n* " .. b end
local function Level(name, lo, hi) return name .. YEL .. " (" .. lo .. "-" .. hi .. ")|r" end
local function Skip(name) return { { name, nil, "SKIP: the pins' real labels are not readable" } } end
function M.fed() return rawget(_G, "LeaMapsFeed") ~= nil end
local function Texts()
    return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText(), S.cb.f:GetText(), S.hint:GetText() }
end
local function Wanted(uk)
    if uk then return { UK.title, UK.tab, UK.button, UK.cb .. "*", UK.hint } end
    return { T.title, T.tab, T.button, T.cb .. "*", T.hint }
end
local function Is(list, want)
    for i = 1, #want do if list[i] ~= want[i] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end

M.lib = { CyrFont = CyrFont, Res = Res, Key = Key, Uadd = Uadd, Level = Level, Skip = Skip, Texts = Texts,
    Wanted = Wanted, Is = Is, Show = Show, ZONES = ZONES, NPCS = NPCS }

function M.inject()
    M.setEnv(Leatrix_MapsStandIn, UADD, H.ns.UADD_LeatrixMaps)
    for k, uk in pairs(UK) do if T[k] then ns.LM[Key(T[k])] = uk end end
    if M.fed() then for k, uk in pairs(FED) do ns.LM[Key(F[k])] = uk end end
    -- the routes (lesson 20: UADD.UALL, never the root); a "wait" answer while M.waiting
    UADD.UALL.Zone = function(en)
        if M.waiting then return nil, true end
        return ZONES[en]
    end
    UADD.UALL.Npc = function(en)
        if M.waiting then return nil, true end
        return NPCS[en] or (en == F.spirit and "Цілитель душ" or nil)
    end
    C_Map = C_Map or {}
    C_Map.GetAreaInfo = function(id) return ({ [9001] = "Fizzle Marsh", [9002] = "Zorp Gardens" })[id] end
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.LM[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    M.wait(0.2)
    return S.title:GetText(), want
end

-- 1 the walk is ours, in a Cyrillic font; another addon's window and the addon's own name are left alone
R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: title, tab, button, checkbox (glued *) and the reload hint are ours", Is(t, Wanted(true)), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button)
        and CyrFont(S.cb.f) and CyrFont(S.hint), "")
    Res(out, "another addon's window (in UISpecialFrames) with the same English is left alone",
        S.otherText:GetText() == T.title, S.otherText:GetText())
    Res(out, "the addon's own name stays", S.brand:GetText() == T.brand, S.brand:GetText())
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

-- 5 chat: a print of its own (no prefix); the same line from another addon is left alone; the first-run glue
R[5] = function()
    local out = {}
    local n = #H.chat
    S.Print(T.say)
    local mine = H.chat[n + 1]
    S.Print("Wibble plonk")
    local unknown = H.chat[n + 2]
    local other = M.other(T.say)
    Res(out, "its own print is ours", mine == UK.say, mine)
    Res(out, "its print of an unknown text is left alone", unknown == "Wibble plonk", unknown)
    Res(out, "the same text and colour from another addon is left alone", other == T.say, other)
    if M.fed() then
        local at = #H.chat
        S.FirstRun()
        local line = H.chat[at + 1]
        Res(out, "the first-run line (our word, a green command, our sentence) is whole ours",
            line == FED.enter .. " |cff00ff00/ltm|r " .. FED.orClick, line)
        ns.LM[Key(F.orClick)] = nil
        ns.Words.Forget()
        at = #H.chat
        S.FirstRun()
        line = H.chat[at + 1]
        Res(out, "the first-run line with a piece that has no Ukrainian is whole English",
            line == F.enter .. " |cff00ff00/ltm|r " .. F.orClick, line)
        ns.LM[Key(F.orClick)] = FED.orClick
        ns.Words.Forget()
    else
        out[#out + 1] = { "the first-run line", nil, "SKIP: the pins' real labels are not readable" }
    end
    return out
end

-- 6 tooltip lines: the glued tip (text, "|n|n* ", reload note) whole ours, whole English when a piece is missing,
-- the same line from other code, held, off
R[6] = function()
    if not M.fed() then return Skip("the checkbox tip with its reload note") end
    local out = {}
    local en, uk = Tipglue(T.tip, F.reloadNote), Tipglue(UK.tip, FED.reloadNote)
    S.Hover(S.cb)
    Res(out, "a glued tip (with the reload note) is whole ours", Tip1() == uk, Tip1())
    GameTooltip:Hide()
    S.Hover(S.cb2)
    Res(out, "a plain tip is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:Hide()
    local note = ns.LM[Key(F.reloadNote)]
    ns.LM[Key(F.reloadNote)] = nil
    ns.Words.Forget()
    S.Hover(S.cb)
    Res(out, "a glued tip with a piece that has no Ukrainian is whole English", Tip1() == en, Tip1())
    GameTooltip:Hide()
    ns.LM[Key(F.reloadNote)] = note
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

-- off at login ("/uadd lm off" before a reload), on later: its windows (one made while off too) and the pins are found
function R.later()
    M.inject()
    local out = {}
    Res(out, "off at login: the module is off, its texts English", not ns.On() and Is(Texts(), Wanted(false)), Show(Texts()))
    local late = M.late()
    Uadd("on")
    M.wait(0.5)
    Res(out, "on later: its windows are ours, also one made while off", Is(Texts(), Wanted(true))
        and late:GetText() == UK.late and CyrFont(late), Show(Texts()) .. " | " .. tostring(late:GetText()))
    if not M.fed() then return out end
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    local l1 = S.Lines(S.ptip)[1]
    Res(out, "on later: a pin tooltip is ours", l1 == FED.boat .. " " .. ZONES["Zorpwood Hollow"] .. ", "
        .. ZONES["Fizzle Marsh"], tostring(l1))
    S.HideTips()
    return out
end
