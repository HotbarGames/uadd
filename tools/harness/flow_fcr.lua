-- Lua helpers and steps for flow_fcr.py, on the FitCraft stand-in (tools/harness/fcr) with the real UADD_FitCraft.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines, a StaticPopup1 and chat senders that
-- record); the steps look the module up when they run. HARNESS.fcr: inject() puts made-up Ukrainian for the stand-in's
-- made-up English into ns.FCR (and ns.SORT) by "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and
-- returns a list of {name, ok, detail}. No English of FitCraft here: the stand-in's texts are read from FitCraftStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.fcr, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works; AddDoubleLine fills left and right.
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
end
local function Tip1() return GameTooltipTextLeft1:GetText() end
local function Tip2() return GameTooltipTextLeft2:GetText() end

-- StaticPopup1 as the game has it: a text and two buttons, filled from StaticPopupDialogs, the text formatted with the
-- arguments (lesson 38: its own frames).
local pop = StaticPopup1
if not rawget(pop, "button1") then
    pop.text = pop:CreateFontString("StaticPopup1Text", "ARTWORK", "GameFontHighlight")
    for i = 1, 2 do
        local b = CreateFrame("Button", "StaticPopup1Button" .. i, pop)
        b:GetFontString():SetFontObject(GameFontNormal)
        pop["button" .. i] = b
    end
end
function StaticPopup_Show(which, a1, a2)
    local info = StaticPopupDialogs[which]
    if not info then return end
    pop.which = which
    pop.text:SetText(string.format(info.text, a1 or "", a2 or ""))
    pop.button1:SetText(info.button1)
    pop.button2:SetText(info.button2)
    pop:Show()
    return pop
end
function StaticPopup_Hide(which) if pop.which == which then pop:Hide() end end

-- Chat to other players: both senders the addon may call record what goes out (the module must never change it).
M.sent = {}
local function Send(text, where) M.sent[#M.sent + 1] = { text, where } end
SendChatMessage = Send
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = Send

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat FitCraftStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- the made-up Ukrainian, by role; the count texts are templates (a plural mark {one|few|many} after the number)
local UK = {
    title = "Хитка дошка гаджетів", tab = "Плонк", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    skip = "Пропустити", snooze = "Відкласти", inform = "Сповістити", cancel = "Скасувати", add = "+ Додати гаджет",
    chip = "Відкладені гаджети", donow = "Зробити", test = "Проба", goalTab = "Ціль", goalCheck = "Плонк щотижня",
    queue = "Ще %d у черзі", reps = "%d {плонк|плонки|плонків}", repsOne = "%d плонк",
    timed = "Вигин %d {секунду|секунди|секунд}", zone = "Плонк у: %s", custom = "Час гаджета: %s",
    delete = "Прибрати гаджет %s назавжди?", offer = "%s надсилає вам гаджет %s.", yes = "Дивитися", no = "Ні, дякую",
    day = "Сьогоднішня ціль плонку", partyMsg = "Я щойно плонкнув 20 гаджетів для забави!",
    welcome = "Вітаємо, друже гаджетів",
    callout = "Клацніть на хиткий гаджет, щоб плонкнути його. Потім плонкніть ще раз, друже, і плонкайте далі.",
}
local SORTS = { zone = "n", custom = "f", delete = "f", offer = "ff", queue = "v", reps = "v", repsOne = "v", timed = "v" }
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("fcr " .. cmd) M.wait(0.3) end
local ROLES = { "title", "button", "queue" }
local function Texts() return { S.popup.title:GetText(), S.popup.done:GetText(), S.popup.queue:GetText() } end
local function Want(src)
    return { src.title, src.button, string.format(src.queue, 2) }
end
local function Is(list, want)
    for i = 1, #ROLES do if list[i] ~= want[i] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end
local function Fmt(t, ...) return string.format(t, ...) end
-- the plural of a count by hand: 1 (and 21, 101), 2-4 (not 12-14), the rest
local function Plural(n, one, few, many)
    local t, h = n % 10, n % 100
    if t == 1 and h ~= 11 then return one end
    if t >= 2 and t <= 4 and (h < 12 or h > 14) then return few end
    return many
end

local LINKS = { "skip", "snooze", "inform", "cancel", "add" }
local function LinkWords(src)
    local o = {}
    for i, k in ipairs(LINKS) do o[i] = src[k] end
    return o
end
local function LinkTexts()
    local o = {}
    for i, k in ipairs(LINKS) do o[i] = S.popup.link[k]:GetText() end
    return o
end

-- the data: our made-up Ukrainian by hash (the real data is keyed so); texts with a %s slot also get their sorts
function M.inject()
    S, U, ns = FitCraftStandIn, UADD, H.ns.UADD_FitCraft
    T, PRE = S.T, S.PREFIX
    for k, uk in pairs(UK) do
        if k ~= "title" or true then ns.FCR[Key(T[k])] = uk end
        if SORTS[k] then ns.SORT[Key(T[k])] = SORTS[k] end
    end
    -- party chat lines: our words exist, and still never go out (lead: chat to other players stays English)
    ns.FCR[Key(T.partyMsg)] = UK.partyMsg
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() S.Late() S.OpenTab(2) return S.bar.text end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the popup title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.FCR[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.popup.title:SetText(en)
    return S.popup.title:GetText(), want
end
-- A reminder title built as the addon builds it (Python joins real parts): what the popup's title shows.
function M.title(en)
    if not S then M.inject() end
    S.popup.title:SetText(en)
    return S.popup.title:GetText()
end
-- A real tooltip line filled as the addon fills it (Python fills a real template): the gate's answer, then ours.
-- M.sorts: a real template's slot letters in our data (nil: not ours or no slot).
function M.gate(en)
    if not S then M.inject() end
    return ns.Words.Maybe(en) == true, ns.Words.Translate(en)
end
function M.sorts(template)
    if not S then M.inject() end
    local s = ns.SORT[Key(template)]
    return type(s) == "string" and s or nil
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text. Every risk
-- goes through the prompt's title (the module's main text path, step 14 of the same walk); the line must be whole and in a
-- Cyrillic font after the core's char fix (lesson 76). The edit boxes' own text is never ours: the walker skips them.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
function M.boxcase(text)
    if not S then M.inject() end
    S.popup.title:SetText(text)
    -- the want is the core's result: U.Glue swaps a joiner our file lacks (" · " -> ", ", lesson 51), then the char fix
    local want = UADD.CharFix.Fix(UADD.Glue.Swap(text), (S.popup.title:GetFont()))
    return (S.popup.title:GetText()), CyrFont(S.popup.title), want
end
M.BOX_CASES = {}
local function Case(risk, at) M.BOX_CASES[#M.BOX_CASES + 1] = { risk = risk, at = at, text = M.BOX_LONG } end
for _, at in ipairs({ "Sharing.lua:73", "Sharing.lua:74" }) do Case("cut", at) end
for _, at in ipairs({ "Goal.lua:740", "Goal.lua:790", "Goal.lua:904", "Options.lua:193", "Options.lua:883" }) do Case("input", at) end
for _, at in ipairs({ "Goal.lua:654", "Goal.lua:718", "Goal.lua:830", "Goal.lua:894", "Options.lua:1152" }) do Case("long", at) end
for _, at in ipairs({ "Goal.lua:789", "Options.lua:401", "Options.lua:411", "Options.lua:1314" }) do Case("setfont", at) end

-- 1: the walk: the prompt's title, button, queue text, the plural row, the link row, in a Cyrillic font
R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: the prompt's title, button and queue text are ours", Is(t, Want(UK)), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.popup.title) and CyrFont(S.popup.done) and CyrFont(S.popup.queue), "")
    local row = S.popup.rows[1].text
    Res(out, "a count row is ours (25: many form), in a Cyrillic font",
        row:GetText() == Fmt(UK.reps, 25):gsub("{.-}", "плонків") and CyrFont(row), row:GetText())
    Res(out, "the link row: each button ours in a Cyrillic font",
        Show(LinkTexts()) == Show(LinkWords(UK)) and CyrFont(S.popup.link.skip:GetFontString()) and CyrFont(S.popup.link.add:GetFontString()),
        Show(LinkTexts()))
    local sep = S.popup.sep[1]:GetText()
    Res(out, "the \"·\" separators stay a mark (lessons 51, 76), none dropped", sep ~= nil and sep ~= "" and #S.popup.sep == 4, tostring(sep))
    Res(out, "the addon's private tables are not touched (no global of its own)", rawget(_G, "EXERCISES") == nil and rawget(_G, "TaskText") == nil, "")
    return out
end

-- 2: the hold key
R[2] = function()
    M.key(true)
    local held, links = Texts(), LinkTexts()
    local row = S.popup.rows[1].text:GetText()
    M.key(false)
    local out = {}
    Res(out, "hold key: English while held", Is(held, Want(T)), Show(held))
    Res(out, "hold key: the link row and a count row English too", Show(links) == Show(LinkWords(T)) and row == Fmt(T.reps, 25),
        Show(links) .. " | " .. row)
    Res(out, "hold key: ours again on release", Is(Texts(), Want(UK)), Show(Texts()))
    return out
end

-- 3: off and on
R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.popup.title)
    local linkFont = CyrFont(S.popup.link.skip:GetFontString())
    S.Redraw() M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    Uadd("on")
    Res(out, "off: English back", Is(off, Want(T)), Show(off))
    Res(out, "off: the addon's font back (title and a link button)", not font and not linkFont, "")
    Res(out, "off: a redraw and a print stay English", Is(again, Want(T)) and line == PRE .. T.say, Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), Want(UK)), Show(Texts()))
    return out
end

-- What steps 4-15 (flow_fcr_steps.lua, flow_fcr_more.lua) read through H.fcr; S, U, ns, T and PRE are set by inject().
M.UK, M.Res, M.CyrFont, M.Uadd, M.Texts, M.Want, M.Is, M.Show, M.Fmt, M.Plural = UK, Res, CyrFont, Uadd, Texts, Want, Is, Show, Fmt, Plural
M.LINKS, M.Tip1, M.Tip2, M.pop = LINKS, Tip1, Tip2, pop
-- Steps 4-9: flow_fcr_steps.lua; steps 10-15: flow_fcr_more.lua.
