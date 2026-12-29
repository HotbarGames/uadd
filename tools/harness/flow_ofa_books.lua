-- Step 28 of flow_ofa.py: lines OneForAll 6.13.0 builds (UADD_OneForAll/Books.lua, Routed.lua's heads, Screen.lua's
-- root; lessons 6, 9, 12, 29, 56, 84), each built as the pinned 6.13.0 code builds it:
--   UI/Books.lua:41    the book tooltip's name line: bookName(book) (tooltip only; on its window by the row)
--   UI/Books.lua:42    the book tooltip: (ZN(book.zone) or "?") .. (book.subzone and (" - " .. book.subzone) or "")
--   UI/Books.lua:61    format(L["Server completion flag: %s"], L["yes" / "no"])
--   UI/Books.lua:273   a book row's name: bookName(book) on a font string of the row (row.book = book)
--   UI/QuestPrep.lua   the frame "OneForAllQuestPrep", its title format(L["Quest preparation: %s"], <dungeon>),
--                      :338 its zone headers (r.e nil): (L["Here"] .. ": " or "") .. mapName(e.zone)
--   UI/Search.lua      a hit's second line: format(L["Quest, %s"] / L["Key, %s"], <dungeon>)
--   UI/TrackerQuests.lua:145 L["Quests"] .. " - " .. <dungeon>; :163 "|cff59ff66" .. L["Ready to turn in"] .. "|r" ..
--                      "|cffb0b0b0 - " .. <place> .. "|r"; :166 "|cff66ccff" .. format(L["Accept: %s"], <quest>) ..
--                      ("\n" .. <place>) .. "|r"; a place as FLT.PlaceText takes it ("<npc>, <zone>", ", inside <d>")
-- All parts known: whole Ukrainian; one unknown: whole English. On the screen: held, off: the English; on: ours.
-- Cost (lesson 12, 84): a dashed line of another addon asks no route and passes no gate; a book line that missed
-- asks nothing on its next fill.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd, Cyr = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd, h.Cyr

R.books = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local A = UADD.UALL
    local was = { Zone = A.Zone, Item = A.Item, Text = A.Text, Npc = A.Npc, Quest = A.Quest }
    local ZONES = { ["Elwynn Forest"] = "Елвінський ліс", ["Tower of Azora"] = "Вежа Азори",
        ["Gizmo Keep"] = "Твердиня гаджетів", ["Sprocket Hall - Upper Ward"] = "Зала зубчиків — Верхня палата",
        ["Wailing Caverns"] = "Печери Стенань", ["Gizmo Keep - Cog Wing"] = "Твердиня гаджетів — Крило зубців" }
    local BOOK, BOOK_UK = "Plonkus' Collected Works", "Зібрані праці Плонкуса"
    local NPCS = { ["Plonk Wobbler"] = "Плонк Хиткий" }
    local QUESTS = { ["The Wobbly Quest"] = "Хитке завдання" }
    local calls = 0
    A.Zone = function(n) calls = calls + 1 return ZONES[n] end
    local LONG, LONG_UK = "Plonkus' Long Guide", "Довжелезний посібник Плонкуса з догляду за гаджетами"
    A.Item = function(n)
        calls = calls + 1
        if n == BOOK then return BOOK_UK elseif n == LONG then return LONG_UK end
        return nil
    end
    A.Text = function() calls = calls + 1 return nil end
    A.Npc = function(n) calls = calls + 1 return NPCS[n] end
    A.Quest = function(_, n) calls = calls + 1 return QUESTS[n] end
    local dungeons, books = rawget(OneForAll, "DUNGEONS"), rawget(OneForAll, "BOOKS")
    OneForAll.DUNGEONS = { { name = "Gizmo Keep" }, { name = "Wobbly Keep" } }
    OneForAll.BOOKS = {
        { name = BOOK, itemId = 1, zone = "Elwynn Forest", subzone = "Tower of Azora" },
        { name = "Wobbly Tome", itemId = 2, zone = "Elwynn Forest", subzone = "Wobbly Nook" },
        { name = "Gizmo Primer", itemId = 3, zone = "Sprocket Hall", subzone = "Upper Ward" },
        { name = "Wobbly Atlas", itemId = 4, zone = "Wobbly Fields", subzone = "Tower of Azora" },
        { name = "Plain Tome", itemId = 5, zone = "Elwynn Forest" },
        { name = "Odd Tome", itemId = 6, zone = "Wobbly Fields" },
        { name = "Comma Tome", itemId = 7, zone = "Elwynn Forest", subzone = "Gizmo Keep, Tower of Azora" },
    }
    ns.Words.Forget()
    UADD.NameForget()
    local T = ns.Words.Translate
    local Tip = ns.Chat.TipTranslate
    local function O(en) return ns.OFA[Key(en)] end
    local function F(en, ...) local t = O(en) return t and string.format(t, ...) end
    local function Is(name, en, want, fn)
        local got = (fn or T)(en)
        Res(out, name, want ~= false and got ~= nil and got == want or (want == false and got == nil), Plain(got or en))
    end
    -- the book tooltip's place line
    Is("book tip: a zone and its subzone, each through the Zone route", "Elwynn Forest - Tower of Azora",
        "Елвінський ліс - Вежа Азори")
    Is("book tip: a line the Zone route names whole", "Sprocket Hall - Upper Ward", "Зала зубчиків — Верхня палата")
    Is("book tip: a subzone of two places, each through the Zone route", "Elwynn Forest - Gizmo Keep, Tower of Azora",
        "Елвінський ліс - Твердиня гаджетів, Вежа Азори")
    Is("book tip: a subzone no source has: whole English", "Elwynn Forest - Wobbly Nook", false)
    Is("book tip: a zone no source has: whole English", "Wobbly Fields - Tower of Azora", false)
    -- its name line and a zone alone (a book with no subzone): on its tooltip only
    Is("book tip: its name, the Item route", BOOK, BOOK_UK, Tip)
    Is("book tip: a zone alone, the Zone route", "Elwynn Forest", "Елвінський ліс", Tip)
    Is("book tip: a book no source has: whole English", "Wobbly Tome", false, Tip)
    Is("book tip: a zone alone no source has: whole English", "Wobbly Fields", false, Tip)
    Is("its window: a book's name by its words alone stays English (only its row)", BOOK, false)
    -- its server flag line (the head Routed.lua lacked: "Server completion flag: no" stayed English)
    Is("book tip: the server flag, no", "Server completion flag: no", F("Server completion flag: %s", O("no")))
    Is("book tip: the server flag, yes", "Server completion flag: yes", F("Server completion flag: %s", O("yes")))
    local gate = {}
    for _, s in ipairs({ "Elwynn Forest - Tower of Azora", "Server completion flag: no", "Server completion flag: yes",
        BOOK, "Plain Tome", "Elwynn Forest" }) do
        if not ns.Words.Maybe(s) then gate[#gate + 1] = s end
    end
    Res(out, "tooltips: the gate lets its new lines in", #gate == 0, table.concat(gate, " | "))
    -- cost (lessons 12, 84): another addon's dashed lines ask no route and pass no gate; a missed book line, refilled,
    -- asks nothing
    local cost = {}
    for _, s in ipairs({ "Thrall - Mograine", "Wailing Caverns - Mutanus the Devourer", "Elwynn Forest - Gizmo" }) do
        calls = 0
        local got = T(s)
        if got ~= nil or calls ~= 0 or ns.Words.Maybe(s) then
            cost[#cost + 1] = s .. ": " .. tostring(calls) .. " route calls, " .. Plain(got or "nil")
        end
    end
    T("Elwynn Forest - Wobbly Nook") Tip("Wobbly Tome")
    calls = 0
    for _ = 1, 5 do T("Elwynn Forest - Wobbly Nook") Tip("Wobbly Tome") Tip("Elwynn Forest - Wobbly Nook") end
    if calls ~= 0 then cost[#cost + 1] = "a missed book line refilled 5 times: " .. calls .. " route calls" end
    Res(out, "cost: other dashed lines ask no route; a missed book line is not asked again", #cost == 0,
        table.concat(cost, " | "))
    -- its dungeon lines: the dungeon one of its own, through the Zone route; a wing whole
    Is("quest prep: its title", "Quest preparation: Gizmo Keep", F("Quest preparation: %s", "Твердиня гаджетів"))
    Is("search: a quest's dungeon", "Quest, Gizmo Keep", F("Quest, %s", "Твердиня гаджетів"))
    Is("search: a key's dungeon", "Key, Gizmo Keep", F("Key, %s", "Твердиня гаджетів"))
    Is("search: a wing, whole", "Quest, Gizmo Keep: Cog Wing", F("Quest, %s", "Твердиня гаджетів — Крило зубців"))
    Is("quest prep: a dungeon no source has: whole English", "Quest preparation: Wobbly Keep", false)
    Is("search: no dungeon of its own: whole English", "Quest, Wobbly Gizmo", false)
    -- its Library Books page's second NPC (UI/Books.lua :118)
    local FOUR = "Set 4 and the 35 book reward: %s"
    Is("books: who takes set 4", FOUR:format("Plonk Wobbler"), F(FOUR, "Плонк Хиткий"))
    Is("books: an NPC no source has: whole English", FOUR:format("Wobbly Plonker"), false)
    -- its quest tracker
    local QH = O("Quests")
    Is("tracker: its title with the dungeon", "Quests - Gizmo Keep", QH and (QH .. " - Твердиня гаджетів"))
    Is("tracker: its title with a wing", "Quests - Gizmo Keep: Cog Wing",
        QH and (QH .. " - Твердиня гаджетів — Крило зубців"))
    Is("tracker: its title, a dungeon no source has: whole English", "Quests - Wobbly Keep", false)
    local RD, GR, BL = "|cff59ff66", "|r|cffb0b0b0 - ", "|cff66ccff"
    local RT = O("Ready to turn in")
    Is("tracker: ready, an NPC and a zone", RD .. "Ready to turn in" .. GR .. "Plonk Wobbler, Elwynn Forest|r",
        RT and (RD .. RT .. GR .. "Плонк Хиткий, Елвінський ліс|r"))
    -- "inside %s" has no word of ours yet (enUS draws it from its data): whole English until it has one
    Is("tracker: ready, an NPC inside a dungeon", RD .. "Ready to turn in" .. GR .. "Plonk Wobbler, inside Gizmo Keep|r",
        RT and F("inside %s", "Твердиня гаджетів") and (RD .. RT .. GR .. "Плонк Хиткий, "
            .. F("inside %s", "Твердиня гаджетів") .. "|r") or false)
    Is("tracker: ready, an NPC no source has: whole English",
        RD .. "Ready to turn in" .. GR .. "Wobbly Plonker, Elwynn Forest|r", false)
    Is("tracker: ready, a zone no source has: whole English",
        RD .. "Ready to turn in" .. GR .. "Plonk Wobbler, Wobbly Fields|r", false)
    Is("tracker: ready, a tail in brackets: whole English",
        RD .. "Ready to turn in" .. GR .. "Plonk Wobbler, Elwynn Forest (upstairs)|r", false)
    local AQ = F("Accept: %s", "Хитке завдання")
    Is("tracker: accept, the quest alone", BL .. "Accept: The Wobbly Quest|r", AQ and (BL .. AQ .. "|r"))
    Is("tracker: accept, the quest and its place", BL .. "Accept: The Wobbly Quest\nPlonk Wobbler, Elwynn Forest|r",
        AQ and (BL .. AQ .. "\nПлонк Хиткий, Елвінський ліс|r"))
    Is("tracker: accept, a quest no source has: whole English", BL .. "Accept: The Wobbly Gizmo|r", false)
    Is("tracker: accept, a place no source has: whole English",
        BL .. "Accept: The Wobbly Quest\nWobbly Plonker, Elwynn Forest|r", false)
    -- on the screen: a book row's name (by its row's book), its zone column and a loose label with the same name;
    -- the quest prep window's zone headers (by their row: a header, r.e nil) and a step row with the same zone
    local f = CreateFrame("Frame", "OneForAllQuestPrep", UIParent)
    f:SetSize(300, 200)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.child = CreateFrame("Frame", nil, f)
    local function PrepRow(e)
        local r = CreateFrame("Button", nil, f.child)
        r.e = e
        r.title = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        return r.title
    end
    local here, bare, step, odd = PrepRow(nil), PrepRow(nil), PrepRow({ zone = 1 }), PrepRow(nil)
    local HERE_EN, HERE_UK = "Here: Elwynn Forest", O("Here") and (O("Here") .. ": Елвінський ліс")
    local main = rawget(_G, "OneForAllFrame") or UIParent
    local function Row(book)
        local r = CreateFrame("Button", nil, main)
        r.book = book
        r.statusText = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        local n = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        return r, n
    end
    local _, na = Row({ name = BOOK, itemId = 1, zone = "Elwynn Forest" })
    local _, nb = Row({ name = "Wobbly Tome", itemId = 2, zone = "Elwynn Forest" })
    local _, nl = Row({ name = LONG, itemId = 8, zone = "Elwynn Forest" })  -- UI/Books.lua: 300 wide, no wrap
    for _, fs in ipairs({ na, nl }) do fs:SetWidth(300) fs:SetWordWrap(false) end
    local loose = CreateFrame("Frame", nil, main):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local QP, QP_EN = F("Quest preparation: %s", "Твердиня гаджетів"), "Quest preparation: Gizmo Keep"
    local function Rows(want, t, hw, bw)
        return na:GetText() == want and nb:GetText() == "Wobbly Tome" and loose:GetText() == BOOK and title:GetText() == t
            and here:GetText() == hw and bare:GetText() == bw and step:GetText() == "Elwynn Forest"
            and odd:GetText() == "Wobbly Fields"
    end
    local function RowsText()
        local t = {}
        for _, fs in ipairs({ na, nb, loose, title, here, bare, step, odd }) do t[#t + 1] = Plain(fs:GetText() or "nil") end
        return table.concat(t, " | ")
    end
    -- its Dungeons and Raids list's column heads (UI/Dungeons.lua headerCol, 6.13.0; the owner's shot of 2026-12-11:
    -- "Dungeon", "Key", "Quests", "Prepare" stayed English): ours within its column, room left for a sort arrow, its
    -- holder as wide as ours (its layout reads it); a column too narrow for ours: English
    -- placed as headerCol places it (after the call: LEFT 10, or RIGHT at -4 less its arrow), its arrow made after
    -- the call on a sortable column; its room read the next frame (lesson 5 again, 2026-12-20)
    local function HeadCol(w, arrow, right)
        local b = CreateFrame("Button", nil, main)
        b:SetSize(w, 22)
        local hd = OneForAll.UI.SmallCaps(b, "Quests", 12, 9, { 1, 0.8, 0.2 })
        if right then hd:SetPoint("RIGHT", b, "RIGHT", -4 - (arrow and 16 or 0), 0) else hd:SetPoint("LEFT", 10, 0) end
        if arrow then b.arrow = b:CreateTexture(nil, "OVERLAY") b.arrow:SetSize(12, 12) b.arrow:Show() end
        return hd
    end
    local function Ours(hd)                          -- a shown twin piece in Cyrillic, its English letters hidden
        for _, r in ipairs(UADD.Regions(hd)) do if r:IsShown() then return false end end
        for _, k in ipairs(UADD.Children(hd)) do
            for _, r in ipairs(k:IsShown() and UADD.Regions(k) or {}) do
                if r:IsShown() and Cyr(r:GetText()) then return true end
            end
        end
        return false
    end
    local wide, narrow, open = HeadCol(120), HeadCol(30), HeadCol(30, true, true)
    local enW = narrow:GetWidth()
    M.wait(0.1)
    Res(out, "column heads: ours within its column, its holder as wide as ours; a narrow one English",
        Ours(wide) and wide:GetWidth() > enW and not Ours(narrow), ("%s %.1f / %.1f"):format(tostring(Ours(wide)),
        wide:GetWidth(), enW))
    Res(out, "column heads: right-aligned, as wide as it likes (headerCol's room 999, its free space on its left)",
        Ours(open), ("%.1f"):format(open:GetWidth()))
    -- its sort arrow (16) only on a column that has one: room for ours without it, not with it
    local ukW = wide:GetWidth()
    local noArrow, arrowed = HeadCol(ukW + 10 + 4 + 8), HeadCol(ukW + 10 + 4 + 8, true)
    M.wait(0.1)
    Res(out, "column heads: no sort arrow: its room is ours; one with an arrow too narrow: English",
        Ours(noArrow) and not Ours(arrowed), ("%s %s"):format(tostring(Ours(noArrow)), tostring(Ours(arrowed))))
    -- placed later than the next frame (its room not known yet): asked again, never a final no
    local late = HeadCol(120)
    late:ClearAllPoints()
    M.wait(0.1)
    local before = Ours(late)
    late:SetPoint("LEFT", 10, 0)
    M.wait(1.5)
    Res(out, "column heads: placed late: English until then, ours once its room is read", not before and Ours(late),
        ("%s %s"):format(tostring(before), tostring(Ours(late))))
    M.key(true)
    Res(out, "column heads: held, the English at its own width", not Ours(wide) and wide:GetWidth() == enW, "")
    M.key(false)
    Res(out, "column heads: released, ours again", Ours(wide) and wide:GetWidth() > enW, "")
    f:Show()
    title:SetText(QP_EN) na:SetText(BOOK) nb:SetText("Wobbly Tome") loose:SetText(BOOK) nl:SetText(LONG)
    here:SetText(HERE_EN) bare:SetText("Elwynn Forest") step:SetText("Elwynn Forest") odd:SetText("Wobbly Fields")
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "book rows: the Item route's name, in our font; an unknown book and a label that is no row English; "
        .. "its quest prep window a root", QP ~= nil and Rows(BOOK_UK, QP, here:GetText(), bare:GetText())
        and CyrFont(na) and CyrFont(title), RowsText())
    Res(out, "book rows: a name of ours its 300-wide box would cut stays English (lesson 5; the self-test of "
        .. "2026-12-11); one that fits is ours", nl:GetText() == LONG and na:GetText() == BOOK_UK,
        Plain(nl:GetText() or "nil") .. " | " .. Plain(na:GetText() or "nil"))
    Res(out, "quest prep: its zone headers through the Zone route (Here: too); a step row and an unknown zone English",
        HERE_UK ~= nil and Rows(BOOK_UK, QP, HERE_UK, "Елвінський ліс") and CyrFont(here) and CyrFont(bare), RowsText())
    M.key(true)
    Res(out, "held: the English", Rows(BOOK, QP_EN, HERE_EN, "Elwynn Forest"), RowsText())
    M.key(false)
    Uadd("off")
    Res(out, "off: the English", Rows(BOOK, QP_EN, HERE_EN, "Elwynn Forest"), RowsText())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", Rows(BOOK_UK, QP, HERE_UK, "Елвінський ліс"), RowsText())
    f:Hide()
    for k, v in pairs(was) do A[k] = v end
    OneForAll.DUNGEONS, OneForAll.BOOKS = dungeons, books
    ns.Words.Forget()
    UADD.NameForget()
    return out
end
