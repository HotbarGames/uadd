-- Step 15 of flow_bw.py (2026-12-20, the owner's look at the /bw window, lesson 105): a boss page's ability rows, the
-- boss tabs' list header and zone, the options page's glued lines.
--   * An ability row's label "<name> (|c........<short name>|r)": both parts asked, each alone (the name a game name,
--     the short name our common word, "+3" kept); one part unknown: the whole label English (lesson 6).
--   * Its role icons sit after the label, placed once by BigWigs at the English's width + 5: after ours they move to
--     ours, and back with the English (they were drawn over our letters).
--   * The list header is the server's name: a source has the word only in another sense (NO_WORD), so it stays English
--     though the route answers. A zone label (the instance a boss module is in) is the zone route's word.
--   * A line glued after spaces or a line break ("  " .. a slash command's line, "\n" .. its title) is ours.
-- The header and the two glued lines are the real texts, read from the installed addon by flow_bw_lw.py (never written
-- here); the rest is the stand-in's made-up English.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, Uadd, CyrFont, Seen, Key, Cyr, UK, SPUK = h.Res, h.Show, h.Uadd, h.CyrFont, h.Seen, h.Key, h.Cyr, h.UK, h.SPUK
local ZONE, ZONE_UK, HEAD_UK = "Wibblecrag Spire", "Шпиль Вібл", "довічно."
local BLUE = "|cFF3366FF"

local function Tag(name, tag) return name .. " (" .. BLUE .. tag .. "|r)" end
-- The x of the first icon's last anchor (BigWigs': LEFT of the label, + its width + 5).
local function IconX(row)
    local f = row:GetUserData("icons")[1].frame
    local n = f:GetNumPoints()
    local _, _, _, x = f:GetPoint(n)
    return x
end

R[15] = function()
    local out = {}
    local S, ns, T = M.S, M.ns, M.T
    if S.BWERR then return Res(out, "BigWigs: its real texts read from the installed addon", false, S.BWERR) end
    local W = S.BW
    if not W then return Res(out, "boss page rows", nil, "SKIP: BigWigs is not installed: no real header or glued line checked") end
    if not ns.On() then Uadd("on") end
    if not H.bwLoad("BigWigs_Options") or not S.AceGUI then
        return Res(out, "boss page rows", nil, "SKIP: the pinned BigWigs_Options libraries are not installed")
    end
    local R_ = UADD.UALL
    local zoneWas = R_.Zone
    local ZONES = { [ZONE] = ZONE_UK, [W.header] = HEAD_UK }       -- the header: a source's word in another sense
    R_.Zone = function(en) return ZONES[en] end
    ns.Words.Forget()
    local o = S.OpenOptions()
    S.SelectTab("raid")
    local g = o.tabs.children[1]
    local en = { Tag("Quixbolt", T.tab2), Tag("Quixbolt", "+3"), Tag("Quixbolt", T.tab2 .. ", +2"), Tag(S.NOSPELL, T.tab2),
        Tag(T.tab1, "+3") }
    local rows = S.AbilityRows(g, en)
    local enX = {}
    for i, row in ipairs(rows) do enX[i] = row.text:GetStringWidth() + 5 end
    local lines = { head = S.Line(g, W.header), zone = S.Line(g, ZONE), pull = S.Line(g, "  " .. W.slashPull),
        title = S.Line(g, "\n" .. W.slashTitle) }
    M.wait(0.4)
    local want = { Tag(SPUK.Quixbolt, UK.tab2), Tag(SPUK.Quixbolt, "+3"), Tag(SPUK.Quixbolt, UK.tab2 .. ", +2"), en[4],
        Tag(UK.tab1, "+3") }
    local seen = {}
    for i, row in ipairs(rows) do seen[i] = Seen(row.text) end
    Res(out, "ability rows: name and short name both ours, '+3' kept, one unknown part keeps the whole label English",
        seen[1] == want[1] and seen[2] == want[2] and seen[3] == want[3] and seen[4] == want[4] and seen[5] == want[5]
        and CyrFont(rows[1].text) and not CyrFont(rows[4].text), Show(seen))
    local x1, w1 = IconX(rows[1]), rows[1].text:GetStringWidth() + 5
    Res(out, "role icons: after our wider label, not over its letters", x1 == w1 and w1 > enX[1] and IconX(rows[4]) == enX[4],
        Show({ x1, w1, enX[1] }))
    Res(out, "the list header (the server's name) stays English though a source has a word for it",
        Seen(lines.head.label) == W.header and not CyrFont(lines.head.label), tostring(Seen(lines.head.label)))
    Res(out, "a zone label is the zone route's word", Seen(lines.zone.label) == ZONE_UK, tostring(Seen(lines.zone.label)))
    local pull, title = ns.BW[Key(W.slashPull)], ns.BW[Key(W.slashTitle)]
    Res(out, "lines glued after spaces or a line break: ours, the glue kept", Cyr(pull) and Cyr(title)
        and Seen(lines.pull.label) == "  " .. pull and Seen(lines.title.label) == "\n" .. title,
        Show({ Seen(lines.pull.label), Seen(lines.title.label) }))
    M.key(true)
    local held = { Seen(rows[1].text), IconX(rows[1]), rows[1].text:GetStringWidth() + 5 }   -- held: in our font still
    M.key(false)
    Res(out, "hold key: the English, its icons after it as drawn now", held[1] == en[1] and held[2] == held[3], Show(held))
    Uadd("off")
    local off = { Seen(rows[1].text), IconX(rows[1]), Seen(lines.pull.label), Seen(lines.zone.label) }
    Uadd("on")
    Res(out, "off: the English and the icons back where BigWigs put them", off[1] == en[1] and off[2] == enX[1]
        and off[3] == "  " .. W.slashPull and off[4] == ZONE, Show(off))
    R_.Zone = zoneWas
    S.CloseOptions()
    M.wait(0.2)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #h.Drawn() == 0, table.concat(h.Drawn(), "; "))
    return out
end
