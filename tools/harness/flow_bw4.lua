-- Steps 5-9, 11 and 13 of flow_bw.py (flow_bw.lua has the helpers and steps 1-4, reached through HARNESS.bw.h): prints and the
-- tooltip, bars found by their label, messages, sends, popup and info box, combat, five errors. Loaded after flow_bw.lua.
-- No English of BigWigs here: the stand-in's texts are read from BigWigsStandIn.T.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, Uadd, Cyr, Drawn, CyrFont, Key, UK, Same, Board, BoardWant, En, Ua, SPUK, BOSSUK, Seen, Tip, SORT, Count, EMPH_UK =
    h.Res, h.Show, h.Uadd, h.Cyr, h.Drawn, h.CyrFont, h.Key, h.UK, h.Same, h.Board, h.BoardWant, h.En, h.Ua, h.SPUK, h.BOSSUK,
    h.Seen, h.Tip, h.SORT, h.Count, h.EMPH_UK
local function Trim(s) return type(s) == "string" and (s:gsub("%s+$", "")) or s end
local S, T, ns, U
local function Up() S, T, ns, U = M.S, M.T, M.ns, UADD end

-- Prints: the core's and the Loader's, outside an instance (ours) and inside (English, the core rule); the tooltip.
R[5] = function()
    Up()
    local out = {}
    local mine, sys, unknown, bare = M.say(T.say), M.sys(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a core print: the prefix and colour kept, the text ours", mine == S.CORE_PRE .. UK.say .. S.CORE_POST, mine)
    Res(out, "a Loader print: the prefix kept, the text ours", sys == S.SYS .. UK.say, sys)
    Res(out, "a print with an unknown text is left alone", unknown == S.CORE_PRE .. "Wibble plonk" .. S.CORE_POST, unknown)
    Res(out, "the same text without its prefix is left alone or ours (the game's print)", bare == T.say or bare == UK.say, bare)
    M.instance(true)
    local inside = { M.say(T.say), M.sys(T.say) }
    M.instance(false)
    Res(out, "in an instance a print stays English (the core's rule: no hook on the print path there)",
        inside[1] == S.CORE_PRE .. T.say .. S.CORE_POST and inside[2] == S.SYS .. T.say, Show(inside))
    local back = M.say(T.say)
    Res(out, "outside again: ours", back == S.CORE_PRE .. UK.say .. S.CORE_POST, back)
    S.LdbTip()
    Res(out, "a tooltip line from its files is ours", Tip(3) == UK.tipHint and Tip(2) == UK.tipTitle, Tip(3))
    Res(out, "its brand line is left alone", Tip(1) == "BigWigs", tostring(Tip(1)))
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tipHint) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip(1) == T.tipHint, Tip(1))
    GameTooltip:Hide()
    S.LdbTip()
    -- The minimap button's tooltip is filled once, on enter: the key and off over a shown one, with no refill.
    M.key(true) local held = { Tip(2), Tip(3) }
    M.key(false) local back = { Tip(2), Tip(3), CyrFont(_G.GameTooltipTextLeft2) }
    Uadd("off") local off = { Tip(2), Tip(3), CyrFont(_G.GameTooltipTextLeft2) }
    Uadd("on") S.LdbTip()
    Res(out, "a shown tooltip, no refill: English while the key is held, ours again on release in a Cyrillic font",
        held[1] == T.tipTitle and held[2] == T.tipHint and back[1] == UK.tipTitle and back[2] == UK.tipHint and back[3], Show(held) .. " | " .. Show(back))
    Res(out, "a shown tooltip, no refill: off gives the English and the tooltip's own font back",
        off[1] == T.tipTitle and off[2] == T.tipHint and not off[3], Show(off))
    return out
end

-- Bars are found and stopped by reading the drawn label back: GetLabel keeps answering English while ours is drawn.
R[6] = function()
    Up()
    local out = {}
    local bars = S.Bars
    bars:Stop(En("bar"))                                 -- the board's bar has the label the tests below use
    S.PullStart(10)
    local pb = bars:Get(T.pullBar)
    Res(out, "a pull bar: ours drawn, found by the English word through GetLabel", pb ~= nil and Seen(pb.candyBarLabel) == UK.pullBar
        and pb:GetLabel() == T.pullBar, tostring(pb and Seen(pb.candyBarLabel)))
    Res(out, "the pull message is ours (a number in it)", Seen(S.Messages.last) == UK.pullIn:format(10), tostring(Seen(S.Messages.last)))
    local n = #H.chat
    local ok = S.PullStop(S.NAME)
    Res(out, "stopped by the English word while the label shows Ukrainian", ok and not bars:Get(T.pullBar), tostring(ok))
    Res(out, "its print names the player, ours", Trim(H.chat[n + 1]) == S.CORE_PRE .. UK.pullStopped:format(S.NAME) .. S.CORE_POST,
        tostring(H.chat[n + 1]))
    S.BreakStart(5)
    local bb = bars:Get(T.breakBar)
    Res(out, "a break bar and message: ours, found by the English word", bb ~= nil and Seen(bb.candyBarLabel) == UK.breakBar
        and Seen(S.Messages.last) == UK.breakIn:format(5), tostring(Seen(S.Messages.last)))
    Res(out, "the break bar is stopped while ours is drawn", S.BreakStop() and not bars:Get(T.breakBar), "")
    local b = bars:Start(En("bar", "Quixbolt"))
    M.wait(0.1)
    Res(out, "the first-bar workaround (label cleared, set again) finds it and leaves ours",
        bars:Replace(En("bar")) and Seen(b.candyBarLabel) == Ua("bar") and b:GetLabel() == En("bar"), tostring(Seen(b.candyBarLabel)))
    bars:Restyle()
    Res(out, "a restyle reads the label back and sets it again: still ours, still found", Seen(b.candyBarLabel) == Ua("bar")
        and bars:Get(En("bar")) == b, tostring(Seen(b.candyBarLabel)))
    Res(out, "stopped by its English label", bars:Stop(En("bar")), "")
    local b2 = bars:Start(En("bar", "Wobblefire"))
    M.wait(0.1)
    local reused = b2 == b and Seen(b2.candyBarLabel) == Ua("bar", "Wobblefire") and b2:GetLabel() == En("bar", "Wobblefire")
    bars:Stop(En("bar", "Wobblefire"))
    Res(out, "a reused bar frame: ours drawn, English read", reused, tostring(Seen(b2.candyBarLabel)))
    local un = bars:Start(En("bar", S.NOSPELL))
    Res(out, "a spell no source has: the whole label English, in the addon's font, still stoppable", Seen(un.candyBarLabel) == En("bar", S.NOSPELL)
        and not CyrFont(un.candyBarLabel) and bars:Stop(En("bar", S.NOSPELL)), tostring(Seen(un.candyBarLabel)))
    local custom = S.CustomBar(S.NAME, T.note)
    local cb = bars:Get(custom)
    Res(out, "a player's own bar text stays as typed, drawn and read", cb ~= nil and Seen(cb.candyBarLabel) == custom, tostring(cb and Seen(cb.candyBarLabel)))
    bars:Stop(custom)
    local other = bars:Start(En("bar", "Quixbolt"), true)         -- another addon's bar on the same library
    M.wait(0.1)
    Res(out, "another addon's bar on the library stays English, read as drawn", Seen(other.candyBarLabel) == En("bar") and other:GetLabel() == En("bar"),
        tostring(Seen(other.candyBarLabel)))
    bars:Stop(En("bar"))
    local c = bars:Start(En("bar", "Wobblefire"))
    M.key(true)
    local held = { Seen(c.candyBarLabel), bars:Get(En("bar", "Wobblefire")) == c }
    M.key(false)
    Res(out, "hold key: the bar shows English and is found", held[1] == En("bar", "Wobblefire") and held[2], Show(held))
    Uadd("off")
    local offShown = Seen(c.candyBarLabel)
    local stopped = bars:Stop(En("bar", "Wobblefire"))
    Uadd("on")
    Res(out, "off: English drawn, the bar stopped by its label", offShown == En("bar", "Wobblefire") and stopped, tostring(offShown))
    Res(out, "the bar library's method table is still never changed", S.Candy.GetLabel == S.CandyOrig.GetLabel, "")
    M.build()
    return out
end

-- Messages: other listeners get English, an unknown spell or boss stays whole English, a player's text is untouched.
R[7] = function()
    Up()
    local out = {}
    local got
    local other = {}
    BigWigsLoader.RegisterMessage(other, "BigWigs_Message", function(_, _, _, text) got = text end)
    S.Message(En("msg", "Wobblefire"))
    Res(out, "a message: the slot ours with the spell's word", Seen(S.Messages.last) == Ua("msg", "Wobblefire"), tostring(Seen(S.Messages.last)))
    Res(out, "another addon's listener of the message gets the English", got == En("msg", "Wobblefire"), tostring(got))
    S.Message(T.emph, true)
    Res(out, "an emphasized message: ours in capitals, no broken bytes", Seen(S.Messages.emph) == EMPH_UK, tostring(Seen(S.Messages.emph)))
    S.Message(En("msg", S.NOSPELL))
    Res(out, "a spell no source has: the whole message stays English", Seen(S.Messages.last) == En("msg", S.NOSPELL)
        and not CyrFont(S.Messages.last), tostring(Seen(S.Messages.last)))
    S.Message(En("msg", S.NOSPELL), true)
    Res(out, "the same emphasized: whole English in capitals", Seen(S.Messages.emph) == En("msg", S.NOSPELL):upper(), tostring(Seen(S.Messages.emph)))
    S.Message(T.note)
    Res(out, "a player's own text stays as typed", Seen(S.Messages.last) == T.note, tostring(Seen(S.Messages.last)))
    S.Message(T.missing)
    Res(out, "a text with no data stays whole English", Seen(S.Messages.last) == T.missing, tostring(Seen(S.Messages.last)))
    local n = #H.chat
    S.Message(T.plain, false, "Interface\\Icons\\Wobble")
    Res(out, "the chat copy with an icon: the icon kept, the text ours", Trim(H.chat[n + 1]) == "|TInterface\\Icons\\Wobble:15:15|t" .. UK.plain,
        tostring(H.chat[n + 1]))
    BigWigsLoader.UnregisterMessage(other, "BigWigs_Message")
    Res(out, "nothing of BigWigs is wrapped: its plugin copy has no handler to change", BigWigs:GetPlugin("Messages").BigWigs_Message == nil, "")
    M.key(true)
    local held = Seen(S.Messages.last)
    S.Message(En("msg"))
    local held2 = Seen(S.Messages.last)
    M.key(false)
    Res(out, "hold key: a message made while held is English", held2 == En("msg"), Show({ held, held2 }))
    S.Message(En("msg")) M.wait(0.1)
    Res(out, "a message after the key: ours", Seen(S.Messages.last) == Ua("msg"), tostring(Seen(S.Messages.last)))
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

-- What BigWigs sends stays English, whatever its labels show.
R[8] = function()
    Up()
    local out = {}
    M.sentLog = {}
    local sent = S.SaySend("Quixbolt")
    Res(out, "a SAY from the pack's English text is English", M.sentLog[1] == En("sayOut") .. "|SAY" and sent == En("sayOut"), tostring(M.sentLog[1]))
    local custom = S.CustomBar(S.NAME, T.note)
    Res(out, "a custom bar's addon message carries the player's text as typed", S.sentAddon[#S.sentAddon]:find(T.note, 1, true) ~= nil, "")
    local b = S.Bars:Start(En("bar", "Quixbolt"))
    M.wait(0.1)
    Res(out, "a bar drawn ours reads English (what a share or a restyle would send)", Seen(b.candyBarLabel) == Ua("bar") and b:GetLabel() == En("bar"),
        tostring(b:GetLabel()))
    local fs = b.candyBarLabel
    local under = H.Widget.SetText
    under(fs, "Інший напис зверху")                       -- other Cyrillic drawn over ours past our hook
    local other = fs:GetText()
    local latin = (function() under(fs, "Plonk wibble zork") return fs:GetText() end)()
    under(fs, Ua("bar"))
    Res(out, "other Cyrillic drawn over ours: the addon reads the English; new English: as it is", other == En("bar") and latin == "Plonk wibble zork",
        tostring(other) .. " | " .. tostring(latin))
    S.Bars:Stop(En("bar"))
    S.Bars:Stop(custom)
    local all = true
    for _, m in ipairs(M.sentLog) do if Cyr(m) then all = false end end
    Res(out, "nothing sent contains Cyrillic", all, Show(M.sentLog))
    return out
end

-- A popup, the info box and the tooltip: held, unknown text, off.
R[9] = function()
    Up()
    local out = {}
    S.Popup(En("popup", S.NAME))
    Res(out, "the Loader's popup (a nameless frame made at its load) stays English, in its own font", Seen(S.popup.msg) == En("popup", S.NAME)
        and not CyrFont(S.popup.msg) and Seen(S.popup.btn) == T.ok, tostring(Seen(S.popup.msg)))
    S.Popup(T.missing)
    Res(out, "a popup with no data stays whole English", Seen(S.popup.msg) == T.missing, tostring(Seen(S.popup.msg)))
    S.InfoShow("12")
    Res(out, "the info box: header and key ours, the value a number", Seen(S.info.title) == UK.info and Seen(S.info.key) == UK.infoKey
        and Seen(S.info.value) == "12", Show({ Seen(S.info.title), Seen(S.info.key), Seen(S.info.value) }))
    M.key(true)
    local held = { Seen(S.info.title), Seen(S.info.key) }
    M.key(false)
    Res(out, "hold key: English while held, ours after", held[1] == T.info and held[2] == T.infoKey and Seen(S.info.title) == UK.info, Show(held))
    Uadd("off")
    S.InfoShow("3") S.Popup(En("popup", S.NAME))
    local off = { Seen(S.info.title), CyrFont(S.info.title) }
    Uadd("on")
    S.InfoShow("3") S.Popup(En("popup", S.NAME)) M.wait(0.1)
    Res(out, "off: English and the old font; on: ours", off[1] == T.info and not off[2]
        and Seen(S.info.title) == UK.info, Show(off))
    return out
end

-- Combat: messages, bars, prints and a popup made in a fight raise no error and are whole English or whole ours.
R[11] = function()
    Up()
    local out = {}
    H.combat = true
    local ok, err = pcall(function()
        S.Message(En("msg", "Wobblefire")) S.Message(T.emph, true) S.Bars:Start(En("bar", "Wobblefire")) S.InfoShow("7")
        S.Popup(En("popup", S.NAME)) M.say(T.say) M.wait(0.2)
    end)
    local fine = { Seen(S.Messages.last), Seen(S.info.title) }
    local whole = (fine[1] == En("msg", "Wobblefire") or fine[1] == Ua("msg", "Wobblefire")) and (fine[2] == T.info or fine[2] == UK.info)
    Res(out, "combat: a message, a bar, an info box, a print and a popup raise no error, each whole English or whole ours", ok and whole and ns.On(),
        tostring(err) .. " | " .. Show(fine))
    Res(out, "combat: no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.3)
    S.Bars:Stop(En("bar", "Wobblefire"))
    M.build() M.wait(0.3)
    Res(out, "combat over: ours again", Same(Board(), BoardWant("uk")), Show(Board()))
    Uadd("off")                                          -- turned on in a fight: ours when the fight ends
    H.combat = true
    Uadd("on")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.3)
    S.LdbTip()                                           -- off gave the shown tooltip its English: filled again on enter
    Res(out, "turned on in a fight: ours when the fight ends", Same(Board(), BoardWant("uk")), Show(Board()))
    return out
end

R[13] = function()
    Up()
    local mt = getmetatable(ns.BW)
    setmetatable(ns.BW, { __index = function() error("bw: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.BW, mt)
    M.wait(0.3) S.Message(En("msg")) M.build() M.wait(0.1)
    local b = Board()
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Same(b, BoardWant("en")),
        tostring(ns.On()) .. " | " .. Show(b))
end

-- Box cases: texts with marks our fonts may lack, and one 250-character text, each through the info box title.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "Tools/CombatTimer.lua:502", text = M.BOX_LONG }
