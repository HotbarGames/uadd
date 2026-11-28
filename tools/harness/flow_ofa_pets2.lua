-- Step 18 of flow_ofa.py (after flow_ofa_pets.lua, whose helpers it uses): Hunter Pets, the review of 2026-11-28.
-- A small-caps title of ours wider than its English stays English (lesson 5, Caps.lua + Fit.lua); a zone too wide for
-- its one-line zone label (120, no wrap) stays English; a "Where to tame" row (UI/HunterPets.lua beastRow:
-- "%s  |cff9d9d9d(%s)|r  -  %s") and an ability's family list (tlist: joined by ", ") are ours whole or English whole
-- (lesson 6). Made-up English and data; game names through stubbed UADD.UALL routes (lesson 20).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local CyrFont, Res, Key, Uadd = h.CyrFont, h.Res, h.Key, h.Uadd

local WIDE, WIDE_UK, EVEN, EVEN_UK = "Plonk box", "Плонкова скринька", "Zorp wobble", "Зорп хиткий"
local ROW = "%s  |cff9d9d9d(%s)|r  -  %s"            -- its beastRow, as it formats it
local LONG = "Дуже довгі гаджетові пустки"

R.pets2 = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local U, F, UA = UADD, OneForAll, UADD.UALL
    local words = { [WIDE] = WIDE_UK, [EVEN] = EVEN_UK, Dungeon = "Підземелля" }
    local was = {}
    for en, uk in pairs(words) do was[en] = ns.OFA[Key(en)] ns.OFA[Key(en)] = uk end
    local old = { F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES, UA.Npc, UA.Text, UA.Zone }
    F.PET_FAMILIES = { { name = "Wobblebat", diet = { "Plonkfruit" }, abilities = { "Wobble Bite" },
        tames = { { name = "Wobble Screecher", level = "38-39", zone = "Plonk Plaguelands" },
            { zone = "Gizmo Wastes" }, { zone = "Gizmo Depths (Dungeon)" }, { zone = "Wobble Vale" } } },
        { name = "Gizmobat", diet = { "Plonkfruit" } }, { name = "Zorpbat", diet = { "Plonkfruit" } } }
    F.PET_ABILITIES = { { name = "Wobble Bite" } }
    F.PET_TAMES_EXTRA, F.PET_RARES = {}, {}
    UA.Npc = function(n) return ({ ["Wobble Screecher"] = "Хиткий верескун" })[n] end
    UA.Text = function(n) return ({ Wobblebat = "Хиткокажан", Gizmobat = "Гаджетокажан" })[n] end
    UA.Zone = function(n)
        return ({ ["Plonk Plaguelands"] = "Плонь", ["Gizmo Wastes"] = LONG, ["Gizmo Depths"] = "Надра" })[n]
    end
    ns.Words.Forget()
    local host = CreateFrame("Frame", nil, CreateFrame("Frame", nil, OneForAllFrame))
    -- 1. small caps: a twin as wide as its English shows; one wider keeps the English, on, held, off and on again
    local wide = F.UI.SmallCaps(host, WIDE, 15, 11, { 1, 0.8, 0.2 })
    local even = F.UI.SmallCaps(host, EVEN, 15, 11, { 1, 0.8, 0.2 })
    local EVEN_BIG = (U.UpperUk(EVEN_UK):gsub(" ", ""))
    local function Caps(what, held)
        local t, en = M.caps(wide)
        Res(out, what .. ": a small-caps title of ours wider than its English: its English", t == "PLONKBOX" and en, t)
        local e, een, cyr = M.caps(even)
        if held then
            Res(out, what .. ": a small-caps title as wide as its English: its English", e == "ZORPWOBBLE" and een, e)
        else
            Res(out, what .. ": a small-caps title of ours as wide as its English: ours", e == EVEN_BIG and not een and cyr, e)
        end
    end
    Caps("built on")
    -- 2-4. its rows: a narrow zone label, "Where to tame" rows, family lists
    local function Label(t, narrow)
        local fs = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        if narrow then                                  -- its r.z: 120 wide, one line (the harness widget has no CanWordWrap)
            fs:SetWidth(120) fs:SetJustifyH("LEFT") fs:SetWordWrap(false)
            rawset(fs, "CanWordWrap", function() return false end)
        end
        fs:SetText(t)
        return fs
    end
    local GREY = "  |cff9d9d9d("
    local want = {
        { "Plonk Plaguelands", "Плонь", true, "a zone label: a zone of ours that fits: ours" },
        { "Gizmo Wastes", "Gizmo Wastes", true, "a zone label: ours too wide for its 120: its English" },
        { "Gizmo Wastes", LONG, false, "the same zone in a label that wraps: ours" },
        { ROW:format("Wobble Screecher", "38-39", "Plonk Plaguelands"),
            "Хиткий верескун" .. GREY .. "38-39)|r  -  Плонь", false, "a Where to tame row: beast, level, zone: ours" },
        { ROW:format("Wobble Screecher", "40", "Gizmo Depths (Dungeon)"),
            "Хиткий верескун" .. GREY .. "40)|r  -  Надра (Підземелля)", false, "a row with a dungeon zone: ours whole" },
        { ROW:format("Gizmo Screecher", "40", "Plonk Plaguelands"), nil, false, "a row, a beast no source knows: English" },
        { ROW:format("Wobble Screecher", "40", "Wobble Vale"), nil, false, "a row, a zone no source knows: English" },
        { ROW:format("Wobble Screecher", "40", "Zorp Fields"), nil, false, "a row, a zone not in its data: English" },
        { ROW:format("Wobble Screecher", "?", "Plonk Plaguelands"), nil, false, "a row with no level: English" },
        { ROW:format("?", "40", "?"), nil, false, "a row with no beast and no zone: English" },
        { table.concat({ "Wobblebat", "Gizmobat" }, ", "), "Хиткокажан, Гаджетокажан", false,
            "Supported Families, each family known: ours" },
        { table.concat({ "Wobblebat", "Zorpbat" }, ", "), nil, false, "Supported Families, one unknown: English" },
        { table.concat({ "Wobblebat", "Plonkfruit" }, ", "), nil, false, "a family and a diet word: English" },
    }
    local rows = {}
    for i, w in ipairs(want) do rows[i] = Label(w[1], w[3]) end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    for i, w in ipairs(want) do
        local t, uk = rows[i]:GetText(), w[2] or w[1]
        Res(out, w[4], t == uk and (uk == w[1] or CyrFont(rows[i])), tostring(t))
    end
    M.key(true)
    Caps("held", true)
    Res(out, "held: the Where to tame row English", rows[4]:GetText() == want[4][1], tostring(rows[4]:GetText()))
    M.key(false)
    Caps("let go")
    Uadd("off")
    local back = true
    for i, w in ipairs(want) do back = back and rows[i]:GetText() == w[1] end
    Res(out, "off: every row English", back, tostring(rows[4]:GetText()))
    local t = M.caps(wide)
    local e, een = M.caps(even)
    Res(out, "off: both small-caps titles English", t == "PLONKBOX" and e == "ZORPWOBBLE" and een, e)
    Uadd("on")
    Caps("on again")
    host:Hide()
    F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES = old[1], old[2], old[3], old[4]
    UA.Npc, UA.Text, UA.Zone = old[5], old[6], old[7]
    for en in pairs(words) do ns.OFA[Key(en)] = was[en] end
    ns.Words.Forget()
    return out
end
