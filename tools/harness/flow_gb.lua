-- Lua helpers and steps for flow_gb.py, on the Glowing Bars stand-in (tools/harness/gb) with the real UADD_GlowingBars.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.gb: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.GB by
-- "Code."..UADD.Hash(en), as the real data is keyed (a type word is its own key, as the addon's literals are), and made-up
-- item and spell names behind stubs of UADD.UALL.Item and .Spell (lesson 20: a game name comes only from a source;
-- "Gizmo Zap" has none, so its line stays English); R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Glowing Bars here but a few short labels: the stand-in's texts are read from GlowingBarsStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.gb, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works; SetText fills line 1.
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
    tip.SetText = function(self, t) Clear(self) n = 1 _G[name .. "TextLeft1"]:SetText(t) end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end
local function Tip1() return GameTooltipTextLeft1:GetText() end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat GlowingBarsStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- Made-up Ukrainian by role (the stand-in's T). What's New (tabNews, news) and the player's own texts have none.
local UK = {
    title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет", late = "Хиткий пізній гаджет",
    say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    tabWelcome = "Вітальна вкладка плонків", tabGeneral = "Вкладка загальних плонків для гаджетів", tabHelp = "Вкладка довідки по плонках",
    check1 = "Плонкнути гаджет", check2 = "Зорпнути штуковину", btnProfiles = "Набори плонку", btnTable = "Таблиця зорпів",
    btnAdded = "Список гаджетів", btnSettings = "Налаштування фліму", view = "Вигляд плонку", view2 = "Вигляд зорпу",
    looksTitle = "Хитка таблиця гаджетів", colA = "Ім’я гаджета", colB = "Тип плонку", colC = "Відтінок зорпу",
    tabBuffs = "Смуги плонку", tabDebuffs = "Смуги зорпу", tabHelpTable = "Довідка по таблиці", profTitle = "Хитки набори плонку",
    addedTitle = "Хиткий список гаджетів", canvasButton = "Відкрити налаштування гаджета", canvasTip = "Відкриває хитке меню гаджета",
    low = "Закінчується", buff = "Бракує гаджета", cd = "Гаджет готовий",
}
local SP = { ["Wobble Bolt"] = "Хитка стріла", ["Gizmo Strike"] = "Удар гаджета" }
local IT = { ["Quix potion"] = "Зілля Квікса" }
local S, U, ns, T, PRE
local COL = "ff8800"

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("gb " .. cmd) M.wait(0.3) end
local function Stubs()
    local RT = UADD.UALL
    RT.Spell = function(en) return SP[en] end
    RT.Item = function(en) return IT[en] end
    RT.IsAvailable = function() return true end
    UADD.NameForget()
end
local function Forget() ns.Words.Forget() U.NameForget() ns.Screen.W.Forget() end

function M.inject()
    S, U, ns = GlowingBarsStandIn, UADD, H.ns.UADD_GlowingBars
    T, PRE = S.T, S.PREFIX
    for k, uk in pairs(UK) do if T[k] then ns.GB[Key(T[k])] = uk end end
    Stubs()
    Forget()                      -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.GB[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
function M.boxcase(text)
    if not S then M.inject() end
    S.title:SetText(text)
    return S.title:GetText(), CyrFont(S.title)
end

-- What the stand-in draws at login: { name, getter, role, ours } (ours false: never changed, What's New, the player's own).
local function Login()
    local out = {
        { "title", function() return S.title:GetText() end, "title", true, function() return S.title end },
        { "welcome tab", function() return S.tabs[1]:GetText() end, "tabWelcome", true, function() return S.tabs[1]:GetFontString() end },
        { "What's New tab", function() return S.tabs[2]:GetText() end, "tabNews", false },
        { "general tab", function() return S.tabs[3]:GetText() end, "tabGeneral", true, function() return S.tabs[3]:GetFontString() end },
        { "help tab", function() return S.tabs[4]:GetText() end, "tabHelp", true, function() return S.tabs[4]:GetFontString() end },
        { "table button", function() return S.button:GetText() end, "btnTable", true, function() return S.button:GetFontString() end },
        { "profiles button", function() return S.profiles:GetText() end, "btnProfiles", true, function() return S.profiles:GetFontString() end },
        { "checkbox 1", function() return S.check[1].label:GetText() end, "check1", true, function() return S.check[1].label end },
        { "checkbox 2", function() return S.check[2].label:GetText() end, "check2", true, function() return S.check[2].label end },
        { "What's New text", function() return S.newsText:GetText() end, "news", false },
    }
    return out
end
local function Later()
    return {
        { "table title", function() return S.looksTitle:GetText() end, "looksTitle", true, function() return S.looksTitle end },
        { "table tab 1", function() return S.table_tabs[1]:GetText() end, "tabBuffs", true, function() return S.table_tabs[1]:GetFontString() end },
        { "table tab 3", function() return S.table_tabs[3]:GetText() end, "tabHelpTable", true, function() return S.table_tabs[3]:GetFontString() end },
        { "header 1", function() return S.headers[1]:GetText() end, "colA", true, function() return S.headers[1] end },
        { "header 3", function() return S.headers[3]:GetText() end, "colC", true, function() return S.headers[3] end },
        { "view button", function() return S.viewButton:GetText() end, "view", true, function() return S.viewButton:GetFontString() end },
        { "settings button", function() return S.settingsButton:GetText() end, "btnSettings", true, function() return S.settingsButton:GetFontString() end },
        { "added-spells button", function() return S.addedButton:GetText() end, "btnAdded", true, function() return S.addedButton:GetFontString() end },
        { "late window", function() return S.lateText:GetText() end, "late", true, function() return S.lateText end },
        { "late row (nameless frame)", function() return S.lateRow:GetText() end, "colB", true, function() return S.lateRow end },
    }
end
local function Check(list, ours)
    local bad = {}
    for _, e in ipairs(list) do
        local want = (ours and e[4]) and UK[e[3]] or T[e[3]]
        local got = e[2]()
        if got ~= want then bad[#bad + 1] = e[1] .. "=" .. tostring(got) end
    end
    return #bad == 0, table.concat(bad, " ; ")
end
local function Fonts(list)
    local bad = {}
    for _, e in ipairs(list) do
        if e[4] and e[5] and not CyrFont(e[5]()) then bad[#bad + 1] = e[1] end
    end
    return #bad == 0, table.concat(bad, " ; ")
end

R[1] = function()
    M.inject()
    local out, list = {}, Login()
    local ok, why = Check(list, true)
    Res(out, "the walk: our texts are ours, What's New stays English", ok, why)
    ok, why = Fonts(list)
    Res(out, "each of ours in a Cyrillic font", ok, why)
    return out
end

R[2] = function()
    local out = {}
    S.Late() S.OpenProfiles() S.OpenAdded()
    S.OpenLooks()                                  -- the table opens over the settings (the addon hides one for the other)
    M.wait(0.3)
    M.key(true)
    local held, why = Check(Later(), false)
    Res(out, "hold key: English in the windows shown", held, why)
    S.OpenOptions()                                -- a window shown while the key is held: English too
    M.wait(0.3)
    local held2, why2 = Check(Login(), false)
    Res(out, "hold key: a window shown while held is English", held2, why2)
    M.key(false)
    local ok, why3 = Check(Login(), true)
    Res(out, "hold key: ours again on release (the settings)", ok, why3)
    S.OpenLooks()
    M.wait(0.3)
    local ok2, why4 = Check(Later(), true)
    Res(out, "hold key: ours again in the table, shown after", ok2, why4)
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local all = {}
    for _, e in ipairs(Login()) do all[#all + 1] = e end
    for _, e in ipairs(Later()) do all[#all + 1] = e end
    local off, why = Check(all, false)
    local font = CyrFont(S.title) or CyrFont(S.viewButton:GetFontString())
    S.Redraw() M.wait(0.1)
    local again, why2 = Check(all, false)
    local line = M.say(T.say)
    Uadd("on")
    Res(out, "off: English back, in every window", off, why)
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw and a print stay English", again and line == PRE .. T.say, why2 .. " | " .. tostring(line))
    local ok, why3 = Check(all, true)
    Res(out, "on: ours again", ok, why3)
    return out
end

R[4] = function()
    local out = {}
    S.Late()                                       -- made now when no step before opened it (the late mutants run 1 and 4)
    if not S.looks or not S.looks:IsShown() then S.OpenLooks() end
    S.OpenProfiles() S.OpenAdded()
    M.wait(0.3)
    local list = Later()
    local ok, why = Check(list, true)
    Res(out, "windows made after login (table, its tabs and headers, late window) are ours", ok, why)
    ok, why = Fonts(list)
    Res(out, "each in a Cyrillic font", ok, why)
    local fs = S.profName
    local prof, added = S.prof:IsShown(), S.added:IsShown()
    Res(out, "Profiles and Added spells windows: titles ours, a profile name and a box the player wrote stay",
        fs:GetText() == "Quix profile" and S.edit:GetText() == T.check1 and prof ~= nil and added ~= nil,
        tostring(fs:GetText()) .. " | " .. tostring(S.edit:GetText()))
    -- the view button flips its text with each click (the addon sets it again): ours both ways
    S.viewButton:GetScript("OnClick")(S.viewButton)
    M.wait(0.1)
    local one = S.viewButton:GetText()
    S.viewButton:GetScript("OnClick")(S.viewButton)
    M.wait(0.1)
    Res(out, "the view button: ours after each click, back to the first", one == UK.view2 and S.viewButton:GetText() == UK.view,
        tostring(one) .. " | " .. tostring(S.viewButton:GetText()))
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    local cb = S.check[1]
    cb:GetScript("OnEnter")(cb)
    Res(out, "a checkbox row's tooltip (SetText, wrap) is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end

-- The tab buttons and the checkbox hit width were measured once, from the English at creation (the stand-in is built
-- before our data is in, the harder case): our longer words must still fit (re-sized by the module).
R[7] = function()
    local out, bad = {}, {}
    for i, b in ipairs(S.tabs) do
        if b:GetWidth() + 0.01 < b:GetTextWidth() + 4 then bad[#bad + 1] = "options tab " .. i end
    end
    for i, b in ipairs(S.table_tabs) do
        if b:GetWidth() + 0.01 < b:GetTextWidth() + 4 then bad[#bad + 1] = "table tab " .. i end
    end
    Res(out, "tab buttons are as wide as our words", #bad == 0, table.concat(bad, " ; "))
    bad = {}
    for i, cb in ipairs(S.check) do
        if cb:GetWidth() + 0.01 < 30 + cb.label:GetStringWidth() then bad[#bad + 1] = "checkbox " .. i end
    end
    Res(out, "checkbox rows are as wide as our words", #bad == 0, table.concat(bad, " ; "))
    return out
end

R[8] = function()
    local out = {}
    S.panel:Show()
    M.wait(0.2)
    local b = S.canvasBtn
    Res(out, "the Settings canvas button is ours, in a Cyrillic font", b:GetText() == UK.canvasButton and CyrFont(b:GetFontString()),
        tostring(b:GetText()))
    b:GetScript("OnEnter")(b)
    Res(out, "the canvas button's tooltip is ours", Tip1() == UK.canvasTip, Tip1())
    GameTooltip:Hide()
    S.panel:Hide()
    return out
end

-- The helpers of steps 9 to 13 (flow_gb_notice.lua, flow_gb_audit.lua); S, U, ns, T, PRE are set by M.inject (step 1).
M._ = { Res = Res, CyrFont = CyrFont, Uadd = Uadd, Login = Login, Later = Later, Check = Check, UK = UK, IT = IT, SP = SP }
local inject = M.inject
function M.inject()
    inject()
    local X = M._
    X.S, X.U, X.ns, X.T, X.PRE = S, U, ns, T, PRE
end
