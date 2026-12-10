-- Lua helpers and steps for flow_dt.py, on the Details! Damage Meter stand-in (tools/harness/dt) with the real UADD_Details.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.dt: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.DT by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Details! Damage Meter here: the stand-in's texts are read from DetailsStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.dt, M.R = M, R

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
function M.say(msg) local n = #H.chat DetailsStandIn.Say(msg) return Trim(H.chat[n + 1]) end
function M.print(line) local n = #H.chat print(line) return Trim(H.chat[n + 1]) end

local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    total = "Підсумок плонку", sec1 = "Хитке відображення", sec2 = "Рядки плонку", sec3 = "Смуги гаджетів",
    toggle = "Плонкати вібли", dropdown = "Режим гаджета", modeA = "Швидкий плонк", modeB = "Повільний плонк",
    slider = "Розмір гаджета", desc = "Робить кожен гаджет хиткішим", tipHead = "Розбір гаджета", tipLine = "Плонків",
    report = "Звіт про гаджети дошки", send = "Надіслати звіт", count = "Плонкнуто гаджетів: %d",
    forgeTitle = "Хиткий список гаджетів", forgeHead = "Гніздо гаджета", forgeButton = "Усі гаджети",
    chanLabel = "Вобблочат: " }
local SORT = { count = "v" }
-- Lines the code glues around a text of its own (dt_rules.GLUED): the whole line is the key, its slot holds a name.
local GLUED = { authorBy = { "%s|cFFFFFFFF%%s|r", "Гаджет від: |cFFFFFFFF%s|r", "f" } }
local S, U, ns, T, PRE, Loc

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("dt " .. cmd) M.wait(0.3) end
local function Show(list) return table.concat(list, " | ") end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end

function M.inject()
    S, U, ns = DetailsStandIn, UADD, H.ns.UADD_Details
    T, PRE, Loc = S.T, S.PREFIX, S.Loc
    M.S, M.T, M.Loc, M.ns = S, T, Loc, ns        -- for flow_dt_ui.lua
    for k, uk in pairs(UK) do
        ns.DT[Key(T[k])] = uk
        if SORT[k] then ns.SORT[Key(T[k])] = SORT[k] end
    end
    for k, g in pairs(GLUED) do
        local en = g[1]:format(T[k])
        ns.DT[Key(en)], ns.SORT[Key(en)] = g[2], g[3]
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
    local want = ns.DT[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- Box cases: texts with marks our fonts may lack, and one 250-character text, each through the module's text path
-- of the main title (M.boxcase) and, in step 11, through a Cooltip line and an options label as well.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
-- The scan's risks (cut, fontcopy, input, long, setfont) all end in one of these three places of the stand-in.
M.BOX_CASES = {}
for _, risk in ipairs({ "cut", "fontcopy", "input", "long", "setfont" }) do
    M.BOX_CASES[#M.BOX_CASES + 1] = { risk = risk, at = "title, Cooltip line, options label", text = M.BOX_LONG }
end
function M.boxcase(text)
    if not S then M.inject() end
    S.title:SetText(text)
    return S.title:GetText(), CyrFont(S.title)
end

-- Every font string the stand-in made: Cyrillic text in a font that has it; no line half Ukrainian, half English.
local function Drawn()
    local bad = {}
    for fs in pairs(S.Orig) do
        local t = fs:GetText()
        if type(t) == "string" and Cyr(t) then
            if t:find("%a") and t:find("[A-Za-z]") then bad[#bad + 1] = "mixed: " .. t end
            if not CyrFont(fs) then bad[#bad + 1] = "font: " .. t end
        end
    end
    return bad
end
local function Backs()                                  -- a font string whose face is not the addon's own again
    local bad = {}
    for fs, p in pairs(S.Orig) do if fs:GetFont() ~= p then bad[#bad + 1] = tostring(fs:GetText()) end end
    return bad
end

local function Main()
    return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText(), S.rows[4].name:GetText(), S.count:GetText() }
end
local function MainWant(lang)
    local c = lang == "uk" and UK.count or T.count
    local w = lang == "uk" and UK or T
    return { w.title, w.tab, w.button, T.total, c:format(7) }   -- a bar's "Total" stays English
end
local function Same(a, b) for i = 1, #b do if a[i] ~= b[i] then return false end end return true end
local function Tips() return { GameCooltipFrame1 and S.Cool.lines[1].L:GetText(), S.Cool.lines[2].L:GetText(),
    S.Cool.lines[3].L:GetText() } end
local function TipWant(w) return { w.tipHead, w.tipLine, w.desc } end
M.h = { CyrFont = CyrFont, Res = Res, Show = Show, Uadd = Uadd, Cyr = Cyr, Same = Same, Drawn = Drawn, Backs = Backs,
    Key = Key, UK = UK }                          -- for flow_dt_ui.lua (options, report, box cases, dropdown rows)

R[1] = function()
    M.inject()
    local t, out = Main(), {}
    Res(out, "the walk: title, tab, button and count are ours, a bar's Total is not", Same(t, MainWant("uk")), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button)
        and CyrFont(S.count) and not CyrFont(S.rows[4].name), "")
    local r = S.rows[1].name:GetText()
    Res(out, "a bar's player name and a digit text are left as they are", r == "1. Quix1" and S.rows[1].value:GetText() == "100"
        and not CyrFont(S.rows[1].name), tostring(r))
    Res(out, "Loc is never written", Loc.title == T.title, Loc.title)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[2] = function()
    M.key(true)
    local held, out = Main(), {}
    Res(out, "hold key: English while held", Same(held, MainWant("en")), Show(held))

    M.key(false)
    Res(out, "hold key: ours again on release", Same(Main(), MainWant("uk")), Show(Main()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Main(), CyrFont(S.title)
    S.Redraw() M.wait(0.1)
    local again, line = Main(), M.say(T.say)
    Res(out, "off: English back", Same(off, MainWant("en")), Show(off))
    Res(out, "off: the addon's font back on every string", not font and #Backs() == 0, table.concat(Backs(), "; "))
    Res(out, "off: a redraw and a print stay English", Same(again, MainWant("en")) and line == PRE .. T.say, Show(again) .. " | " .. tostring(line))
    Uadd("on")
    Res(out, "on: ours again", Same(Main(), MainWant("uk")), Show(Main()))
    return out
end

R[4] = function()
    local fs = S.Late()
    M.wait(0.3)
    local out = Res({}, "a window made later (its name prefix) is ours, in a Cyrillic font", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
    -- Box case of 2026-12-09: its title gets the player's font file (no Cyrillic) by hand after its text, and again a
    -- second later; a detached window (number 90, as its options preview) the same. Ours stays, in a Cyrillic font.
    S.TitleFont()
    local det = S.Detached()
    M.wait(0.3)                                         -- a new window is walked on the next frame
    local now = { S.title:GetText(), CyrFont(S.title), det:GetText(), CyrFont(det) }
    M.wait(1)
    local later = { S.title:GetText(), CyrFont(S.title), det:GetText(), CyrFont(det) }
    local function Fine(v) return v[1] == UK.title and v[2] and v[3] == UK.late and v[4] end
    local function Say(v) return table.concat({ tostring(v[1]), tostring(v[2]), tostring(v[3]), tostring(v[4]) }, " | ") end
    Res(out, "its own font file set after our text: ours stays, in a Cyrillic font", Fine(now), Say(now))
    Res(out, "the same file again a second later: ours stays, in a Cyrillic font", Fine(later), Say(later))
    Uadd("off")
    local off = { S.title:GetText(), S.title:GetFont(), det:GetText(), det:GetFont() }
    Res(out, "off: English and the addon's own font file back on both", off[1] == T.title and off[2] == S.MAIN
        and off[3] == T.late and off[4] == S.MAIN, Say(off))
    Uadd("on")
    later = { S.title:GetText(), CyrFont(S.title), det:GetText(), CyrFont(det) }
    Res(out, "on: ours again, in a Cyrillic font", Fine(later), Say(later))
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix (and its extra empty values): the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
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
    -- Cooltip: refilled at every hover, its own font set after the language probe, every line.
    for round = 1, 2 do
        S.Hover(1) M.wait(0.3)
        local t = Tips()
        Res(out, "Cooltip hover " .. round .. ": lines ours, in a Cyrillic font", Same(t, TipWant(UK))
            and CyrFont(S.Cool.lines[1].L) and CyrFont(S.Cool.lines[2].L) and CyrFont(S.Cool.lines[3].L), Show(t))
        S.Unhover(1)
    end
    Res(out, "Cooltip right column: a number stays", S.Cool.lines[2].R:GetText() == "12", S.Cool.lines[2].R:GetText())
    S.OtherTip(T.desc) M.wait(0.3)
    Res(out, "another addon's line on the shared cooltip stays English", S.Cool.lines[1].L:GetText() == T.desc, S.Cool.lines[1].L:GetText())
    S.Cool:Hide()
    M.key(true) S.Hover(1) M.wait(0.3)
    Res(out, "Cooltip hover while held: English", Same(Tips(), TipWant(T)), Show(Tips()))
    M.key(false) M.wait(0.2)
    Res(out, "Cooltip shown when the key is let go: ours", Same(Tips(), TipWant(UK)), Show(Tips()))
    S.Unhover(1)
    Uadd("off")
    S.Hover(1) M.wait(0.3)
    Res(out, "Cooltip off: English, the addon's font", Same(Tips(), TipWant(T)), Show(Tips()))
    S.Unhover(1)
    Uadd("on")
    return out
end

R[10] = function()
    local out = {}
    local secret = "Wibble secret name"
    H.combat = true
    H.Secret(true)
    H.secret[secret] = true
    local drawn = {}
    local ok, err = pcall(function()
        S.SecretRow(secret) S.Hover(1) M.wait(0.3)
        for i = 1, 3 do                                 -- the cooltip's lines only (a bar's secret name: never read)
            local fs = S.Cool.lines[i].L
            local t = fs:GetText()
            if type(t) == "string" and Cyr(t) and not CyrFont(fs) then drawn[#drawn + 1] = t end
        end
        S.Redraw() S.Say(T.say) M.wait(0.2)
    end)
    local stays = S.rows[1].name:GetText() == secret
    H.Secret(false)
    S.Unhover(1)
    Res(out, "combat: a secret bar name and a redraw raise no error, the module stays on", ok and stays and ns.On(), tostring(err))
    -- No walk in a fight: the cooltip's hand-set font after the text is answered by the line's own font hook.
    Res(out, "combat: a Cooltip hover draws no Cyrillic in a Latin font", #drawn == 0, table.concat(drawn, "; "))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.3)
    S.Redraw() M.wait(0.2)
    Res(out, "combat over: ours again", Same(Main(), MainWant("uk")), Show(Main()))
    -- turned on in a fight: ours when the fight ends
    Uadd("off")
    H.combat = true
    Uadd("on")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.2)
    Res(out, "turned on in a fight: ours when the fight ends", Same(Main(), MainWant("uk")), Show(Main()))
    S.rows[1].name:SetText("1. Quix1")
    return out
end

R[12] = function()
    local mt = getmetatable(ns.DT)
    setmetatable(ns.DT, { __index = function() error("dt: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.DT, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Same(Main(), MainWant("en")),
        tostring(ns.On()) .. " | " .. Show(Main()))
end
