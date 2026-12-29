-- Step 32 of flow_ofa.py: OneForAll's lines in a player's tooltip (UADD_OneForAll/PlayerTip.lua; lessons 6, 9, 12, 18,
-- 52), written by the pinned GearScore.lua's own code (flow_ofa_shapes.tip_code sets HARNESS.ofaAddLines from its
-- GS.SpecText, line and addLines, as a file of OneForAll's): the first time as new lines (AddLine, AddDoubleLine), and
-- again over the same lines by SetText on their font strings, when the player's gear came.
-- Also its map pin's dungeon and book lines and its trainer row's quest line, each by AddLine from its files.
-- One part unknown, held, off, other code's same text: whole English. Cleared: the game's own font back.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd, Cyr = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd, h.Cyr

local function L(i) return _G["GameTooltipTextLeft" .. i] end
local function Text(i) return L(i):GetText() end

R.playertip = function()
    local out = {}
    M.inject()
    local ns, S, T = H.ns.UADD_OneForAll, OneForAllStandIn, OneForAllStandIn.T
    local add = H.ofaAddLines
    if not add then return Res(out, "its player tooltip lines", nil, "SKIP: OneForAll is not installed") end
    local A, tip = UADD.UALL, GameTooltip
    local was = { Zone = A.Zone, Quest = A.Quest, Item = A.Item, Text = A.Text }
    local data, dungeons, books, oldTip = rawget(OneForAll, "TALENT_DATA"), rawget(OneForAll, "DUNGEONS"),
        rawget(OneForAll, "BOOKS"), T.tip
    local asked = 0
    local ZONES = { ["Gizmo Keep"] = "Твердиня гаджетів", ["Gizmo Keep - Cog Wing"] = "Крило зубців",
        ["Wobbly Nook"] = "Хиткий закуток" }
    A.Zone = function(n) asked = asked + 1 return ZONES[n] end
    A.Quest = function(_, n) asked = asked + 1 return n == "The Wobbly Quest" and "Хитке завдання" or nil end
    A.Item = function(n) asked = asked + 1 return n == "The Wobbly Quest" and "Не той шлях" or nil end
    A.Text = function() asked = asked + 1 return nil end
    OneForAll.TALENT_DATA = { [3] = { trees = { "Beast Mastery", "Marksmanship", "Survival" } },
        [9] = { trees = { "Affliction", "Wobbling", "Destruction" } } }
    OneForAll.DUNGEONS = { { name = "Gizmo Keep" }, { name = "Gizmo Keep: Cog Wing" }, { name = "Wobbly Keep" } }
    OneForAll.BOOKS = { { name = "Tome", zone = "Wobbly Fields", subzone = "Wobbly Nook" },
        { name = "Tome", zone = "Wobbly Fields", subzone = "Plonk Nook" } }
    ns.Words.Forget()
    UADD.NameForget()

    local BM, GS = ns.OFA[Key("Beast Mastery")], ns.OFA[Key("Gear Score")]
    local function Player()                       -- another player: the game's lines, its fields as GS.UnitTip leaves them
        tip:SetOwner(UIParent)
        tip._ofaGS, tip._ofaGSspec, tip._ofaGSscore = nil, nil, nil
        tip:AddLine("Zorp") tip:AddLine("Level 60 Orc")
    end
    local function Hit(score, lv, pts, class, age) return { score, lv, 0, pts, class, age } end
    local function Lines() return tostring(Text(3)) .. " | " .. tostring(Text(4)) end
    local function Are(spec, score) return Text(3) == spec and Text(4) == score end

    -- the first time: new lines
    Player()
    local latin = L(3):GetFont()
    add(tip, "g1", Hit(601, 43.7, { 33, 3, 0 }, 3))
    Res(out, "new lines: the spec by its own text and the score, ours in a Cyrillic font",
        BM ~= nil and GS ~= nil and Are(BM .. " (33/3/0)", GS .. ": 601") and CyrFont(L(3)) and CyrFont(L(4)), Lines())
    Res(out, "the right side stays as it is (the item level's short name)", GameTooltipTextRight4:GetText() == "iLvl 43",
        GameTooltipTextRight4:GetText())
    -- his gear came: the same lines written over
    add(tip, "g1", Hit(622, 45, { 34, 5, 0 }, 3))
    Res(out, "written over when his gear came: ours again before its Show, no line more",
        Are(BM .. " (34/5/0)", GS .. ": 622") and tip:NumLines() == 4 and CyrFont(L(3)) and CyrFont(L(4)), Lines())
    add(tip, "g1", Hit(623, 45, { 34, 6, 0 }, 3))
    Res(out, "written over once more: ours", Are(BM .. " (34/6/0)", GS .. ": 623") and CyrFont(L(3)), Lines())
    -- the client clears a tooltip: its script runs with the texts still on the (hidden) lines
    tip:GetScript("OnTooltipCleared")(tip)
    Res(out, "cleared: our text off the written lines, the game's own font back", (Text(3) or "") == ""
        and (Text(4) or "") == "" and L(3):GetFont() == latin and L(4):GetFont() == latin, Lines() .. " " .. tostring(L(3):GetFont()))
    -- the next player, its answer kept some days
    Player()
    add(tip, "g2", Hit(700, 50, { 1, 40, 10 }, 3, 3 * 86400 + 5))
    Res(out, "the score's age in days: ours", Text(4) == GS .. ": 700 |cff909090(3 д)|r", Lines())
    -- a tree with no word in our data, and a player with no class known: the spec line English, the score ours
    Player()
    add(tip, "g3", Hit(601, 43, { 1, 40, 0 }, 9))
    local a = Text(3)
    add(tip, "g3", Hit(602, 43, { 1, 41, 0 }, 9))
    Res(out, "a spec with no word of ours: whole English, both ways", a == "Wobbling (1/40/0)" and Text(3) == "Wobbling (1/41/0)"
        and Text(4) == GS .. ": 602", Lines())
    Player()
    add(tip, "g4", Hit(601, 43, { 33, 3, 0 }, nil))
    Res(out, "no class known: the numbers alone", Text(3) == "33/3/0", Lines())
    -- the same shape, no tree of its data: not its line
    Res(out, "a name that is no talent tree is no spec line", ns.Words.Translate("Fire (1/2/3)") == nil, "")

    -- other code writes the same texts: by a new line, and over a line that OneForAll holds
    Player()
    tip:AddLine("Beast Mastery (33/3/0)")
    local other = Text(3)
    Player()
    add(tip, "g5", Hit(601, 43, { 33, 3, 0 }, 3))
    L(3):SetText("Beast Mastery (9/9/9)")
    Res(out, "the same texts from other code stay English", other == "Beast Mastery (33/3/0)"
        and Text(3) == "Beast Mastery (9/9/9)", tostring(other) .. " | " .. Lines())

    -- held: English both ways; let go: the next rewrite is ours, its font saved by us and given back
    M.key(true)
    Player()
    add(tip, "g6", Hit(601, 43, { 33, 3, 0 }, 3))
    local h1 = Are("Beast Mastery (33/3/0)", "Gear Score: 601")
    add(tip, "g6", Hit(602, 43, { 33, 4, 0 }, 3))
    Res(out, "held: English, new and written over", h1 and Are("Beast Mastery (33/4/0)", "Gear Score: 602"), Lines())
    M.key(false)
    add(tip, "g6", Hit(603, 43, { 33, 5, 0 }, 3))
    Res(out, "let go: written over, ours in a Cyrillic font", Are(BM .. " (33/5/0)", GS .. ": 603") and CyrFont(L(3))
        and CyrFont(L(4)), Lines())
    tip:GetScript("OnTooltipCleared")(tip)
    Res(out, "cleared after it: the game's own font back", (Text(3) or "") == "" and L(3):GetFont() == latin
        and L(4):GetFont() == latin, tostring(L(3):GetFont()))
    -- no Cyrillic font takes on a line OneForAll writes over: the English stays
    M.key(true)
    Player()
    add(tip, "g7", Hit(601, 43, { 33, 3, 0 }, 3))
    M.key(false)
    local fix = UADD.CyrFix
    UADD.CyrFix = function() return false end
    add(tip, "g7", Hit(602, 43, { 33, 4, 0 }, 3))
    UADD.CyrFix = fix
    Res(out, "no Cyrillic font took: the English, never boxes", Are("Beast Mastery (33/4/0)", "Gear Score: 602"), Lines())
    -- off, then on again
    Uadd("off")
    Player()
    add(tip, "g8", Hit(601, 43, { 33, 3, 0 }, 3))
    add(tip, "g8", Hit(602, 43, { 33, 4, 0 }, 3))
    Res(out, "off: English both ways, the game's own font", Are("Beast Mastery (33/4/0)", "Gear Score: 602")
        and L(3):GetFont() == latin, Lines())
    Uadd("on")
    Player()
    add(tip, "g9", Hit(601, 43, { 33, 3, 0 }, 3))
    add(tip, "g9", Hit(602, 43, { 33, 4, 0 }, 3))
    Res(out, "on again: ours both ways", Are(BM .. " (33/4/0)", GS .. ": 602"), Lines())

    -- its map pins and its trainer row, by AddLine from its files
    local function Mine(line) T.tip = line S.Tip() local t = Text(1) tip:Hide() return t end
    local function Want(name, line, want)
        local t = Mine(line)
        Res(out, name, t == (want or line), Plain(t))
    end
    local LV = "  |cffb0b0b013-18|r"
    Want("map pin: a dungeon and its levels", "Gizmo Keep" .. LV, "Твердиня гаджетів" .. LV)
    Want("map pin: a wing of a dungeon", "Gizmo Keep: Cog Wing  |cffb0b0b060|r", "Крило зубців  |cffb0b0b060|r")
    Want("map pin: a dungeon no source knows: whole English", "Wobbly Keep" .. LV)
    Want("map pin: a book's subzone alone", "Wobbly Nook", "Хиткий закуток")
    Want("map pin: a subzone no source knows: English", "Plonk Nook")
    local QEN = "Learned from the quest %s, not at the trainer."
    local QUK = ns.OFA[Key(QEN)]
    Want("trainer row: the quest's title through the Quest route", QEN:format("The Wobbly Quest"),
        QUK and QUK:format("Хитке завдання") or "?")
    Want("trainer row: a quest no source knows: whole English", QEN:format("Plonk the Gizmo"))
    -- cost (lesson 12): lines of the game or another addon pass no gate and ask nothing, and a line OneForAll holds
    -- reads the stack only for its two shapes
    asked = 0
    local passed = ""
    for _, line in ipairs({ "Gear Score needs data", "Orc (Player)", "Wobble (3/4)", "Gizmo  |cffb0b0b0(old)|r",
        "Learned from a trainer.", "Gizmo plonker" }) do
        if ns.Words.Maybe(line) then passed = passed .. line .. "; " end
    end
    Res(out, "the gate lets no other line in and asks nothing", passed == "" and asked == 0, passed .. asked)
    local stacks, stack = 0, debugstack
    debugstack = function(...) stacks = stacks + 1 return stack(...) end
    for i = 1, 20 do L(3):SetText("Gizmo " .. i) end
    debugstack = stack
    Res(out, "another text on a watched line: no stack read", stacks == 0, stacks)

    tip:Hide()
    for k, v in pairs(was) do A[k] = v end
    T.tip, OneForAll.TALENT_DATA, OneForAll.DUNGEONS, OneForAll.BOOKS = oldTip, data, dungeons, books
    ns.Words.Forget()
    UADD.NameForget()
    return out
end
