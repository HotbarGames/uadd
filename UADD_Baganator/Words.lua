-- UADD - Baganator: our Ukrainian for one whole English text of Baganator. data/text*.lua knows ours by the hash of
-- each text (T, in ns.BGT) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Baganator is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Glued pieces (lesson 6): a category header is its name, maybe in a colour code, maybe with a grey count after it
-- (CategoryViews/BagLayout.lua). W.Header swaps the name only and keeps the codes and the count as they are. A name
-- the game made (an item class: C_Item.GetItemClassInfo, KEYRING, TOY, TOOLTIP_BATTLE_PET) is asked of UALL
-- Forever (U.UALL.Text, lesson 20), then of our glossary (Shown.lua Class); neither: the header stays English.
-- The player's own names stay as typed (lesson 13), known by source: Baganator's saved custom categories, sections,
-- saved searches and profiles (W.Player). Its saved data may be private to it (PrivateSavedVariables): then only
-- the words decide, a gap for the real client (Phase 2 notes).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.BGT = ns.BGT or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 400, 12, 400
local P

-- A `t` slot: a whole text of ours; or one in a single colour code (the guild bank's withdraw and deposit line:
-- ours, or the game's Yes and No through UALL Forever, or a count); or a category's name in "**" in a colour code
-- (the tooltip's attached-to line: ours, or the game's item class through UALL Forever). Else nil: all English.
local Name, Game
local function Inner(core, stars)
    if stars then return Name(core) end
    local uk = P.Exact(core)
    if uk then return uk end
    if core == rawget(_G, "YES") or core == rawget(_G, "NO") then
        local A = U.UALL
        local ok, w = pcall(function() return A.Text(core) end)
        return ok and type(w) == "string" and find(w, CYR) and w or nil
    end
    return nil
end
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 80 then return nil end
    local uk = P.Exact(x)
    if uk then return uk end
    if find(x, "^[%d,%.]+$") then return x end
    if sub(x, 1, 2) ~= "|c" or sub(x, -2) ~= "|r" or #x < 13 then return nil end
    local code, inner = sub(x, 1, 10), sub(x, 11, -3)
    if not find(code, "^|c%x%x%x%x%x%x%x%x$") or find(inner, "|", 1, true) then return nil end
    local stars = #inner > 4 and sub(inner, 1, 2) == "**" and sub(inner, -2) == "**"
    local core = stars and sub(inner, 3, -3) or inner
    if find(core, "^[%d,%.]+$") then return x end
    uk = Inner(core, stars)
    if not uk then return nil end
    return code .. (stars and ("**" .. uk .. "**") or uk) .. "|r"
end

P = U.Shapes(ns.BGT, ns.SORT, { key = "bgt", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- 3. Several lines: each one ours, or one with no words at all.
local function Lines(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = Whole(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

local function Look(s)
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    if uk == nil and ns.Shown then                 -- Shown.lua's shapes; a nested ask keeps an earlier "not now"
        local was = P.asked
        uk = ns.Shown.More(s)
        P.asked = P.asked or was
    end
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "bgt", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.BGT[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.BGT[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- ── The player's own names (lesson 13), from Baganator's saved data, read again at most once a second ──────────
local player, playerAt = {}, -1
local function Add(set, v) if type(v) == "string" and v ~= "" then set[v] = true end end
local function ReadPlayer()
    local set = {}
    local tabs = rawget(_G, "GetNumGuildBankTabs")                    -- the guild's tab names (typed by its officers)
    local info = rawget(_G, "GetGuildBankTabInfo")
    local okN, num = pcall(tabs)
    for i = 1, (okN and type(num) == "number" and type(info) == "function") and math.min(num, 16) or 0 do
        local okI, name = pcall(info, i)
        if okI then Add(set, U.Plain(name)) end
    end
    local c = rawget(_G, "BAGANATOR_CONFIG")
    local profiles = type(c) == "table" and rawget(c, "Profiles") or nil
    if type(profiles) ~= "table" then return set end
    local cur = rawget(_G, "BAGANATOR_CURRENT_PROFILE")
    local n = 0
    for name in pairs(profiles) do
        n = n + 1
        if n > 200 then break end
        Add(set, name)
    end
    local p = rawget(profiles, type(cur) == "string" and cur or "DEFAULT")
    if type(p) ~= "table" then return set end
    local cats, secs, saved = rawget(p, "custom_categories"), rawget(p, "category_sections"), rawget(p, "saved_searches")
    n = 0
    for _, v in pairs(type(cats) == "table" and cats or {}) do
        n = n + 1
        if n > 500 then break end
        if type(v) == "table" then Add(set, rawget(v, "name")) end
    end
    n = 0
    for _, v in pairs(type(secs) == "table" and secs or {}) do      -- keyed by an id; the name is its .name
        n = n + 1
        if n > 500 then break end
        if type(v) == "table" then Add(set, rawget(v, "name")) end
    end
    n = 0
    for _, v in pairs(type(saved) == "table" and saved or {}) do
        n = n + 1
        if n > 500 then break end
        if type(v) == "table" then Add(set, rawget(v, "label")) end
    end
    return set
end
-- True when `s` is a name the player gave (kept as typed). Cheap: one table read; the set is rebuilt once a second.
function W.Player(s)
    local now = GetTime and GetTime() or 0
    if now - playerAt >= 1 or now < playerAt then
        local ok, set = pcall(ReadPlayer)
        player, playerAt = ok and set or {}, now
    end
    return s ~= nil and player[s] == true
end

-- ── The game's own item class names (an `n`, lesson 9): read from the game once, asked of UALL Forever ─────────
local classes
local function Classes()
    if classes then return classes end
    classes = {}
    local get = C_Item and C_Item.GetItemClassInfo or rawget(_G, "GetItemClassInfo")
    if type(get) == "function" then
        for i = 0, 20 do
            local ok, name = pcall(get, i)
            if ok then Add(classes, U.Plain(name)) end
        end
    end
    for _, g in ipairs({ "KEYRING", "TOY", "TOOLTIP_BATTLE_PET" }) do Add(classes, U.Plain(rawget(_G, g))) end
    return classes
end
Game = function(s)
    if not Classes()[s] then if not ns.Shown then return nil end return ns.Shown.Item(s) end   -- both values
    local A = U.UALL
    if type(A) ~= "table" or type(A.Text) ~= "function" then return nil end
    local ok, uk, wait = pcall(A.Text, s)
    if not ok then return nil end
    if type(uk) == "string" and find(uk, CYR) then return uk end
    return not wait and ns.Shown and ns.Shown.Class(s) or nil, wait == true      -- no route has it: our glossary's
end

-- A category's name alone: ours, else the game's (UALL Forever); the player's own: nil.
Name = function(s)
    if s == "" or W.Player(s) then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    return Game(s)
end

-- A category header: "|cffRRGGBB" name "|r", maybe " |cAARRGGBB(N)|r" after it (BagLayout.lua). Our name in it, the
-- codes and the count as they are; nil when it has none of these pieces or its name is not ours.
local TAIL = " |c%x%x%x%x%x%x%x%x%(%d+%)|r$"
function W.Header(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > 200 or find(s, CYR) then return nil end
    local body, tail = s, ""
    local a = find(s, TAIL)
    if a then body, tail = sub(s, 1, a - 1), sub(s, a) end
    local open, core, close = "", body, ""
    if sub(body, 1, 2) == "|c" and #body > 12 and sub(body, -2) == "|r" then
        local code, inner = sub(body, 1, 10), sub(body, 11, -3)
        if find(code, "^|c%x%x%x%x%x%x%x%x$") and not find(inner, "|", 1, true) then
            open, core, close = code, inner, "|r"
        end
    end
    if open == "" and tail == "" then return nil end           -- no glue: a plain text (W.Translate)
    if find(core, "|", 1, true) then return nil end
    local uk, wait = Name(core)
    if not uk then return nil, wait end
    return open .. uk .. close .. tail
end
-- The walker's look-up: a glued header first, then the whole text. The player's own name, or a game name UALL
-- Forever cannot give yet ("not now"): nil, and the walker keeps no answer (asked again at the next draw).
function W.Screen(en)
    local s = U.Plain(en)
    if not s or s == "" then return nil end
    if W.Player(s) then return nil, false end
    local uk, wait = nil, nil P.asked = false       -- P.asked: a part inside was "not now" (Shown.lua), keep no "no"
    if sub(s, 1, 1) ~= "|" and not find(s, " |c", 1, true) then
        uk = W.Translate(s)
        if not uk then uk, wait = Game(s) end
    else
        uk, wait = W.Header(s)
        if not uk and not wait then uk = W.Translate(s) end
    end
    if uk then W.Made(uk) return uk end
    if wait or P.asked then return nil, false end
    return nil
end

-- What W.Screen gave its windows (at most 300 texts): Baganator copies a shown header into GameTooltip:SetText, so
-- the tooltip words (Tips.lua) know that Cyrillic text as ours and put our font on it.
-- W.Index: a new number each time that set changes, so the tooltip hook's kept answers (memo = W, U.MemoMaybe) go.
local made, nmade, gen = {}, 0, 0
function W.Made(uk, ask)
    if ask then return made[uk] == true end
    if made[uk] then return end
    if nmade >= 300 then made, nmade = {}, 0 end
    made[uk], nmade, gen = true, nmade + 1, gen + 1
end
function W.Index() return gen end

function W.Forget()
    cache, ncache = {}, 0
    classes = nil
    player, playerAt = {}, -1
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
