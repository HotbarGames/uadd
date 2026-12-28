-- UADD - EllesmereUI: our wrapper over each of its three translation calls (L, Lf, EnKey; the lookup behind them is
-- Engine.lua). Each call reads on, off and the hold key, so the copies its later files keep in a local (the options
-- pages load on demand and copy ours) follow too. A player who picked a language in EllesmereUI's own setting keeps
-- it: we step aside. Any error gives the addon's own result (lessons 19, 26). No English of EllesmereUI is stored here.

local _, ns = ...
local U = UADD
local find, select, type, pcall, tonumber = string.find, select, type, pcall, tonumber

local E = ns.Engine
local KEY, CYR, MAXLEN = E.KEY, E.CYR, E.MAXLEN
local NAMES = { "L", "Lf", "EnKey" }
local Hash, Drawn = E.Hash, E.Drawn

local served = 0                                 -- how many times ours went out (the status line)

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
    if #s <= MAXLEN and find(s, "%a") and not find(s, CYR) and tonumber(s) == nil and ns.EUI[Hash(s)] == nil
        and not (ns.EUI_NAMES and ns.EUI_NAMES[Hash(s)]) then                 -- a game name: the sources' gap, not ours
        pcall(U.Missed, KEY, s)
    end
end

-- What it prints to the chat: its English while the chat's font has no Ukrainian letters (UADD/ChatTable.lua).
local PRINTED = {}
for h, how in pairs(ns.chatKeys) do if how == true then PRINTED["Code." .. h] = true end end

local function Ours(name, s, ...)
    if not U.Plain(s) or s == "" then return nil end                       -- the secret test first (lesson 35)
    if not Wanted() then return nil end
    if name == "L" and ns.Typed and ns.Typed.Is(s) then return nil end   -- a name the player typed: as typed, no miss
    if PRINTED[Hash(s)] and U.ChatBad() then return nil end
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
        local en = E.Back(s)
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

function E.Served() return served end
function E.OnTop(name)                           -- for the checks: is ours on the table now
    local eui = rawget(_G, "EllesmereUI")
    return type(eui) == "table" and eui[name] == mine[name]
end
E.Mine = mine
