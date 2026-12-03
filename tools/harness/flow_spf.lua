-- Lua helpers and steps for flow_spf.py, on the Shortest Path Forever stand-in (tools/harness/spf) with the real UADD_ShortestPathForever.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines and the game's menu with its
-- ModifyMenu); the steps look the module up when they run. HARNESS.spf: inject() puts made-up Ukrainian for the
-- stand-in's made-up English into ns.SPF by "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n
-- and returns a list of {name, ok, detail}. No English of Shortest Path Forever here: the stand-in's texts are read
-- from ShortestPathForeverStandIn.T. Needs menu_compositor.lua loaded before (flow_spf.py does).
-- Steps here: 1 panel  2 hold key  3 off and on  4 rows made later  5 print  6 tooltips; 7-13 are in flow_spf2.lua
-- (7 Map Filter menu  8 settings page  9 arrow set every frame  10 glued lines  11 off and on x100  12 combat
-- 13 game names (UADD.UALL routes)  14 settings pages, in flow_spf3.lua  15 5 errors).
local H = HARNESS
local M, R = {}, {}
H.spf, M.R = M, R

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
local function TipLines()
    local out = {}
    for i = 1, 8 do local t = _G["GameTooltipTextLeft" .. i]:GetText() if t then out[#out + 1] = t end end
    return out
end

-- The game's menu (menu_compositor.lua: rows lent out locked, lesson 38) with Menu.ModifyMenu and
-- Menu.PopulateDescription (every menu's generator runs through it, so a post-hook there sees the built description).
local C = H.compositor
local compose = MenuUtil.CreateContextMenu
local mods = {}
Menu.ModifyMenu = function(tag, fn) mods[tag] = mods[tag] or {} table.insert(mods[tag], fn) end
function Menu.PopulateDescription(generator, owner, root, ...) generator(owner, root, ...) end
local MAP = "MENU_WORLD_MAP_TRACKING"
M.game = "Harness own row"                     -- the client's own row before the addons' (never touched)
function M.menu()
    C.close()
    local items
    compose(WorldMapFrame, function(owner, root)
        root.EnumerateElementDescriptions = function(self) return ipairs(self.items) end
        Menu.PopulateDescription(function(o, r)
            r:CreateCheckbox(M.game)
            for _, fn in ipairs(mods[MAP] or {}) do fn(o, r) end
        end, owner, root)
        items = root.items
    end)
    local rows, out = C.rows(), {}
    for i = 1, #(items or {}) do
        local fs = rows[i]
        out[#out + 1] = { fs and fs:GetText(), fs and UADD.IsCyrFont((fs:GetFont())) and true or false }
    end
    return out
end
function M.menuClose() C.close() end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.frames(n) for _ = 1, n do H.step(0.02) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat ShortestPathForeverStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- Our made-up Ukrainian, by the stand-in's role (T). A role with a template holds the template (%d, %s).
local UK = {
    header = "Хитка дошка гаджетів", group1 = "Плонкові реагенти", group2 = "Флімові шинкарі", empty = "Поруч немає гаджетів",
    time = "Плонкнуто %d {раз|рази|разів}", tab = "Хиткі служби", search = "Пошук хитрих служб", tip = "Клацніть, щоб плонкнути гаджет",
    mapTitle = "Хитка служба гаджетів", mapLeft = "Лівий клік плонкне гаджет.", mapRight = "Правий клік обирає гаджети.",
    mFilter = "Показати мітки гаджетів", mFlight = "Плонкові майстри", mButton = "Зупинки гаджетів", mSub = "Хиткі гаджети",
    setHead = "Налаштування плонку", setCheck = "Плонкати по прибутті", setSlider = "Затримка плонку: %d хв",
    setTipA = "Плонкає гаджет, коли ви прибули.", setTipB = "Хиткі гаджети стоять на місці.",
    arrowDist = "Плонк %d", arrowLines = "Плонкніть гаджет, потім флімніть квікс.", say = "Гаджет плонкнуто",
    title = "Плонк-торговець", plonk = "Плонк",
}
local NPC_UK = "Зорп Квікс"
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("spf " .. cmd) M.wait(0.3) end
local function Whole(t) return type(t) == "string" and t:find("[\208\209]") ~= nil and not t:find("%a") end
local function Fmt(tpl, n) return tpl:format(n) end
M.Fmt = Fmt

-- The stand-in's panel surfaces: { name, fontstring, English, Ukrainian (nil: any whole Ukrainian) }
local function Surfaces()
    local p = S.panel
    local list = {
        { "header", p.headerTitle, T.header, UK.header },
        { "group header", p.headers[1].Name, T.group1, UK.group1 },
        { "row label", p.rows[1].Label, T.group1, UK.group1 },
        { "empty text", p.emptyText, T.empty, UK.empty },
        { "row time (number, plural)", p.rows[1].Time, Fmt(T.time, S.n and 3 or 3), nil },
    }
    return list
end
local function Texts()
    local out = {}
    for _, s in ipairs(Surfaces()) do out[#out + 1] = s[2]:GetText() end
    return out
end
local function ShowAll(list) return table.concat(list, " | ") end
local function AllEnglish()
    for _, s in ipairs(Surfaces()) do if s[2]:GetText() ~= s[3] then return false end end
    return true
end
local function AllOurs()
    for _, s in ipairs(Surfaces()) do
        local t = s[2]:GetText()
        if s[4] then if t ~= s[4] then return false end elseif not Whole(t) then return false end
    end
    return true
end
local function Cyr(...)
    for _, fs in ipairs({ ... }) do if not CyrFont(fs) then return false end end
    return true
end

local function Boxes() return #(H.boxHits or {}) end
M.boxes = Boxes
-- Lent to flow_spf2.lua (steps 7-13); S, ns and T are filled in by inject()
M.h = { UK = UK, Res = Res, Cyr = Cyr, CyrFont = CyrFont, Whole = Whole, Uadd = Uadd, Texts = Texts, ShowAll = ShowAll,
    AllEnglish = AllEnglish, AllOurs = AllOurs, Boxes = Boxes, C = C, NPC_UK = NPC_UK }

function M.inject()
    S, U, ns = ShortestPathForeverStandIn, UADD, H.ns.UADD_ShortestPathForever
    T, PRE = S.T, S.PREFIX
    M.h.S, M.h.ns, M.h.T = S, ns, T
    local SORT = { time = "v", setSlider = "v", arrowDist = "v" }       -- what each slot of a template holds (v: a number)
    for k, uk in pairs(UK) do
        if T[k] then ns.SPF[Key(T[k])], ns.SORT[Key(T[k])] = uk, SORT[k] end
    end
    ns.SPF[Key(T.sub)], ns.SORT[Key(T.sub)] = "%s, %s", "nn"
    ns.SPF[Key(T.title)] = UK.title
    ns.SPF[Key("Plonk")] = UK.plonk
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    -- UALL Forever / ClassicUA as the module asks them: the one NPC name this stand-in knows
    local ua = U.UALL
    if ua and not M.stubbed then
        M.stubbed = true
        local old = ua.Npc
        ua.Npc = function(en, ...) if en == T.npc then return NPC_UK end if old then return old(en, ...) end end
    end
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the header
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.SPF[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.panel.headerTitle:SetText(en)
    return S.panel.headerTitle:GetText(), want
end

R[1] = function()
    M.inject()
    local p, out, b0 = S.panel, {}, Boxes()
    for _, s in ipairs(Surfaces()) do
        local t = s[2]:GetText()
        Res(out, "panel " .. s[1] .. " is ours", s[4] and t == s[4] or (not s[4] and Whole(t)), t)
        Res(out, "panel " .. s[1] .. " in a Cyrillic font", CyrFont(s[2]), "")
    end
    local d1, d2 = p.rows[1].Detail:GetText(), p.rows[2].Detail:GetText()
    Res(out, "row detail: a known name and a title of ours: whole Ukrainian, in a Cyrillic font",
        Whole(d1) and d1:find(NPC_UK, 1, true) and d1:find(UK.title, 1, true) and CyrFont(p.rows[1].Detail), d1)
    Res(out, "row detail: a known name and a title nobody has: the whole line English (no half line)",
        d2 == string.format(T.join, T.npc, T.unknownTitle), d2)
    Res(out, "sub-zone line: two zones nobody knows: the whole line English", p.subtitle:GetText() ==
        string.format(T.sub, T.zone, T.zone2), p.subtitle:GetText())
    Res(out, "no box (a Cyrillic text in a font without it, a mark the file lacks)", Boxes() == b0, Boxes() - b0)
    return out
end

R[2] = function()
    local p, out = S.panel, {}
    M.key(true)
    local held, dh, tip, eng = Texts(), p.rows[1].Detail:GetText(), nil, AllEnglish()
    -- held, English stays in our font and U.Glue swaps the dot: read it as the addon's own text while still held
    -- (lessons 51, 32; on release the swap record goes with the English)
    local real = UADD.Glue.Real(p.rows[1].Detail, dh)
    S.TabTip() tip = TipLines()[1]
    M.key(false)
    Res(out, "hold key: the panel is English while held", eng, ShowAll(held))
    Res(out, "hold key: the detail line is English while held", real == string.format(T.join, T.npc, T.title), dh)
    Res(out, "hold key: a tooltip line from its files is English", tip == T.tab, tip)
    Res(out, "hold key: ours again on release", AllOurs(), ShowAll(Texts()))
    Res(out, "hold key: the detail line is ours again on release", Whole(p.rows[1].Detail:GetText()), p.rows[1].Detail:GetText())
    return out
end

R[3] = function()
    local p, out = S.panel, {}
    Uadd("off")
    local off, font = Texts(), CyrFont(p.headerTitle) or CyrFont(p.rows[1].Label) or CyrFont(p.rows[1].Detail)
    local det, eng = p.rows[1].Detail:GetText(), AllEnglish()
    S.Redraw() S.Tick() M.wait(0.1)
    local again, ticked = Texts(), p.rows[1].Time:GetText()
    local line = M.say(T.say)
    Uadd("on")
    Res(out, "off: English back", eng, ShowAll(off))
    Res(out, "off: the detail line English back", det == string.format(T.join, T.npc, T.title), det)
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw stays English", again[1] == T.header and again[2] == T.group1, ShowAll(again))
    Res(out, "off: a refresh tick stays English", ticked == string.format(T.time, 3), ticked)
    Res(out, "off: its print stays English", line == PRE .. T.say, line)
    S.Redraw() M.wait(0.1)
    Res(out, "on: ours again", AllOurs(), ShowAll(Texts()))
    return out
end

R[4] = function()
    local row = S.Late()
    M.wait(0.2)
    local out = {}
    Res(out, "a row made later (its group header and row) is ours", Whole(row.Label:GetText()) and
        S.panel.headers[2].Name:GetText() == UK.group2, row.Label:GetText())
    Res(out, "a row made later: its detail line is ours, in a Cyrillic font", Whole(row.Detail:GetText()) and
        CyrFont(row.Detail), row.Detail:GetText())
    Res(out, "a row made later: its time line has a plural", row.Time:GetText() == UK.time:format(7):gsub("{[^}]*}", "разів"),
        row.Time:GetText())
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix (coloured, then a space): the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

R[6] = function()
    local out = {}
    S.TabTip()
    Res(out, "the services tab tooltip is ours", TipLines()[1] == UK.tab, TipLines()[1])
    S.MapTip()
    local l = TipLines()
    Res(out, "the map button tooltip: title and both lines are ours", l[1] == UK.mapTitle and l[2] == UK.mapLeft and
        l[3] == UK.mapRight, table.concat(l, " | "))
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", TipLines()[1] == T.tip, TipLines()[1])
    S.Tip()
    Res(out, "a line from its files is ours", TipLines()[1] == UK.tip, TipLines()[1])
    GameTooltip:Hide()
    return out
end

