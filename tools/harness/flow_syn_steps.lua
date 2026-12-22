-- Steps 5-13 for flow_syn.py (steps 1-4 and the helpers are in flow_syn.lua; this file reads them through H.syn.h).
-- The shapes are the real addon's (Search/SearchEverywhere.lua prints, Builder.lua menus, Baganator's customise dialog).
local H = HARNESS
local M = H.syn
local R, h = M.R, M.h
local Tip, CyrFont, Cyr, Res, Key, Uadd, Show = h.Tip, h.CyrFont, h.Cyr, h.Res, h.Key, h.Uadd, h.Show
local Texts, Is, EN, UKW, Record, TipIs, C = h.Texts, h.Is, h.EN, h.UKW, h.Record, h.TipIs, h.C
local UK, K = M.UK, M.K

local function Lines(from) local out = {} for i = from + 1, #H.chat do out[#out + 1] = H.chat[i] end return out end
local function Rep(s, a, b) local i, j = s:find(a, 1, true) if not i then return s end return s:sub(1, i - 1) .. b .. s:sub(j + 1) end
local function Ctx() return h.ctx() end

-- 5: the chat: the prefixed print and /syns results (container words ours; the typed term, links and names kept)
R[5] = function()
    local S, _, _, T, PRE = Ctx()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    local n = #H.chat
    S.Search("Wibble Sword")
    local got = Lines(n)
    M.key(true)
    n = #H.chat S.Search("Wibble Sword")
    local en = Lines(n)
    n = #H.chat S.NoResults()
    local enNone = Lines(n)[1]
    M.key(false)
    local want = { Rep(en[1], T.searched, UK.searched), en[2], Rep(en[3], T.bagsLower, UK.bagsLower),
        Rep(en[4], T.mailLower, UK.mailLower), Rep(en[5], T.guildLower, UK.guildLower) }
    local same = #got == 5
    for i = 1, 5 do if got[i] ~= want[i] then same = false end end
    Res(out, "/syns result: the words ours, the typed term, the item link and the names kept", same, Show(got))
    Res(out, "/syns result on the hold key: English", en[1]:find(T.searched, 1, true) ~= nil and en[3]:find(T.bagsLower, 1, true) ~= nil
        and en[5]:find(T.guildLower, 1, true) ~= nil, Show(en))
    n = #H.chat S.NoResults()
    local none = Lines(n)[1]
    Res(out, "/syns no result: ours in its red colour code", none == Rep(enNone, T.noRes, UK.noRes) and none ~= enNone, tostring(none))
    return out
end

-- 6: tooltips in other hands: a line of other code stays English; a hover tip of the options page is ours; a currency tip
R[6] = function()
    local S, _, _, T = Ctx()
    local out = {}
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.inv) GameTooltip:AddDoubleLine(T.inv, T.inv) GameTooltip:Show()
    Res(out, "the same text from other code stays English", Tip()[1] == T.inv .. "|" and Tip()[2] == T.inv .. "|" .. T.inv, Show(Tip()))
    GameTooltip:Hide()
    S.Hover()
    Res(out, "a hover tip of the options page is ours, built on hover", Tip()[1] == UK.hideInv .. "|", Tip()[1])
    GameTooltip:Hide()
    S.CurrencyTip()
    local t = Tip()
    Res(out, "the currency tip: its heading is ours, the name and the numbers as they were",
        t[1] == "Quixcoin|" and t[2] == UK.allChars .. "|" .. "|cffffffff25|r" and t[3] == "  |cffc41f3bQuixel|r-Plonkrealm|" .. "|cffffffff20|r", Show(t))
    GameTooltip:Hide()
    return out
end

-- 7: combat
R[7] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), UKW()), Show(Texts()))
    return out
end

-- 8: a tooltip filled again and again (lesson 53): the same lines, the same answers, no look-up and no cache growth
R[8] = function()
    local S, U, ns, _, _, UKL = Ctx()
    local out = {}
    S.ItemTip()
    local cache0, calls, hash = ns.Words.CacheSize and ns.Words.CacheSize() or 0, 0, U.Hash
    U.Hash = function(...) calls = calls + 1 return hash(...) end
    -- its tooltip gate hashes no line (Words.Maybe: a shape, or its few tooltip texts by N.Texts): count those asks too
    local N, texts = ns.Names, ns.Names.Texts
    N.Texts = function(...) calls = calls + 1 return texts(...) end
    local ok = true
    for i = 1, 40 do
        S.ItemTip()
        if i == 1 or i == 40 then ok = ok and (TipIs(Record(UKL))) end
    end
    U.Hash, N.Texts = hash, texts
    local cache1 = ns.Words.CacheSize and ns.Words.CacheSize() or 0
    Res(out, "a tooltip filled 40 times is ours each time", ok, "")
    Res(out, "a tooltip filled again: no new look-ups (at most 40 in 40 fills)", calls <= 40, calls .. " hash calls")
    Res(out, "a tooltip filled again: the cache does not grow", cache1 == cache0, cache0 .. " -> " .. cache1)
    GameTooltip:Hide()
    return out
end

-- 9: odd values: counts, names and an entry nobody has words for; each side of a line whole English or whole ours
R[9] = function()
    local S, _, _, T, _, UKL = Ctx()
    local out, bad = {}, {}
    local d = S.data
    local saved = d.chars
    local function Ch(t) local c = { name = "Quixel", realm = "Plonkrealm", bags = 0, bank = 0, mail = 0, equipped = 0, auctions = 0 }
        for k, v in pairs(t) do c[k] = v end return { c } end
    local odd = { Ch({ bags = 2147483648 }), Ch({ name = "A, B: 4", bags = 1, bank = 1 }), Ch({ name = "%s|cffff0000", realm = "Plonk|r", bags = 0.5, bank = 3 }),
        Ch({ name = "", realm = "", bags = 1 }), Ch({ name = "Gizmo stock", bags = 4 }),
        Ch({ bags = 3, bank = 12, extra = { "Mystery gizmo: |cffffffff4|r" } }), Ch({}) }
    for i, chars in ipairs(odd) do
        d.chars = chars
        local ok, err = pcall(S.ItemTip)
        if not ok then bad[#bad + 1] = i .. ": threw " .. tostring(err):sub(1, 80) end
        local en, uk = Record(S.L), Record(UKL)
        for n = 2, #en do        -- each side of a line is one text: whole English or whole ours
            local l, r = _G["GameTooltipTextLeft" .. n]:GetText() or "", _G["GameTooltipTextRight" .. n]:GetText() or ""
            if (l ~= en.L[n] and l ~= uk.L[n]) or (r ~= en.R[n] and r ~= uk.R[n]) then bad[#bad + 1] = i .. "/" .. n .. ": " .. l .. " | " .. r end
        end
    end
    Res(out, "odd counts, names and an unknown entry: each line whole English or whole ours, no error", #bad == 0, bad[1] or "")
    d.chars = Ch({ bags = 3, bank = 12, extra = { "Mystery gizmo: |cffffffff4|r" } })
    S.ItemTip()
    local right = _G.GameTooltipTextRight3:GetText() or ""
    d.chars = saved
    Res(out, "one unknown part keeps the whole line English", not Cyr(right) and right:find(T.bags:sub(1, 5), 1, true) ~= nil, right)
    for i = 1, 30 do pcall(M.say, i % 2 == 0 and T.say or ("odd " .. i)) end
    GameTooltip:Hide()
    return out
end

-- 10: the builder's menu: titles and group headings are ours (a locked row), the search word stays English; held and off
local function Menu1()
    local S = Ctx()
    C.close()
    S.OpenMenu()
    local rows, out = C.rows(), {}
    for i = 1, 5 do local fs = rows[i] out[i] = { fs and fs:GetText(), fs and CyrFont(fs) or false } end
    return out
end
local function RowTexts(r) local t = {} for i = 1, 5 do t[i] = tostring(r[i][1]) end return table.concat(t, " | ") end
R[10] = function()
    local S, _, _, T = Ctx()
    local out = {}
    S.Late()
    local r = Menu1()
    Res(out, "the builder menu: titles and group headings are ours, in a Cyrillic font",
        r[1][1] == UK.insert and r[2][1] == UK.custom and r[3][1] == UK.gQuality and r[4][1] == UK.gSlot
        and r[1][2] and r[2][2] and r[3][2] and r[4][2], RowTexts(r))
    Res(out, "the builder menu: the search word stays English", r[5][1] == S.STAY.kw, tostring(r[5][1]))
    Res(out, "the builder menu: no disallowed call on a locked row", #C.bad == 0, C.bad[1] or "")
    M.key(true)
    local held = Menu1()
    M.key(false)
    Res(out, "the builder menu on the hold key: English", held[1][1] == T.insert and held[3][1] == T.gQuality, RowTexts(held))
    Uadd("off")
    local off = Menu1()
    Uadd("on")
    Res(out, "the builder menu off: English", off[1][1] == T.insert and off[4][1] == T.gSlot, RowTexts(off))
    C.close()
    -- the same rows in a menu that is not the builder's (its owner is not under Baganator's dialog): English
    MenuUtil.CreateContextMenu(UIParent, function(o, r) Menu.PopulateDescription(S.MenuGen, o, r) end)
    local rows = C.rows()
    local other = { rows[1] and rows[1]:GetText(), rows[3] and rows[3]:GetText() }
    Res(out, "a menu of another owner with the same rows: English", other[1] == T.insert and other[2] == T.gQuality,
        tostring(other[1]) .. " | " .. tostring(other[2]))
    C.close()
    -- boxes (lesson 96): ours with the marks our file lacks, through the real draw of a menu row and a tooltip count line;
    -- each drawn text judged by the game-wide glyph test (H.boxGlyph), never by its shape
    local _, _, ns = Ctx()
    local kI, kT = Key(T.insert), Key(T.total)
    local wasI, wasT = ns.SYN[kI], ns.SYN[kT]
    local MARKS = "Гаджет ʼ · − « » … № ’"
    ns.SYN[kI], ns.SYN[kT] = MARKS, MARKS .. " %s"
    ns.Words.Forget()
    local bad, seen = {}, 0
    local function Judge(fs, where)
        local t = fs and fs:GetText()
        if type(t) ~= "string" or not Cyr(t) then return end
        seen = seen + 1
        local box = H.boxGlyph(fs)
        if box or not CyrFont(fs) then bad[#bad + 1] = where .. ": " .. tostring(box or "not a Cyrillic font") end
    end
    S.OpenMenu()
    for i, fs in ipairs(C.rows()) do Judge(fs, "menu row " .. i) end
    C.close()
    S.ItemTip()
    for i = 1, 8 do Judge(_G["GameTooltipTextLeft" .. i], "tip left " .. i) Judge(_G["GameTooltipTextRight" .. i], "tip right " .. i) end
    GameTooltip:Hide()
    ns.SYN[kI], ns.SYN[kT] = wasI, wasT
    ns.Words.Forget()
    Res(out, "marks our file lacks in a menu row and a tooltip count line: no box, a Cyrillic font", seen >= 2 and #bad == 0,
        seen .. " texts; " .. Show(bad))
    return out
end

-- 11: the frozen table is never written; the search words stay English everywhere
R[11] = function()
    local S, _, ns, T = Ctx()
    local out, bad = {}, {}
    for role, key in pairs(K) do if S.L[key] ~= T[role] then bad[#bad + 1] = key end end
    Res(out, "its frozen locale table is untouched (every word English as it was)", #bad == 0 and Syndicator.Locales == S.L, bad[1] or "")
    Res(out, "a write into it throws (the harness freeze works)", not pcall(function() S.L.INVENTORY = "x" end), "")
    Res(out, "the search word in it stays English", S.L.KEYWORD_GIZMO == S.STAY.kw, tostring(S.L.KEYWORD_GIZMO))
    local d = ns.SYN[Key(S.STAY.kw)]
    Res(out, "no Ukrainian is kept for a search word", d == nil, tostring(d))
    -- a group's operator glued to its bracket (Search/UI/Builder.lua: label .. "( "), the owner's check of 2026-12-21
    local en = S.L.ANY_UPPER
    local any = type(en) == "string" and ns.Words.P.Exact(en) or nil
    local got = ns.Words.Translate(tostring(en) .. "( ")
    Res(out, "a group's operator word glued to its bracket: ours, the bracket kept", any ~= nil and got == any .. "( ", tostring(got))
    got = ns.Words.Translate("Plonk wibble( ")
    Res(out, "another text glued to a bracket: English", got == nil, tostring(got))
    return out
end

-- 12: 5 errors turn the module off, English back (it ends the run)
R[12] = function()
    local S, _, ns = Ctx()
    local mt = getmetatable(ns.SYN)
    setmetatable(ns.SYN, { __index = function() error("syn: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.SYN, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), EN()),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end

-- 13 (a game with both modules): Baganator's customise dialog hosts Syndicator's builder; both walkers act on it. Each text is
-- whole ours or whole English, and one module off leaves the other's words alone.
R[13] = function()
    local B, out, BS = H.bgt, {}, BaganatorStandIn
    if not (B and BS) then return Res(out, "both modules: Baganator is not in this game", false, "no Baganator stand-in") end
    B.inject()
    M.inject()
    local S = Ctx()
    local dlg = BS.Options()
    S.Late(dlg)
    M.wait(0.3)
    local b = S.builder
    local function State()
        return { BS.optTitle:GetText(), b.any:GetText(), b.all:GetText(), b.ilvl:GetText(), b.edit:GetText() }
    end
    local en = { BS.T.opt, S.T.any, S.T.all, S.STAY.ilvl, "quix sword" }
    local both = { B.UK.opt, UK.any, UK.all, S.STAY.ilvl, "quix sword" }
    local function Same(a, w) for i = 1, #w do if a[i] ~= w[i] then return false end end return true end
    Res(out, "both on: Baganator's title and Syndicator's builder words are each ours, the literal and the typing stay",
        Same(State(), both), Show(State()))
    Res(out, "both on: each ours is in a Cyrillic font", CyrFont(BS.optTitle) and CyrFont(b.any) and CyrFont(b.all), "")
    Uadd("off")
    local a = State()
    SlashCmdList.UADD("syn on") M.wait(0.3)
    Res(out, "Syndicator off: its words English, Baganator's title still ours",
        a[1] == B.UK.opt and a[2] == S.T.any and a[3] == S.T.all, Show(a))
    SlashCmdList.UADD("bgt off") M.wait(0.3)
    local c = State()
    Res(out, "Baganator off: its title English, Syndicator's words still ours", c[1] == BS.T.opt and c[2] == UK.any and c[3] == UK.all, Show(c))
    SlashCmdList.UADD("bgt on") M.wait(0.3)
    Res(out, "both on again: as at the start", Same(State(), both), Show(State()))
    return out
end
