-- UADD - EllesmereUI: its own translation calls, ours. EllesmereUI shows nearly every text through three functions of
-- its locale file (EllesmereUI/EllesmereUI_Locale.lua:65-92): L (a text), Lf (a template filled with values) and
-- EnKey (a shown text back to its English key). We put one wrapper of ours over each (Wrappers.lua: on, off, the
-- hold key, its own language setting, errors); this file is the lookup behind them. No English of EllesmereUI is
-- stored here.
--   * L(s): our Ukrainian for the whole key s (a hash, data/text*.lua), or the addon's own result.
--   * Lf(s, ...): our template filled, only when every slot is allowed (ns.SORT: v value, f free name, t our text,
--     n a game name a source gives through U.NameText; a name no source has, or other English, keeps the whole line
--     English: no half lines). Plural marks after.
--   * A key that is a whole game name EllesmereUI draws alone (ns.EUI_NAMES, data/names.lua): the source's name.
--   * EnKey(s): our Ukrainian back to the English key it came from, else the addon's own.
-- Its own guards come first, as in its code: not a string, empty, a secret value, a number, no letter.

local _, ns = ...
local U = UADD
local find, sub, select, type, tonumber = string.find, string.sub, select, type, tonumber

local E = {}
ns.Engine = E

local KEY = "eui"
local CYR = "[\208-\210]"
local MAXLEN, MAXMEMO, MAXBACK = 400, 4000, 4000

-- ── Our words for one key ────────────────────────────────────────────────────────────────────

local memo, nmemo = {}, 0                       -- key -> ours, or false: no Ukrainian
local back, nback = {}, 0                       -- ours -> the English key it came from

local keys, nkeys = {}, 0                       -- text -> its key: its frames ask the same texts many times a second
local function Hash(s)
    local k = keys[s]
    if k then return k end
    k = "Code." .. U.Hash(s)
    if nkeys >= MAXMEMO then keys, nkeys = {}, 0 end
    keys[s], nkeys = k, nkeys + 1
    return k
end

local Slots, Format = ns.Format.Slots, ns.Format.Fill   -- Format.lua: slots and positional ones as the game fills them
local KINDS = ns.Words.KINDS                             -- the kinds of game name an `n` slot may hold (Words.lua)

local function Remember(uk, en)
    local had = back[uk]
    if had == nil then
        if nback >= MAXBACK then back, nback = {}, 0 end
        nback = nback + 1
        back[uk] = en
    elseif had ~= en and not find(en, "%l") then
        back[uk] = en                            -- two keys, one Ukrainian: the upper-case key wins, as in its own code
    end
end

-- Ours for key s as it is (no slots filled), or nil. A key with slots is ours only when the addon itself may fill
-- them later (L(s):format(...)): every slot a value or a free name, no plural mark (Words.Field's rule).
-- A whole game name EllesmereUI draws alone (ns.EUI_NAMES[key] = its kind, data/names.lua, made at build time from
-- its rows): the name a source gives (U.NameText, one whole name), else nil. Never kept here: U.NameText keeps its
-- answers by the sources' signature, and a "wait" is asked again (lessons 34, 40, 56).
local ONE, WHOLE = {}, { whole = true }          -- kind -> { kind }: made once, not on every redraw (U.NameText only reads them)
local function Name(k, s)
    local kind = ns.EUI_NAMES and ns.EUI_NAMES[k]
    if type(kind) ~= "string" or not U.NameText or Slots(s) > 0 then return nil end
    local kinds = ONE[kind]
    if not kinds then kinds = { kind } ONE[kind] = kinds end
    local uk = U.NameText(s, kinds, WHOLE)
    if type(uk) ~= "string" or uk == "" or uk == s or not find(uk, CYR) then return nil end
    return uk
end

local function Plain(s)
    local hit = memo[s]
    if hit ~= nil then return hit or nil end
    local k = Hash(s)
    local uk = ns.EUI[k]
    if uk == nil and ns.EUI_NAMES and ns.EUI_NAMES[k] then return Name(k, s) end
    if type(uk) ~= "string" or uk == "" or uk == s then
        uk = nil
    elseif Slots(s) > 0 then
        local sorts = ns.SORT[k]
        if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then uk = nil end
    elseif find(uk, "{", 1, true) then
        uk = U.Plural(uk, true)
    end
    if nmemo >= MAXMEMO then memo, nmemo = {}, 0 end
    memo[s], nmemo = uk or false, nmemo + 1
    return uk
end

local function Letters(x)                        -- English letters left after colour codes, links and icons
    local t = x:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
        :gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|n", "")
    return find(t, "%a") ~= nil
end

-- Texts already drawn, for the walker (Screen.lua): our line -> its English line, and the English line -> ours
-- (a key as it is, or a template filled with its values). Bounded; only texts ours replaced.
local drawn, ndrawn = {}, 0
local fwd = {}
local function Drawn(uk, en)
    if drawn[uk] ~= nil or uk == en then return end
    if ndrawn >= MAXBACK then drawn, fwd, ndrawn = {}, {}, 0 end
    ndrawn = ndrawn + 1
    drawn[uk], fwd[en] = en, uk
end

-- One argument for slot letter c: what goes in, or nil (the whole line stays English).
-- Cyrillic with English letters left is a half line (its own template around our word, lesson 78): only a whole
-- text of ours (one L or Lf gave) may go in.
local function Arg(c, x)
    if issecretvalue and issecretvalue(x) then return nil end             -- a secret value: the line stays English
    local tx = type(x)
    if tx == "number" then return (c == "v" or c == "f") and x or nil end
    if tx ~= "string" then return nil end
    if c == "f" then return x end
    if find(x, CYR) then                                                  -- ours, or a game name a source gave
        if c ~= "t" and c ~= "n" then return nil end
        if find(x, "%a") and Letters(x) and back[x] == nil and drawn[x] == nil then return nil end
        return x
    end
    if c == "v" then return (not Letters(x)) and x or nil end
    if c == "t" then return E.Tr(x) end
    if c == "n" then                             -- a game name: a source's Ukrainian (U.NameText), else the line stays English
        if not Letters(x) then return x end      -- no English letters: a number or a code, as Shapes takes it
        if not U.NameText then return nil end
        local uk = U.NameText(x, KINDS)
        if type(uk) ~= "string" or uk == "" or uk == x or not find(uk, CYR) then return nil end
        return uk
    end
    return nil                                   -- a mark we do not know
end

-- Ours for a template filled with its values, or nil (the addon's own Lf then: its result, or its own error).
local function Fill(s, ...)
    local n = select("#", ...)
    local want = Slots(s)
    if want ~= n then return nil end
    if n == 0 then
        local uk = Plain(s)
        return uk and Format(uk, {}, 0)
    end
    local k = Hash(s)
    local uk = ns.EUI[k]
    if type(uk) ~= "string" or uk == "" then return nil end
    local sorts = ns.SORT[k]
    if type(sorts) ~= "string" or #sorts < n then return nil end
    local args, given = { ... }, { ... }
    for i = 1, n do
        local a = Arg(sub(sorts, i, i), args[i])
        if a == nil then return nil end
        args[i] = a
    end
    local out = Format(uk, args, n)
    if type(out) ~= "string" then return nil end
    out = U.Plural(out, true)
    local en = Format(s, given, n)
    if en then Drawn(out, en) end
    return out
end

-- The pure lookup (the checks call it): ours for s, filled with ... when given, or nil (the English stays).
-- It does not look at on, off or the hold key; EllesmereUI.L / .Lf do.
local function Fit(s)
    if not U.Plain(s) or s == "" or #s > MAXLEN then return false end     -- the secret test first (lesson 35)
    return tonumber(s) == nil and find(s, "%a") ~= nil and not find(s, CYR)
end

function E.Tr(s, ...)
    if not Fit(s) then return nil end
    local uk
    if select("#", ...) == 0 then uk = Plain(s) else uk = Fill(s, ...) end
    if uk then Remember(uk, s) end
    return uk
end
ns.EUI_Tr = E.Tr

-- As the addon's Lf(s, ...) is: the template filled, also with no values (its "%%" becomes "%").
function E.TrF(s, ...)
    if not Fit(s) then return nil end
    local uk = Fill(s, ...)
    if uk and select("#", ...) == 0 then Remember(uk, s) end
    return uk
end

-- For the walker: the English line a drawn line of ours came from, and ours for an English line it replaced.
function E.English(t) return back[t] or drawn[t] end
function E.Ours(t) return fwd[t] end
function E.Back(t) return back[t] end           -- for EnKey (Wrappers.lua): the English key of ours, only

function E.Forget()
    memo, nmemo = {}, 0                          -- `back`, `drawn` stay: our words still drawn map to their English
end
-- For Wrappers.lua (the three wrappers) and the checks.
E.Hash, E.Drawn, E.Slots, E.Format = Hash, Drawn, Slots, Format
E.KEY, E.CYR, E.MAXLEN = KEY, CYR, MAXLEN
