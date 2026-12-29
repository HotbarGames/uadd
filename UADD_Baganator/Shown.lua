-- UADD - Baganator: shapes its windows draw that are no whole text of ours (the owner's check, 2026-12-21). Each part
-- is ours, the game's (a route, or a game word our glossary names) or a name as it is; one unknown part: nil, the
-- whole text stays English (lesson 6). Words.lua asks these after its own tries fail. No English of Baganator here.
--   * Indent and icon (CustomiseDialog/Categories/Order.lua rows: spaces, then a folder atlas and a space for a
--     section; Main.lua tips headings: a texture, then one or two spaces): the rest read as a whole text, kept as is.
--   * A list joined by ", " (the category editor's locations dropdown shows its picked rows so): each part ours.
--   * "<name>'s <words>" (its bag and bank titles, ItemViewCommon/BackpackView.lua): the name is a free slot (lesson 7),
--     filled into our template by the core; the core's own tries cut at spaces only.
--   * A template whose one value slot is filled with "" at its end (MoneyDisplay.lua's gold lines in a tooltip).
--   * The game's own words it puts on its frames (Editor.xml text="NAME", "SEARCH", "DELETE"; Main.lua's Search
--     heading): ours from the glossary, only while the game's global is English (never written, lesson 1).
--   * CATEGORY_HEARTHSTONE, known by its hash: the item's name through the bag-title route, which knows items
--     (U.UALL.Text, lesson 20). Baganator lowers its
--     own English into the category's search at load, and we never write its locale table: only the drawn label
--     changes (lesson 14, saved+shown).
--   * The game's item class names no route has (its default categories, CategoryViews/Constants.lua): the glossary's
--     word for that class, the English read from the game by the class number. Only the drawn label (lesson 14).
-- A part a route cannot give yet ("not now") marks P.asked, so no miss is kept and the text is asked again.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

local Sh = {}
ns.Shown = Sh

local CYR = "[\208-\210]"
local GLOBALS = { SEARCH = "ui.search", DELETE = "ui.delete", NAME = "ui.name" }
local ITEMS = { ["Code.3a7e2f4a"] = true }                 -- CATEGORY_HEARTHSTONE: the item's name
local MAXPARTS = 4
-- Enum.ItemClass number (or the game's global) -> our glossary word.
local CLASS = { [0] = "item.consumable", [1] = "item.bag", [2] = "gear.weapon", [3] = "gear.gem", [4] = "gear.armor",
    [5] = "item.reagent_class", [6] = "gear.projectile", [7] = "bag.trade_goods", [8] = "item.enhancement",
    [9] = "item.recipe", [11] = "item.quiver", [12] = "game.quest", [13] = "item.key", [15] = "item.misc",
    [16] = "game.glyph", [17] = "game.battle_pets", KEYRING = "bag.keyring", TOY = "game.toy" }

local function P() return ns.Words.P end
local function Key(s) return "Code." .. U.Hash(s) end

-- The game's word on its frames: our glossary word, while that global is English.
local function Global(s)
    for g, id in pairs(GLOBALS) do
        local en = rawget(_G, g)
        if en == s and not find(s, CYR) then
            local uk = U.Glossary and U.Glossary.Text and U.Glossary.Text(id)
            if type(uk) == "string" and find(uk, CYR) then return uk end
        end
    end
    return nil
end

-- An item class's name no route has: our glossary's word for the class. Asked only for a text Words.lua knows as a class.
function Sh.Class(s)
    local get = C_Item and C_Item.GetItemClassInfo or rawget(_G, "GetItemClassInfo")
    for k, id in pairs(CLASS) do
        local ok, en = true, nil
        if type(k) == "string" then en = rawget(_G, k) elseif type(get) == "function" then ok, en = pcall(get, k) end
        if ok and U.Plain(en) == s then
            local uk = U.Glossary and U.Glossary.Text and U.Glossary.Text(id)
            return type(uk) == "string" and find(uk, CYR) and uk or nil
        end
    end
    return nil
end

-- A game name known by its hash (Words.lua Game asks this): the Item route's Ukrainian, or nil and true for "not now".
function Sh.Item(s)
    if type(s) ~= "string" or s == "" or #s > 60 or not ITEMS[Key(s)] then return nil end
    local A = U.UALL
    if type(A) ~= "table" or type(A.Text) ~= "function" then return nil end
    local ok, uk, wait = pcall(A.Text, s)
    if not ok then return nil end
    if type(uk) == "string" and find(uk, CYR) then return uk end
    return nil, wait == true
end
function Sh.IsItem(s) return type(s) == "string" and #s <= 60 and ITEMS[Key(s)] == true end

-- "<icon or indent><text>": the head kept, the text read by the walker's look-up.
local function Peel(s)
    local head = ""
    local a, b = find(s, "^ +")
    if a then head, s = sub(s, 1, b), sub(s, b + 1) end
    a, b = find(s, "^|[TA][^|]*|[ta] +")
    if a then head, s = head .. sub(s, 1, b), sub(s, b + 1) end
    if head == "" or s == "" or not find(s, "%a") then return nil end
    local uk, wait = ns.Words.Screen(s)
    if not uk then
        if wait ~= nil or Sh.IsItem(s) then P().asked = true end
        return nil
    end
    return head .. uk
end

-- "a, b, c": each part a whole text of ours.
local function List(s)
    if not find(s, ", ", 1, true) or #s > 120 then return nil end
    local out, pos = {}, 1
    while pos <= #s do
        local e = find(s, ", ", pos, true) or (#s + 1)
        local part = sub(s, pos, e - 1)
        if #out >= MAXPARTS or part == "" then return nil end
        local uk = P().Exact(part)
        if not uk then return nil end
        out[#out + 1] = uk
        pos = e + 2
    end
    return #out > 1 and table.concat(out, ", ") or nil
end

-- "<name>'s <words>": the name as the template's free slot.
local function Possessive(s)
    local a = find(s, "'s ", 2, true)
    if not a or byte(s, 1) == 32 then return nil end
    return P().Fill(s, { { a = 1, b = a - 1, en = sub(s, 1, a - 1) } })
end

-- A value slot at the very end, filled with "".
local function Tail(s)
    if byte(s, #s) ~= 32 then return nil end
    return P().Fill(s, { { a = #s + 1, b = #s, kind = "empty" } })
end

-- The cheap tooltip gate's extra yes (Tips.lua): a text whose template with an empty end slot is ours.
function Sh.Maybe(s)
    return byte(s, #s) == 32 and ns.BGT[Key(s .. "%s")] ~= nil
end

-- An edit box's hint (Screen.lua asks this for a label in an edit box only): "<words> <sample search>". The sample is a
-- search term the player can type (a word, a level, a filter): in small letters, so no free name (lesson 7), and
-- kept as it is, because Baganator's search knows only the English.
function Sh.Hint(s)
    s = U.Plain(s)
    if not s or #s > 120 or find(s, CYR) or find(s, "[\n\t]") or find(s, "  ", 1, true) then return nil end
    local i, cuts = find(s, " ", 1, true), 0
    while i and cuts < 12 do
        local k = Key(sub(s, 1, i) .. "%s")
        if ns.SORT[k] == "f" and i < #s then
            local ok, uk = pcall(string.format, ns.BGT[k], sub(s, i + 1))
            return ok and uk or nil
        end
        i, cuts = find(s, " ", i + 1, true), cuts + 1
    end
    return nil
end

-- Words.lua's last try for a whole text: ours, or nil.
function Sh.More(s)
    if type(s) ~= "string" or s == "" or #s > 200 then return nil end
    return Global(s) or Tail(s) or Possessive(s) or List(s) or Peel(s)
end
