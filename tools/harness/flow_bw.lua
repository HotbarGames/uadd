-- Helpers and steps 1-4 for flow_bw.py, on the BigWigs stand-in (tools/harness/bw) with the real UADD_BigWigs; steps 5-13 are in
-- flow_bw2..4.lua. HARNESS.bw: data() puts made-up Ukrainian for the stand-in's made-up English into ns.BW by
-- "Code."..UADD.Hash(en) (templates: a sort per slot in ns.SORT); R[n]() runs step n: a list of {name, ok, detail}.
-- No English of BigWigs here (read from BigWigsStandIn.T). A text DRAWN is read raw (rawget(fs, "__text")): the module serves
-- English through GetText on purpose (send safety), so GetText is the addon's view, the raw field the client's.
local H = HARNESS
local M, R = {}, {}
H.bw, M.R = M, R

-- In the game every FontString shares one method table (getmetatable(fs).__index); Swap.lua reads each one's own
-- GetText from it. The harness looks methods up through a function, so Swap.lua is shown the table that function reads.
do
    local realMeta, SHARED = getmetatable, { __index = H.Widget }
    getmetatable = function(x)
        if type(x) == "table" and rawget(x, "__type") ~= nil and rawget(x, 0) == x then
            for lvl = 2, 3 do
                local info = debug.getinfo(lvl, "S")
                local src = info and info.source or ""
                if src:find("AddOns/UADD_BigWigs/Swap.lua", 1, true) or src:find("AddOns/UADD/Widgets.lua", 1, true) then
                    return SHARED
                end
            end
        end
        return realMeta(x)
    end
end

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
local function Tip(i) return _G["GameTooltipTextLeft" .. i]:GetText() end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
local function Trim(s) return type(s) == "string" and (s:gsub("%s+$", "")) or s end
function M.say(msg) local n = #H.chat BigWigsStandIn.core:Print(msg) return Trim(H.chat[n + 1]) end      -- core:Print
function M.sys(msg) local n = #H.chat BigWigsStandIn.sysprint(msg) return Trim(H.chat[n + 1]) end        -- the Loader's
function M.print(line) local n = #H.chat print(line) return Trim(H.chat[n + 1]) end
function M.instance(inside)                                   -- in a raid or not: the core's print hook is off inside
    IsInInstance = function() return inside and true or false, inside and "raid" or "none" end
    H.fire("PLAYER_ENTERING_WORLD", false, false)
    H.fire("ZONE_CHANGED_NEW_AREA")
    M.wait(0.2)
end

-- The made-up Ukrainian by role; SORT: the sort of each slot (n game name, v value, f free name).
local UK = {
    msg = "Плонк скоро: %s", plain = "Хлюп вібла", emph = "Ухились від вібла", bar = "Плонк: %s", pullBar = "Плонк пулу",
    pullIn = "Плонк за %d с", pullStopped = "Плонк зупинив %s", breakBar = "Час вібла", breakIn = "Вібл закінчиться за %d хв!",
    breakOver = "Вібл скінчився", info = "Хитке інфо", infoKey = "Кількість гаджетів", popup = "Немає вібла: %s",
    ok = "Гаразд плонк", tipTitle = "Активні плонкери", tipHint = "Клацніть, щоб плонкнути гаджет", say = "Гаджет плонкнуто",
    winTitle = "Хитка дошка плонку", status = "Статус плонку готовий", tab1 = "Опції плонку", tab2 = "Інструменти плонку",
    tab3 = "Рейдові вібли", tab4 = "Підземні вібли", opt1 = "Плонкати вібли", opt1d = "Змушує вібли плонкати.",
    opt2 = "Гучність хитання", opt2d = "Наскільки хитається гаджет.", bossHead = "Вібли: %s", rolePre = "Плонкер - %s",
    spellDesc = "Плонкає найближчий гаджет на деякий час.", button = "Плонкнути все", shareTitle = "Обмін плонком",
    shareHint = "Вставте рядок плонку сюди", exportBtn = "Експорт плонку",
    tab5 = "Дерево плонку", treeGen = "Загальний плонк", treeOpt = "Глибокий перемикач плонку", treePage = "Сторінка вібла",
    subTab1 = "Вкладка плонку", subTab2 = "Вкладка хитання", deepOpt = "Найглибший перемикач плонку",
    deepBtn = "Глибока кнопка плонку", deepDesc = "Плонкає глибоко на сторінці.",
}
local SORT = { msg = "n", bar = "n", pullIn = "v", pullStopped = "f", breakIn = "v", popup = "f", bossHead = "n", rolePre = "n" }
local SPUK = { Quixbolt = "Квіксболт", Wobblefire = "Хитковогонь" }
local BOSSUK = { Quixrag = "Квіксраг" }
local S, U, ns, T
local snap = {}

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("bw " .. cmd) M.wait(0.3) end
local function Show(list) local t = {} for i = 1, #list do t[i] = tostring(list[i]) end return table.concat(t, " | ") end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function Seen(fs) return rawget(fs, "__text") end              -- what the client draws
local function En(role, spell) return S.Fill(T[role], spell or "Quixbolt") end
local function Ua(role, spell) return UK[role]:format(SPUK[spell or "Quixbolt"]) end
local EMPH_UK = "УХИЛИСЬ ВІД ВІБЛА"                                   -- ours in capitals (BigWigs put the English in them)

-- The data and the routes, as the game has them at login (before BigWigs_Core and _Plugins load: the plugin texts made
-- then are first asked with our data in place). The first call, before the stand-in's late folders load, is in boot.
function M.data()
    S, U, ns = BigWigsStandIn, UADD, H.ns.UADD_BigWigs
    T = S.T
    M.S, M.T, M.UK, M.ns = S, T, UK, ns
    if not snap.T then snap.T = {} for k, v in pairs(T) do snap.T[k] = v end snap.n = rawget(_G, "BigWigs") and Count(BigWigs) or 0 end
    for k, uk in pairs(UK) do
        if T[k] then
            ns.BW[Key(T[k])] = uk
            if SORT[k] then ns.SORT[Key(T[k])] = SORT[k] end
        end
    end
    local R_ = U.UALL                                    -- the routes (lesson 20): made-up game names
    R_.Spell = function(en) return SPUK[en] end
    R_.Npc = function(en) return BOSSUK[en] end
end

-- Right after BigWigs_Plugins loaded, before any frame ran: a message is drawn (the plugin frames are hooked at once).
function M.early()
    S.Message(T.plain)
    M.earlySeen = Seen(S.Messages.last)
end

function M.inject()
    M.data()
    M.sentLog = {}
    if not S.realSend then S.realSend = SendChatMessage end
    SendChatMessage = function(m, ch) M.sentLog[#M.sentLog + 1] = m .. "|" .. tostring(ch) end
    ns.Words.Forget()
    ns.Screen.W.Forget()
    M.build()
    M.wait(0.1)
end
function M.late() return S.Late and S.Late() or S.popup end

-- Everything the stand-in can show, made (or set again).
function M.build()
    S.Message(En("msg", "Quixbolt"))
    S.Message(T.emph, true)
    if not M.bar or not M.bar.frame:IsShown() then M.bar = S.Bars:Start(En("bar", "Quixbolt")) else M.bar:SetLabel(En("bar", "Quixbolt")) end
    S.InfoShow("5")
    S.Popup(En("popup", S.NAME))
    S.popup.btn:SetText(T.ok)
    S.LdbTip()
end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the info box title
    if not S then M.inject() end
    if en == nil then S.InfoShow("5") return false, false end
    local want = ns.BW[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.info.title:SetText(en)
    return Seen(S.info.title), want
end

function M.boxcase(text)
    if not S then M.inject() end
    S.info.title:SetText(text)
    return Seen(S.info.title), CyrFont(S.info.title)
end

-- Every font string the stand-in made: Cyrillic text in a font that has it; no line half Ukrainian, half English.
local function Drawn()
    local bad = {}
    for fs in pairs(S.Orig) do
        local t = Seen(fs)
        if type(t) == "string" and Cyr(t) then
            if t:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|T.-|t", ""):find("[A-Za-z]") then bad[#bad + 1] = "mixed: " .. t end
            if not CyrFont(fs) then bad[#bad + 1] = "font: " .. t end
        end
    end
    return bad
end
local function Backs()                                  -- a font string whose face is not the addon's own again
    local bad = {}
    for fs, p in pairs(S.Orig) do if fs:GetFont() ~= p then bad[#bad + 1] = tostring(Seen(fs)) end end
    return bad
end

local function Board()
    local m = S.Messages
    return { Seen(m.last), Seen(m.emph), Seen(M.bar.candyBarLabel), Seen(S.info.title),
        Seen(S.info.key), Seen(S.popup.msg), Seen(S.popup.btn), Tip(2), Tip(3) }
end
local function BoardWant(lang)
    local uk = lang == "uk"
    return { uk and Ua("msg") or En("msg"), uk and EMPH_UK or T.emph:upper(), uk and Ua("bar") or En("bar"),
        uk and UK.info or T.info, uk and UK.infoKey or T.infoKey, En("popup", S.NAME),
        T.ok, uk and UK.tipTitle or T.tipTitle, uk and UK.tipHint or T.tipHint }
end
local NAMES = { "message slot", "emphasized message", "bar label", "info box title", "info box key", "popup message",
    "popup button", "tooltip line 2", "tooltip line 3" }
local function Same(a, b)
    for i = 1, #b do if a[i] ~= b[i] then return false, NAMES[i] end end
    return true
end
M.h = { CyrFont = CyrFont, Res = Res, Show = Show, Uadd = Uadd, Cyr = Cyr, Drawn = Drawn, Backs = Backs, Key = Key, UK = UK,
    Same = Same, Board = Board, BoardWant = BoardWant, En = En, Ua = Ua, SPUK = SPUK, BOSSUK = BOSSUK, Seen = Seen, Tip = Tip,
    SORT = SORT, Count = Count, EMPH_UK = EMPH_UK }

R[1] = function()
    M.inject()
    local b, out = Board(), {}
    local ok, bad = Same(b, BoardWant("uk"))
    Res(out, "the walk: message, emphasized message (in capitals), bar label, info box, tooltip lines are ours; the Loader's popup stays English (its update news, lesson 43)",
        ok, ok and "" or ("differs at " .. tostring(bad) .. ": " .. Show(b)))
    Res(out, "the plugin frames made while BigWigs_Plugins loaded are hooked at once: the first message is ours", M.earlySeen == UK.plain,
        tostring(M.earlySeen))
    local m = S.Messages
    Res(out, "each in a Cyrillic font", CyrFont(m.last) and CyrFont(m.emph) and CyrFont(M.bar.candyBarLabel)
        and CyrFont(S.info.title), "")
    local n = #H.chat
    S.Message(T.plain)
    Res(out, "the chat copy of a message is ours (outside an instance)", H.chat[n + 1] == UK.plain, tostring(H.chat[n + 1]))
    n = #H.chat
    S.Message(En("msg", "Wobblefire"))
    local copy, drawn = H.chat[n + 1], Seen(S.Messages.last)
    S.Message(En("msg", "Zubwickle"))
    Res(out, "the chat copy of a templated message (a game name in it) is the drawn message, ours; a name no source has: whole English",
        copy == Ua("msg", "Wobblefire") and copy == drawn and H.chat[n + 2] == En("msg", "Zubwickle"), Show({ copy, drawn, H.chat[n + 2] }))
    S.Message(En("msg", "Quixbolt"))
    Res(out, "the bar library's method table is never changed",
        S.Candy.GetLabel == S.CandyOrig.GetLabel and S.Candy.SetLabel == S.CandyOrig.SetLabel and S.Candy.SetFont == S.CandyOrig.SetFont, "")
    local same = true
    for k, v in pairs(snap.T) do if T[k] ~= v then same = false end end
    Res(out, "its own texts are never written", same and Count(BigWigs) == snap.n, "")
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[2] = function()
    M.key(true)
    S.LdbTip()                                           -- a tooltip is drawn when the mouse is over the button
    local held, out = Board(), {}
    Res(out, "hold key: English while held", Same(held, BoardWant("en")), Show(held))
    local label = M.bar:GetLabel()
    M.key(false)
    S.LdbTip()
    Res(out, "hold key: ours again on release", Same(Board(), BoardWant("uk")), Show(Board()))
    Res(out, "hold key: the bar label reads English held", label == En("bar"), tostring(label))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    S.LdbTip()
    local off, font = Board(), CyrFont(M.bar.candyBarLabel)
    S.Message(En("msg", "Wobblefire")) S.Message(T.emph, true)
    local bar2 = S.Bars:Start(En("bar", "Wobblefire")) M.wait(0.1)
    local new = { Seen(S.Messages.last), Seen(S.Messages.emph), Seen(bar2.candyBarLabel) }
    local line, sys = M.say(T.say), M.sys(T.say)
    S.Bars:Stop(En("bar", "Wobblefire"))
    Res(out, "off: English back", Same(off, BoardWant("en")), Show(off))
    Res(out, "off: the addon's font back on every string", not font and #Backs() == 0, table.concat(Backs(), "; "))
    Res(out, "off: a new message, an emphasized one, a new bar and prints stay English", new[1] == En("msg", "Wobblefire")
        and new[2] == T.emph:upper() and new[3] == En("bar", "Wobblefire") and line == S.CORE_PRE .. T.say .. S.CORE_POST
        and sys == S.SYS .. T.say, Show(new) .. " | " .. tostring(line) .. " | " .. tostring(sys))
    Res(out, "off: no field of ours left on a bar label (GetText is the method's)", rawget(M.bar.candyBarLabel, "GetText") == nil, "")
    Uadd("on")
    S.Message(En("msg")) M.wait(0.1)
    M.build() M.wait(0.1)
    Res(out, "on: ours again", Same(Board(), BoardWant("uk")), Show(Board()))
    return out
end

-- The addon's own font set again after our text, now and a second later; then off.
R[4] = function()
    local out = {}
    local m = S.Messages
    local function Snap()
        return { Seen(m.last), CyrFont(m.last), Seen(m.emph), CyrFont(m.emph), Seen(M.bar.candyBarLabel), CyrFont(M.bar.candyBarLabel) }
    end
    local function Fine(v) return v[1] == Ua("msg") and v[2] and v[3] == EMPH_UK and v[4] and v[5] == Ua("bar") and v[6] end
    S.OnOptionChange() S.Bars:Restyle()                  -- Messages' updateProfile and the bars' restyle: SetFont again
    local now = Snap()
    M.wait(1)
    local later = Snap()
    Res(out, "its own font set again after our text (message, emphasized, bar): ours stays, in a Cyrillic font", Fine(now), Show(now))
    Res(out, "the same a second later", Fine(later), Show(later))
    local bar2 = S.Bars:Start(En("bar", "Wobblefire")) M.wait(0.1)
    Res(out, "a bar made later is ours, in a Cyrillic font", Seen(bar2.candyBarLabel) == Ua("bar", "Wobblefire") and CyrFont(bar2.candyBarLabel),
        tostring(Seen(bar2.candyBarLabel)))
    Uadd("off")
    S.OnOptionChange() S.Bars:Restyle()
    local off = { Seen(m.last), m.last:GetFont(), Seen(M.bar.candyBarLabel), M.bar.candyBarLabel:GetFont(), Seen(bar2.candyBarLabel) }
    Res(out, "off: English and the addon's own font back (message, bar)", off[1] == En("msg") and off[2] == S.FACE
        and off[3] == En("bar") and off[4] == S.FACE and off[5] == En("bar", "Wobblefire"), Show(off))
    Uadd("on")
    S.OnOptionChange() S.Bars:Restyle() M.wait(0.3)
    Res(out, "on: ours again, in a Cyrillic font", Seen(M.bar.candyBarLabel) == Ua("bar") and CyrFont(M.bar.candyBarLabel),
        tostring(Seen(M.bar.candyBarLabel)))
    S.Bars:Stop(En("bar", "Wobblefire"))
    return out
end
