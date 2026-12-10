-- Lua helpers and steps for flow_dbm.py, on the Deadly Boss Mods stand-in (tools/harness/dbm) with the real UADD_DBM.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.dbm: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.DBM by
-- "Code."..UADD.Hash(en), as the real data is keyed (templates with a sort per slot in ns.SORT); R[n]() runs step n and
-- returns a list of {name, ok, detail}.
-- No English of Deadly Boss Mods here: the stand-in's texts are read from DBM_CoreStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.dbm, M.R = M, R

-- In the game every FontString shares one method table (getmetatable(fs).__index); Swap.lua reads each one's own
-- GetText from it. The harness looks methods up through a function, so Swap.lua is shown the table that function reads.
do
    local realMeta, SHARED = getmetatable, { __index = H.Widget }
    getmetatable = function(x)
        if type(x) == "table" and rawget(x, "__type") ~= nil and rawget(x, 0) == x then
            for lvl = 2, 3 do                         -- level 2 is pcall when Swap.lua calls it as pcall(getmetatable, fs)
                local info = debug.getinfo(lvl, "S")
                local src = info and info.source or ""
                if src:find("AddOns/UADD_DBM/Swap.lua", 1, true) or src:find("AddOns/UADD/Widgets.lua", 1, true) then
                    return SHARED                    -- (this wrapper hides the harness's own shim for Widgets.lua)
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
-- What a warning or bar label DRAWS: its GetText gives the addon the English while ours shows (send safety).
local function Seen(fs)
    local sw = M.ns and M.ns.Swap
    if sw and sw.Covered(fs) then return sw.Drawn(fs) end
    return fs:GetText()
end
local function Tip1() return GameTooltipTextLeft1:GetText() end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
local function Trim(s) return type(s) == "string" and (s:gsub("%s+$", "")) or s end
function M.say(msg) local n = #H.chat DBM_CoreStandIn.Say(msg) return Trim(H.chat[n + 1]) end
function M.print(line) local n = #H.chat print(line) return Trim(H.chat[n + 1]) end

-- The made-up Ukrainian; (n) marks a template whose %s slot holds a game name (U.Spell / U.Npc).
local UK = { warn = "Плонк скоро: %s", special = "Ухились зараз: %s", bar = "Далі %s", say = "Гаджет плонкнуто",
    tip = "Клацніть, щоб плонкнути гаджет", title = "Хитка дошка гаджетів", tab = "Вкладка плонку", tree = "Хиткі дошки",
    check = "Плонкнути вібли", menu = "Рядок меню плонку", optSpell = "Сигнал плонку для %s", modOn = "Увімкнути плонк для %s",
    late = "Хиткий пізній гаджет" }
local SORT = { warn = "n", special = "n", bar = "n", optSpell = "n", modOn = "n" }
local SPUK = { Quixbolt = "Квіксболт", Wobblefire = "Хитковогонь" }
local BOSSUK = { Quixrag = "Квіксраг" }
local S, U, ns, T, PRE
local snap = {}

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("dbm " .. cmd) M.wait(0.3) end
local function Show(list) return table.concat(list, " | ") end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local function Inner(h) local t = h:GetText() return type(t) == "string" and t:match("<p>(.*)</p>") or tostring(t) end
local function Fill(tpl, name) return (tpl:gsub("%%s", function() return name end)) end
local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- the English / ours of each shown text
local function En(role, spell) return S.Fill(T[role], spell or "Quixbolt") end
local function Ua(role, spell) return UK[role]:format(SPUK[spell or "Quixbolt"]) end

function M.inject()
    S, U, ns = DBM_CoreStandIn, UADD, H.ns.UADD_DBM
    T, PRE = S.T, S.PREFIX
    M.S, M.T, M.UK, M.ns = S, T, UK, ns
    if not snap.T then snap.T = {} for k, v in pairs(T) do snap.T[k] = v end snap.n = Count(DBM) end
    for k, uk in pairs(UK) do
        ns.DBM[Key(T[k])] = uk
        if SORT[k] then ns.SORT[Key(T[k])] = SORT[k] end
    end
    local R_ = U.UALL                                    -- the routes (lesson 20): made-up game names
    R_.Spell = function(en) return SPUK[en] end
    R_.Npc = function(en) return BOSSUK[en] end          -- an n slot, a glued boss name, a chat tag; never on the root
    M.sentLog = {}
    if not S.realSend then S.realSend = SendChatMessage end
    SendChatMessage = function(m, ch) M.sentLog[#M.sentLog + 1] = m .. "|" .. tostring(ch) end
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    M.build()
    M.wait(0.1)
end
function M.late() return S.Late() end

-- Everything the stand-in can show, made (or set again).
function M.build()
    S.Warn(En("warn", "Quixbolt"))
    S.Special(En("special", "Wobblefire"))
    if not S.bars[1] then S.NewBar(En("bar", "Quixbolt"), En("bar", "Quixbolt")) else S.bars[1].name:SetText(En("bar", "Quixbolt")) end
    local first = not S.opt
    S.OpenOptions()
    if first then H.fire("ADDON_LOADED", "DBM-GUI") end   -- the GUI addon loads on the first /dbm
    S.Redraw()
end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the options header
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.DBM[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.opt.header:SetText(en)
    return S.opt.header:GetText(), want
end

-- Box cases: texts with marks our fonts may lack, and one 250-character text, each through the options header.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
function M.boxcase(text)
    if not S then M.inject() end
    S.opt.header:SetText(text)
    return S.opt.header:GetText(), CyrFont(S.opt.header)
end

-- Every font string the stand-in made: Cyrillic text in a font that has it; no line half Ukrainian, half English.
local function Drawn()
    local bad = {}
    for fs in pairs(S.Orig) do
        local t = Seen(fs)
        if type(t) == "string" and Cyr(t) then
            if t:gsub("|c%x%x%x%x%x%x%x%x", ""):find("[A-Za-z]") then bad[#bad + 1] = "mixed: " .. t end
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

local function MenuRow()
    S.OpenMenu()
    local r = H.compositor.rows()[1]
    return r and r:GetText(), r
end
local function Board()
    local o, menu = S.opt, MenuRow()
    return { Seen(S.warn[1]), Seen(S.spec[1]), Seen(S.bars[1].name), o.header:GetText(), o.tabText:GetText(),
        o.row.text:GetText(), Inner(o.html), Inner(o.optHtml), menu }
end
local function BoardWant(lang)
    local w = lang == "uk" and UK or T
    local en = lang ~= "uk"
    return { en and En("warn") or Ua("warn"), en and En("special", "Wobblefire") or Ua("special", "Wobblefire"),
        en and En("bar") or Ua("bar"), w.title, w.tab, w.tree, w.check,
        en and Fill(T.optSpell, S.Link(9001, "Quixbolt")) or UK.optSpell:format(S.Link(9001, SPUK.Quixbolt)),
        T.menu }              -- a game menu row: the module has no menu part (DBM draws its own dropdowns): English always
end
local NAMES = { "warning", "special warning", "bar name", "options header", "tab", "tree row", "check box label (SimpleHTML)",
    "auto option line (spell link)", "menu row" }
local function Same(a, b)
    for i = 1, #b do if a[i] ~= b[i] then return false, NAMES[i] end end
    return true
end
M.h = { CyrFont = CyrFont, Res = Res, Show = Show, Uadd = Uadd, Cyr = Cyr, Drawn = Drawn, Backs = Backs, Key = Key, UK = UK,
    Same = Same, Board = Board, BoardWant = BoardWant, En = En, Ua = Ua, Fill = Fill, Inner = Inner, SPUK = SPUK,
    BOSSUK = BOSSUK, Seen = Seen }                             -- for flow_dbm2.lua

R[1] = function()
    M.inject()
    local b, out = Board(), {}
    local ok, bad = Same(b, BoardWant("uk"))
    Res(out, "the walk: warning, special warning, bar name, header, tab, tree row, check box label, auto option line and menu row are ours",
        ok, ok and "" or ("differs at " .. tostring(bad) .. ": " .. Show(b)))
    Res(out, "each in a Cyrillic font", CyrFont(S.warn[1]) and CyrFont(S.spec[1]) and CyrFont(S.bars[1].name)
        and CyrFont(S.opt.header) and CyrFont(S.opt.tabText) and CyrFont(S.opt.row.text), "")
    local ok2, f = pcall(S.opt.html.GetFont, S.opt.html, "p")
    Res(out, "the check box label's font reads back Cyrillic (or is not readable here)", not ok2 or f == nil or U.IsCyrFont(f), tostring(f))
    Res(out, "a warning line before it is rotated: line 2 keeps ours", (function()
        S.Warn(En("warn", "Wobblefire")) S.Warn(En("warn", "Quixbolt"))
        return Seen(S.warn[2]) == Ua("warn", "Wobblefire") and Seen(S.warn[1]) == Ua("warn")
    end)(), tostring(Seen(S.warn[2])))
    local same = true
    for k, v in pairs(snap.T) do if T[k] ~= v then same = false end end
    Res(out, "its own texts are never written", same and Count(DBM) == snap.n, "")
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[2] = function()
    M.key(true)
    local held, out = Board(), {}
    local ok = Same(held, BoardWant("en"))
    Res(out, "hold key: English while held", ok, Show(held))
    M.key(false)
    Res(out, "hold key: ours again on release", Same(Board(), BoardWant("uk")), Show(Board()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Board(), CyrFont(S.warn[1])
    S.Warn(En("warn", "Wobblefire")) S.Redraw() S.NewBar("x", En("bar", "Wobblefire")) M.wait(0.1)
    local new = { Seen(S.warn[1]), Seen(S.bars[#S.bars].name) }
    S.CancelBar("x")
    local line = M.say(T.say)
    Res(out, "off: English back", Same(off, BoardWant("en")), Show(off))
    Res(out, "off: the addon's font back on every string", not font and #Backs() == 0, table.concat(Backs(), "; "))
    local okH, hp = pcall(S.opt.html.GetFont, S.opt.html, "p")
    Res(out, "off: the check box label's paragraph has the addon's font object back (U.HtmlFontBack)",
        okH and hp == (GameFontNormal:GetFont()), tostring(hp))
    Res(out, "off: a new warning, a new bar and a print stay English", new[1] == En("warn", "Wobblefire")
        and new[2] == En("bar", "Wobblefire") and line == PRE .. T.say, Show(new) .. " | " .. tostring(line))
    Uadd("on")
    S.Warn(En("warn")) M.wait(0.1)
    Res(out, "on: ours again", Same(Board(), BoardWant("uk")), Show(Board()))
    return out
end

R[4] = function()
    local out = {}
    local fs = S.Late()
    M.wait(0.3)
    Res(out, "a window made later (its name prefix) is ours, in a Cyrillic font", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
    -- its own font set again after our text (UpdateWarningOptions, UpdateSpecialOptions, ApplyStyle, the tree redraw)
    S.UpdateWarningOptions() S.UpdateSpecialOptions() S.ApplyStyle() S.Redraw()
    local now = { Seen(S.warn[1]), CyrFont(S.warn[1]), Seen(S.spec[1]), CyrFont(S.spec[1]),
        Seen(S.bars[1].name), CyrFont(S.bars[1].name), S.opt.row.text:GetText(), CyrFont(S.opt.row.text) }
    M.wait(1)
    local later = { Seen(S.warn[1]), CyrFont(S.warn[1]), Seen(S.spec[1]), CyrFont(S.spec[1]),
        Seen(S.bars[1].name), CyrFont(S.bars[1].name), S.opt.row.text:GetText(), CyrFont(S.opt.row.text) }
    local function Fine(v)
        return v[1] == Ua("warn") and v[2] and v[3] == Ua("special", "Wobblefire") and v[4] and v[5] == Ua("bar") and v[6]
            and v[7] == UK.tree and v[8]
    end
    local function Say(v) local t = {} for i = 1, #v do t[i] = tostring(v[i]) end return table.concat(t, " | ") end
    Res(out, "its own font set again after our text (warning, special, bar, tree row): ours stays, in a Cyrillic font", Fine(now), Say(now))
    Res(out, "the same a second later: ours stays, in a Cyrillic font", Fine(later), Say(later))
    Uadd("off")
    S.UpdateWarningOptions() S.UpdateSpecialOptions() S.ApplyStyle()
    local off = { Seen(S.warn[1]), S.warn[1]:GetFont(), Seen(S.bars[1].name), S.bars[1].name:GetFont(), fs:GetText(), fs:GetFont() }
    Res(out, "off: English and the addon's own font back (warning, bar, late window)", off[1] == En("warn") and off[2] == S.FACE
        and off[3] == En("bar") and off[4] == S.FACE and off[5] == T.late and off[6] == S.Orig[fs], Say(off))
    Uadd("on")
    S.UpdateWarningOptions() S.ApplyStyle() M.wait(0.3)
    Res(out, "on: ours again, in a Cyrillic font", Seen(S.warn[1]) == Ua("warn") and CyrFont(S.warn[1])
        and Seen(S.bars[1].name) == Ua("bar") and CyrFont(S.bars[1].name), Seen(S.warn[1]))
    return out
end

R[5] = function()
    local out = {}
    local mine, spell, unknown, bare = M.say(T.say), M.say(En("warn", "Wobblefire")), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a chat line with DBM's prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "a chat line with a spell name: the prefix kept, ours with the spell's word", spell == PRE .. Ua("warn", "Wobblefire"), spell)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix (print) is left alone", bare == T.say, bare)
    local bareless = M.say(T.missing)
    Res(out, "a chat line with no data stays whole English", bareless == PRE .. T.missing, bareless)
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end

-- Steps 6-10 (send path, option lines, combat, no data, errors) are in flow_dbm2.lua.
