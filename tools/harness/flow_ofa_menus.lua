-- Lua steps for flow_ofa_menus.py (Lesson 2 again, lessons 5, 13, 15, 45, 56, 102): OneForAll's nameless windows on
-- UIParent, outside every named window of its (UADD_OneForAll/Menus.lua, caught at birth by Born.lua), built by the
-- stand-in (tools/harness/ofa/OneForAll/Menus.lua, Lang.lua) as the pinned code builds them. Real English of
-- OneForAll's (GPL-3.0-or-later); our Ukrainian is the module's own answer for each text (Words.Translate).
-- HARNESS.ofm.run() returns a list of { name, ok, detail }.
local H = HARNESS
local O = H.ofa
local h = O.h
local Plain, CyrFont, Res, Uadd = h.Plain, h.CyrFont, h.Res, h.Uadd
local M = {}
H.ofm = M

local S, ns, UI
local function Tr(en) return ns.Words.Translate(en) end
local function Say(fs) return Plain(fs:GetText()) .. " / " .. tostring(fs:GetFont()) end
-- Each row's text ours in a Cyrillic font (want: the texts wanted, in order); its list holds it (lesson 5): the
-- widest row's text + its room (22 left, `pad` right) is within the list. Held: the English in any font (the owner's
-- rule of 2026-11-27: while held the English stays in UADD's font).
local function Rows(m, want, pad, held)
    local ok, out = true, {}
    for i, w in ipairs(want) do
        local r = m.rows[i]
        local t = r.text:GetText()
        local cyr = t ~= nil and t:find("[\208\209]") ~= nil
        ok = ok and t == w and (held or CyrFont(r.text) == cyr)
        if (r.text:GetStringWidth() or 0) + 22 + pad > (m:GetWidth() or 0) + 0.5 then ok = false end
        out[#out + 1] = Say(r.text)
    end
    return ok, table.concat(out, " | ") .. " / width " .. tostring(m:GetWidth())
end

local DD = { "All slots", "Head", "Chest", "Your active spec is always shown." }
local function DDOpts(list)
    local o = {}
    for i, l in ipairs(list) do o[i] = { key = i, label = l, header = i == #list or nil } end
    return o
end
local owner
local function Open(list)
    owner = owner or CreateFrame("Button", nil, S.main)
    owner:SetSize(120, 20)
    if S.ddMenu and S.ddMenu:IsShown() then S.ddMenu:Hide() end
    UI.OpenDropDown(owner, DDOpts(list), 1, function() end)
    return S.ddMenu
end
local function Want(list) local t = {} for i, l in ipairs(list) do t[i] = Tr(l) or l end return t end

local function DropDown(out)
    local uk = Want(DD)
    local all = true
    for i = 1, #DD do all = all and uk[i] ~= DD[i] end
    Res(out, "dd: the words have ours", all, table.concat(uk, " | "))
    -- the player's own names stay as typed (lesson 13): a gear set named as one of our words (first: the walker
    -- remembers a row's last answer, so a set named later on a row that showed ours keeps ours: core, Walk.lua Look)
    OneForAllCharDB = OneForAllCharDB or {}
    local sets = OneForAllCharDB.gearSets
    OneForAllCharDB.gearSets = { { name = "Head" } }
    local m = Open({ "All slots", "Head" })
    Res(out, "dd: a gear set the player named as a word of ours stays as typed", m.rows[2].text:GetText() == "Head"
        and m.rows[1].text:GetText() == uk[1], Say(m.rows[1].text) .. " | " .. Say(m.rows[2].text))
    OneForAllCharDB.gearSets = sets
    m:Hide()
    m = Open(DD)
    local ok, d = Rows(m, uk, 10 + 8)
    Res(out, "dd first open: each row ours in a Cyrillic font, the list as wide as its longest row of ours", ok, d)
    m = Open(DD)
    ok, d = Rows(m, uk, 10 + 8)
    Res(out, "dd again: ours, its width", ok, d)
    m = Open({ "All slots", "Wobbly gizmo" })
    Res(out, "dd: made-up English stays English", m.rows[2].text:GetText() == "Wobbly gizmo", Say(m.rows[2].text))
    -- held while open, then released: ours again, the list widened to hold it (lesson 15)
    m = Open(DD)
    O.key(true)
    ok, d = Rows(m, DD, 10 + 8, true)
    Res(out, "dd held: the English", ok, d)
    m:Hide()
    m = Open(DD)                                -- opened while held: measured on its English
    O.key(false)
    ok, d = Rows(m, uk, 10 + 8)
    Res(out, "dd opened held, then released: ours, the list widened to its rows", ok, d)
    Uadd("off")
    ok, d = Rows(m, DD, 10 + 8)
    Res(out, "dd off: the English in its own font", ok and not CyrFont(m.rows[1].text), d)
    m = Open(DD)
    ok, d = Rows(m, DD, 10 + 8)
    Res(out, "dd off, opened again: the English", ok, d)
    local DD5 = { "All slots", "Head", "Chest", "Cloth", "Your active spec is always shown." }
    m = Open(DD5)                               -- a fifth row, made while off: hooked when on comes
    Uadd("on")
    ok, d = Rows(m, Want(DD5), 10 + 8)
    Res(out, "dd on again while open: ours, its width (a row made while off too)", ok, d)
    m:Hide()
end

local CAS = { "Armor type", "Weapon type", "Two-Hand" }
local function Cascade(out)
    local uk = Want(CAS)
    local function Build() return { { label = CAS[1], children = {} }, { label = CAS[2], children = {} }, { label = CAS[3] } } end
    local m = UI.OpenCascadeMenu(owner, Build, function() end, 180)
    local ok, d = Rows(m, uk, 24 + 8)
    Res(out, "cascade first open: ours in a Cyrillic font, the menu as wide as its rows", ok, d)
    O.key(true)
    ok, d = Rows(m, CAS, 24 + 8, true)
    Res(out, "cascade held: the English", ok, d)
    O.key(false)
    ok, d = Rows(m, uk, 24 + 8)
    Res(out, "cascade released: ours", ok, d)
    m:Hide()
end

local function Never(out)
    local src = { title = "Never suggested", one = "1 item", many = "%d items", item = "Item", more = "Scroll for more",
        removeAll = "Remove all", ids = {},
        empty = "Nothing on the list. In the bags full helper, the X button puts an item here so it is never suggested again." }
    local function T(n) return (Tr(src.title) or "?") .. "  |  " .. (Tr(n == 1 and src.one or src.many:format(n)) or "?") end
    local m = S.NeverList(owner, src)
    local okE = m.empty:GetText() == Tr(src.empty) and CyrFont(m.empty)
    Res(out, "never list: its title \"<title>  |  <n items>\" ours, its hint and its button ours", m.title:GetText() == T(0)
        and CyrFont(m.title) and okE and m.clear.label:GetText() == Tr(src.removeAll) and CyrFont(m.clear.label),
        Say(m.title) .. " | " .. Say(m.empty) .. " | " .. Say(m.clear.label))
    -- a row: the item's name through the Item route by its row's id (lesson 56), "Item <id>" before the game has it,
    -- a grey count after it kept; an item no source names: English
    local A, item, gii = UADD.UALL, UADD.UALL.Item, rawget(_G, "GetItemInfo")
    local HAT, HAT_UK = "Sprocket Hat", "Зубчастий капелюх"
    A.Item = function(n) if n == HAT then return HAT_UK end return item and item(n) end
    local NAMES = { [9101] = HAT, [9102] = "Wobbly Gizmo" }
    GetItemInfo = function(id) return NAMES[tonumber(id)] end
    src.ids = { 9101, 9102, 9103 }
    src.label = function(id) return id == 9101 and "x3" or "" end
    m = S.NeverList(owner, src)
    local r1, r2, r3 = m.rows[1].text, m.rows[2].text, m.rows[3].text
    local want3 = (Tr("Item 9103") or "?") .. "  |cffb8b0a0|r"
    Res(out, "never list rows: an item by the Item route (its count kept), an unknown item English, \"Item <id>\" ours",
        r1:GetText() == HAT_UK .. "  |cffb8b0a0x3|r" and CyrFont(r1) and r2:GetText() == "Wobbly Gizmo  |cffb8b0a0|r"
        and r3:GetText() == want3 and m.title:GetText() == T(3), Say(r1) .. " | " .. Say(r2) .. " | " .. Say(r3)
        .. " | " .. Say(m.title))
    O.key(true)
    Res(out, "never list held: the English", r1:GetText() == HAT .. "  |cffb8b0a0x3|r" and m.title:GetText()
        == "Never suggested  |  3 items", Say(r1) .. " | " .. Say(m.title))
    O.key(false)
    Uadd("off")
    Res(out, "never list off: the English", r1:GetText() == HAT .. "  |cffb8b0a0x3|r" and not CyrFont(m.title)
        and m.empty:GetText() == src.empty, Say(r1) .. " | " .. Say(m.title))
    Uadd("on")
    Res(out, "never list on again: ours", r1:GetText() == HAT_UK .. "  |cffb8b0a0x3|r" and m.title:GetText() == T(3),
        Say(r1) .. " | " .. Say(m.title))
    src.label = nil                                -- 6.23.0: the name alone, its amount in an edit box
    m = S.NeverList(owner, src)
    Res(out, "never list rows with no count (6.23.0): ours, an unknown item English", r1:GetText() == HAT_UK and CyrFont(r1)
        and r2:GetText() == "Wobbly Gizmo" and r3:GetText() == Tr("Item 9103"), Say(r1) .. " | " .. Say(r2) .. " | " .. Say(r3))
    A.Item, GetItemInfo = item, gii
    m:Hide()
end

local POP = { head = "Settings", rows = { "Show path (beta)", "Smaller dungeon map" } }
local function Pop(out)
    local p = S.DungeonPop(POP)
    local function Fits()
        for _, cb in ipairs(p.boxes) do
            if (cb:GetWidth() or 0) + 8 + (cb.label:GetStringWidth() or 0) + 26 > (p:GetWidth() or 0) + 0.5 then return false end
        end
        return true
    end
    local function Is(want)
        local ok = p.head:GetText() == want.head
        for i, cb in ipairs(p.boxes) do ok = ok and cb.label:GetText() == want.rows[i] end
        return ok
    end
    local uk = { head = Tr(POP.head), rows = Want(POP.rows) }
    local d = function() return Say(p.head) .. " | " .. Say(p.boxes[1].label) .. " | " .. Say(p.boxes[2].label)
        .. " / width " .. tostring(p:GetWidth()) end
    Res(out, "dungeon map settings: ours in a Cyrillic font, the panel as wide as its labels", Is(uk)
        and CyrFont(p.head) and CyrFont(p.boxes[2].label) and Fits(), d())
    O.key(true)
    Res(out, "dungeon map settings held: the English", Is(POP), d())
    p:Hide()
    -- opened while held: measured on its English. Its real labels fit its least width (170) in ours too, so a longer
    -- label of ours shows the widening.
    local LONG = { head = "Settings", rows = { "Show path (beta)", "Your active spec is always shown." } }
    p.boxes[2].label:SetText(LONG.rows[2])
    p = S.DungeonPop(LONG)
    O.key(false)
    Res(out, "dungeon map settings opened held, released: ours, the panel widened", Is({ head = uk.head,
        rows = Want(LONG.rows) }) and Fits(), d())
    p:Hide()
    p.boxes[2].label:SetText(POP.rows[2])
    p = S.DungeonPop(POP)
    Uadd("off")
    Res(out, "dungeon map settings off: the English in its own font", Is(POP) and not CyrFont(p.head), d())
    Uadd("on")
    Res(out, "dungeon map settings on again: ours", Is(uk) and Fits(), d())
    p:Hide()
end

local BAR = { "Pinned (stays open)", "At the bottom of the screen", "Back to the middle" }
local function Bar(out)
    local opts = {}
    for i, l in ipairs(BAR) do opts[i] = { label = l } end
    local m = S.BarMenu(opts)
    local ok, d = Rows(m, Want(BAR), 12)
    Res(out, "info bar menu: ours in a Cyrillic font, the menu as wide as its rows", ok, d)
    m:Hide()
end

-- Lesson 98: the client's secret numbers (a list's width and height, a row's "shown"). type() says "number" for them,
-- as in the client; the hold key six times (each a refit): no error of ours, the module still on, the list kept.
local function Secret(out)
    local m = Open(DD)
    local rawtype, before = type, #H.errorList()
    local w = m:GetWidth()
    type = function(v)
        if rawtype(v) == "table" and issecretvalue(v) then return "number" end
        return rawtype(v)
    end
    rawset(m, "GetWidth", function() return H.SecretValue() end)
    rawset(m, "GetHeight", function() return H.SecretValue() end)
    rawset(m.rows[1], "IsShown", function() return H.SecretValue() end)
    local ok, err = pcall(function()
        for _ = 1, 6 do O.key(true) O.key(false) end
    end)
    rawset(m, "GetWidth", nil)
    rawset(m, "GetHeight", nil)
    rawset(m.rows[1], "IsShown", nil)
    type = rawtype
    local mine = {}
    local errs = H.errorList()
    for i = before + 1, #errs do
        local s = tostring(errs[i].where) .. " " .. tostring(errs[i].msg)
        if s:find("UADD_OneForAll", 1, true) then mine[#mine + 1] = s end
    end
    if not ok then mine[#mine + 1] = tostring(err) end
    Res(out, "secret sizes: no error, the module on, the list kept", #mine == 0 and not UADD.IsTurnedOff("oneforall")
        and m:GetWidth() == w, table.concat(mine, " | "):sub(1, 300))
    m:Hide()
end

-- The same shape made by other code (this file is not OneForAll's): a nameless list with rows on UIParent.
local function Other(out)
    local m = CreateFrame("Frame", nil, UIParent)
    m.rows = {}
    local r = CreateFrame("Button", nil, m)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.text:SetText("All slots")
    Res(out, "the same list made by other code stays English", r.text:GetText() == "All slots", Say(r.text))
end

function M.run()
    local out = {}
    O.inject()
    S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    UI = OneForAll.UI
    for _, f in ipairs({ DropDown, Cascade, Never, Pop, Bar, Secret, Other }) do
        local ok, err = pcall(f, out)
        if not ok then Res(out, "the step ran", false, err) end
    end
    return out
end
