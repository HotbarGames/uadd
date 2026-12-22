-- UADD - Glowing Bars: reading its on-screen messages (Notice.lua draws them). Pure: touches no frame.
-- Each line is the addon's colour runs: "|cffRRGGBB<words>|r", or (one line per type) several runs joined by " ",
-- each but the last ending in ",". <words> is one of:
--   a whole text of ours (a type word alone, a party or count template)  -> Words.Translate;
--   "<type word>: <name>", "<type word>: <name> (<count>)"              -> our type word + the name by the routes;
--   a later run of a one-line-per-type row: the bare name (its type word said by the first run) -> the routes.
-- A name only through U.NameText (Item and Spell routes: ClassicUA first, then UALL Forever; lessons 9, 20, 25).
-- One part unknown: the whole line stays English (no half lines). A "not now" of any part (a name alone, or a name in
-- a template's slot) is never kept: Waited() tells Notice.lua to ask again later (lesson 34).
-- A name alone, or the player's own message text, is never changed (lesson 13: it cannot be told from the player's).
-- The shared text (WowkitNotices.text): only entries whose owner is Glowing Bars ("GlowingBars", "GlowingBars-table")
-- are read; any other owner's line stays exactly as it is.

local _, ns = ...
local U = UADD

local Rd = {}
ns.NoticeRead = Rd

local KEY = "gb"
local OWNER = "GlowingBars"
local KINDS = { "item", "spell" }
local NAMEOPT = { whole = true }
local MAXLINES, MAXMEMO = 12, 200
local find, sub, concat = string.find, string.sub, table.concat

local W = ns.Words
local memo, nmemo = {}, 0
local waited = false

-- Our whole text for t, noting a "not now" of a name in its slots.
local function Whole(t)
    local uk = W.Translate(t)
    if not uk and W.Waited and W.Waited() then waited = true end
    return uk
end

-- "<name>" or "<name> (<count>)": the name through the routes, the count as it is.
local function Name(s)
    local name, count = s, nil
    local a = find(s, " (", 1, true)
    if a and sub(s, -1) == ")" then
        count = sub(s, a + 2, -2)
        if not find(count, "^%d+$") then return nil end
        name = sub(s, 1, a - 1)
    end
    if name == "" or find(name, "[%[%(|\n]") then return nil end
    local uk, wait = U.NameText(name, KINDS, NAMEOPT)
    if wait then waited = true end
    if not uk then return nil end
    return count and (uk .. " (" .. count .. ")") or uk
end

-- One run's words. typed: the row's first run had a type word, so a bare name may follow.
local function Part(t, typed)
    local uk = Whole(t)
    if uk then return uk, false end
    local a = find(t, ": ", 1, true)
    if a then
        local typ = sub(t, 1, a - 1)
        if not W.Maybe(typ) then return nil end
        local ut, un = Whole(typ), Name(sub(t, a + 2))
        if ut and un then return ut .. ": " .. un, true end
        return nil
    end
    if typed then return Name(t), true end
    return nil
end

-- One line: its colour runs, each whole; anything else (no colour, a stray code): nil, the line as it is.
local function Line(s)
    local out, n, pos, typed = {}, 0, 1, false
    while pos <= #s do
        if sub(s, pos, pos + 3) ~= "|cff" or not find(sub(s, pos + 4, pos + 9), "^%x%x%x%x%x%x$") then return nil end
        local e = find(s, "|r", pos + 10, true)
        if not e then return nil end
        local t, last = sub(s, pos + 10, e - 1), e + 1 >= #s
        local comma = ""
        if not last then
            if sub(s, e + 2, e + 2) ~= " " or sub(t, -1) ~= "," then return nil end
            t, comma = sub(t, 1, -2), ","
        end
        local uk, hadType = Part(t, n > 0 and typed)
        if not uk then return nil end
        if n == 0 then typed = hadType end
        n = n + 1
        out[n] = sub(s, pos, pos + 9) .. uk .. comma .. "|r"
        pos = e + 3
    end
    return n > 0 and concat(out, " ") or nil
end

-- Several lines: each one ours or the whole text as it is.
local function Lines(s)
    local out, n, pos = {}, 0, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        n = n + 1
        if n > MAXLINES then return nil end
        local uk = Line(sub(s, pos, e - 1))
        if not uk then return nil end
        out[n] = uk
        pos = e + 1
    end
    return concat(out, "\n")
end

-- One text of its own (memo: ours, or a miss with no "not now" in it; a "not now" is never kept: lessons 34, 40).
local function Ours(s)
    local hit = memo[s]
    if hit ~= nil then return hit or nil end
    local was = waited
    waited = false
    local ok, uk = pcall(Lines, s)
    local now = waited
    waited = was or now
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, KEY, tostring(uk)) end
        return nil
    end
    if uk == s then uk = nil end
    if uk or not now then
        if nmemo >= MAXMEMO then memo, nmemo = {}, 0 end
        memo[s], nmemo = uk or false, nmemo + 1
    end
    return uk
end

-- The shared text: its entries rebuilt, Glowing Bars' read, the rest as they are. Must match what shows.
local function Shared(s)
    local g = rawget(_G, "WowkitNotices")
    local list = type(g) == "table" and rawget(g, "entries")
    if type(list) ~= "table" then return nil end
    local en, out, any = {}, {}, false
    for i = 1, #list do
        local e = list[i]
        if type(e) ~= "table" then return nil end
        local text, owner = U.Plain(rawget(e, "text")), U.Plain(rawget(e, "owner"))
        if type(text) ~= "string" then return nil end
        en[i], out[i] = text, text
        if type(owner) == "string" and find(owner, OWNER, 1, true) == 1 then
            local uk = Ours(text)
            if uk then out[i], any = uk, true end
        end
    end
    if not any or concat(en, "\n") ~= s then return nil end
    return concat(out, "\n")
end

-- Reset() before a look; Waited(): a part of it said "not now" since.
function Rd.Reset() waited = false end
function Rd.Waited() return waited end
function Rd.Forget() memo, nmemo = {}, 0 end
Rd.Ours, Rd.Shared, Rd.Line, Rd.Lines = Ours, Shared, Line, Lines
