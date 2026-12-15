-- UADD - WoW Fitness: the lines the addon glues from pieces (lessons 6, 7, 31), for Words.lua's Whole (try 2 of its
-- header). Each piece is found by its shape, never by its words; one piece with no Ukrainian gives nil, and the whole
-- line stays English (lesson 27). Split out of Words.lua for the size budget; loaded right after it (the TOC).
-- No English of WoW Fitness is stored here.

local _, ns = ...
local W = ns.Words
local P, Filled, Duration, Custom = W.P, W.Filled, W.Duration, W.Custom
local find, sub = string.find, string.sub

local G = {}
ns.Glued = G

local MAXPARTS = 4

-- The exercise name slot: a custom exercise as typed, else ours, else nil (the line stays English).
local function Name(x)
    if Custom(x) then return x end
    return P.Exact(x)
end

-- One part: amount, unit letter, name, maybe " (note)".
local function Part(p)
    local _, e = find(p, "^%d+")
    if not e or e > 15 then return nil end
    local u = sub(p, e + 1, e + 1)
    local at
    if u == " " then at = e + 2
    elseif (u == "s" or u == "m") and sub(p, e + 2, e + 2) == " " then at = e + 3
    else return nil end
    if at > #p then return nil end
    local slots = { { a = 1, b = e, en = sub(p, 1, e) },
                    { a = at, b = #p, en = sub(p, at), kind = "piece", get = Name } }
    return Filled(P.Fill(p, slots))
end
local function Noted(p)
    if sub(p, -1) == ")" then
        local o, i = nil, 1
        while true do
            local q = find(p, " (", i, true)
            if not q then break end
            o, i = q, q + 2
        end
        if o and o > 1 then
            local note = P.Exact(sub(p, o + 2, -2))
            local head = note and Part(sub(p, 1, o - 1))
            if head then return head .. " (" .. note .. ")" end
        end
    end
    return Part(p)
end

-- Parts joined by " + " (at most MAXPARTS), all ours or nil.
local function Parts(s)
    local out, n, pos = {}, 0, 1
    while pos <= #s do
        local q = find(s, " + ", pos, true)
        local one = sub(s, pos, (q or #s + 1) - 1)
        n = n + 1
        if n > MAXPARTS or one == "" then return nil end
        local uk = Noted(one)
        if not uk then return nil end
        out[n] = uk
        if not q then break end
        pos = q + 3
    end
    return n > 0 and table.concat(out, " + ") or nil
end

local function Label(x)
    if x == "" or #x > 80 then return nil end
    return P.Exact(x) or Filled(P.Shapes(x))
end

-- The exercise line: label ": " parts, label " — " parts (history), or parts alone.
local DASH = " \226\128\148 "
function G.Exercises(s)
    if not find(s, "^%d") then
        local c, sep = find(s, ": ", 1, true), 2
        local d = find(s, DASH, 1, true)
        if d and (not c or d < c) then c, sep = d, #DASH end
        if not c then return nil end
        local rest = sub(s, c + sep)
        if not find(rest, "^%d") then return nil end
        local head = Label(sub(s, 1, c - 1))
        local tail = head and Parts(rest)
        return tail and (head .. sub(s, c, c + sep - 1) .. tail) or nil
    end
    return Parts(s)
end

-- A play time at the line's end, after a text of ours ("Total: 1h 05m").
function G.Timed(s)
    local a = find(s, " %d+h %d%dm$") or find(s, " %d+m$")
    if not a then return nil end
    local en = sub(s, a + 1)
    return Filled(P.Fill(s, { { a = a + 1, b = #s, en = en, kind = "piece", get = Duration } }))
end

-- The saved default preset's name inside a line of ours ("Today: Default").
function G.Preset(s)
    local name = W.DefaultName()
    if not name then return nil end
    local a, b = find(s, name, 1, true)
    if not a or (a == 1 and b == #s) then return nil end
    return Filled(P.Fill(s, { { a = a, b = b, en = name, kind = "piece", uk = W.PresetName(name) } }))
end

-- Pieces joined by "  ·  ": each ours, or a character's key (Name-Realm) as it is.
G.DOT = "  \194\183  "
local DOT = G.DOT
function G.Dotted(s)
    local out, n, pos = {}, 0, 1
    while pos <= #s do
        local q = find(s, DOT, pos, true)
        local one = sub(s, pos, (q or #s + 1) - 1)
        n = n + 1
        if n > 4 or one == "" then return nil end
        local uk = P.Exact(one) or Filled(P.Shapes(one))
        if not uk and #one <= 60 and find(one, "^%u[^%s%-]*%-%S+$") then uk = one end
        if not uk then return nil end
        out[n] = uk
        if not q then break end
        pos = q + #DOT
    end
    return n > 1 and table.concat(out, DOT) or nil
end
