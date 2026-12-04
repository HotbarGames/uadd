-- Step 19 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): Hunter Pets > Rare Tames, the owner's shot and
-- missed log of 2026-11-29 (lesson 50). The same rare's data drawn in other forms than its row: its tooltip's stat line
-- ("%s, %s%s": family, "level %s", ", attack speed %s"), a "...; teaches <ability> <rank>." sentence (row and
-- tooltip), its name alone; a name its data spells with a capital after the apostrophe; the row's short words and its
-- width (its name box is 300 wide and wraps). Made-up English (one real sentence of OneForAll's data, GPL, to prove the
-- Python and Lua keys agree); game names through stubbed UADD.UALL routes (lesson 20).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, CyrFont, Res, Key, Uadd = h.Tip1, h.CyrFont, h.Res, h.Key, h.Uadd

local ROW = "%s  |cffbbbbbb%s, %s%s|r"                -- its rare row, as it formats it
local WHERE = "%s  |cff9d9d9d(%s)|r  -  %s"           -- its beastRow
local TIP = "%s, %s%s"                                -- its tooltip's stat line

R.rares = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local F, UA = OneForAll, UADD.UALL
    local words = {
        ["Wobble cat; teaches %s %s."] = { "Хиткий кіт; навчає: %s %s.", "nv" },
        ["Wobble cat; teaches %s %s and %s %s."] = { "Хиткий кіт; навчає: %s %s і %s %s.", "nvnv" },
        ["Rare wobble; fast %s attack speed."] = { "Рідкісний хиткий; швидкість атаки %s.", "v" },
        Plonkcat = { "Плонькіт", nil },
    }
    local was = {}
    for en, w in pairs(words) do
        local k = Key(en)
        was[k] = { ns.OFA[k], ns.SORT[k] }
        ns.OFA[k], ns.SORT[k] = w[1], w[2]
    end
    local old = { F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES, UA.Npc, UA.Text, UA.Spell, UA.Zone }
    F.PET_FAMILIES = { { name = "Cat", abilities = { "Claw", "Dash" } }, { name = "Plonkcat" } }
    F.PET_ABILITIES = { { name = "Claw" }, { name = "Dash" } }
    F.PET_TAMES_EXTRA = {}
    F.PET_RARES = {
        { name = "Rak'Wobble", level = "57", zone = "Plonk Barrens", family = "Cat", speed = 1.5,
            why = "Wobble cat; teaches Claw 4." },
        { name = "Wobblecat", level = "60 (elite)", zone = "Plonk Barrens", family = "Plonkcat", speed = 2.0,
            why = "Rare wobble; fast 1.3 attack speed." },
    }
    UA.Npc = function(n) return ({ ["Rak'wobble"] = "Рак'вобл", Wobblecat = "Хиткокіт", Wob = "Хиткокотище Плонькотове" })[n] end
    UA.Text = function(n) return ({ Cat = "Кіт" })[n] end
    UA.Spell = function(n) return ({ Claw = "Пазур", Dash = "Ривок" })[n] end
    UA.Zone = function(n) return ({ ["Plonk Barrens"] = "Плонкові пустки" })[n] end
    ns.Words.Forget()
    local host = CreateFrame("Frame", nil, CreateFrame("Frame", nil, OneForAllFrame))
    local function Label(t, box)
        local fs = host:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        if box then fs:SetWidth(box) fs:SetJustifyH("LEFT") end      -- its n: text(row, "GameFontNormal", 300), wraps
        fs:SetText(t)
        return fs
    end
    local want = {
        { ROW:format("Rak'Wobble", "Cat", "level 57", ", speed 1.5"),
            "Рак'вобл  |cffbbbbbbКіт, рів. 57, шв. 1.5|r", 300,
            "a row: a name its data spells Rak'Wobble, the sources Rak'wobble; the short words: ours" },
        { ROW:format("Wobblecat", "Plonkcat", "level 60 (elite)", ", speed 2"),
            "Хиткокіт  |cffbbbbbbПлонькіт, рів. 60 (елітний), шв. 2|r", nil,     -- the harness counts bytes: no box
            "a row: a family the Text route lacks, ours for it; an elite: ours" },
        { ROW:format("Wob", "Cat", "level 16", ""), nil, 60,     -- far wider by bytes and by the client's glyph widths
            "a row whose ours is wider than its box and its English: its English" },
        { "Wobble cat; teaches Claw 4.", "Хиткий кіт; навчає: Пазур 4.", nil,
            "a row's teach sentence: our head, the ability the Spell route, its rank" },
        { "Wobble cat; teaches Claw 6 and Dash 2.", "Хиткий кіт; навчає: Пазур 6 і Ривок 2.", nil,
            "a teach sentence with two abilities: ours" },
        { "Named cat; teaches Claw 4.", "Іменний кіт; навчає: Пазур 4.", nil,
            "a real teach sentence of its data: the key the build made" },
        { "Wobble cat; teaches Gizmo Bite 2.", nil, nil, "a teach sentence, an ability no source knows: English" },
        { "Wobble cat; teaches Claw 4 and Gizmo Bite 2.", nil, nil, "two abilities, one unknown: English" },
        { "Wobble cat; teaches Claw.", nil, nil, "a teach sentence without a rank: English" },
        { WHERE:format("Rak'Wobble", "57", "Plonk Barrens"), "Рак'вобл  |cff9d9d9d(57)|r  -  Плонкові пустки", nil,
            "a Where to tame row with Rak'Wobble: ours" },
    }
    local rows = {}
    for i, w in ipairs(want) do rows[i] = Label(w[1], w[3]) end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    for i, w in ipairs(want) do
        local t, uk = rows[i]:GetText(), w[2] or w[1]
        Res(out, w[4], t == uk and (uk == w[1] or CyrFont(rows[i])), tostring(t))
    end
    local wide = Label(ROW:format("Wobblecat", "Cat", "level 16", ""), 300)
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    Res(out, "the same row in its 300 box: ours", wide:GetText() == "Хиткокіт  |cffbbbbbbКіт, рів. 16|r",
        tostring(wide:GetText()))
    -- its tooltip (row OnEnter): from its files ours, the same lines from other code English
    local S, T = OneForAllStandIn, OneForAllStandIn.T
    local oldTip = T.tip
    local function Mine(line) T.tip = line S.Tip() local t = Tip1() GameTooltip:Hide() return t end
    local function Other(line)
        GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(line) GameTooltip:Show()
        local t = Tip1()
        GameTooltip:Hide()
        return t
    end
    local tips = {
        { TIP:format("Cat", "level 40", ""), "Кіт, рівень 40" },
        { TIP:format("Cat", "level 59-60", ""), "Кіт, рівень 59-60" },
        { TIP:format("Cat", "level 57", ", attack speed 1.5"), "Кіт, рівень 57, швидкість атаки 1.5" },
        { TIP:format("Cat", "level 60 (elite)", ", attack speed 2"), "Кіт, рівень 60 (елітний), швидкість атаки 2" },
        { TIP:format("Plonkcat", "level 43 (elite)", ", attack speed 1.4"),
            "Плонькіт, рівень 43 (елітний), швидкість атаки 1.4" },
        { "Wobble cat; teaches Claw 6 and Dash 2.", "Хиткий кіт; навчає: Пазур 6 і Ривок 2." },
        { "Rare wobble; fast 1.3 attack speed.", "Рідкісний хиткий; швидкість атаки 1.3." },
        { "Rak'Wobble", "Рак'вобл" },
        { TIP:format("Gizmo", "level 40", ""), nil },
        { TIP:format("Cat", "level 43 (wobbly)", ", attack speed 1.4"), nil },
        { TIP:format("Cat", "level 40", ", speed 2"), nil },
        { "Rak'Gizmo", nil },
    }
    for _, w in ipairs(tips) do
        local t = Mine(w[1])
        Res(out, "tooltip from its files: " .. w[1], t == (w[2] or w[1]), tostring(t))
        if w[2] then Res(out, "tooltip from other code stays English: " .. w[1], Other(w[1]) == w[1], "") end
    end
    M.key(true)
    Res(out, "held: the rows English", rows[1]:GetText() == want[1][1] and rows[4]:GetText() == want[4][1],
        tostring(rows[1]:GetText()))
    M.key(false)
    Res(out, "let go: the rows ours", rows[1]:GetText() == want[1][2], tostring(rows[1]:GetText()))
    Uadd("off")
    local back = true
    for i, w in ipairs(want) do back = back and rows[i]:GetText() == w[1] end
    Res(out, "off: every row English", back, tostring(rows[1]:GetText()))
    Uadd("on")
    Res(out, "on: the rows ours again", rows[1]:GetText() == want[1][2] and rows[5]:GetText() == want[5][2],
        tostring(rows[5]:GetText()))
    host:Hide()
    T.tip = oldTip
    F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES = old[1], old[2], old[3], old[4]
    UA.Npc, UA.Text, UA.Spell, UA.Zone = old[5], old[6], old[7], old[8]
    for k, v in pairs(was) do ns.OFA[k], ns.SORT[k] = v[1], v[2] end
    ns.Words.Forget()
    return out
end
