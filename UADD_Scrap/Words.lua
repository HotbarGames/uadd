-- UADD - Scrap: our Ukrainian for one whole English text of Scrap2. No English of Scrap2 is stored here: data/text*.lua
-- knows ours by Scrap2's own locale keys (T: M. its main table, W. its window's, C. its settings'), and the English of
-- each key is read from its AceLocale tables at run time (they are only read, never written). A key its code asks for
-- and en.lua lacks shows its own name (AceLocale, silent): that name is then the English.
-- A text is tried, in order:
--   1. whole; a word of the game Scrap2 shows (GAME: a global's English -> our glossary's word);
--   2. as a template with its slots filled (S): v a value, f a free name (a list's, an addon's, a version), t a tag's
--      name (Tags.lua: ours for its own tags, as typed for the player's), n an item's name (UADD's item route);
--   3. without what is glued around it: icons, |W..|w, colour codes. They stay as they are.
-- A slot with other English in it: nil, the whole text stays English (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub, gsub, match = string.find, string.sub, string.gsub, string.match

local T, S = ns.T or {}, ns.SORT or {}
local W = {}
ns.Words = W

local CYR, MAXLEN, MAXCACHE = "[\208-\210]", 1200, 400
local TABLES = { M = "Scrap2", W = "Scrap2_Window", C = "Scrap2_Config" }

-- The game's words Scrap2 shows on its own windows, menus and tooltips: global -> glossary id, or our text ("=").
local GAME = {
    OPTIONS = "ui.settings", KEY_BINDINGS = "=Прив'язки клавіш", OTHER = "ui.other", DELETE = "ui.delete",
    EDIT = "ui.edit", OKAY = "ui.ok", CANCEL = "ui.cancel", COLOR = "=Колір", SEARCH = "ui.search",
    PREVIOUS = "ui.previous", NEXT = "ui.next", VIDEO_OPTIONS_ENABLED = "ui.enabled",
    NOT_BOUND = "ui.not_bound", GUILDCONTROL_DEPOSIT_ITEMS = "=Покласти предмети", BAG_FILTER_EQUIPMENT = "gear.equipment",
    BAG_FILTER_CONSUMABLES = "bag.consumables", ITEM_SOULBOUND = "gear.soulbound",
    ITEM_ACCOUNTBOUND = "=Прив'язано до облікового запису", MOUNT_JOURNAL_FILTER_UNUSABLE = "=Непридатне для вас",
    FOLLOWERLIST_LABEL_UNCOLLECTED = "=Не зібране", MINIMAP_TRACKING_VENDOR_REAGENT = "vendor.reagents",
    MACRO_POPUP_CHOOSE_ICON = "=Виберіть значок:", ICON_SELECTION_TITLE_CURRENT = "=Поточний значок",
    ITEM_QUALITY0_DESC = "gear.quality_poor", ITEM_QUALITY1_DESC = "gear.quality_common",
    ITEM_QUALITY2_DESC = "gear.quality_uncommon", ITEM_QUALITY3_DESC = "gear.quality_rare",
    ITEM_QUALITY4_DESC = "gear.quality_epic", ITEM_QUALITY5_DESC = "gear.quality_legendary",
}
W.GAME = GAME

local exact, shapes, built                       -- English -> ours; the templates; false until built
local cache, ncache = {}, 0
local tagged = false                              -- the text asked now holds a tag's name: not kept (tags change)
local back, nback = {}, 0                        -- ours -> its English, for a pop-up shown now (SushiPopups)

function W.Word(id)
    if sub(id, 1, 1) == "=" then return sub(id, 2) end
    local uk = U.Glossary and U.Glossary.Text and U.Glossary.Text(id)
    return type(uk) == "string" and uk ~= "" and uk or nil
end

-- The name of the list Scrap2 starts with: the game's word (only where a list's name is asked), or nil.
local FIRST = { DEFAULT = "ui.profile_default" }
function W.FirstList(s) return s ~= "" and s == rawget(_G, "DEFAULT") and W.Word(FIRST.DEFAULT) or nil end

-- ── The index, from Scrap2's own tables ──────────────────────────────────────────────────────────

local function Escape(s) return (gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- A template's English as a pattern, with its plain start and end (the cheap test).
local function Shape(en, uk, sorts)
    local pat, pos, first, last = "^", 1, nil, nil
    while true do
        local a, b = find(en, "%%[sd]", pos)
        local piece = sub(en, pos, (a or #en + 1) - 1)
        pat = pat .. Escape(piece)
        if not a then last = piece break end
        first = first or piece
        pat = pat .. "(.-)"
        pos = b + 1
    end
    return { pat = pat .. "$", first = first or "", last = last or "", uk = uk, sorts = sorts }
end

local function Tables()
    local lib = LibStub and LibStub("AceLocale-3.0", true)
    local out = {}
    for p, name in pairs(TABLES) do
        local ok, L = pcall(function() return lib:GetLocale(name, true) end)
        if ok and type(L) == "table" then out[p] = L end
    end
    return out
end

local function English(L, key)
    local p, name = match(key, "^(%u)%.(.+)$")
    if p then
        if not L[p] then return nil end
        local en = rawget(L[p], name)
        return en == nil and name or en
    end
    local n, more = match(key, "^FAQ%.(%d+)(.*)$")
    local list = n and L.C and rawget(L.C, "FAQs")
    if type(list) ~= "table" then return nil end
    -- Its code adds a part to one line where the game has the addon menu next to the minimap (the same test).
    local has = rawget(_G, "AddonCompartmentFrame") ~= nil
    if has and more == "" and T[key .. "_more"] or not has and more ~= "" then return nil end
    return list[tonumber(n)]
end

local function Build()
    exact, shapes, built = {}, {}, true
    local L = Tables()
    for key, uk in pairs(T) do
        local en = U.Plain(English(L, key))
        if en and en ~= "" and not find(en, CYR) then
            local sorts = S[key]
            if sorts then shapes[#shapes + 1] = Shape(en, uk, sorts) else exact[en] = uk end
        end
    end
    table.sort(shapes, function(a, b) return #a.pat > #b.pat end)            -- the fullest first
    for g, id in pairs(GAME) do
        local en = U.Plain(rawget(_G, g))
        if en and en ~= "" and not find(en, CYR) and not exact[en] then exact[en] = W.Word(id) end
    end
end

-- A part of Scrap2 loaded (or the game's words changed): read again.
function W.Forget()
    built, cache, ncache = false, {}, 0
    back, nback = {}, 0
end
function W.Count()
    if not built then Build() end
    local n = #shapes
    for _ in pairs(exact) do n = n + 1 end
    return n
end

-- ── Pieces ──────────────────────────────────────────────────────────────────────────────────────

local FRONT = { "^|W", "^|c%x%x%x%x%x%x%x%x", "^|cn[%w_]+:", "^|T[^|]*|t%s*", "^|A[^|]*|a%s*" }
local BACK = { "|w$", "|r$", "%s*|T[^|]*|t$", "%s*|A[^|]*|a$", "%s+$" }

-- What is glued around a text: the front, the text, the end; nil when nothing is.
function W.Peel(s)
    local a, b, again = 1, #s, true
    while again do
        again = false
        for _, p in ipairs(FRONT) do
            local _, e = find(sub(s, a, b), p)
            if e then a, again = a + e, true end
        end
    end
    again = true
    while again and b >= a do
        again = false
        for _, p in ipairs(BACK) do
            local at = find(sub(s, a, b), p)
            if at then b, again = a + at - 2, true end
        end
    end
    if a == 1 and b == #s or b < a then return nil end
    return sub(s, 1, a - 1), sub(s, a, b), sub(s, b + 1)
end

-- An item's name with its colour, maybe with its icon: the item route's name in it. nil, true: not known yet.
local function Item(s, any)
    local pre, core, post = W.Peel(s)
    if not pre or not (any or find(pre, "|cnIQ%d+:$")) or find(core, "|", 1, true) then return nil end
    if find(core, CYR) then return s end
    local A = U.UALL
    if type(A) ~= "table" or type(A.Item) ~= "function" then return nil end
    local ok, uk, wait = pcall(A.Item, core)
    if ok and type(uk) == "string" and find(uk, CYR) then return pre .. uk .. post end
    return nil, ok and wait == true
end
W.Item = function(s) return Item(s) end
W.Named = function(s) return Item(s, true) end            -- in any colour: a text known to be an item's name alone

-- A value: a number, money with coin icons. A letter outside a code: not a value (its English units would stay).
local function Value(s)
    local bare = gsub(gsub(gsub(s, "|T[^|]*|t", ""), "|A[^|]*|a", ""), "|c%x%x%x%x%x%x%x%x", "")
    bare = gsub(bare, "|r", "")
    return find(s, "%d") and not find(bare, "[%a\128-\255]") and s or nil
end

local FILL = {
    v = Value,
    f = function(s)
        return W.FirstList(s) or s ~= "" and #s <= 120 and not find(s, "[|\n]") and s or nil
    end,
    t = function(s) tagged = true return ns.Tags.Piece(s) end,
    n = function(s) return Item(s) end,
}

local function Fill(sh, got)
    local args, i = {}, 0
    for k in sh.sorts:gmatch(".") do
        i = i + 1
        local v, wait = FILL[k](got[i] or "")
        if not v then return nil, wait end
        args[i] = v
    end
    i = 0
    local uk = gsub(sh.uk, "%%[sd]", function() i = i + 1 return args[i] end)
    return find(sh.uk, "{", 1, true) and U.Plural(uk, true) or uk
end

local function Shaped(s)
    local waits = false
    for _, sh in ipairs(shapes) do
        if #s > #sh.first + #sh.last and sub(s, 1, #sh.first) == sh.first
            and (sh.last == "" or sub(s, -#sh.last) == sh.last) then
            local got = { match(s, sh.pat) }
            if got[1] then
                local uk, wait = Fill(sh, got)
                if uk then return uk end
                waits = waits or wait
            end
        end
    end
    return nil, waits
end

-- A text of its libraries, known by hash; a number in it is %d there.
local function Library(s)
    local uk = T["Code." .. U.Hash(s)]
    if uk or not find(s, "^%d") or #s > 40 then return uk end
    uk = T["Code." .. U.Hash((gsub(s, "%d+", "%%d")))]
    if not uk then return nil end
    local nums, i = {}, 0
    for n in s:gmatch("%d+") do nums[#nums + 1] = n end
    return (gsub(uk, "%%d", function() i = i + 1 return nums[i] end))
end

local function Whole(s)
    local uk = exact[s]
    if uk then return uk end
    local wait
    uk, wait = Shaped(s)
    if uk or wait then return uk, wait end
    return Library(s)
end

local function Look(s)
    local uk, wait = Whole(s)
    if uk or wait then return uk, wait end
    local pre, core, post = W.Peel(s)
    if not pre then return nil end
    if find(pre, "|cnIQ%d+:$") then return Item(s) end
    if find(pre, "|W", 1, true) then tagged = true return ns.Tags.Piece(s) end        -- Scrap2 wraps a tag's name so
    uk, wait = Whole(core)
    return uk and (pre .. uk .. post) or nil, wait
end

-- ── The whole text ────────────────────────────────────────────────────────────────────────────────

-- Our Ukrainian for one whole English text, or nil; nil, true: a game name in it is not known yet (ask again).
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    if not built then Build() end
    tagged = false
    local ok, uk, wait = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "scrap", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s or not find(uk, CYR) then uk = nil end
    if not tagged and (uk or not wait) then
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or false, ncache + 1
    end
    return uk, wait
end

-- Has it a letter and a fit length? The tooltips' gate is the owner (Tips.lua): this only drops numbers.
function W.Maybe(en)
    local s = U.Plain(en)
    return s ~= nil and s ~= "" and #s <= MAXLEN and find(s, "%a") ~= nil
end

-- A text with Ukrainian in it already (the player's tag in Scrap2's English) that is still ours to finish.
function W.Mixed(s)
    if not built then Build() end
    for _, sh in ipairs(shapes) do
        if #sh.first > 3 and sub(s, 1, #sh.first) == sh.first then return true end
    end
    return false
end

-- A pop-up's body both ways: ours, and its English again on hold or off.
function W.Popup(en)
    local uk = W.Translate(en)
    if uk then
        if nback >= 50 then back, nback = {}, 0 end
        if back[uk] == nil then nback = nback + 1 end
        back[uk] = en
    end
    return uk
end
function W.PopupEnglish(uk) return type(uk) == "string" and back[uk] or nil end
