-- UADD - Flight Path Fitness: the lines it glues from pieces with `..` (lessons 6, 7, 15, 31). It has no %s templates:
-- each literal piece is a row of ours (data/text*.lua, keyed by the hash of the piece as it is, edge spaces and line
-- breaks kept), and a line is read part by part:
--   * a piece of ours as it is, or with the line breaks it carries at an end ("<title>|r" + two breaks);
--   * a route "<start> -> <end>" (Routes.lua: taxi names through UALL Forever or ClassicUA);
--   * one colour around a part ("|cff..<part>|r": the colour kept);
--   * a joiner: "  ·  " (glued to the label before it), " — ", " | ", a wide gap; each side read alone;
--   * "<n>. <part>" (the popup's list number), "<n> <unit words>" (its raw unit key, _ shown as a space);
--   * numbers, dates and clocks between pieces of ours ("<n> min <n> sec", "<label>|r <n>");
--   * "<label>: <part>"; a list "<a>, <b>, ..." (the History page's exercise names).
-- The player's own text (a custom exercise's name, description, instructions; lesson 13) is kept as typed, known by
-- where it comes from (the saved custom table and the saved history copies), never by its words.
-- One part with English left and not the player's: nil, the whole line stays English (no half lines).

local _, ns = ...
local U = UADD
local find, sub, gsub, match = string.find, string.sub, string.gsub, string.match

local G = {}
ns.Glued = G

local EDGES = { "\n\n", "\n" }
local SEPS = { "  \194\183  ", " \226\128\148 ", " | ", "  " }      -- "  ·  ", " — ", " | ", a wide gap
local MAXDEPTH = 8

local function Exact(x)
    local P = ns.Words and ns.Words.P
    return P and P.Exact(x) or nil
end

-- A piece of ours, also when the addon's literal carries line breaks at one end that the line split cut off.
local function Piece(x)
    if x == "" or not find(x, "%a") then return nil end
    local uk = Exact(x)
    if uk then return uk end
    for _, e in ipairs(EDGES) do
        uk = Exact(x .. e)
        if uk and #uk > #e and sub(uk, -#e) == e then return sub(uk, 1, -#e - 1) end
        uk = Exact(e .. x)
        if uk and #uk > #e and sub(uk, 1, #e) == e then return sub(uk, #e + 1) end
    end
    return nil
end
G.Piece = Piece

-- ── The player's own text, by source (lesson 13) ────────────────────────────────────────────────
local typed, typedAt = {}, nil
local function Add(set, e)
    if type(e) ~= "table" then return end
    for _, k in ipairs({ "name", "description", "instructions" }) do
        local v = rawget(e, k)
        if type(v) == "string" and v ~= "" then set[v] = true end
    end
end
local function Custom(e)
    if type(e) ~= "table" then return false end
    local src, id = rawget(e, "source"), rawget(e, "id")
    return src == "custom" or (type(id) == "string" and sub(id, 1, 7) == "custom_")
end
-- Rebuilt at most once a frame (a page's many lines share it).
local function Typed()
    local now = type(GetTime) == "function" and GetTime() or nil
    if now ~= nil and now == typedAt then return typed end
    local set = {}
    local db = rawget(_G, "FlightPathFitnessDB")
    if type(db) == "table" then
        local lib = rawget(db, "exerciseLibrary")
        local list = type(lib) == "table" and rawget(lib, "customExercises")
        if type(list) == "table" then for _, e in pairs(list) do Add(set, e) end end
        local hist = rawget(db, "workoutHistory")
        if type(hist) == "table" then
            for _, h in ipairs(hist) do
                local ex = type(h) == "table" and rawget(h, "exercises")
                if type(ex) == "table" then for _, e in ipairs(ex) do if Custom(e) then Add(set, e) end end end
            end
        end
    end
    typed, typedAt = set, now
    return set
end
-- Also in one colour of the addon's (its Library row: "|cffffd780<name>|r"): a custom exercise named like a built-in one
-- stays as typed there too (lesson 13), so a row of that name stays English, never ours by its words.
function G.Typed(x)
    if type(x) ~= "string" then return false end
    local set = Typed()
    if set[x] then return true end
    local inner = match(x, "^|c%x%x%x%x%x%x%x%x(.-)|r$")
    return inner ~= nil and set[inner] == true
end
-- Does s hold a field the player typed in Cyrillic (Born.lua: such lines are the player's, never the walker's)?
local CYR = "[\208-\210]"
function G.HasTyped(s)
    if type(s) ~= "string" then return false end
    for v in pairs(Typed()) do
        if find(v, CYR) and find(s, v, 1, true) then return true end
    end
    return false
end

-- ── Readers ─────────────────────────────────────────────────────────────────────────────────────
local Read

local function Dressed(x, d)
    local c, inner = match(x, "^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
    if not c or find(inner, "|", 1, true) then return nil end
    local uk = Read(inner, d)
    return uk and (c .. uk .. "|r") or nil
end

local function Joined(x, d)
    for _, sep in ipairs(SEPS) do
        local a, b = find(x, sep, 1, true)
        if a and a > 1 and b < #x then
            local head, tail = sub(x, 1, a - 1), sub(x, b + 1)
            local t = Read(tail, d)
            if t then
                local h = Piece(head .. sep)
                if h then return h .. t end
                h = Read(head, d)
                if h then return h .. sep .. t end
            end
            return nil
        end
    end
    return nil
end

local function Numbered(x, d)
    local n, rest = match(x, "^(%d+)%. (.+)$")
    if not n then return nil end
    local uk = Read(rest, d)
    return uk and (n .. ". " .. uk) or nil
end

local function Amount(x)
    local n, unit = match(x, "^(%d+) (%l[%l ]*%l)$")
    if not n then return nil end
    local uk = Exact((gsub(unit, " ", "_"))) or Piece(unit)
    return uk and U.Plural(n .. " " .. uk, true) or nil
end

-- Numbers, dates, clocks between pieces of ours. The digits of a colour code are not numbers.
local function Values(x)
    local masked = gsub(x, "|c%x%x%x%x%x%x%x%x", function(c) return (gsub(c, "%d", "x")) end)
    if not find(masked, "%d") then return nil end
    local out, n, pos, any = {}, 0, 1, false
    while pos <= #x do
        local a, b = find(masked, "%d[%d%-:%.]*", pos)
        local piece = sub(x, pos, (a or #x + 1) - 1)
        if piece ~= "" then
            if find(piece, "%a") then
                local uk = Piece(piece)
                if not uk then return nil end
                piece, any = uk, true
            end
            n = n + 1
            out[n] = piece
        end
        if not a then break end
        n = n + 1
        out[n] = sub(x, a, b)
        pos = b + 1
    end
    return any and U.Plural(table.concat(out), true) or nil
end

local function Colon(x, d)
    local head, tail = match(x, "^([^:]-: )(.+)$")
    if not head then return nil end
    local h = Piece(head)
    if not h then return nil end
    local t = Read(tail, d)
    return t and (h .. t) or nil
end

local function List(x, d)
    if not find(x, ", ", 1, true) then return nil end
    local out, n, pos = {}, 0, 1
    while true do
        local a = find(x, ", ", pos, true)
        local one = sub(x, pos, (a or #x + 1) - 1)
        local uk = Read(one, d, true)
        if not uk then return nil end
        n = n + 1
        out[n] = uk
        if not a then break end
        pos = a + 2
    end
    return table.concat(out, ", ")
end

-- x as it should show: ours, or x itself when it holds no English of the addon's (no letters, the player's text);
-- nil when any part is English we have no Ukrainian for.
Read = function(x, d, nolist)
    d = (d or 0) + 1
    if d > MAXDEPTH or x == "" then return nil end
    if not find(x, "%a") then return x end
    if Typed()[x] then return x end
    local uk = Piece(x)
    if uk then return uk end
    local R = ns.Routes
    uk = R and R.Line(x)
    if uk then return uk end
    uk = Dressed(x, d) or Joined(x, d) or Numbered(x, d) or Amount(x) or Values(x) or Colon(x, d)
    if uk or nolist then return uk end
    return List(x, d)
end

-- One line, or a text of several: ours, or nil (nothing of ours in it, or one part left English).
function G.Text(s)
    if not find(s, "\n", 1, true) then
        local uk = Read(s)
        return uk ~= s and uk or nil
    end
    local out, n, pos = {}, 0, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        local uk = one == "" and one or Read(one)
        if not uk then return nil end
        n = n + 1
        out[n] = uk
        pos = e + 1
    end
    local all = table.concat(out, "\n")
    return all ~= s and all or nil
end
