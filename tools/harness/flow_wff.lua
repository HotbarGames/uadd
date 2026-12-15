-- Lua helpers and steps 1-7 and 13 for flow_wff.py, on the WoW Forever Fitness stand-in (tools/harness/wff) with the real
-- UADD_WoWForeverFitness. Steps 8-12 are in flow_wff2.lua (it reads the helpers through HARNESS.wff).
-- Run before the game starts (it gives the harness a tooltip that keeps its lines and StaticPopup_Show); the steps look
-- the module up when they run. HARNESS.wff: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.WFF by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of WoW Forever Fitness here: the stand-in's texts are read from WoWForeverFitnessStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.wff, M.R = M, R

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

-- StaticPopup1..4 as the game has them (font strings by name), so U.Popups works.
do
    local pops, shown = {}, nil
    for i = 1, 4 do
        local d = CreateFrame("Frame", "StaticPopup" .. i, UIParent)
        d:Hide()
        d.text = d:CreateFontString("StaticPopup" .. i .. "Text", nil, "GameFontHighlight")
        _G["StaticPopup" .. i .. "Text"] = d.text
        for b = 1, 4 do d["button" .. b] = CreateFrame("Button", "StaticPopup" .. i .. "Button" .. b, d) end
        pops[i] = d
    end
    function StaticPopup_Show(which, a1, a2)
        local info = StaticPopupDialogs[which]
        if not info then return end
        local d = pops[1]
        for _, p in ipairs(pops) do if p.which == which or not p:IsShown() then d = p break end end
        d.which = which
        d.text:SetText(string.format(info.text, a1 or "", a2 or ""))
        for b = 1, 4 do d["button" .. b]:SetText(info["button" .. b]) end
        d:Show()
        shown = d
        return d
    end
    function StaticPopup_Hide(which) for _, p in ipairs(pops) do if p.which == which then p:Hide() p.which = nil end end end
    function M.popup() return shown and shown.text:GetText() or nil end
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat WoWForeverFitnessStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- Made-up Ukrainian for each role. A "•" never goes into ours (lesson 6): the dash stands for it.
local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    stat = "Плонкнуто гаджетів: %d", named = "Гаджет гравця %s", head = "Хитка категорія", headUp = "ХИТКА КАТЕГОРІЯ",
    bullet = "— Спершу плонкніть гаджет", debtType = "Хитке випробування",
    pop = "Сплатити %s гаджетів?\n\nЦе коштує:\n— жодних плонків\n— одного хитка\n\nПотім усе гаразд." }
local SORT = { stat = "v", named = "f", pop = "v" }
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("wff " .. cmd) M.wait(0.3) end
local function Texts() return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText() } end
local function Is(list, want)
    for i, k in ipairs({ "title", "tab", "button" }) do if list[i] ~= want[k] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end
local function Latin(fs) local p = fs:GetFont() return type(p) == "string" and p:upper():find("FRIZQT", 1, true) ~= nil end
M.UK, M.CyrFont, M.Res, M.Uadd, M.Latin = UK, CyrFont, Res, Uadd, Latin

function M.inject()
    S, U, ns = WoWForeverFitnessStandIn, UADD, H.ns.UADD_WoWForeverFitness
    T, PRE = S.T, S.PREFIX
    M.S, M.T = S, T
    for k in pairs({ title = 1, tab = 1, button = 1, late = 1, say = 1, tip = 1, stat = 1, named = 1, head = 1, bullet = 1,
        debtType = 1, pop = 1 }) do
        ns.WFF[Key(T[k])] = UK[k]
        if SORT[k] then ns.SORT[Key(T[k])] = SORT[k] end
    end
    ns.WFF[Key(S.Upper)] = UK.headUp          -- Lua's upper() does not upper-case Cyrillic: its own key, its own word
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.WFF[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- Box cases: texts with marks our fonts may lack, and one 250-character text (step 8). The scan's risk kinds (cut, input,
-- long, mark, setfont) are covered by steps 8 to 12 and by the module's own checks.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
function M.boxcase(en, uk)        -- en: made-up English given our Ukrainian uk; the text drawn and whether its font is Cyrillic
    if not S then M.inject() end
    ns.WFF[Key(en)] = uk
    ns.Words.Forget() ns.Screen.W.Forget()
    S.title:SetText(en)
    M.wait(0.1)
    return S.title:GetText(), CyrFont(S.title)
end

R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: title, tab and button are ours", Is(t, UK), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button), "")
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
    local off, font = Texts(), CyrFont(S.title)
    S.Redraw() M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    Uadd("on")
    Res(out, "off: English back", Is(off, T), Show(off))
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw and a print stay English", Is(again, T) and line == PRE .. T.say, Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), UK), Show(Texts()))
    return out
end

R[4] = function()
    local fs, out = S.Late(), {}
    M.wait(0.2)
    Res(out, "a window made later (its name prefix) is ours", fs:GetText() == UK.late, fs:GetText())
    -- The heat map's cursor readout (lesson 84): its hint, a whole row, is ours; 50 mouse moves (new coordinates
    -- each, English) ask our words nothing and leave their cache as it was.
    local hint, uk = "|cff9a9a9aWobble the gizmo map|r", "|cff9a9a9aХитніть мапу гаджетів|r"
    ns.WFF[Key(hint)] = uk
    ns.Words.Forget()
    local ro = S.HeatMap(hint)
    M.wait(0.2)
    local first, size = ro:GetText(), ns.Words.CacheSize()
    for i = 1, 50 do ro:SetText(("|cffffd100%.1f, %.1f|r  wobbly gizmos: %d"):format(i * 1.3, i * 0.7, i)) end
    local after = ns.Words.CacheSize()
    ro:SetText(hint)
    Res(out, "the heat map readout's hint is ours", first == uk and ro:GetText() == uk, tostring(first))
    Res(out, "50 readout moves leave the words cache as it was", after == size, size .. " -> " .. after)
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    -- Its data keys hold the prefix (as it prints them): a whole key and a template with a value, the prefix kept.
    ns.WFF[Key(PRE .. "Gadget wobbled twice")] = PRE .. "Гаджет хитнувся двічі"
    ns.WFF[Key(PRE .. "Wobbled %d gadgets today")] = PRE .. "Сьогодні хитнуто гаджетів: %d"
    ns.SORT[Key(PRE .. "Wobbled %d gadgets today")] = "v"
    ns.Words.Forget()
    local whole, tpl = M.say("Gadget wobbled twice"), M.say("Wobbled 7 gadgets today")
    Res(out, "a print keyed with its prefix is ours whole", whole == PRE .. "Гаджет хитнувся двічі", whole)
    Res(out, "a prefixed template with a value is ours", tpl == PRE .. "Сьогодні хитнуто гаджетів: 7", tpl)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    M.key(true)                              -- filled once, left shown (lesson 88): the key and off act on it as it is
    Res(out, "held over the shown tooltip: its English", Tip1() == T.tip, Tip1())
    M.key(false)
    Res(out, "released: ours again on the shown tooltip", Tip1() == UK.tip, Tip1())
    Uadd("off")
    Res(out, "off over the shown tooltip: its English", Tip1() == T.tip, Tip1())
    Uadd("on")
    -- One Ukrainian for two Englishes (two keys, one word), both shown: off gives each line its own English.
    local twin = "Спільний хиткий гаджет"
    ns.WFF[Key("Wobbly twin one")], ns.WFF[Key("Wobbly twin two")] = twin, twin
    ns.Words.Forget()
    S.Tip("Wobbly twin one", "Wobbly twin two")
    local on2, on3 = GameTooltipTextLeft2:GetText(), GameTooltipTextLeft3:GetText()
    Uadd("off")
    local off2, off3 = GameTooltipTextLeft2:GetText(), GameTooltipTextLeft3:GetText()
    Uadd("on")
    Res(out, "one Ukrainian of two Englishes: ours on both lines, off gives each its own English", on2 == twin and
        on3 == twin and off2 == "Wobbly twin one" and off3 == "Wobbly twin two", table.concat({ tostring(on2), tostring(on3), tostring(off2), tostring(off3) }, " | "))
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

-- 13 is the last step: 5 errors turn the module off, so it runs after every other step.
R[13] = function()
    local mt = getmetatable(ns.WFF)
    setmetatable(ns.WFF, { __index = function() error("wff: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.WFF, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), T),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end
