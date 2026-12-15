-- Steps 4-9 of flow_fcr.py (helpers and steps 1-3 are in flow_fcr.lua; they are read through H.fcr).
local H = HARNESS
local M = H.fcr
local R, UK = M.R, M.UK
local Res, CyrFont, Uadd, Texts, Want, Is, Show, Fmt, Plural = M.Res, M.CyrFont, M.Uadd, M.Texts, M.Want, M.Is, M.Show, M.Fmt, M.Plural
local Tip1, Tip2, pop = M.Tip1, M.Tip2, M.pop
local S, U, ns, T, PRE
-- the stand-in's names are set by M.inject() (step 1); each step reads them again when it runs
local function Step(f)
    return function()
        S, U, ns, T, PRE = FitCraftStandIn, UADD, H.ns.UADD_FitCraft, FitCraftStandIn.T, FitCraftStandIn.PREFIX
        return f()
    end
end

-- 4: windows made later: the options on first open (tabs, a panel built when its tab is picked), the goal bar, and its
-- StaticPopupDialogs entry that is registered late
R[4] = Step(function()
    local out = {}
    S.Open() M.wait(0.2)
    local o = S.options
    Res(out, "options window, first open: its tabs, button and hint are ours",
        o.tabs[1]:GetText() == UK.tab and o.tabs[2]:GetText() == UK.goalTab and S.test:GetText() == UK.test and S.hint:GetText() == UK.tip,
        o.tabs[1]:GetText() .. " | " .. o.tabs[2]:GetText() .. " | " .. S.test:GetText() .. " | " .. S.hint:GetText())
    Res(out, "options window: a Cyrillic font on a tab, the button and the hint",
        CyrFont(o.tabs[1]:GetFontString()) and CyrFont(S.test:GetFontString()) and CyrFont(S.hint), "")
    S.OpenTab(2) M.wait(0.2)
    Res(out, "a panel built when its tab is first picked is ours", S.goalCheck:GetText() == UK.goalCheck and CyrFont(S.goalCheck), S.goalCheck:GetText())
    Res(out, "the player's own text in an edit box stays as typed", S.name:GetText() == "Zumbo", tostring(S.name:GetText()))
    local fs = S.Late() M.wait(0.2)
    Res(out, "the goal bar, made later, is ours", fs:GetText() == UK.late and CyrFont(fs), fs:GetText())
    return out
end)

-- 5: chat to the player is ours (prefix kept); chat to other players is never changed
R[5] = Step(function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    local n = #M.sent
    S.Announce(T.partyMsg)
    local last = M.sent[#M.sent]
    Res(out, "chat to the party goes out English, whole, though our words exist",
        #M.sent == n + 1 and last[1] == T.partyMsg and last[2] == "PARTY", last and last[1])
    local notice = M.say(string.format("%s: %s", "Zumbo", T.say))
    Res(out, "a print whose rest is not a whole text of ours stays whole English", notice == PRE .. "Zumbo: " .. T.say, notice)
    return out
end)

-- 6: tooltips
R[6] = Step(function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    S.bar:GetScript("OnEnter")(S.bar)
    local l1, l2, r2 = Tip1(), GameTooltipTextLeft2:GetText(), GameTooltipTextRight2:GetText()
    Res(out, "the goal bar's tooltip: its title and a plural double line are ours, the numbers untouched",
        l1 == UK.day and l2 == Fmt(UK.reps, 25):gsub("{.-}", "плонків") and r2 == "25 / 40", tostring(l1) .. " | " .. tostring(l2) .. " | " .. tostring(r2))
    GameTooltip:Hide()
    S.popup.link.inform:GetScript("OnEnter")(S.popup.link.inform)
    Res(out, "the Inform tooltip: its words ours, the chat line it shows stays English", Tip1() == UK.tip and Tip2() == T.partyMsg,
        tostring(Tip1()) .. " | " .. tostring(Tip2()))
    GameTooltip:Hide()
    return out
end)

-- 7: combat
R[7] = Step(function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), Want(UK)), Show(Texts()))
    return out
end)

-- 8: StaticPopups: the late one (options' delete) and the load-time one (a share offer); free names; hold and off
R[8] = Step(function()
    local out = {}
    S.Open()
    StaticPopup_Show("FITCRAFT_DELETE_WORKOUT", "Zumbo")
    M.wait(0.2)
    local shown, font = pop.text:GetText(), CyrFont(pop.text)
    M.key(true)
    local held = pop.text:GetText()
    M.key(false)
    local back = pop.text:GetText()
    Uadd("off")
    local off, offFont = pop.text:GetText(), CyrFont(pop.text)
    Uadd("on")
    StaticPopup_Hide("FITCRAFT_DELETE_WORKOUT")
    Res(out, "its late delete popup: ours, the typed name kept, a Cyrillic font", shown == Fmt(UK.delete, "Zumbo") and font, tostring(shown))
    Res(out, "its popup: English while held, ours on release", held == Fmt(T.delete, "Zumbo") and back == Fmt(UK.delete, "Zumbo"),
        tostring(held) .. " | " .. tostring(back))
    Res(out, "its popup: off gives the English and its font back", off == Fmt(T.delete, "Zumbo") and not offFont, tostring(off))
    StaticPopup_Show("FITCRAFT_SHARE_OFFER", "Zumbo", "Kicker")
    M.wait(0.2)
    local o, b1, b2 = pop.text:GetText(), pop.button1:GetText(), pop.button2:GetText()
    StaticPopup_Hide("FITCRAFT_SHARE_OFFER")
    Res(out, "the share offer (two free names, load-time): its text and its two buttons are ours",
        o == Fmt(UK.offer, "Zumbo", "Kicker") and b1 == UK.yes and b2 == UK.no, tostring(o) .. " | " .. tostring(b1) .. " | " .. tostring(b2))
    return out
end)

-- 9: plural counts, 1 / 2-4 / 5+ forms (also 11, 21, 22, 25)
R[9] = Step(function()
    local out, bad = {}, {}
    for _, n in ipairs({ 1, 2, 3, 4, 5, 11, 12, 21, 22, 25, 100, 101 }) do
        local got = S.Row(n, "plonks"):GetText()
        local want = n == 1 and Fmt(UK.repsOne, 1) or Fmt(UK.reps:gsub("{.-}", Plural(n, "плонк", "плонки", "плонків")), n)
        if got ~= want then bad[#bad + 1] = n .. ": " .. tostring(got) end
    end
    Res(out, "counts 1 / 3 / 25 (and 2 4 5 11 12 21 22 100 101) take the right form of the exercise", #bad == 0, table.concat(bad, "; "))
    Res(out, "the count row is in a Cyrillic font", CyrFont(S.popup.rows[1].text), "")
    local q = S.popup.queue
    q:SetText(Fmt(T.queue, 21)) M.wait(0.1)
    Res(out, "the queue text with a number (21) is ours", q:GetText() == Fmt(UK.queue, 21), q:GetText())
    S.Redraw()
    return out
end)
