-- Lua helpers and steps 1-4 for flow_syn.py, on the Syndicator stand-in (tools/harness/syn) with the real UADD_Syndicator.
-- Steps 5-12 (and the Baganator step 13) are in flow_syn_steps.lua; it reads the helpers through H.syn.h.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines, a TooltipDataProcessor, the game's menu
-- with the compositor and a Settings page that shows); the steps look the module up when they run. HARNESS.syn: inject()
-- puts made-up Ukrainian for the stand-in's made-up English into ns.SYN by "Code."..UADD.Hash(en), as the real data is
-- keyed (a template with %s gets sort "v"); R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Syndicator here: the stand-in's texts are read from SyndicatorStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.syn, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works; TooltipDataProcessor: post-calls run in
-- the order they were added (Syndicator's first, then ours); table.freeze as the game has it.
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
    tip.SetText = function(self, t) Clear(self) n = 1 _G[name .. "TextLeft1"]:SetText(t) end
    local calls = {}
    Enum = rawget(_G, "Enum") or {}
    Enum.TooltipDataType = Enum.TooltipDataType or { Item = 0 }
    TooltipDataProcessor = { AddTooltipPostCall = function(kind, f) calls[#calls + 1] = { kind, f } end,
        Run = function(t, kind) for _, c in ipairs(calls) do pcall(c[2], t, { type = c[1] }) end end }
    table.freeze = rawget(table, "freeze") or function(t)
        local data = {}
        for k, v in pairs(t) do data[k] = v end
        return setmetatable({}, { __index = data, __metatable = "frozen",
            __newindex = function() error("attempt to modify a frozen table", 2) end })
    end
end
local function Tip() local out = {} for i = 1, 8 do out[i] = (_G["GameTooltipTextLeft" .. i]:GetText() or "") .. "|" .. (_G["GameTooltipTextRight" .. i]:GetText() or "") end return out end
M.tip = Tip

-- The game's Menu: PopulateDescription (every menu's generator runs through it: lesson 72) and, as Blizzard_Menu has it,
-- EnumerateElementDescriptions on the root and on each description a CreateButton/CreateTitle returns (as flow_rts_menu.lua).
local C = H.compositor
if Menu then
    Menu.ModifyMenu = Menu.ModifyMenu or function() end
    function Menu.PopulateDescription(generator, owner, root, ...) generator(owner, root, ...) end
    local open = MenuUtil.CreateContextMenu
    local function Patch(d)
        d.EnumerateElementDescriptions = function(self) return ipairs(self.items) end
        for _, k in ipairs({ "CreateButton", "CreateTitle", "CreateCheckbox", "CreateRadio" }) do
            local make = d[k]
            d[k] = function(self, ...) local sub = make(self, ...) if type(sub) == "table" then Patch(sub) end return sub end
        end
        return d
    end
    function MenuUtil.CreateContextMenu(owner, generator)
        return open(owner, function(o, root) Patch(root) generator(o, root) end)
    end
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat SyndicatorStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- The made-up Ukrainian by role; K: the locale key each role has in the stand-in's frozen table.
local UK = { inv = "Гаджетний запас", total = "Гаджетів разом: %s", bags = "Гаджетні сумки: %s", bank = "Гаджетний банк: %s",
    mail = "Гаджетна пошта: %s", equipped = "Гаджетів одягнено: %s", auctions = "Гаджетні аукціони: %s",
    guild = "Гаджетна гільдія: %s", allChars = "Усі плонкери:", ver = "Гаджетна версія: %s",
    tipHead = "Налаштування гаджетних підказок", showInv = "Показувати гаджетний запас", shift = "Тримайте Shift, щоб плонкнути",
    shown = "Плонкерів показано: %s", chars = "Плонкери", hideInv = "Сховати цього плонкера в гаджетних підказках",
    delete = "Видалити цього плонкера", searched = "Шукали в усіх гаджетах:", noRes = "Гаджетів не знайдено",
    bagsLower = "гаджетні сумки", mailLower = "гаджетна пошта", guildLower = "гаджетна гільдія", insert = "Вставити",
    custom = "Власний гаджет", any = "Гаджет будь-який", all = "Гаджет усі", gQuality = "Гаджетна якість",
    gSlot = "Гаджетний слот", say = "Плонкера прибрано" }
local K = { inv = "INVENTORY", total = "TOTAL_X", bags = "BAGS_X", bank = "BANK_X", mail = "MAIL_X", equipped = "EQUIPPED_X",
    auctions = "AUCTIONS_X", guild = "GUILD_X", allChars = "ALL_CHARACTERS_COLON" }
M.UK, M.K = UK, K
local S, U, ns, T, PRE, UKL

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("syn " .. cmd) M.wait(0.3) end
local function Show(list) return table.concat(list, " | ") end

-- the options page's texts, in order; the English and the Ukrainian wanted
local function Texts()
    local f = S.canvas
    return { f.ver:GetText(), f.section:GetText(), f.check1:GetText(), f.check2:GetText(), f.value:GetText(), f.list:GetText() }
end
local function Want(W)
    return { string.format(W.ver, "295"), W.tipHead, W.showInv, W.shift, string.format(W.shown, 7), W.chars }
end
local function Is(list, want)
    for i = 1, #want do if list[i] ~= want[i] then return false end end
    return true
end
local function EN() return Want(T) end
local function UKW() return Want(UK) end

-- what a fill makes with these words: a recorder in place of the tooltip, "left|right" a line (the item's name first)
local function Record(W)
    local rec, out = {}, { "Quixsword|", L = { "Quixsword" }, R = { "" } }
    function rec.AddLine(_, t) out[#out + 1] = (t or "") .. "|" out.L[#out] = t or "" out.R[#out] = "" end
    function rec.AddDoubleLine(_, l, r) out[#out + 1] = (l or "") .. "|" .. (r or "") out.L[#out] = l or "" out.R[#out] = r or "" end
    S.Fill(rec, W)
    return out
end
local function TipIs(want)
    local got, bad = Tip(), {}
    for i = 1, math.max(#want, 8) do
        if (got[i] or "|") ~= (want[i] or "|") then bad[#bad + 1] = i .. ": " .. tostring(got[i]) .. " ~ " .. tostring(want[i]) end
    end
    return #bad == 0, bad[1] or ""
end

-- For flow_syn_steps.lua: the helpers, and the stand-in's names once inject() has set them.
M.h = { Tip = Tip, CyrFont = CyrFont, Cyr = Cyr, Res = Res, Key = Key, Uadd = Uadd, Show = Show, Texts = Texts, Is = Is,
    EN = EN, UKW = UKW, Record = Record, TipIs = TipIs, C = C,
    ctx = function() return S, U, ns, T, PRE, UKL end }

function M.inject()
    S, U, ns = SyndicatorStandIn, UADD, H.ns.UADD_Syndicator
    T, PRE = S.T, S.PREFIX
    UKL = {}
    for role, uk in pairs(UK) do
        local k = Key(T[role])
        ns.SYN[k] = uk
        if T[role]:find("%s", 1, true) then ns.SORT[k] = "v" end
        if K[role] then UKL[K[role]] = uk end
    end
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    pcall(function() SettingsPanel:Show() SettingsPanel:SelectCategory(Syndicator.OptionsCategory) end)
    S.Options():Show()
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end
-- The harness's own check (no module needed): a tooltip filled straight with the made-up Ukrainian equals what the steps want.
function M.selftest()
    M.inject()
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine("Quixsword")
    S.Fill(GameTooltip, UKL)
    local ok, why = TipIs(Record(UKL))
    GameTooltip:Hide()
    return ok, why
end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the options page
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.SYN[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.canvas.section:SetText(en)
    return S.canvas.section:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
-- Put each through the module's main text path (M.boxcase) and check it is whole and in a Cyrillic font.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
function M.boxcase(text)
    if not S then M.inject() end
    S.canvas.section:SetText(text)
    return S.canvas.section:GetText(), CyrFont(S.canvas.section)
end
-- Every place its files cut a text, put a text in a box or set a font by hand (the scaffold's seeds): the same long text
-- through the real options page, which stands for each of them (the walker's one text path).
for _, r in ipairs({ { "cut", "Search/CheckItem.lua:2124" }, { "cut", "Search/CheckItem.lua:2134" }, { "cut", "Search/UI/Builder.lua:108" },
    { "cut", "Search/UI/Builder.lua:109" }, { "input", "Search/UI/Builder.lua:384" }, { "input", "Search/UI/Builder.lua:912" },
    { "setfont", "Search/UI/Builder.lua:385" }, { "setfont", "Search/UI/Builder.lua:913" } }) do
    M.BOX_CASES[#M.BOX_CASES + 1] = { risk = r[1], at = r[2], text = M.BOX_LONG }
end

-- 1: the walk (options page) and the tooltip lines are ours, names as they were
R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the options page: version, header, checkboxes, value line, list header are ours", Is(t, UKW()), Show(t))
    local f = S.canvas
    Res(out, "the options page: each in a Cyrillic font", CyrFont(f.ver) and CyrFont(f.section) and CyrFont(f.check1)
        and CyrFont(f.check2) and CyrFont(f.value) and CyrFont(f.list), "")
    Res(out, "the options page: the brand, a price source and a character name stay as they are",
        f.head:GetText() == S.STAY.brand and f.price:GetText() == S.STAY.price and f.row:GetText() == S.STAY.name,
        f.head:GetText() .. " | " .. f.price:GetText() .. " | " .. f.row:GetText())
    S.ItemTip()
    local ok, why = TipIs(Record(UKL))
    Res(out, "tooltip: total, character and guild lines are ours; names and the item's name as they were", ok, why)
    local fonts = true
    for i = 2, 6 do
        local r, l = _G["GameTooltipTextRight" .. i], _G["GameTooltipTextLeft" .. i]
        if Cyr(r:GetText()) and not CyrFont(r) then fonts = false end
        if Cyr(l:GetText()) and not CyrFont(l) then fonts = false end
    end
    Res(out, "tooltip: each Cyrillic line in a Cyrillic font", fonts, "")
    GameTooltip:Hide()
    return out
end

-- 2: the hold key
R[2] = function()
    local out = {}
    M.key(true)
    local held = Texts()
    S.ItemTip()
    local okH, whyH = TipIs(Record(S.L))
    M.key(false)
    S.ItemTip()
    local okR, whyR = TipIs(Record(UKL))
    Res(out, "hold key: the options page is English while held", Is(held, EN()), Show(held))
    Res(out, "hold key: the tooltip lines are English while held", okH, whyH)
    Res(out, "hold key: ours again on release (page and tooltip)", Is(Texts(), UKW()) and okR, Show(Texts()) .. " | " .. whyR)
    GameTooltip:Hide()
    return out
end

-- 3: off gives English, the font and a refill back; on again
R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.canvas.section)
    S.Redraw() M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    S.ItemTip()
    local okT, whyT = TipIs(Record(S.L))
    Uadd("on")
    S.ItemTip()
    local okU, whyU = TipIs(Record(UKL))
    Res(out, "off: English back on the options page", Is(off, EN()), Show(off))
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw, a print and a tooltip fill stay English", Is(again, EN()) and line == PRE .. T.say and okT,
        Show(again) .. " | " .. tostring(line) .. " | " .. whyT)
    Res(out, "on: ours again (page and tooltip)", Is(Texts(), UKW()) and okU, Show(Texts()) .. " | " .. whyU)
    GameTooltip:Hide()
    return out
end

-- 4: the builder window, made later under Baganator's dialog name, is ours (its literal and the player's typing stay)
R[4] = function()
    local out = {}
    S.Late()
    M.wait(0.2)
    local b = S.builder
    Res(out, "a window made later: the operator words are ours", b.any:GetText() == UK.any and b.all:GetText() == UK.all,
        b.any:GetText() .. " | " .. b.all:GetText())
    Res(out, "a window made later: in a Cyrillic font", CyrFont(b.any) and CyrFont(b.all), "")
    Res(out, "a window made later: its code literal and the typed text stay",
        b.ilvl:GetText() == S.STAY.ilvl and b.edit:GetText() == "quix sword", b.ilvl:GetText() .. " | " .. tostring(b.edit:GetText()))
    return out
end
