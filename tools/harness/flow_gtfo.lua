-- Lua helpers and steps for flow_gtfo.py, on the GTFO stand-in (tools/harness/gtfo) with the real UADD_GTFO.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.gtfo: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.GTFO by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of GTFO here: the stand-in's texts are read from GTFOStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.gtfo, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works; SetText is the first line.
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
    tip.SetText = function(self, t) Clear(self) tip.AddLine(self, t) end
end
-- ChatConfigCheckButtonTemplate's OnEnter (the game's code, so the stack never names GTFO: Tooltip.lua's path)
GTFOStandInTemplate = { CheckEnter = function(self)
    if self.tooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText(self.tooltip, nil, nil, nil, nil, true) end
end }
function M.hover(btn) btn:GetScript("OnEnter")(btn) GameTooltip:Show() end   -- the client calls it: no file of GTFO's
local function Tip1() return GameTooltipTextLeft1:GetText() end
local function Tip2() return GameTooltipTextLeft2:GetText() end

-- the game's menu tooltip helper (the addon compartment's funcOnEnter): the owner, then a function that fills the tip
MenuUtil = MenuUtil or {}
MenuUtil.ShowTooltip = function(owner, fn) GameTooltip:SetOwner(owner) fn(GameTooltip) GameTooltip:Show() end
MenuUtil.HideTooltip = function() GameTooltip:Hide() end

-- StaticPopup1 as the game has it: a text and two buttons, filled from StaticPopupDialogs (lesson 38: its own frames).
local pop = StaticPopup1
if not rawget(pop, "button1") then
    pop.text = pop:CreateFontString("StaticPopup1Text", "ARTWORK", "GameFontHighlight")
    for i = 1, 2 do
        local b = CreateFrame("Button", "StaticPopup1Button" .. i, pop)
        b:GetFontString():SetFontObject(GameFontNormal)
        pop["button" .. i] = b
    end
end
function StaticPopup_Show(which)
    local info = StaticPopupDialogs[which]
    if not info then return end
    pop.which = which
    pop.text:SetText(info.text)
    pop.button1:SetText(info.button1)
    pop.button2:SetText(info.button2)
    pop:Show()
    return pop
end
function StaticPopup_Hide(which) if pop.which == which then pop:Hide() end end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat GTFOStandIn.Say(msg) return H.chat[n + 1] end
function M.bare(line) local n = #H.chat DEFAULT_CHAT_FRAME:AddMessage(line) return H.chat[n + 1] end

local UK = { head = "Хитка дошка гаджетів", enabled = "Плонкнути гаджет", test = "Пробний плонк",
    seconds = "плонків", late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто",
    tip = "Клацніть, щоб плонкнути гаджет", ignore = "Плонк тепер ігнорує гаджет №%s: %s",
    popup = "Плонкнути налаштування гаджета зараз, друже?", menu = "Відкрити дошку гаджетів",
    channel = "Канал плонку" }
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function ButtonFs(b) return b:GetFontString() end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("gtfo " .. cmd) M.wait(0.3) end
local function Texts() return { S.head:GetText(), S.enabled.text:GetText(), S.test:GetText() } end
local function Is(list, want)
    for i, k in ipairs({ "head", "enabled", "test" }) do if list[i] ~= want[k] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end

function M.inject()
    S, U, ns = GTFOStandIn, UADD, H.ns.UADD_GTFO
    T, PRE = S.T, S.PREFIX
    for k, uk in pairs(UK) do ns.GTFO[Key(T[k])] = uk end
    ns.SORT[Key(T.ignore)] = "vn"
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the options header
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.GTFO[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.head:SetText(en)
    return S.head:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
-- The menu risks (the compartment menu's tooltip: SetText / AddLine) go through S.MenuTip: our text for its row is the
-- case; the line is whole and in a Cyrillic font (M.boxcase). Others: the options header.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
function M.boxcase(text, risk)
    if not S then M.inject() end
    if risk == "menu" then
        local k = Key(T.menu)
        ns.GTFO[k] = text
        ns.Words.Forget()
        S.MenuTip()
        M.wait(0.2)
        local got, fs = Tip2(), GameTooltipTextLeft2
        local cyr = CyrFont(fs)
        -- want: the case as the core's char fix (lesson 76) gives it for the file the line is drawn in (a look-alike
        -- or a dropped mark our file lacks); a font switch (route b) keeps it as it is
        local want = UADD.CharFix.Fix(text, (fs:GetFont()))
        ns.GTFO[k] = UK.menu
        ns.Words.Forget()
        GameTooltip:Hide()
        return got, cyr, want
    end
    S.head:SetText(text)
    return S.head:GetText(), CyrFont(S.head), UADD.CharFix.Fix(text, (S.head:GetFont()))
end
M.BOX_CASES = {}
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "menu", at = "Classic/GTFO_Classic.lua:1137", text = M.BOX_LONG } -- step 10: the compartment tooltip's name line
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "menu", at = "Classic/GTFO_Classic.lua:1143", text = M.BOX_LONG } -- step 10: its Help_Options line
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "menu", at = "Retail/GTFO_Retail.lua:1089", text = M.BOX_LONG } -- Retail files are not loaded in the game; same path
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "menu", at = "Retail/GTFO_Retail.lua:1095", text = M.BOX_LONG } -- Retail files are not loaded in the game; same path

R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: header, check box and test button are ours", Is(t, UK), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.head) and CyrFont(S.enabled.text) and CyrFont(ButtonFs(S.test)), "")
    return out
end

R[2] = function()
    M.key(true)
    local held = Texts()
    M.key(false)
    local out = {}
    Res(out, "hold key: English while held", Is(held, T), Show(held))
    Res(out, "hold key: ours again on release", Is(Texts(), UK), Show(Texts()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.head)
    S.Redraw() M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    Uadd("on")
    Res(out, "off: English back", Is(off, T), Show(off))
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw and a chat line stay English", Is(again, T) and line == PRE .. T.say, Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), UK), Show(Texts()))
    return out
end

R[4] = function()
    local fs = S.Late()
    M.wait(0.2)
    return Res({}, "a page made later (Special Alerts, its check buttons) is ours", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.bare(T.say)
    Res(out, "a chat line with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

R[6] = function()
    local out = {}
    M.hover(S.enabled)      -- the template's OnEnter: GameTooltip:SetText(self.tooltip), a text of its files
    Res(out, "a tooltip text set by its OnEnter is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end

R[7] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), UK), Show(Texts()))
    return out
end

R[8] = function()      -- its StaticPopup: our text and font while shown; held and off: the English back
    local out = {}
    S.Popup()
    M.wait(0.2)
    local shown, font = StaticPopup1.text:GetText(), CyrFont(StaticPopup1.text)
    M.key(true)
    local held = StaticPopup1.text:GetText()
    M.key(false)
    local back = StaticPopup1.text:GetText()
    Uadd("off")
    local off, offFont = StaticPopup1.text:GetText(), CyrFont(StaticPopup1.text)
    Uadd("on")
    StaticPopup_Hide("GTFO_POPUP_MESSAGE")
    Res(out, "its popup text is ours in a Cyrillic font", shown == UK.popup and font, tostring(shown))
    Res(out, "its popup: English while the hold key is held, ours on release", held == T.popup and back == UK.popup,
        tostring(held) .. " | " .. tostring(back))
    Res(out, "its popup: off gives the English and its font back", off == T.popup and not offFont, tostring(off))
    return out
end

R[9] = function()      -- the compartment menu's tooltip: name line stays, Help_Options line ours (colour kept)
    local out = {}
    S.MenuTip()
    M.wait(0.2)
    local l1, l2 = Tip1(), Tip2()
    Res(out, "menu tooltip: the addon's name and version stay", l1 == "GTFO " .. S.VERSION, tostring(l1))
    Res(out, "menu tooltip: its help line is ours, colour kept, Cyrillic font",
        l2 == "|cFFFFFFFF" .. UK.menu .. "|r" and CyrFont(GameTooltipTextLeft2), tostring(l2))
    GameTooltip:Hide()
    return out
end

R[10] = function()     -- a chat line with two slots (a number, a spell name from the game): English unless named
    local out = {}
    local line = string.format(T.ignore, 1234, "Wobbly spell")
    local got = M.say(line)
    local num = M.say(string.format(T.ignore, 1234, "5"))
    Res(out, "a line with a spell name no route knows stays whole English", got == PRE .. line, tostring(got))
    Res(out, "the same line with a number in both slots is ours", num == PRE .. string.format(UK.ignore, 1234, "5"), tostring(num))
    return out
end

R[11] = function()     -- the ignore-time line glues a number and its word
    local fs = S.seconds
    local want = "3 " .. UK.seconds
    return Res({}, "the ignore-time line (a number and its word) is whole ours", fs:GetText() == want and CyrFont(fs), tostring(fs:GetText()))
end

R[14] = function()    -- (steps 12, 13: flow_gtfo_more.lua) a settings tooltip of ours is shown as the errors come
    M.hover(S.enabled)
    local was = Tip1()
    local mt = getmetatable(ns.GTFO)
    setmetatable(ns.GTFO, { __index = function() error("gtfo: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.GTFO, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    local tip, font = Tip1(), CyrFont(GameTooltipTextLeft1)
    GameTooltip:Hide()
    local out = Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), T),
        tostring(ns.On()) .. " | " .. Show(Texts()))
    return Res(out, "the shown settings tooltip: English and its font back (lesson 19)", was == UK.tip and tip == T.tip
        and not font, tostring(was) .. " | " .. tostring(tip) .. " | font " .. tostring(font))
end

M.Tip1, M.Tip2, M.UK, M.Res, M.CyrFont = Tip1, Tip2, UK, Res, CyrFont   -- for flow_gtfo_more.lua
