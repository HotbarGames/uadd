-- Lua helpers and steps 1-3 for flow_tmw.py, on the TellMeWhen stand-in (tools/harness/tmw) with the real UADD_TellMeWhen.
-- Steps 4-12 are in flow_tmw_steps.lua (it reads the helpers through H.tmw).
-- Run before the game starts (it gives the harness a tooltip that keeps its lines). HARNESS.tmw: the stand-in's English
-- is kept when it has loaded (M.en), made-up Ukrainian goes into the module's data by "L.".."UADD.Hash(locale key)" as the
-- real data is keyed (the keys are the stand-in's S.KEYS), R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of TellMeWhen here: its texts are read from the stand-in's own tables.
local H = HARNESS
local M, R = {}, {}
H.tmw, M.R = M, R

-- As in the game, only a tooltip has AddLine.
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
    end
    tip.SetOwner = function(self, owner) Clear(self) self.__owner = owner end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.uadd(cmd) SlashCmdList.UADD("tmw " .. cmd) M.wait(0.3) end

-- The made-up Ukrainian, by the stand-in's role (S.KEYS). `absolute` has none: the glued MANA line has one part unknown.
local UK = { type = "Хитка підсвітка", typeDesc = "Стежить за хиткою підсвіткою на цілі.", cat = "Ресурси",
    handler = "Текст", percent = "Відсотки", alive = "Ціль жива", aliveDesc = "Правда, поки плонкає.",
    healthDesc = "Перевіряє хитання цілі.", label = "Гаджет для стеження", tip = "Впишіть назву гаджета.",
    row = "Реактивний гаджет", print = "Ще немає хиткої групи.", printf = "Немає хиткої групи з назвою %s.",
    unitDesc = "Цілі для стеження. Ви: %s.", reactDesc = "Показує %s і %s, коли світяться.",
    lcType = "Школу хитання замкнено", lcDesc = "Стежить за невідомим хитанням.",
    pop = "Гаджету %s спершу потрібне повне хитання:\n\n%s не плонкнуло.",
    popNo = "Гаджету %s може знадобитися повне хитання:\n\n%s не плонкнуло.", req = "Потрібний файл гаджета",
    cond = "Хиткі правила", max = "Верх", focusUnit = "Ціль-фокус", bd = "Хит/Розхит", bdr = "(плонк замкнено)",
    cdType = "Перезарядка зорпу", cdCond = "Перезарядка зорпу", dur = "Хитка тривалість", ttn = "Хитке число #%d",
    worn = "Тип хиткого гаджета" }
local SORT = { unitDesc = "f", reactDesc = "nn", printf = "f", ttn = "v" }
local STAY_UK = { CMD_ENABLE = "увімкнути", GCD = "ГКД", CHANGELOG = "Зміни", CHANGELOG_DESC = "Що змінилось нещодавно",
    TEXTLAYOUTS_DEFAULTS_DURATION = "Хитка тривалість" }
M.UK = UK
local S, U, ns

local function Row(key) return "L." .. UADD.Hash(key) end
local watch = CreateFrame("Frame")
watch:RegisterEvent("ADDON_LOADED")
watch:SetScript("OnEvent", function(_, _, name)
    if name == "TellMeWhen" then
        S, U = TellMeWhenStandIn, UADD
        M.en = S.Snap()                             -- its English, before the module is there
    elseif name == "UADD_TellMeWhen" then
        ns, U = H.ns.UADD_TellMeWhen, UADD
        if M.real then return end                   -- the real data and the installed addon's own enUS file: no test rows
        ns.AL, ns.SORT = ns.AL or {}, ns.SORT or {}
        for role, uk in pairs(UK) do                -- made-up words over the real data's rows for the same keys
            local row = Row(S.KEYS[role])
            ns.AL[row] = uk
            ns.SORT[row] = SORT[role]
        end
        ns.AL[Row(S.KEYS.absolute)] = nil           -- the one part nothing knows: its glued line stays English
        for key, uk in pairs(STAY_UK) do ns.AL[Row(key)] = uk end   -- rows the module must never use
    end
end)

-- Real mode (the installed addon's own enUS file and the module's real data): every locale key with a row of ours that
-- the table does not hold as ours now, and the keys the module wrote though it has no row; one line from a template.
function M.realcheck()
    local out, n, ours = {}, 0, 0
    ns = ns or H.ns.UADD_TellMeWhen
    for k, v in pairs(LibStub("AceLocale-3.0").apps["TellMeWhen"]) do
        local ua = type(k) == "string" and ns.AL[Row(k)]
        if ua then
            n = n + 1
            if v == ua then ours = ours + 1 else out[#out + 1] = k end
        elseif v ~= M.en["L:" .. k] then out[#out + 1] = "!" .. k end
    end
    table.sort(out)
    return n, ours, out
end
function M.fmt(id, ...)                              -- the line the addon builds: L[key]:format(...) (id: a key or "L.<hash>")
    local L = LibStub("AceLocale-3.0").apps["TellMeWhen"]
    local key = id
    if id:sub(1, 2) == "L." then
        if not M.byrow then
            M.byrow = {}
            for k in pairs(L) do M.byrow[Row(k)] = k end
        end
        key = M.byrow[id] or id
    end
    local ok, v = pcall(function(...) return L[key]:format(...) end, ...)
    return ok and v or nil
end

local function Cyr(s) return type(s) == "string" and s:find("[\208-\209]") ~= nil end
local function Latin(s) return type(s) == "string" and s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("%a") ~= nil end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

-- What the stand-in must show with the module on: the English with ours put over.
function M.want()
    local e, K, w = M.en, S.KEYS, {}
    for k, v in pairs(e) do w[k] = v end
    local function L(role) return "L:" .. K[role] end
    for _, role in ipairs({ "type", "typeDesc", "cat", "handler", "percent", "alive", "aliveDesc", "healthDesc", "label",
        "tip", "row", "print", "printf", "lcType", "lcDesc", "pop", "popNo", "req", "cond", "max", "focusUnit", "bd", "bdr",
        "cdType", "cdCond", "dur", "ttn", "worn" }) do
        w[L(role)] = UK[role]
    end
    -- Game globals in copied lines (Game.lua): the resource glued with a word in the resource's sense (not the key
    -- of the same English: the focus unit, which a whole "Focus" stays), a stat alone; a glued type name, the tab word.
    local G = UADD.Glossary
    w["C:FOCUS.text"] = G.Text("game.focus_resource") .. " - " .. UK.max
    w["C:BLOCK.text"], w["C:UNITFOCUS.text"] = G.Text("stat.block"), UK.focusUnit
    w["C:FOCUS.tooltip"], w["C:BLOCK.tooltip"], w["C:UNITFOCUS.tooltip"] = UK.healthDesc, UK.healthDesc, UK.healthDesc
    w["T:buffdebuff.name"], w["S:Icon.tab"] = UK.bd .. " " .. UK.bdr, UK.cond
    w[L("unitDesc")] = UK.unitDesc:format(UnitName("player"))     -- the player's name: a free slot
    -- reactDesc holds two spell names nothing knows in Ukrainian: the whole line stays English
    w["C:HEALTH.tooltip"], w["C:MANA.tooltip"], w["C:ALIVE.text"], w["C:ALIVE.tooltip"] = UK.healthDesc, UK.healthDesc, UK.alive, UK.aliveDesc
    w["K:RESOURCES"], w["T:buff.name"], w["T:buff.desc"], w["T:reactive.name"] = UK.cat, UK.type, UK.typeDesc, UK.row
    w["E:Announcements"] = UK.handler
    -- Lines glued in code (flow_tmw_held.lua): a word a STAY key shares, a number template, a weapon slot global.
    w["C:BUFFDUR.text"] = UK.type .. " - " .. UK.dur
    w["C:BUFFTT1.text"] = UK.type .. " - " .. UK.ttn:format(1)
    w["C:WORNMH.text"] = UK.worn .. " - " .. G.Text("gear.main_hand")
    w["C:SPELLCD.text"], w["T:cooldown.name"] = UK.cdCond, UK.cdType
    w["C:HEALTH.text"] = nil                                     -- the glued line: checked by its own step
    return w
end

local function Diff(want, now, skip)
    local bad = {}
    for k, v in pairs(want) do if now[k] ~= v and not (skip and skip[k]) then bad[#bad + 1] = k end end
    for k, v in pairs(now) do if want[k] == nil and not (skip and skip[k]) then bad[#bad + 1] = k end end
    table.sort(bad)
    return bad
end
local function Show(list) return table.concat(list, ",", 1, math.min(#list, 4)) end

-- The labels the stand-in's Options and menu drew: text, our Cyrillic font on it now, its own font, shown.
local function Fonts(fs, obj)
    local path = fs:GetFont()
    local ours = path and U.IsCyrFont(path) and true or false
    local o = type(obj) == "string" and _G[obj] or obj
    return { text = fs:GetText() or "", ours = ours, own = (not ours) and path == (o and o:GetFont()), shown = fs:IsVisible() }
end
function M.labels()
    local out = {}
    for i, o in ipairs(S.options) do
        out["opt" .. i .. ".label"] = Fonts(o.label, "GameFontNormal")
        out["opt" .. i .. ".big"] = Fonts(o.big, "GameFontHighlight")
        out["opt" .. i .. ".button"] = Fonts(o.button:GetFontString(), "GameFontNormal")
        out["opt" .. i .. ".header"] = Fonts(o.header, "GameFontNormal")
        out["opt" .. i .. ".pick"] = Fonts(o.pick, "GameFontHighlight")
        out["opt" .. i .. ".tab"] = Fonts(o.tab:GetFontString(), "GameFontNormal")
    end
    if S.IE.OkayButton then out.okay = Fonts(S.IE.OkayButton:GetFontString(), "GameFontNormal") end
    for i, b in ipairs(S.rows) do out["row" .. i] = Fonts(b.text, "GameFontHighlightSmallLeft") end
    return out
end
-- Faults of the drawn labels: never Cyrillic in a font without it; how = "off"/"held": English, off also its own font.
local function Faults(how)
    local bad = {}
    for k, f in pairs(M.labels()) do
        if f.shown then
            if Cyr(f.text) and not f.ours then bad[#bad + 1] = k .. ": Cyrillic in its own font"
            elseif how == "off" and (Cyr(f.text) or not f.own) then bad[#bad + 1] = k .. ": off, not English in its own font"
            elseif how == "held" and Cyr(f.text) then bad[#bad + 1] = k .. ": held, still Ukrainian" end
        end
    end
    table.sort(bad)
    return bad
end
M.Diff, M.Show, M.Faults, M.Res, M.Fonts, M.Cyr = Diff, Show, Faults, Res, Fonts, Cyr

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text, put
-- through a label the stand-in's Options drew (M.boxcase); the result is whole and in a Cyrillic font.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
function M.boxcase(text)
    local o = S.options[#S.options] or S.LoadOptions()
    o.label:SetText(text)
    local f, got = Fonts(o.label, "GameFontNormal"), o.label:GetText()
    o.label:SetText(TMW.L[S.KEYS.label])            -- its own text back, read from L as the addon does
    return got, f.ours
end
M.BOX_CASES = {}
-- The risks the scan found: a file read from the font object and set again with a size (fontcopy), a hand-set file
-- (setfont). Each goes through the stand-in's own matching call: the menu row (S.OpenMenu) or the Options label.
M.BOX_CASES[1] = { risk = "fontcopy", at = "Components/GroupModules/GroupModule_GroupPosition/module.lua:127", text = M.BOX_LONG } -- row per open: step 4
M.BOX_CASES[2] = { risk = "setfont", at = "Components/IconModules/IconModule_Texts/Texts.lua:898", text = M.BOX_LONG } -- user font, numbers: not ours
M.BOX_CASES[3] = { risk = "setfont", at = "TellMeWhen.xml:148", text = M.BOX_LONG } -- title in FRIZQT, Latin only

-- 1: the table, the copies, StaticFormats, the STAY words.
R[1] = function()
    local out, now, want = {}, S.Snap(), M.want()
    local bad = Diff(want, now, { ["C:HEALTH.text"] = true })
    Res(out, "ours in the table and in the copied fields (conditions, category, icon types, handler), the rest English",
        #bad == 0, Show(bad))
    local text = now["C:HEALTH.text"]
    Res(out, "a glued condition line with every part ours is whole Ukrainian (global word, joiner, our word)",
        Cyr(text) and not Latin(text) and text:find(UK.percent, 1, true) ~= nil, text)
    Res(out, "a glued line with one part unknown stays whole English", now["C:MANA.text"] == M.en["C:MANA.text"], now["C:MANA.text"])
    local blank = ns.Copies.Translate(M.en["L:" .. S.KEYS.type] .. "\13\10\13\10" .. M.en["L:" .. S.KEYS.typeDesc])
    Res(out, "a line glued with its blank line (CR LF twice) is whole ours, joined with a plain blank line (no CR)",
        blank == UK.type .. "\n\n" .. UK.typeDesc, blank)
    local stay = {}
    for _, k in ipairs(S.KEYS.stay) do if now["L:" .. k] ~= M.en["L:" .. k] then stay[#stay + 1] = k end end
    Res(out, "STAY keys stay English even with a row of ours", #stay == 0, Show(stay))
    Res(out, "StaticFormats: the line with the player's name is ours, the name kept",
        now["L:" .. S.KEYS.unitDesc] == UK.unitDesc:format(UnitName("player")), now["L:" .. S.KEYS.unitDesc])
    Res(out, "StaticFormats: a line with spell names nothing translates stays whole English",
        now["L:" .. S.KEYS.reactDesc] == M.en["L:" .. S.KEYS.reactDesc] and now["T:reactive.desc"] == M.en["T:reactive.desc"],
        now["L:" .. S.KEYS.reactDesc])
    local R, key = UADD.UALL, S.KEYS.reactDesc
    local route, AL = R.Spell, LibStub("AceLocale-3.0").apps["TellMeWhen"]
    R.Spell = function(name) if name == "Quixbolt" then return "Квіксболт" end return nil end
    ns.Static.Build()
    local got = rawget(AL, key)
    R.Spell = route
    ns.Static.Build()
    Res(out, "StaticFormats: a spell name the route knows (UADD.UALL.Spell) makes the line ours; English again without it",
        Cyr(got) and got:find("Квіксболт", 1, true) ~= nil and rawget(AL, key) == M.en["L:" .. key], got)
    Res(out, "the module never gave a Latin line a Cyrillic font (no box)", #Faults() == 0, Show(Faults()))
    return out
end

-- 2: Options built after the module: ours, in a Cyrillic font; a TellMeWhen_ButtonTemplate-like button; the tooltip texts.
R[2] = function()
    local out, o = {}, S.LoadOptions()
    M.wait(0.2)
    local t = M.labels()
    Res(out, "Options built after us reads ours (label, big label, button)",
        o.label:GetText() == UK.label and o.big:GetText() == UK.type and o.button:GetText() == UK.row,
        (o.label:GetText() or "") .. " | " .. (o.big:GetText() or "") .. " | " .. (o.button:GetText() or ""))
    Res(out, "each drawn in a font with Cyrillic (GameFontNormal, GameFontHighlight, the button's label)",
        t["opt1.label"].ours and t["opt1.big"].ours and t["opt1.button"].ours,
        tostring(t["opt1.label"].ours) .. tostring(t["opt1.big"].ours) .. tostring(t["opt1.button"].ours))
    Res(out, "the tooltip texts the editor kept are ours", o.frame.__title == UK.label and o.frame.__text == UK.tip, o.frame.__title)
    return out
end

-- 3: a list row whose font is set again at every open (its file read from the font object, then SetFont).
R[3] = function()
    local out = {}
    for round = 1, 3 do
        S.OpenMenu({ UK.type, UK.row, "Wibble plonk" })
        M.wait(0.1)
        local a, b, c = M.labels().row1, M.labels().row2, M.labels().row3
        Res(out, "menu open " .. round .. ": Ukrainian rows in a Cyrillic font, an English row not in a box",
            a.ours and b.ours and not Cyr(c.text) and #Faults() == 0, tostring(a.ours) .. tostring(b.ours) .. Show(Faults()))
    end
    S.Close()
    return out
end
