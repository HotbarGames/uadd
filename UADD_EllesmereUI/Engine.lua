-- UADD - EllesmereUI: its own translation calls, ours. EllesmereUI shows nearly every text through three functions of
-- its locale file (EllesmereUI/EllesmereUI_Locale.lua:65-92): L (a text), Lf (a template filled with values) and
-- EnKey (a shown text back to its English key). We put one wrapper of ours over each. It reads on, off and the hold
-- key at each call, so the copies its later files keep in a local (the options pages load on demand and copy ours)
-- follow too. No English of EllesmereUI is stored here.
--   * L(s): our Ukrainian for the whole key s (a hash, data/text*.lua), or the addon's own result.
--   * Lf(s, ...): our template filled, only when every slot is allowed (ns.SORT: v value, f free name, t our text;
--     a slot with a game name or other English keeps the whole line English: no half lines). Plural marks after.
--   * EnKey(s): our Ukrainian back to the English key it came from, else the addon's own.
-- Its own guards come first, as in its code: not a string, empty, a secret value, a number, no letter.
-- A player who picked a language in EllesmereUI's own setting keeps it: we step aside.
-- Any error gives the addon's own result (lessons 19, 26).

local _, ns = ...
local U = UADD
local find, sub, select, type, pcall, tonumber = string.find, string.sub, select, type, pcall, tonumber

local E = {}
ns.Engine = E

local KEY = "eui"
local CYR = "[\208-\210]"
local NAMES = { "L", "Lf", "EnKey" }
local MAXLEN, MAXMEMO, MAXBACK = 400, 4000, 4000

-- ── Our words for one key ────────────────────────────────────────────────────────────────────

local memo, nmemo = {}, 0                       -- key -> ours, or false: no Ukrainian
local back, nback = {}, 0                       -- ours -> the English key it came from
local served = 0                                -- how many times ours went out (the status line)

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
local function Plain(s)
    local hit = memo[s]
    if hit ~= nil then return hit or nil end
    local k = Hash(s)
    local uk = ns.EUI[k]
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
    return nil                                   -- n in English, or a mark we do not know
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

-- ── The wrappers ─────────────────────────────────────────────────────────────────────────────

local orig = {}                                  -- the addon's own function, per name (never one of ours)
local under = {}                                 -- what was on the table right under ours when it went on
local mine = {}                                  -- our wrapper, per name: made once, kept for good
local isMine = {}
local depth = 0

-- The function under ours. Inside a call of ours (another addon's wrapper over ours calls us again): the addon's
-- own, so a wrapper pair never loops (lesson 37 again: a loop of tail calls is a freeze).
local function Below(name)
    local fn = under[name]
    if depth > 1 or type(fn) ~= "function" or isMine[fn] then fn = orig[name] end
    return fn
end

-- Their result with our depth mark held over the call; their own error goes on as theirs.
local function Theirs(name, s, ...)
    local fn = Below(name)
    if type(fn) ~= "function" then depth = depth - 1 return s end
    local ok, r = pcall(fn, s, ...)
    depth = depth - 1
    if not ok then error(r, 0) end
    return r
end

local function Wanted()
    if not ns.WordsWanted() then return false end
    local eui = rawget(_G, "EllesmereUI")
    if type(eui) ~= "table" then return false end
    local loc = eui.LOCALE
    if loc ~= nil and loc ~= "enUS" and loc ~= "enGB" then return false end      -- its own language setting wins
    return ns.Fonts == nil or ns.Fonts.Live()                                     -- never Ukrainian before our font
end

-- /uadd missed: a key with no Ukrainian at all (one we have but keep English here, for its slots, is not missed).
local function Missed(s)
    if #s <= MAXLEN and find(s, "%a") and not find(s, CYR) and tonumber(s) == nil and ns.EUI[Hash(s)] == nil then
        pcall(U.Missed, KEY, s)
    end
end

local function Ours(name, s, ...)
    if not U.Plain(s) or s == "" then return nil end                       -- the secret test first (lesson 35)
    if not Wanted() then return nil end
    local uk
    if name == "L" then
        uk = E.Tr(s)
        if uk then Drawn(uk, s) end
    else
        uk = E.TrF(s, ...)
        if uk and select("#", ...) == 0 then Drawn(uk, s) end
    end
    if uk then served = served + 1 else Missed(s) end
    return uk
end

local function Try(name, s, ...)
    depth = depth + 1
    if depth > 1 then return Theirs(name, s, ...) end    -- called again from under ours: theirs only
    local ok, uk = pcall(Ours, name, s, ...)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, tostring(uk)) end
        uk = nil
    end
    if uk ~= nil then depth = depth - 1 return uk end
    return Theirs(name, s, ...)
end

mine.L = function(s) return Try("L", s) end
mine.Lf = function(s, ...) return Try("Lf", s, ...) end
mine.EnKey = function(s)
    depth = depth + 1
    if depth == 1 and U.Plain(s) and s ~= "" then
        local en = back[s]
        if type(en) == "string" then depth = depth - 1 return en end
    end
    return Theirs("EnKey", s)
end
for _, name in ipairs(NAMES) do isMine[mine[name]] = true end

-- Ours on top of each of the three. Only while on (lesson 37); never twice; never saves ours as theirs.
function E.Install()
    if not ns.On() then return end
    local eui = rawget(_G, "EllesmereUI")
    if type(eui) ~= "table" then return end
    for _, name in ipairs(NAMES) do
        local cur = eui[name]
        if type(cur) == "function" and not isMine[cur] then
            if orig[name] == nil then orig[name] = cur end
            under[name] = cur
            eui[name] = mine[name]
        end
    end
end

-- Off: what was under ours goes back where ours is on top; a later wrapper of another addon is left alone. The
-- copies kept in locals still call ours, which gives the addon's own result while off.
function E.Remove()
    local eui = rawget(_G, "EllesmereUI")
    if type(eui) ~= "table" then return end
    for _, name in ipairs(NAMES) do
        if eui[name] == mine[name] then
            local fn = under[name]
            if type(fn) ~= "function" or isMine[fn] then fn = orig[name] end
            if type(fn) == "function" then eui[name] = fn end
        end
    end
end

function E.Forget()
    memo, nmemo = {}, 0                          -- `back`, `drawn` stay: our words still drawn map to their English
end
function E.Served() return served end
function E.OnTop(name)                           -- for the checks: is ours on the table now
    local eui = rawget(_G, "EllesmereUI")
    return type(eui) == "table" and eui[name] == mine[name]
end
E.Mine, E.Slots, E.Format = mine, Slots, Format
