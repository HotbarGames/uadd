-- The "cells" check of flow_wff.py (Cells.lua, lessons 31, 101): made-up rows put into the real UADD_WoWForeverFitness
-- data by their hash, as the real data is keyed. A label cell cut from its value, grouped numbers, money, professions
-- (made-up answers behind a stub of UADD.UALL.Spell, lesson 20) and the account roster card (its names kept, told by
-- the addon's global accountRosterText). M.cells() returns a list of {name, ok, detail}. No English of the addon here
-- but the game's profession names and the one word "None".
local H = HARNESS
local M = H.wff

local ROWS = {
    { "Wobble Total: %s / %s", "Загальний хиток: %s / %s", "vv" },
    { "%s / %s wobbles", "%s / %s хитків", "vv" },
    { "Gizmo Gold: %s", "Золото гаджета: %s", "v" },
    { "1st Gizmo: %s (%s)", "Перший гаджет: %s (%s)", "nv" },
    { "Gizmos: %s / %s", "Гаджети: %s / %s", "nn" },
    { "None", "Немає" },
}
local SPELLS = { Tailoring = "Кравецтво", Skinning = "Білування" }
local waiting = false

local function Key(en) return "Code." .. UADD.Hash(en) end

function M.cells()
    local ns, out, Res = H.ns.UADD_WoWForeverFitness, {}, M.Res
    for _, r in ipairs(ROWS) do
        ns.WFF[Key(r[1])] = r[2]
        if r[3] then ns.SORT[Key(r[1])] = r[3] end
    end
    UADD.UALL.Spell = function(en) if waiting then return nil, true end return SPELLS[en] end
    UADD.UALL.IsAvailable = function() return true end
    local W = ns.Words
    W.Forget()
    local function T(en) W.Forget() return W.Translate(en) end
    local function Is(name, en, want)
        local got = T(en)
        Res(out, name, got == want, tostring(got))
    end
    -- a label cell cut from its value (WFF_SplitRow): the head of our template
    Is("a label cell: the head of our template", "Wobble Total:", "Загальний хиток:")
    Is("a label cell in one colour", "|cffffd100Wobble Total:|r", "|cffffd100Загальний хиток:|r")
    Is("a label cell with no template stays English", "Wibble Total:", nil)
    -- grouped numbers: commas out, asked, back in their places
    Is("grouped numbers in a template", "Wobble Total: 157,846 / 195,000", "Загальний хиток: 157,846 / 195,000")
    Is("grouped numbers before our words", "3,450 / 7,500 wobbles", "3,450 / 7,500 хитків")
    Is("grouped numbers, the bigger one first", "Wobble Total: 1,234,567 / 89", "Загальний хиток: 1,234,567 / 89")
    Is("a badly grouped number stays English", "Wobble Total: 1,23,456 / 7", nil)
    Is("a swapped number twice in the line stays English", "Wobble Total: 1,000 / 1000", nil)
    -- money: our letters
    Is("money in a template", "Gizmo Gold: 329g 10s 21c", "Золото гаджета: 329з 10с 21м")
    Is("money alone in a cell", "329g 10s 21c", "329з 10с 21м")
    Is("money cut short stays English", "Gizmo Gold: 329g 10s", nil)
    Is("lines of money", "Gizmo Gold: 1g 0s 5c\n\nGizmo Gold: 0g 0s 0c", "Золото гаджета: 1з 0с 5м\n\nЗолото гаджета: 0з 0с 0м")
    -- professions: the Spell route only
    Is("a profession with its skill in brackets", "1st Gizmo: Tailoring (225)", "Перший гаджет: Кравецтво (225)")
    Is("two professions with skills", "Gizmos: Tailoring 225 / Skinning 295", "Гаджети: Кравецтво 225 / Білування 295")
    Is("a profession and none", "Gizmos: Tailoring 225 / None", "Гаджети: Кравецтво 225 / Немає")
    Is("a profession the route lacks: English", "Gizmos: Mining 300 / Skinning 295", nil)
    Is("no profession in the slot: English", "Gizmos: Wobbly 225 / Skinning 295", nil)
    Is("a profession label", "Skinning:", "Білування:")
    Is("a profession label the route lacks: English", "Mining:", nil)
    Is("a profession cell", "Tailoring (225)", "Кравецтво (225)")
    waiting = true
    local got = T("Skinning:")
    local waited = W.Waited()
    waiting = false
    Res(out, "a route that says not now: English, asked again", got == nil and waited, tostring(got) .. " " .. tostring(waited))
    -- the roster card: one text, each character's name line kept as it is (a name like our word too)
    local f = CreateFrame("Frame", nil, WFF_MainFrame)          -- a card under the walked main window, as in the addon
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    _G.accountRosterText = fs
    local card = "|cffffc15aQuix|r\n\nWobble Total: 3,450 / 7,500\n\nGizmo Gold: 1g 2s 3c\n\n|c66ffc15a_____|r\n\n"
        .. "|cffffc15aGizmo Gold|r\n\nGizmos: Tailoring 225 / None"
    local want = "|cffffc15aQuix|r\n\nЗагальний хиток: 3,450 / 7,500\n\nЗолото гаджета: 1з 2с 3м\n\n|c66ffc15a_____|r\n\n"
        .. "|cffffc15aGizmo Gold|r\n\nГаджети: Кравецтво 225 / Немає"
    W.Forget()
    fs:SetText(card)
    M.wait(0.3)
    Res(out, "the roster card: names kept, the rest ours", fs:GetText() == want, fs:GetText())
    M.key(true)
    local held = fs:GetText()
    M.key(false)
    Res(out, "the roster card: English while held, ours on release", held == card and fs:GetText() == want, held)
    local bad = card .. "\n\nWibble wobble"
    fs:SetText(bad)
    M.wait(0.3)
    Res(out, "the roster card with a line not ours: all English", fs:GetText() == bad, fs:GetText())
    _G.accountRosterText = nil
    Is("the same card text on another frame: all English", card, nil)
    f:Hide()
    return out
end
