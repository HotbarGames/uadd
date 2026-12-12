-- Lua helpers and steps for flow_uwu.py, on the Forever UwU stand-in (tools/harness/uwu) with the real UADD_ForeverUwU.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines and a StaticPopup1); the steps look the
-- module up when they run. HARNESS.uwu: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.UWU by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Forever UwU here: the stand-in's texts are read from ForeverUwUStandIn.T.
-- The surfaces: the Settings stub canvas, the counter and the login print (made at login), the window (built late at the
-- first open), its rows (font object again at each refresh), the preview (FitFont after our text), the bubble, the popup.
-- Mochiy Pop One has no Cyrillic: its lines (counter main, preview text and main, bubble) stay English by lead decision.
local H = HARNESS
local M, R = {}, {}
H.uwu, M.R = M, R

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
    tip.SetText = function(self, t) Clear(self) tip.AddLine(self, t) end   -- the game's SetText: the first line
end
local function Tip1() return GameTooltipTextLeft1:GetText() end
local function Tip2() return GameTooltipTextLeft2:GetText() end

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
function M.say(msg) local n = #H.chat ForeverUwUStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- The made-up Ukrainian, by the role of the stand-in's text. "clip" is a name from a file name: it never changes.
local UK = { title = "Хитка дошка гаджетів", tab = "Загальні", tab2 = "Плонки", tab3 = "Емоції",
    button = "Плонкнути гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    check = "Хитати гаджет", checktip = "Вмикає чи вимикає всі гаджети.", group = "Аніме-гаджети",
    about = "Відкриває хитке вікно гаджетів за /uwu.", open = "Відкрити дошку", popup = "Скинути лічильник гаджетів до 0?",
    sub = "12 всього, рекорд 5", login = "2 нові гаджети, вимкнено." }
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("uwu " .. cmd) M.wait(0.3) end
local function Cyr(s) return type(s) == "string" and s:find("[\208\209]") ~= nil end
local function IsMochiy(fs) local p = fs:GetFont() return type(p) == "string" and p:lower() == S.MOCHIY:lower() end

-- Every text of the stand-in that exists now: { role, font string }. The login surfaces first, then the window.
local function Items()
    local l = {}
    local function Add(role, fs) if fs then l[#l + 1] = { role, fs } end end
    local c = S.canvas
    Add("title", c.title) Add("about", c.about) Add("open", c.button:GetFontString())
    Add("sub", S.counter and S.counter.sub)
    if S.window then
        Add("title", S.title) Add("tab", S.tabs[1].fs) Add("tab2", S.tabs[2].fs) Add("tab3", S.tabs[3].fs)
        Add("check", S.cb.label) Add("button", S.button:GetFontString()) Add("sub", S.preview.sub)
        Add("group", S.rows[1].label) Add("clip", S.rows[2].label)
    end
    return l
end
-- mode "uk": ours, in a Cyrillic font (the clip name stays English, its font is the addon's); "en": all English, no Cyrillic
-- font; "held": all English (the hold key keeps our font on the English: lesson 32).
local function State(mode)
    local bad = {}
    for _, it in ipairs(Items()) do
        local role, fs = it[1], it[2]
        local want = (mode == "uk" and role ~= "clip") and UK[role] or T[role]
        local got = fs:GetText()
        if got ~= want then bad[#bad + 1] = role .. "=" .. tostring(got) end
        if mode == "uk" and role ~= "clip" and not CyrFont(fs) then bad[#bad + 1] = role .. " font" end
        if (mode == "en" or role == "clip") and CyrFont(fs) then bad[#bad + 1] = role .. " Cyrillic font" end
    end
    return #bad == 0, table.concat(bad, "; ")
end

-- As the client loads UADD's module before the addon's PLAYER_LOGIN: the login print's row is in place the moment
-- Words.lua has run, so the print the stand-in makes at login shows whether our print hook started in time.
local runFile = H.runFile
function H.runFile(addon, path, code)
    local r = { runFile(addon, path, code) }
    if addon == "UADD_ForeverUwU" and path:sub(-9) == "Words.lua" then
        local st, nsx = ForeverUwUStandIn, H.ns.UADD_ForeverUwU
        if st and nsx and nsx.UWU then nsx.UWU["Code." .. UADD.Hash(st.PREFIX .. st.T.login)] = st.PREFIX .. UK.login end
    end
    return unpack(r)
end

function M.inject()
    S, U, ns = ForeverUwUStandIn, UADD, H.ns.UADD_ForeverUwU
    T, PRE = S.T, S.PREFIX
    for k, uk in pairs(UK) do
        if T[k] then ns.UWU[Key(T[k])] = uk end
    end
    for _, k in ipairs({ "say", "login" }) do ns.UWU[Key(PRE .. T[k])] = PRE .. UK[k] end   -- a print's row keeps its prefix
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end

function M.late() S.Open() M.wait(0.3) return S.title end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if not S.window then S.Open() M.wait(0.2) end
    if en == nil then S.Redraw() return false, false end
    local want = ns.UWU[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
-- Put each through the module's main text path (M.boxcase) and check it is whole and in a Cyrillic font.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
function M.boxcase(text)
    if not S then M.inject() end
    if not S.window then S.Open() M.wait(0.2) end
    S.title:SetText(text)
    return S.title:GetText(), CyrFont(S.title)
end
-- The Mochiy places are the three templates the lead keeps English: the check in step 11 proves no Cyrillic reaches them
-- (hostile data fed to each); the set-font places of the rows and the preview are steps 9 and 10.
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Bubble.lua:124", text = M.BOX_LONG } -- step 11: the bubble (Mochiy) stays English
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Bubble.lua:139", text = M.BOX_LONG } -- step 11: the "#N" count (Mochiy)
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Counter.lua:32", text = M.BOX_LONG } -- step 11: the counter main line (Mochiy)
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Options.lua:606", text = M.BOX_LONG } -- step 9: the group heading row, SetFontObject again
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Options.lua:623", text = M.BOX_LONG } -- step 9: the clip rows, SetFontObject again
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Preview.lua:46", text = M.BOX_LONG } -- step 10/11: FitFont's SetFont on the preview lines
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Preview.lua:49", text = M.BOX_LONG } -- step 10: its shrink loop's SetFont
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Preview.lua:55", text = M.BOX_LONG } -- step 11: the preview's Mochiy text lines

-- 1: what is made at login: the Settings stub canvas, the counter's sub line.
R[1] = function()
    M.inject()
    local out = {}
    S.OpenSettings() M.wait(0.3)          -- the module finds the nameless canvas when the options open
    local ok, why = State("uk")
    Res(out, "the walk: canvas title, text, button and counter sub line are ours, in Cyrillic fonts", ok, why)
    Res(out, "the nameless canvas and the nameless counter are found",
        ns.Screen.Canvas() == S.canvas and ns.Screen.Counter() == S.counter, tostring(ns.Screen.Canvas()))
    return out
end

-- 2: the hold key, with the window built (opened here, so held and off cover every surface).
R[2] = function()
    S.Open() M.wait(0.3)
    local out = {}
    Res(out, "the window made later is ours", select(1, State("uk")), select(2, State("uk")))
    local fit = true
    for i, k in ipairs({ "tab", "tab2", "tab3" }) do fit = fit and rawget(S.tabs[i], "__fitText") == UK[k] end
    Res(out, "its tabs are fitted to our words when it is made (PanelTemplates_TabResize again)", fit,
        tostring(rawget(S.tabs[1], "__fitText")))
    M.key(true)
    local held, why = State("held")
    M.key(false)
    Res(out, "hold key: English while held, everywhere, fonts back", held, why)
    Res(out, "hold key: ours again on release", State("uk"), select(2, State("uk")))
    return out
end

-- 3: off and on.
R[3] = function()
    local out = {}
    Uadd("off")
    local off, why = State("en")
    S.Redraw() M.wait(0.1)
    local again = State("en")
    local line = M.say(T.say)
    Uadd("on")
    Res(out, "off: English back on every surface, the addon's fonts back", off, why)
    Res(out, "off: a redraw and a print stay English", again and line == PRE .. T.say, tostring(line))
    Res(out, "on: ours again", State("uk"), select(2, State("uk")))
    return out
end

-- 4: the window is built late (the first open), under its name and its tab names.
R[4] = function()
    local out = {}
    Res(out, "the window, the tabs and the check label (named ForeverUwUOptions...) are ours",
        ForeverUwUOptionsTab3 ~= nil and S.tabs[3].fs:GetText() == UK.tab3 and S.cb.label:GetText() == UK.check,
        S.tabs[3].fs:GetText())
    local fit = true
    for i, k in ipairs({ "tab", "tab2", "tab3" }) do
        fit = fit and rawget(S.tabs[i], "__fitText") == UK[k]
    end
    Res(out, "each tab is fitted to the text it shows (PanelTemplates_TabResize again)", fit,
        tostring(rawget(S.tabs[1], "__fitText")))
    return out
end

-- 5: prints with the addon's prefix, and the login print (made before our module's first tick).
R[5] = function()
    local out = {}
    local login = false
    for _, line in ipairs(H.chat) do if line == PRE .. UK.login then login = true end end
    Res(out, "the print made at the addon's login is ours (our print hook started before it)", login, "")
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

-- 6: tooltips: from the files of the addon (a closure at build, and the counter's), not from other code.
R[6] = function()
    local out = {}
    S.Hover(S.cb)
    Res(out, "a check box tip from a closure: title and text are ours", Tip1() == UK.check and Tip2() == UK.checktip,
        tostring(Tip1()) .. " | " .. tostring(Tip2()))
    GameTooltip:Hide()
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end

-- 7: combat: nothing new is walked in a fight, ours when it ends.
R[7] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", State("uk"), select(2, State("uk")))
    return out
end

-- 8: the popup FOREVERUWU_RESET_CRITS: text ours in a Cyrillic font; held and off: the English and its font back.
R[8] = function()
    local out = {}
    S.Popup() M.wait(0.2)
    local shown, font = pop.text:GetText(), CyrFont(pop.text)
    M.key(true)
    local held = pop.text:GetText()
    M.key(false)
    local back = pop.text:GetText()
    Uadd("off")
    local off, offFont = pop.text:GetText(), CyrFont(pop.text)
    Uadd("on")
    StaticPopup_Hide("FOREVERUWU_RESET_CRITS")
    Res(out, "the popup text is ours in a Cyrillic font", shown == UK.popup and font, tostring(shown))
    Res(out, "the popup: English while held, ours on release", held == T.popup and back == UK.popup,
        tostring(held) .. " | " .. tostring(back))
    Res(out, "the popup: off gives the English and its font back", off == T.popup and not offFont, tostring(off) .. " " .. tostring(pop.text:GetFont()))
    return out
end

-- Steps 9 to 12 (reused rows, preview FitFont, the Mochiy lock, five errors) are in flow_uwu2.lua: the line limit.
M.h = { Res = Res, State = State, CyrFont = CyrFont, Key = Key, Uadd = Uadd, Cyr = Cyr, IsMochiy = IsMochiy, UK = UK,
    ctx = function() return S, U, ns, T end }
