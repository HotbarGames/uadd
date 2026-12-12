-- Lua helpers and steps 1-5 for flow_alf.py, on the AtlasLoot Forever stand-in (tools/harness/alf) with the real
-- UADD_AtlasLoot. Steps 6-12 are in flow_alf_steps.lua (it reads the helpers through H.alf).
-- The module writes nothing into AtlasLoot's AL table: the core walker (U.Walk) finds each whole English text on the
-- addon's frames and shows ours, and gives the English back on off and on the hold key. So the flow reads what is DRAWN
-- (S.Snap: the window's list rows, labels, the BiS frame, tips) and that AL and the globals stay as the addon made them.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines and a TooltipDataProcessor). HARNESS.alf:
-- the stand-in's English is kept when it has loaded (M.en); made-up Ukrainian goes into the module's data by
-- "Code."..UADD.Hash(English) as the real data is keyed (ns.ALF, ns.SORT, ns.GAME); R[n]() runs step n and returns a
-- list of {name, ok, detail}. No English of AtlasLoot Forever here: the texts are read from the stand-in.
local H = HARNESS
local M, R = {}, {}
H.alf, M.R = M, R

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
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
    tip.AddDoubleLine = function(_, l, r)
        if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(l) _G[name .. "TextRight" .. n]:SetText(r) end
    end
    -- TooltipDataProcessor, as the client has it: post-calls run in the order they were added.
    local calls = {}
    Enum = rawget(_G, "Enum") or {}
    Enum.TooltipDataType = Enum.TooltipDataType or { Item = 0 }
    TooltipDataProcessor = { AddTooltipPostCall = function(kind, f) calls[#calls + 1] = { kind, f } end,
        Run = function(t, kind) for _, c in ipairs(calls) do pcall(c[2], t, { type = c[1] }) end end }
end
function M.tip() local out = {} for i = 1, 8 do out[i] = (_G["GameTooltipTextLeft" .. i]:GetText() or "") .. "|" .. (_G["GameTooltipTextRight" .. i]:GetText() or "") end return out end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.uadd(cmd) SlashCmdList.UADD("alf " .. cmd) M.wait(0.3) end

-- The made-up Ukrainian by role. UK: the stand-in's S.T roles (a role with no row stays English: fav, a STAY word); LITUK:
-- S.LIT roles (no AL key); GAMEUK / ZONEUK: what the route stubs know (boss2 and zone2 are unknown to every source).
local UK = { diff1 = "Звичайний гаджет", diff2 = "Хиткий гаджет", head = "Вузол гаджетів", click = "Плонкнути",
    slash = "Плонкнути дошку", tab = "Здобич гаджетів", rate = "Частота плонку:", module = "Модуль %s хиткий.",
    desc = "Хиткий слот", opt = "Налаштування плонку", optDesc = "Налаштовує плонкання.", dungeons = "Хиткі підземелля" }
local LITUK = { title = "Хитка дошка назавжди", show = "Показувати хиткі підказки", mine = "Лише мій гаджетний клас",
    hide = "Сховати\nгаджет", phase1 = "Хитка фаза 1", phase2 = "Хитка фаза 2", select = "Оберіть хиткість",
    tipHead = "Найкраще плонкання %s для", tipRank = "Хитка ранг:", tipPhase = "|cFF00FF00Хитка фаза 0|r", spec = "Плонкер" }
local GAMEUK = { boss1 = "Зорп Хиткий", ext = "Свято плонку" }
local ZONEUK = { zone1 = "Зала Хитання" }
M.UK, M.LITUK, M.GAMEUK, M.ZONEUK = UK, LITUK, GAMEUK, ZONEUK
M.HONOR_UK = "Хитка честь: %d"
local S, U, ns

local function Row(en) return "Code." .. UADD.Hash(en) end
M.Row = Row
-- The routes UALL Forever / ClassicUA give (stubs; lesson 20): a known name, nil for the unknown; `waiting`: "not now".
M.waiting = false
function M.routes(on)
    local Z, N = {}, {}
    for role, uk in pairs(ZONEUK) do Z[S.ZONES[role]] = uk end
    for role, uk in pairs(GAMEUK) do N[S.T[role]] = uk end
    local function Route(t) return function(en) if M.waiting then return nil, true end return on and t[en] or nil end end
    UADD.UALL.Npc, UADD.UALL.Zone, UADD.UALL.Text = Route(N), Route(Z), Route(N)
    UADD.UALL.IsAvailable = function() return true end
    if UADD.NameForget then UADD.NameForget() end
    if ns and ns.Words and ns.Words.Forget then ns.Words.Forget() end
    if ns and ns.Screen and ns.Screen.W then ns.Screen.W.Forget() end   -- the walker's per-label answers too (lesson 20)
end

local watch = CreateFrame("Frame")
watch:RegisterEvent("ADDON_LOADED")
watch:SetScript("OnEvent", function(_, _, name)
    if name == "AtlasLootClassic" then
        S, U = AtlasLootClassicStandIn, UADD
        M.en = S.Snap()                              -- its English, before the module is there
    elseif name == "UADD_AtlasLoot" then
        ns, U = H.ns.UADD_AtlasLoot, UADD
        if M.realData then return end                    -- the real data: no test rows
        ns.ALF, ns.SORT, ns.GAME = ns.ALF or {}, ns.SORT or {}, ns.GAME or {}
        for role, uk in pairs(UK) do ns.ALF[Row(S.T[role])] = uk end
        ns.SORT[Row(S.T.module)] = "f"
        for role, uk in pairs(LITUK) do ns.ALF[Row(S.LIT[role])] = uk end
        ns.SORT[Row(S.LIT.tipHead)] = "t"                -- its slot: the phase word, ours in its colour run
        ns.ALF[Row(S.LIT.honor .. "%d")], ns.SORT[Row(S.LIT.honor .. "%d")] = M.HONOR_UK, "v"
        for role in pairs(S.GAME) do ns.GAME[Row(S.T[role])] = role == "ext" and "text" or "npc" end
        for _, en in pairs(S.ZONES) do ns.GAME[Row(en)] = "zone" end
    end
end)

local function Cyr(s) return type(s) == "string" and s:find("[\208-\209]") ~= nil end
local function Latin(s) return type(s) == "string" and s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*|t", ""):find("%a") ~= nil end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Show(list) return table.concat(list, ",", 1, math.min(#list, 5)) end

-- What the stand-in must DRAW with the module on: the English with ours put over. known: the route knows the names.
function M.want(known)
    local w = {}
    for k, v in pairs(M.en) do w[k] = v end
    local e = M.en
    local d = { UK.dungeons, UK.diff1, known and GAMEUK.boss1 or S.T.boss1, S.T.boss2, known and ZONEUK.zone1 or S.ZONES.zone1,
        S.ZONES.zone2, known and GAMEUK.ext or S.T.ext }
    for i, v in ipairs(d) do w["G:list" .. i] = v end
    w["G:list8"], w["G:list9"], w["G:list10"] = UK.diff2, UK.desc, UK.slash
    w["W:title"], w["W:tab"], w["W:select"] = LITUK.title, UK.tab, LITUK.select
    return w
end
-- only the keys whose name starts with `only`; without a loaded data folder the list rows are empty
function M.wantData(known)
    local w = M.want(known)
    local out = {}
    for k, v in pairs(w) do if k:find("^G:list[1-8]$") then out[k] = v end end
    return out
end
local function Diff(want, now, only)
    local bad = {}
    for k, v in pairs(want) do if now[k] ~= v and (not only or k:find(only)) then bad[#bad + 1] = k .. "=" .. tostring(now[k]) .. "~" .. tostring(v) end end
    table.sort(bad)
    return bad
end
M.Diff, M.Show, M.Res, M.Cyr, M.Latin = Diff, Show, Res, Cyr, Latin

-- Fonts of the drawn labels: Cyrillic text only in a font with it; off and held: English, off in its own font.
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
function M.labels()
    local out = { title = S.title, tab = S.tab:GetFontString(), select = S.select, page = S.page, bar = S.bar }
    if S.optFrame then out.opta, out.optb = S.optFrame.a, S.optFrame.b end
    for i, fs in ipairs(S.list) do out["list" .. i] = fs end
    for i, o in ipairs(S.bis) do
        out["b" .. i .. "show"], out["b" .. i .. "mine"], out["b" .. i .. "honor"] = o.show, o.mine, o.honor
        out["b" .. i .. "hide"] = o.hide:GetFontString()
    end
    for i, b in ipairs(S.rows) do out["row" .. i] = b.text end
    return out
end
function M.Faults(how)
    local bad = {}
    for k, fs in pairs(M.labels()) do
        local text = fs:GetText() or ""
        if fs:IsVisible() then
            if Cyr(text) and not CyrFont(fs) then bad[#bad + 1] = k .. ": Cyrillic in its own font"
            elseif how == "off" and (Cyr(text) or CyrFont(fs)) then bad[#bad + 1] = k .. ": off, not English in its own font"
            elseif how == "held" and Cyr(text) then bad[#bad + 1] = k .. ": held, still Ukrainian" end
        end
    end
    table.sort(bad)
    return bad
end
M.CyrFont = CyrFont

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text, put through
-- each path the scan found: a BiS label set by path ("label"), a dropdown row ("row"), the window's bar ("bar"), the
-- player's edit box ("input": a hint only, its text is never changed).
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
-- The label and bar paths draw the box text as ours: a made-up English row (lesson 75) the addon sets, so the module's own
-- path (the walker's lookup, its font) draws it, as it would draw a real word with that mark.
local boxN = 0
function M.boxcase(path, text)
    if not S then return nil end
    local fs, back
    if path == "label" then
        fs = (S.bis[1] or S.OpenBis()).mine back = S.LIT.mine
    elseif path == "bar" then
        fs = S.bar back = ""
    else
        fs = S.title back = S.LIT.title
    end
    local en = text
    if path ~= "title" then
        boxN = boxN + 1
        en = "Wobble box gizmo " .. boxN
        ns.ALF[Row(en)] = text
    end
    fs:SetText(en)
    local got, ours = fs:GetText(), CyrFont(fs)
    fs:SetText(back)
    if path ~= "title" then
        ns.ALF[Row(en)] = nil
        -- not drawn as ours: the case did not run (a mark the file lacks may be swapped: U.Glue, U.CharFix, lessons 51, 76)
        if not Cyr(got) then got = nil end
    end
    return got, ours
end
M.BOX_CASES = {
    { risk = "setfont", at = "AtlasLoot_BiS_GUI.lua", path = "label", text = M.BOX_LONG },
    { risk = "long", at = "main window bar", path = "bar", text = M.BOX_LONG },
    { risk = "input", at = "main window title", path = "title", text = M.BOX_LONG },
}

-- A real text of the addon (read by Python at run time) with a row of ours: what the walker draws for it on the bar.
function M.realText(key, en)
    local want = ns.ALF[Row(en)]
    if type(want) ~= "string" or (ns.SORT[Row(en)] or "") ~= "" or ns.GAME[Row(en)] then return false, false end
    S.bar:SetText(en)
    local got = S.bar:GetText()
    S.bar:SetText("")
    return got, want
end

-- 1: on: the window's texts ours, in a Cyrillic font read back; what the module never writes stays: AL, a global, a STAY
-- word the player's data holds, the player's list and edit box, the Options (library frames) and the dropdown rows.
R[1] = function()
    M.uadd("off")                                    -- its English, drawn the way the addon draws it, without the module
    S.Build()
    S.Fresh("Data")
    S.Fresh("Options")
    S.OpenBis()
    S.OpenPhases()
    M.en = S.Snap()
    M.routes(true)
    M.uadd("on")
    M.wait(0.5)
    local out, now = {}, S.Snap()
    local win = Diff(M.want(true), now, "^[GW]")
    Res(out, "the window shows ours for what AtlasLoot copied at load (difficulty, item words, slash help, content type, boss and zone names by the route)",
        #win == 0, Show(win))
    Res(out, "each drawn in a Cyrillic font (title, tab, pick, list rows)",
        CyrFont(S.title) and CyrFont(S.tab:GetFontString()) and CyrFont(S.select) and CyrFont(S.list[1]) and CyrFont(S.list[9]) and #M.Faults() == 0,
        Show(M.Faults()))
    local same = Diff(M.en, now, "^A:")
    Res(out, "AtlasLoot.Locales and its key bindings are never written (no global writes)", #same == 0, Show(same))
    Res(out, "a STAY word (a default list name it saves), the player's list and edit box stay as they are",
        now["G:list11"] == S.db.fav and now["G:list12"] == S.db.lists[1] and now["W:input"] == M.en["W:input"]
        and now["K:fav"] == S.db.fav, tostring(now["G:list11"]) .. " " .. tostring(now["G:list12"]))
    local o = Diff(M.en, now, "^O:")
    Res(out, "the Options window (library frames, no name) and the dropdown rows stay English, in their own font, no box",
        #o == 0 and not CyrFont(S.rows[1].text) and #M.Faults() == 0, Show(o))
    Res(out, "a text the module has no row for is left alone (English in its own font)",
        S.Bar("Wibble plonk") == "Wibble plonk" and not CyrFont(S.bar), tostring(S.bar:GetText()))
    S.Bar("")
    return out
end

-- 2: a folder loaded after the module is on: the copies it makes are drawn ours; game names by the routes (known: ours, unknown
-- English); the glued page title is whole Ukrainian or whole English.
R[2] = function()
    local out = {}
    S.Forget()
    S.Load("Data")
    M.wait(0.3)
    local bad = Diff(M.wantData(true), S.Snap(), "^G:")
    Res(out, "the Data folder loaded after on: content type and difficulty ours; a boss, a zone and an event the route knows ours, the unknown English",
        #bad == 0, Show(bad))
    local line, one = S.SetPage(1, 1, 5), S.SetPage(2, 2, 5)
    M.wait(0.2)
    line, one = S.page:GetText(), line and one
    S.SetPage(1, 1, 5) M.wait(0.2) line = S.page:GetText()
    Res(out, "a page title glued from a known name and ours is whole Ukrainian", Cyr(line) and not Latin(line), line)
    S.SetPage(2, 2, 5) M.wait(0.2) one = S.page:GetText()
    Res(out, "a page title with an unknown name is whole English or whole Ukrainian, never half", not (Cyr(one) and Latin(one)), one)
    if not Cyr(one) then M.en["W:page"] = one end        -- the page stays open: its English is the later steps' base
    return out
end

-- Steps 3-5: flow_alf_off.lua; 6-12: flow_alf_steps.lua.
