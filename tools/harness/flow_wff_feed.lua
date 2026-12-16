-- The "feed" check of flow_wff.py (Feed.lua, lessons 6, 31): the Live Feed's achievement and rank lines, drawn as the
-- addon's LiveFeed.lua EntryLine draws them (the event colour closed around each white slot, opened again after).
-- The two templates' English and one rank name of ours are the addon's real rows, read by Python from the installed addon
-- at run time and passed in (never written here); the rest is made up. M.feed(ach, rank, known) returns a list of
-- {name, ok, detail}. The rank row (known) is also the made-up player's name that is one of our rows (lesson 13).
local H = HARNESS
local M = H.wff

local GOLD, GREEN, GREY = "ffffc15a", "ff6fd36f", "ff888888"
local MISSING = "Wobbly Gizmo"           -- a slot with no row of ours

local function Key(en) return "Code." .. UADD.Hash(en) end
local function White(s) return "|cffffffff" .. s .. "|r" end
local function Cyr(fs) local p = fs:GetFont() return p and UADD.IsCyrFont(p) and true or false end

-- One feed line as the addon builds it: stamp (nil: the time hidden), who, the sentence, its colour.
local function Entry(stamp, who, sentence, color, whoColor)
    color = color or GOLD
    local head = stamp and ("|c" .. GREY .. stamp .. "|r  |c" .. color .. "-|r  ") or ("|c" .. color .. "-|r  ")
    local inner = sentence:gsub("|c(%x%x%x%x%x%x%x%x)(.-)|r", function(c, body) return "|r|c" .. c .. body .. "|r|c" .. color end)
    return head .. "|c" .. (whoColor or GREEN) .. who .. "|r " .. "|c" .. color .. inner .. "|r"
end

function M.feed(ach, rank, known)
    local ns, out, Res = H.ns.UADD_WoWForeverFitness, {}, M.Res
    local W = ns.Words
    local achUk, rankUk, knownUk = ns.WFF[Key(ach)], ns.WFF[Key(rank)], ns.WFF[Key(known)]
    if type(achUk) ~= "string" or type(rankUk) ~= "string" or type(knownUk) ~= "string" then
        return Res(out, "our rows are in the data", false, tostring(achUk) .. " " .. tostring(rankUk) .. " " .. tostring(knownUk))
    end
    local function Fill(tpl, x) return (tpl:gsub("%%s", function() return White(x) end)) end
    local function T(en) W.Forget() return W.Translate(en) end
    local function Is(name, en, want)
        local got = T(en)
        Res(out, name, got == want, tostring(got))
    end
    local achEn, achUa = Entry("14:03", "Quix", Fill(ach, known)), Entry("14:03", "Quix", Fill(achUk, knownUk))
    local rankEn, rankUa = Entry("09:15", "Zed-Stitches", Fill(rank, known)), Entry("09:15", "Zed-Stitches", Fill(rankUk, knownUk))
    local gapEn = Entry("14:05", "Quix", Fill(ach, MISSING))
    local otherEn = Entry("14:06", "Quix", "wobbled " .. White("12") .. " gizmos")      -- another kind: stays as drawn

    -- one line alone
    Is("an achievement line: ours whole", achEn, achUa)
    Is("a rank line: ours whole", rankEn, rankUa)
    Is("the time hidden (pop-out option)", Entry(nil, "Quix", Fill(ach, known)), Entry(nil, "Quix", Fill(achUk, knownUk)))
    Is("the pop-out's colours", Entry("14:03", "Quix", Fill(ach, known), GOLD, GOLD), Entry("14:03", "Quix", Fill(achUk, knownUk), GOLD, GOLD))
    Is("a weekday in the time: ours", Entry("Mon 14:03", "Quix", Fill(ach, known)), Entry("Пн 14:03", "Quix", Fill(achUk, knownUk)))
    Is("a slot with no row of ours: whole English", gapEn, nil)
    Is("a rank with no row of ours: whole English", Entry("09:15", "Quix", Fill(rank, MISSING)), nil)
    local you = ns.WFF[Key("You")]           -- its own word for the player: ours only by its exact row
    if type(you) == "string" then
        Is("its word for the player, by its row, the verb in the second person, next to a name",
            Entry("14:03", "You", Fill(ach, known)) .. "\n" .. achEn .. "\n" .. Entry("09:15", "You", Fill(rank, known)),
            Entry("14:03", you, Fill("здобуваєте досягнення %s", knownUk)) .. "\n" .. achUa .. "\n"
                .. Entry("09:15", you, Fill("отримуєте ранг %s", knownUk)))
    end
    -- lesson 13: a player named like a row of ours (the rank row) keeps the name, taken by its place after the dash
    Is("a name that is one of our rows: kept as typed", Entry("09:15", known, Fill(rank, known)), Entry("09:15", known, Fill(rankUk, knownUk)))
    Is("a name that is one of our rows, a line of another kind in our words: whole English", Entry("09:15", known, known), nil)
    Is("a name that is one of our rows, in a feed", achEn .. "\n" .. Entry("09:15", known, Fill(rank, known)),
        achUa .. "\n" .. Entry("09:15", known, Fill(rankUk, knownUk)))
    Is("a name in small letters: whole English", Entry("14:03", "quix wobble", Fill(ach, known)), nil)
    Is("a name with English glued on: whole English", Entry("14:03", "Quix - wobble", Fill(ach, known)), nil)
    Is("a time with an English word not a weekday: whole English", Entry("14:03 PM", "Quix", Fill(ach, known)), nil)
    Is("the slot in another colour: whole English", (achEn:gsub("|cffffffff", "|cff1eff00")), nil)
    Is("the verb with no slot: whole English", Entry("14:03", "Quix", (ach:gsub("%%s", ""))), nil)
    -- many lines: each feed line alone
    local feedEn = table.concat({ achEn, gapEn, otherEn, rankEn }, "\n")
    local feedUa = table.concat({ achUa, gapEn, otherEn, rankUa }, "\n")
    Is("a feed: our lines ours, the rest as drawn", feedEn, feedUa)
    Is("a feed with no line of ours: English", gapEn .. "\n" .. otherEn, nil)
    Is("a text with a line that is no feed line: English", achEn .. "\nWobble the gizmo", nil)
    -- a long feed (150 lines, past Words.lua's cap): ours, in under 5 ms
    local longEn, longUa = {}, {}
    for i = 1, 150 do
        local odd = i % 3 == 0
        longEn[i] = odd and gapEn or achEn
        longUa[i] = odd and gapEn or achUa
    end
    longEn, longUa = table.concat(longEn, "\n"), table.concat(longUa, "\n")
    local clock = os and os.clock
    local t0 = clock and clock() or 0
    local got = W.Translate(longEn)
    local ms = clock and (clock() - t0) * 1000 or 0
    Res(out, "a long feed (" .. #longEn .. " bytes): ours, under 5 ms", got == longUa and ms < 5, string.format("%.2f ms %s", ms, tostring(got == longUa)))
    Res(out, "a 10 KB odd text: English", W.Translate("|c" .. string.rep("-|r  |", 2000)) == nil, "")

    -- on screen: the Live Feed window and the main window's feed tab
    local win = _G.WFF_LiveFeedWindow or CreateFrame("Frame", "WFF_LiveFeedWindow", UIParent)
    local child = CreateFrame("Frame", nil, win)
    local fs = child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    W.Forget() ns.Screen.W.Forget()
    M.wait(0.3)
    fs:SetText(feedEn)
    M.wait(0.3)
    Res(out, "the window: ours, in a Cyrillic font", fs:GetText() == feedUa and Cyr(fs), fs:GetText())
    M.key(true)
    local held = fs:GetText()
    M.key(false)
    Res(out, "the window: English while held, ours on release", held == feedEn and fs:GetText() == feedUa, held)
    M.Uadd("off")
    local off = fs:GetText()
    fs:SetText(feedEn)
    M.wait(0.3)
    local offAgain = fs:GetText()
    M.Uadd("on")
    M.wait(0.5)
    Res(out, "the window: English when off, ours when on", off == feedEn and offAgain == feedEn and fs:GetText() == feedUa, off)
    fs:SetText(gapEn)
    M.wait(0.3)
    Res(out, "the window: a line with no row of ours stays English", fs:GetText() == gapEn, fs:GetText())
    fs:SetText(longEn)
    M.wait(0.3)
    Res(out, "the window: a long feed ours", fs:GetText() == longUa, #(fs:GetText() or ""))
    local tab = CreateFrame("Frame", nil, WFF_MainFrame):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    M.wait(0.3)
    tab:SetText(feedEn)
    M.wait(0.3)
    Res(out, "the main window's feed tab: ours", tab:GetText() == feedUa, tab:GetText())
    win:Hide()
    return out
end
