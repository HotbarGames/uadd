-- UADD - Mastercraft: our words on its Crafters start page (Mastercraft 2.5.4, Tabs/CraftersHome.lua).
--
-- Every string of that page is a "raw" one (Raw.lua), so nothing of it was ours. Its parts are known by their
-- place on the page, never by what they say (lesson 13): the page's bar holds .server, .req and .title, and its
-- parent is the page (.bar, .me, .online, .Fill). Raw.Look (wrapped here) sees the bar once and marks each string
-- that holds Mastercraft's own words; names of players, the server, recipes and plain numbers are not marked.
--   * A text Mastercraft cut (its ">" taken off the end): our word for the whole text, cut the same way.
--   * The page's data has some texts read from its older page's strings with GetText, and those are ours already.
--     Before the page draws them, each gets the English behind it back (that string's mcRaw): the page never holds
--     our words, so its strings keep their own font (it swaps in another for a Cyrillic text) and their English.
--   * The page measures its strings right after it sets them. Our SetText hook runs before that, so its layout
--     fits our words. When the words change with no fill of its own (hold, off, on, the first look), the page's
--     own Fill runs again with the data of its last fill; never in combat, and only when shown.

local _, ns = ...
local U = UADD
local R, S, W = ns.Raw, ns.Screen, ns.Words

local CYR = "[\208-\210]"
local pages = setmetatable({}, { __mode = "k" })    -- the page -> { c = its tab, D = its last data, stale }

local function Own(text) return not text:find(CYR) end   -- a marked string: any text of Mastercraft's English

-- ── Readers (mcWords): each returns (Ukrainian or nil, waited) ──────────────────────────────────────

local function Cut(s)
    local uk, wait = W.Try(s .. " >")
    if not uk then return W.Try(s) end
    return (uk:gsub("%s*>%s*$", "")), wait
end

-- "<setting>: <its state>", two texts of its own glued: both ours, or the line stays English.
local function Pair(s)
    local uk, wait = W.Try(s)
    local a = not uk and s:find(": ", 1, true)
    if not a then return uk, wait end
    local left, w1 = W.Try(s:sub(1, a - 1))
    local right, w2 = W.Try(s:sub(a + 2))
    return left and right and (left .. ": " .. right) or nil, w1 or w2
end

-- ── The page's data, English in every place that read ours ──────────────────────────────────────────

local function Get(t, ...)
    for i = 1, select("#", ...) do
        if type(t) ~= "table" then return nil end
        t = rawget(t, (select(i, ...)))
    end
    return t
end

local function English(c, D)
    local function Back(t, key, fs)
        local v = type(t) == "table" and U.Plain(t[key])
        if type(v) ~= "string" then return end
        if not v:find(CYR) then                     -- (held: its English with our mark in it, read back by the page)
            if type(fs) == "table" then t[key] = ns.LineReal(fs, v) end
            return
        end
        local raw = type(fs) == "table" and rawget(fs, "mcRaw")
        if type(raw) == "string" and U.Plain(fs:GetText()) == v then t[key] = raw end
    end
    Back(D, "status", Get(c, "hubProfile", "st"))
    Back(D, "line", Get(c, "hubProfile", "profs"))
    Back(D, "note", Get(c, "hubProfile", "note"))
    Back(D.online, "empty", Get(c, "tiles", 1, "l1"))
    Back(D.top, "empty", Get(c, "topCard", "empty"))
    for _, row in ipairs(Get(D, "watch", "rows") or {}) do Back(row, "right", Get(row, "old", "prof")) end
end

-- ── The page's own layout again ─────────────────────────────────────────────────────────────────────

local function Lay(H, p)
    if not ns.Lang.MastercraftEnglish() then return end    -- another language: Mastercraft draws it itself
    if not U.Yes(H:IsVisible()) then p.stale = true return end
    p.stale = nil
    if p.D then H:Fill(p.D) elseif p.c then p.c:FillHub() end
end

local waiting = false                               -- one try is due after combat (lesson 36: once, the last state)
local LayAll
local function After() waiting = false LayAll() end
LayAll = function()
    if waiting or next(pages) == nil then return end
    if U.AfterCombat(After) then waiting = true return end
    for H, p in pairs(pages) do U.SafeCall(Lay, H, p) end
end

-- ── Marking ─────────────────────────────────────────────────────────────────────────────────────────

-- The page's fitter reads the font, sets the text, then a smaller size with the font it read. When our line was there
-- and an English one comes (a name no source has), that font is ours: its own file at that size, or it would stay.
local file                                          -- the page's own font file (its server's string, never ours)
local function OwnFile(fs, path, size, flags)
    if not file or not ns.WordsWanted() or not U.IsCyrFont(path) then return end     -- (held: ours is kept)
    local text = U.Plain(fs:GetText())
    if type(text) == "string" and Own(text) then fs:SetFont(file, size, flags) end
end

local function Mark(fs, own, words)
    if type(fs) ~= "table" then return end
    R.Mark(fs, own, words)
    hooksecurefunc(fs, "SetFont", function(...) U.SafeCall(OwnFile, ...) end)
end

local function MarkCard(card)
    Mark(Get(card, "head", "title"), Own)
    Mark(Get(card, "head", "more"), Own, Cut)
    Mark(Get(card, "empty"), Own, Pair)
    Mark(Get(card, "foot"), Own)
end

local function MarkPage(H)
    local bar, me, on, fav = H.bar, H.me, H.online, Get(H, "favs")
    Mark(bar.title, Own)
    for _, b in ipairs({ "req", "shop", "orders" }) do Mark(Get(bar, b, "label"), Own) end
    Mark(Get(me, "pill", "t"), Own)
    Mark(Get(me, "line"), Own)
    Mark(Get(me, "go"), Own, Cut)
    Mark(Get(H, "find", "hint"), Own)
    for _, key in ipairs({ "online", "orders", "asks", "favs", "top", "watch" }) do MarkCard(Get(H, key)) end
    for i = 1, 3 do Mark(Get(on, "rows", i, "t"), Own) end
    for _, key in ipairs({ "orders", "asks" }) do
        for _, r in ipairs(Get(H, key, "rows") or {}) do
            Mark(Get(r, "right"), Own)
            -- the row's name is a recipe, kept in English; only its word for one it does not know is ours
            Mark(Get(r, "name"), function(t) return t == "Unknown recipe" end)
        end
    end
    Mark(Get(fav, "none"), Own)
    Mark(Get(fav, "say"), Own)
    Mark(Get(fav, "add", "label"), Own)
    for _, r in ipairs(Get(H, "top", "rows") or {}) do
        Mark(Get(r, "sub"), Own)                                   -- a profession; the name is a player's
        Mark(Get(r, "right"), Own)
    end
    for _, r in ipairs(Get(H, "watch", "rows") or {}) do Mark(Get(r, "right"), Own) end
end

-- The tab that owns the page (it keeps the page in .home and fills it).
local function Tab(H)
    local f = H
    for _ = 1, 12 do
        f = U.ParentOf(f)
        if type(f) ~= "table" or U.Secret(f) then return nil end
        if rawget(f, "home") == H and type(f.FillHub) == "function" then return f end
    end
end

local function Page(bar)
    local H = U.ParentOf(bar)
    if type(H) ~= "table" or U.Secret(H) or pages[H] or rawget(H, "bar") ~= bar then return end
    local fill = rawget(H, "Fill")
    if not (Get(H, "me") and Get(H, "online") and type(fill) == "function") then return end
    local c = Tab(H)
    local p = { c = c }
    pages[H] = p
    local path = bar.server:GetFont()
    file = type(path) == "string" and not U.IsCyrFont(path) and path or nil
    MarkPage(H)
    -- Its own field, in front of its own function for good (off too: then nothing in the data is ours).
    local function Before(D)
        p.D = nil
        if type(D) ~= "table" or not ns.Lang.MastercraftEnglish() then return end
        English(c, D)
        p.D = D
    end
    function H.Fill(self, D)
        U.SafeCall(Before, D)
        return fill(self, D)
    end
    if type(rawget(H, "Orders")) == "function" then              -- new orders between two fills
        hooksecurefunc(H, "Orders", function(_, e) if p.D and type(e) == "table" then p.D.orders = e end end)
    end
    U.HookScript(H, "OnShow", function() if p.stale then LayAll() end end)
    -- Filled before we saw it: once more now, and once when our font file is surely loaded (its widths are right then).
    if ns.WordsWanted() then
        C_Timer.After(0, LayAll)
        C_Timer.After(1, LayAll)
    end
end

local look = R.Look
function R.Look(f)
    look(f)
    if type(f) ~= "table" then return end
    if rawget(f, "server") and rawget(f, "req") and rawget(f, "title") then
        U.SafeCall(Page, f)
    end
end

-- The hold key, off and on: every string first, then the layout by the words now shown.
local sync = S.Sync
function S.Sync()
    sync()
    LayAll()
end
