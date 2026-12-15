-- Lua helpers and steps for flow_wfit.py, on the WoW Fitness stand-in (tools/harness/wfit) with the real UADD_WoWFitness.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines, a StaticPopup1 and the game's menu
-- compositor); the steps look the module up when they run. HARNESS.wfit: inject() puts made-up Ukrainian for the
-- stand-in's made-up English into ns.WFIT by "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and
-- returns a list of {name, ok, detail}. The box cases and steps 9-15 and 8 are in flow_wfit_more.lua (run right after).
-- No English of WoW Fitness here: the stand-in's texts are read from WoWFitnessStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.wfit, M.R = M, R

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
local function TipN(i) return _G["GameTooltipTextLeft" .. i]:GetText() end

-- StaticPopup1 as the game has it: a text and two buttons, filled from StaticPopupDialogs (lesson 38: its own frames).
do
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
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat WoWFitnessStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- Our made-up Ukrainian for the stand-in's made-up English, by role.
local UK = {
    title = "Хитка дошка гаджетів", hof = "Хитка зала плонку", button = "Плонкнути гаджет", check = "Плонкати, коли хитко",
    hint = "Введіть назву гаджета", drop = "Режим хитання", foot = "Сьогодні плонкнуто", qtitle = "Швидкий плонк",
    quote = "Плонкай рано, хитайся пізно", popup = "Справді плонкнути всі гаджети?", menutitle = "Пауза плонку",
    menu1 = "Плонк на годину", menu2 = "Плонк до завтра", late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто",
    tip = "Клацніть, щоб плонкнути гаджет", mtip = "Хитання в черзі", mhint = "ПКМ, щоб відкрити дошку гаджетів",
    ev = "Хитка подія", ex1 = "підйом гаджета", ex2 = "плонк-присід", note = "на хитання", preset = "Типовий",
    tab1 = "Вкладка плонку", tab2 = "Вкладка хитання", tab3 = "Вкладка гаджетів", tab4 = "Вкладка квікс", tab5 = "Вкладка зонк",
}
M.UK = UK
local S, U, ns, T, PRE
-- The made-up English words a half line would still hold (lower case); the player's own name is cut out first.
local ENWORDS = { "wibble", "gizmo", "plonk", "squat", "wobble", "wobbly", "quix", "zonk", "sprocket", "lift" }

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("wfit " .. cmd) M.wait(0.3) end
local function HasCyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local function Half(s, own)       -- Cyrillic and English words in one line (own: a player's text, cut out first)
    if not HasCyr(s) then return false end
    if own then local a, b = s:find(own, 1, true) if a then s = s:sub(1, a - 1) .. s:sub(b + 1) end end
    local low = s:lower()
    for _, w in ipairs(ENWORDS) do if low:find(w, 1, true) then return true end end
    return false
end

-- The set-once texts (lesson 15): the label is set when its window is built; the real addon never sets them again.
local function Once()
    local list = {}
    local function add(role, fs) list[#list + 1] = { role, fs } end
    add("title", S.title) add("hof", S.hof) add("button", S.button.fs) add("check", S.check.text) add("drop", S.drop.fs)
    add("qtitle", S.qtitle) add("qquote", S.qquote) add("foot", S.foot)
    for i, role in ipairs(S.TABS) do add(role, S.tabs[i].fs) end
    return list
end
local function WantOf(role) return role == "qquote" and UK.quote or UK[role] end
local function EnOf(role) return role == "qquote" and T.quote or T[role] end
local function Texts() local t = {} for _, p in ipairs(Once()) do t[#t + 1] = p[2]:GetText() end return t end
local function Show(list) return table.concat(list, " | ") end
local function AllIs(en)          -- every set-once text is its English (en true) or its Ukrainian (en false)
    local bad = {}
    for _, p in ipairs(Once()) do
        local want = en and EnOf(p[1]) or WantOf(p[1])
        if p[2]:GetText() ~= want then bad[#bad + 1] = p[1] .. "=" .. tostring(p[2]:GetText()) end
    end
    return #bad == 0, table.concat(bad, "; ")
end
local function AllCyr(want)
    for _, p in ipairs(Once()) do if CyrFont(p[2]) ~= want then return false, p[1] end end
    return true
end

-- Build every surface in English, before any data (the real windows exist in English first: lesson 15), then put data in.
function M.inject()
    S, U, ns = WoWFitnessStandIn, UADD, H.ns.UADD_WoWFitness
    T, PRE = S.T, S.PREFIX
    if not S.main then
        S.Open() S.Quick() S.Alert() S.Redraw()
        M.OLD = {}                                    -- each text's own font before ours: off gives it back exactly
        for _, p in ipairs(Once()) do M.OLD[p[2]] = p[2]:GetFont() end
        M.wait(0.1)
    end
    for k, uk in pairs(UK) do
        if k ~= "preset" and k ~= "mhint" then ns.WFIT[Key(T[k])] = uk end
    end
    ns.WFIT[Key(T.mhint)] = UK.mhint
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    ns.Screen.Sync()              -- no S.Redraw(): the set-once texts must come from the walk (lesson 15)
    M.wait(0.3)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the heading
    if not S then M.inject() end
    if en == nil then S.title:SetText(T.title) return false, false end
    local want = ns.WFIT[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- For flow_wfit_more.lua: the context M.inject() set, and the helpers.
function M.ctx() return S, U, ns, T end
M.lib = { Res = Res, CyrFont = CyrFont, Key = Key, Uadd = Uadd, HasCyr = HasCyr, Half = Half, AllIs = AllIs, Texts = Texts,
    Show = Show }

-- ── steps ──────────────────────────────────────────────────────────────────────────────────

R[1] = function()
    M.inject()
    local out = {}
    local ok, bad = AllIs(false)
    Res(out, "the walk: every set-once text (heading, 5 tabs, buttons, check, hint, quote) is ours, with no redraw", ok, bad or Show(Texts()))
    local cyr, which = AllCyr(true)
    Res(out, "each in a Cyrillic font", cyr, which)
    Res(out, "the label whose SetFontObject came after its text keeps our font", CyrFont(S.check.text), S.check.text:GetFont())
    -- Screen.lua `hints = true`: the placeholder of an edit box (Settings 413).
    Res(out, "hint: the edit box's placeholder is ours in a Cyrillic font", S.edit.hint:GetText() == UK.hint and CyrFont(S.edit.hint),
        S.edit.hint:GetText())
    Res(out, "the edit box's own text is never ours", S.edit:GetText() == "" or S.edit:GetText() == nil, S.edit:GetText())
    return out
end

R[2] = function()
    M.key(true)
    local held, enOk, enBad = Texts(), AllIs(true)
    local fontOk, fontWhich = AllCyr(true)
    M.key(false)
    local out = {}
    Res(out, "hold key: English while held", enOk, enBad or Show(held))
    Res(out, "hold key: the English stays in our font", fontOk, fontWhich)
    Res(out, "hold key: ours again on release", AllIs(false), Show(Texts()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local offOk, offBad = AllIs(true)
    local fontOff, fontWhich = AllCyr(false)
    local exact = true
    for _, p in ipairs(Once()) do if p[2]:GetFont() ~= M.OLD[p[2]] then exact = p[1] end end
    S.Redraw() M.wait(0.1)
    local foot, line, alert = S.foot:GetText(), M.say(T.say), S.alines[1]:GetText()
    Uadd("on")
    Res(out, "off: English back on every set-once text", offOk, offBad)
    Res(out, "off: the addon's own font back, exactly", fontOff and exact == true, tostring(fontWhich) .. " " .. tostring(exact))
    Res(out, "off: a redraw, a print and the alert stay English", foot == T.foot and line == PRE .. T.say
        and alert == S.Standard(), tostring(foot) .. " | " .. tostring(line) .. " | " .. tostring(alert))
    Res(out, "on: ours again", AllIs(false), Show(Texts()))
    return out
end

R[4] = function()
    local fs = S.Late()
    M.wait(0.2)
    return Res({}, "a page built later under the main window (a tab's first view) is ours, in a Cyrillic font", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    local n = #H.chat
    S.Help()                      -- printed by the addon's own file (the module looks at the stack for a bare line)
    local help = H.chat[n + 1]
    local other = M.print("  " .. T.say)
    Res(out, "prefix: a print with its prefix keeps it, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    -- The 7 bare help lines (two leading spaces, no prefix) are ours in the real module (Chat.lua Help, by the stack).
    Res(out, "help: a bare help line (two leading spaces) is ours with the spaces kept, whole", help == "  " .. UK.say, help)
    Res(out, "the same bare line printed by other code is left alone", other == "  " .. T.say, other)
    -- A usage line: our row holds the line with its /wf command of choices cut to /wf (Words.lua Usage, the copy rule).
    ns.WFIT[Key("Plonk: /wf")] = "Плонк: /wf"
    ns.Words.Forget()
    local cmd = "/wf wobble a||b [x||y Gizmo]"
    local use, nochoice = M.say("Plonk: " .. cmd), M.say("Plonk: /wf wobble gizmo")
    Res(out, "usage: the words ours, the /wf command of choices exactly as printed", use == PRE .. "Плонк: " .. cmd, use)
    Res(out, "usage: a /wf line with no choices is left alone", nochoice == PRE .. "Plonk: /wf wobble gizmo", nochoice)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", TipN(1) == UK.tip, TipN(1))
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", TipN(1) == T.tip, TipN(1))
    GameTooltip:Hide()
    S.MinimapTip()
    Res(out, "the minimap tooltip: the name stays, its lines are ours", TipN(1) == "WoW Fitness" and TipN(2) == UK.mtip
        and TipN(3) == UK.mhint, tostring(TipN(1)) .. " | " .. tostring(TipN(2)) .. " | " .. tostring(TipN(3)))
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
    Res(out, "turned on in a fight: ours when the fight ends", AllIs(false), Show(Texts()))
    return out
end

