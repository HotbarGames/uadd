-- Lua helpers and steps for flow_pl.py, on the Plater stand-in (tools/harness/pl) with the real UADD_Plater.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.pl: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.PL by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Plater here: the stand-in's texts are read from PlaterStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.pl, M.R = M, R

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

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
local function Trim(s) return type(s) == "string" and (s:gsub("%s+$", "")) or s end
function M.say(msg) local n = #H.chat PlaterStandIn.Say(msg) return Trim(H.chat[n + 1]) end
function M.print(line) local n = #H.chat print(line) return Trim(H.chat[n + 1]) end

local UK = { title = "Хитка панель гаджетів", tab1 = "Плонк початковий", tab2 = "Плонк за таймером", tab3 = "Плонк на вимогу",
    tab4 = "Пошук гаджетів", label = "Плонкати вібли", button = "Плонкнути гаджет", dropdown = "Режим гаджета",
    modeA = "Швидкий плонк", modeB = "Повільний плонк", timerText = "Повільна сторінка плонку", demandText = "Плонк за потреби",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    tipHead = "Розбір гаджета", tipLine = "Плонків", promptPlater = "Плонкнути гаджет зараз?",
    yes = "Так, плонкнути", no = "Ні", promptTitle = "Плонк-запит",
    scriptsHead = "Список плонк-скриптів", modsHead = "Список плонк-модів",
    plateCast = "Плонк-болт" }                  -- a key of ours that a nameplate also shows: never swapped there
local S, U, ns, T, PRE, Loc

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("pl " .. cmd) M.wait(0.3) end
local function Show(list) return table.concat(list, " | ") end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local function Same(a, b) for i = 1, #b do if a[i] ~= b[i] then return false end end return true end

function M.inject()
    S, U, ns = PlaterStandIn, UADD, H.ns.UADD_Plater
    T, PRE = S.T, S.PREFIX
    M.S, M.T, M.ns = S, T, ns
    M.plate0 = M.plate0 or S.PlateState()           -- the plate as Plater drew it, before any of ours
    for k, uk in pairs(UK) do if k ~= "no" then ns.PL[Key(T[k])] = uk end end   -- "No" shares its hash with "ON": no data
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    S.OpenOptions()
    if en == nil then S.Redraw() return false, false end
    local want = ns.PL[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    ns.Words.Forget() ns.Screen.W.Forget()
    S.opt.title:SetText(en)
    M.wait(0.3)
    return S.opt.title:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
-- Step 11 puts each through the options title, a Cooltip line and a tab button text, and wants whole Ukrainian in a
-- Cyrillic font (the DF template's Friz comes after our text).
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
function M.boxcase(text)
    if not S then M.inject() end
    S.OpenOptions()
    S.opt.title:SetText(text) S.DF.SetTemplate(S.opt.title)
    return S.opt.title:GetText(), CyrFont(S.opt.title)
end
-- The scan's risks all end in these places of the stand-in (step 11: the title, a Cooltip line, a tab button).
for _, c in ipairs({ { "cut", "Plater.lua:12106" }, { "cut", "Plater_BossModsSupport.lua:938" },
    { "cut", "Plater_BossModsSupport.lua:972" }, { "long", "Plater_AnimationEditor.lua:808" },
    { "long", "Plater_OptionsPanel.lua:991" }, { "long", "Plater_ScriptingPanels.lua:1443" },
    { "long", "Plater_ScriptingPanels.lua:3040" }, { "long", "Plater_ScriptingPanels.lua:4014" },
    { "setfont", "Plater_Profiling.lua:850" } }) do
    M.BOX_CASES[#M.BOX_CASES + 1] = { risk = c[1], at = c[2], text = M.BOX_LONG }
end

-- Every font string the stand-in made: Cyrillic text in a font that has it; no line half Ukrainian, half English.
local function Drawn()
    local bad = {}
    for fs in pairs(S.Orig) do
        local t = fs:GetText()
        if type(t) == "string" and Cyr(t) then
            if t:find("[A-Za-z]") then bad[#bad + 1] = "mixed: " .. t end
            if not CyrFont(fs) then bad[#bad + 1] = "font: " .. t end
        end
    end
    return bad
end
local function Backs()                                  -- a font string whose face is not Plater's own again
    local bad = {}
    for fs, p in pairs(S.Orig) do if fs:GetFont() ~= p then bad[#bad + 1] = tostring(fs:GetText()) end end
    return bad
end

-- The first page's texts, in order: the title, the four tab buttons, label, button, dropdown label and shown value.
local function Page1()
    local o = S.opt
    return { o.title:GetText(), o.buttons[1].text:GetText(), o.buttons[2].text:GetText(), o.buttons[3].text:GetText(),
        o.buttons[4].text:GetText(), o.label.widget:GetText(), o.button.text:GetText(), o.dropLabel.widget:GetText(),
        o.dropText:GetText() }
end
local function Page1Want(w)
    return { w.title, w.tab1, w.tab2, w.tab3, w.tab4, w.label, w.button, w.dropdown, w.modeA }
end
local function Page1Fonts()
    local o = S.opt
    for _, fs in ipairs({ o.title, o.buttons[1].text, o.buttons[2].text, o.buttons[3].text, o.buttons[4].text,
        o.label.widget, o.button.text, o.dropLabel.widget, o.dropText }) do
        if not CyrFont(fs) then return false end
    end
    return true
end
local function Pages()                                 -- the texts of pages 2 and 3 (nil for one not built yet)
    local o = S.opt
    local function Get(w) return w and w.widget:GetText() end
    return { Get(o.title2), Get(o.timerLabel), Get(o.title3), Get(o.demandLabel) }
end
local function PagesWant(w) return { w.tab2, w.timerText, w.tab3, w.demandText } end
local function Plate0() return Same(S.PlateState(), M.plate0) and #M.plate0 == 4 end
local function Hover(host)
    host:GetScript("OnEnter")(host)
end
local function Tips() return S.Tips() end
local function TipWant(w) return { w.tipHead, w.tipLine } end
local function Open()
    S.OpenOptions() M.wait(0.6)                         -- the timer page is filled after 0.3 s
end
M.h = { CyrFont = CyrFont, Res = Res, Show = Show, Uadd = Uadd, Cyr = Cyr, Same = Same, Drawn = Drawn, Backs = Backs,
    Key = Key, UK = UK, Page1 = Page1, Page1Want = Page1Want, Page1Fonts = Page1Fonts, Plate0 = Plate0, Hover = Hover,
    Tips = Tips, TipWant = TipWant }

R[1] = function()
    M.inject()
    Open()
    local t, out = Page1(), {}
    Res(out, "options built at the first open: title, tabs, label, button, dropdown are ours", Same(t, Page1Want(UK)), Show(t))
    Res(out, "each in a Cyrillic font (the template's Friz came after our text)", Page1Fonts(), "")
    Res(out, "a unit's name on the plate is left as it is", S.plate.unit.name:GetText() == T.plateName, S.plate.unit.name:GetText())
    Res(out, "the plate's text and font are untouched, though its cast text is a key of ours", Plate0(), Show(S.PlateState()))
    Res(out, "Plater's own tables are never written", Plater.__name == "Plater" and rawget(_G, "PlaterLanguage") == nil
        and T.title == "Wobbly gizmo panel", "")
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[2] = function()
    M.key(true)
    local held, out = Page1(), {}
    local plate = Plate0()
    Res(out, "hold key: English while held", Same(held, Page1Want(T)), Show(held))
    Res(out, "hold key: no Cyrillic in a Latin font while held", #Drawn() == 0, table.concat(Drawn(), "; "))
    M.key(false)
    Res(out, "hold key: ours again on release, in a Cyrillic font", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    Res(out, "the plate is untouched while held and after", plate and Plate0(), Show(S.PlateState()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Page1(), CyrFont(S.opt.title)
    S.Redraw() M.wait(0.1)
    local again, line = Page1(), M.say(T.say)
    Res(out, "off: English back", Same(off, Page1Want(T)), Show(off))
    Res(out, "off: Plater's own font back on every string", not font and #Backs() == 0, table.concat(Backs(), "; "))
    Res(out, "off: a redraw and a Msg line stay English", Same(again, Page1Want(T)) and line == Trim(PRE .. " " .. T.say),
        Show(again) .. " | " .. tostring(line))
    Res(out, "off: the plate is untouched", Plate0(), Show(S.PlateState()))
    Uadd("on")
    Res(out, "on: ours again, in a Cyrillic font", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    return out
end

R[4] = function()
    local out = {}
    local fs = S.Late()
    M.wait(0.3)
    Res(out, "a window made later (the export alert) is ours, in a Cyrillic font", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
    -- page 2 was filled by a timer while hidden; page 3 is built at its first OnShow; a tab click refreshes the widgets
    -- and the template puts Friz back after our text
    S.Select(2) M.wait(0.3)
    local p2 = Pages()
    Res(out, "a page filled by a timer while hidden: ours when shown, in a Cyrillic font", p2[1] == UK.tab2 and p2[2] == UK.timerText
        and CyrFont(S.opt.title2.widget) and CyrFont(S.opt.timerLabel.widget), Show({ tostring(p2[1]), tostring(p2[2]) }))
    S.Select(3) M.wait(0.3)
    local p3 = Pages()
    Res(out, "a page built at its first show: ours, in a Cyrillic font", p3[3] == UK.tab3 and p3[4] == UK.demandText
        and CyrFont(S.opt.title3.widget) and CyrFont(S.opt.demandLabel.widget), Show({ tostring(p3[3]), tostring(p3[4]) }))
    S.Select(1) M.wait(0.3)
    Res(out, "a tab click (RefreshOptions, the template again): the label and button stay ours, in a Cyrillic font",
        Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    -- the dropdown's rows are made at each open
    S.OpenMenu() M.wait(0.3)
    local rows = { S.opt.menuRows[1]:GetText(), S.opt.menuRows[2]:GetText() }
    Res(out, "dropdown rows made at each open are ours, in a Cyrillic font", rows[1] == UK.modeA and rows[2] == UK.modeB
        and CyrFont(S.opt.menuRows[1]) and CyrFont(S.opt.menuRows[2]), Show(rows))
    S.opt.menu:Hide()
    Uadd("off")
    local off = { S.opt.title2.widget:GetText(), S.opt.demandLabel.widget:GetText(), S.opt.menuRows[1]:GetText(), S.late and S.lateText:GetText() }
    Res(out, "off: pages, rows and the late window English, Plater's fonts back", Same(off, { T.tab2, T.demandText, T.modeA, T.late })
        and #Backs() == 0, Show(off) .. " | " .. table.concat(Backs(), "; "))
    Uadd("on")
    Res(out, "on: ours again", Same(Pages(), PagesWant(UK)) and CyrFont(S.opt.timerLabel.widget), Show(Pages()))
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "Plater:Msg (its prefix and the text as two values): the prefix kept, the rest ours", mine == Trim(PRE .. " " .. UK.say), mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == Trim(PRE .. " Wibble plonk"), unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end
