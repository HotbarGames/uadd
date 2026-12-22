-- Steps 9 and 10 of flow_gb.lua (the shared notice), split off for the file budget. Run right after flow_gb.lua; it adds
-- R[9], R[10] and uses that file's helpers (M._). Notices: one SetText of every owner's lines joined "\n", each
-- |cffRRGGBB..|r (lesson 6: each part; one unknown part keeps the whole LINE English, never a mix).
local H = HARNESS
local M = H.gb
local R, X = M.R, M._
local COL = "ff8800"

local function Col(s) return GlowingBarsStandIn.Col(COL, s) end
-- The party lines (NOTICE_PARTY, NOTICE_PARTY_COUNT), built as NoticesService.listLines does: string.format of the
-- template with the spell's name and the members' names joined ", " (UnitName: one word each), or their count over 5.
-- M.PARTY: the real templates (flow_gb.py reads them from the installed addon at run time) with the module's real
-- Ukrainian; none: made-up ones of the same shape.
local function Party()
    local P, ns = M.PARTY, X.ns
    local function Key(en) return "Code." .. X.U.Hash(en) end
    if not P then
        P = { party = "%s wobbles on: %s", count = "%s wobbles on %d gizmos" }
        ns.GB[Key(P.party)], ns.SORT[Key(P.party)] = "%s хитається в: %s", "nf"
        ns.GB[Key(P.count)], ns.SORT[Key(P.count)] = "%s хитається, гаджетів: %d", "nv"
    end
    return P, ns.GB[Key(P.party)], ns.GB[Key(P.count)]
end
local function Cases()
    local S, T, UK, IT, SP = X.S, X.T, X.UK, X.IT, X.SP
    local P, uP, uC = Party()
    local f = string.format
    return {
        party = { Col(f(P.party, "Wobble Bolt", "Bob, Tomas, Zed")), Col(f(uP, SP["Wobble Bolt"], "Bob, Tomas, Zed")) },
        partyOne = { Col(f(P.party, "Gizmo Strike", "Bob")), Col(f(uP, SP["Gizmo Strike"], "Bob")) },
        partyCount = { Col(f(P.count, "Wobble Bolt", 7)), Col(f(uC, SP["Wobble Bolt"], 7)) },
        partyUnknown = { Col(f(P.party, "Gizmo Zap", "Bob, Tomas")), nil },
        partyGlued = { Col(f(P.party, "Wobble Bolt", "Bob, wobbly gizmo")), nil },
        partySpace = { Col(f(P.party, "Wobble Bolt", "Bob, Zorp Blatter")), nil },      -- no player's name has a space
        partyCountUnknown = { Col(f(P.count, "Gizmo Zap", 6)), nil },
        low = { Col(T.low .. ": Quix potion (0)"), Col(UK.low .. ": " .. IT["Quix potion"] .. " (0)") },
        lowN = { Col(T.low .. ": Quix potion (12)"), Col(UK.low .. ": " .. IT["Quix potion"] .. " (12)") },
        lowUnknown = { Col(T.low .. ": Zorp powder (3)"), nil },
        buff = { Col(T.buff .. ": Wobble Bolt"), Col(UK.buff .. ": " .. SP["Wobble Bolt"]) },
        buffUnknown = { Col(T.buff .. ": Gizmo Zap"), nil },
        typeOnly = { Col(T.cd), Col(UK.cd) },
        custom = { Col(T.custom), nil },
        other = { Col(T.other), nil, "WobblyOtherAddon" },     -- a line of another addon of the author, in the same SetText
        one = { Col(T.buff .. ": Wobble Bolt,") .. " " .. Col("Gizmo Strike"),
                Col(UK.buff .. ": " .. SP["Wobble Bolt"] .. ",") .. " " .. Col(SP["Gizmo Strike"]) },
        oneUnknown = { Col(T.buff .. ": Wobble Bolt,") .. " " .. Col("Gizmo Zap"), nil },
    }
end
X.NoticeCases = Cases                              -- for step 15 (flow_gb_player.lua)
local ORDER = { "low", "buff", "buffUnknown", "typeOnly", "custom", "other", "one", "oneUnknown", "lowUnknown", "lowN",
    "party", "partyOne", "partyCount", "partyUnknown", "partyGlued", "partySpace", "partyCountUnknown" }
local function Show(lines)
    local en = {}
    for i, k in ipairs(lines) do en[i] = { owner = k[3] or "GlowingBars", text = k[1] } end
    return X.S.Notice(en):GetText()
end
local function Want(lines)
    local out = {}
    for i, k in ipairs(lines) do out[i] = k[2] or k[1] end
    return table.concat(out, "\n")
end
local function Pick(names)
    local c, lines = Cases(), {}
    for i, n in ipairs(names) do lines[i] = c[n] end
    return lines
end

R[9] = function()
    local out, S = {}, X.S
    for _, n in ipairs(ORDER) do
        local lines = Pick({ n })
        S.Notice({ "start" })
        M.wait(0.05)
        local got = Show(lines)
        X.Res(out, "notice " .. n .. ": " .. (lines[1][2] and "ours" or "whole line English"), got == Want(lines), got)
    end
    local lines = Pick(ORDER)
    local got = Show(lines)
    local gotLines, wantLines, bad = {}, {}, {}
    for l in (got .. "\n"):gmatch("(.-)\n") do gotLines[#gotLines + 1] = l end
    for l in (Want(lines) .. "\n"):gmatch("(.-)\n") do wantLines[#wantLines + 1] = l end
    for i, l in ipairs(wantLines) do if gotLines[i] ~= l then bad[#bad + 1] = ORDER[i] .. "=" .. tostring(gotLines[i]) end end
    X.Res(out, "one SetText of all lines (other addon's and a player's among them): each line whole ours or whole English",
        got == Want(lines), table.concat(bad, " ; "))
    X.Res(out, "the notice text is drawn in a Cyrillic font", X.CyrFont(WowkitNotices.text), "")
    return out
end

R[10] = function()
    local out, lines, S = {}, Pick(ORDER), X.S
    Show(lines)
    M.key(true)
    local held = WowkitNotices.text:GetText()
    M.key(false)
    local en = {}
    for i, k in ipairs(lines) do en[i] = k[1] end
    X.Res(out, "notice: hold key gives the exact English back", held == table.concat(en, "\n"), held)
    X.Res(out, "notice: ours again on release", WowkitNotices.text:GetText() == Want(lines), WowkitNotices.text:GetText())
    X.Uadd("off")
    local off = WowkitNotices.text:GetText()
    local font = X.CyrFont(WowkitNotices.text)
    Show(lines)
    local again = WowkitNotices.text:GetText()
    X.Uadd("on")
    X.Res(out, "notice: off gives the exact English back, the font too, and a new SetText stays English",
        off == table.concat(en, "\n") and not font and again == table.concat(en, "\n"), off)
    X.Res(out, "notice: on, ours again", WowkitNotices.text:GetText() == Want(lines), WowkitNotices.text:GetText())
    -- 200 changes (the addon sets it at each tick): the last one is shown right
    local last
    for i = 1, 200 do last = S.Notice({ Col(X.T.low .. ": Quix potion (" .. i .. ")") }):GetText() end
    X.Res(out, "notice: 200 SetText calls, the last one is ours", last == Col(X.UK.low .. ": " .. X.IT["Quix potion"] .. " (200)"), last)
    return out
end
