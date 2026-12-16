-- UADD - WoW Forever Fitness: step 5 of Words.lua, the pieces, the last resort (lessons 6, 15, 27). A text is cut at its
-- colour codes and line breaks, and a piece with a value or another piece glued on is cut at a space (the longest known
-- head first, then the longest known tail). A piece's line breaks may belong to its literal ("text.\n\n"): that twin is
-- asked too. Every piece with letters must be ours, else the whole text stays English (no half lines); pieces with no
-- letters stay as they are. Loaded right after Words.lua: it reads Words.lua's readers (Whole, Dressed, Workout, Wordy,
-- Value) and gives W.Parts, W.Edged, W.Atom back. No English of WoW Forever Fitness is stored here.

local _, ns = ...
local U = UADD
local find, sub, byte, match = string.find, string.sub, string.byte, string.match

local W = ns.Words
local P = W.P
local Whole, Dressed, Workout, Wordy, Value = W.Whole, W.Dressed, W.Workout, W.Wordy, W.Value
local MAXLINE, MAXPARTS, MAXCUTS = 400, 400, 24

local function Rest(x) return Value(x) or Whole(x) end

-- 5a. A piece with a value or another piece glued on: the longest known head first, then the longest known tail.
local function Glued(s)
    if #s > MAXLINE then return nil end
    local cuts, i = 0, #s - 1
    while i > 1 and cuts < MAXCUTS do
        if byte(s, i) == 32 then
            cuts = cuts + 1
            local head = P.Exact(sub(s, 1, i))
            if head then
                local rest = Rest(sub(s, i + 1))
                if rest then return U.Plural(head .. rest, true) end
            end
        end
        i = i - 1
    end
    cuts = 0
    for j = 2, #s do
        if cuts >= MAXCUTS then break end
        local c = byte(s, j)
        if c == 32 or c == 44 then
            cuts = cuts + 1
            local tail = P.Exact(sub(s, j))
            if tail then
                local lead = Rest(sub(s, 1, j - 1))
                if lead then return U.Plural(lead .. tail, true) end
            end
        end
    end
    return nil
end

-- One piece (no colour code, no line break in it): whole, dressed (Atom), its edge marks off (": ", " - "), glued.
local EDGE_L, EDGE_R = "^[%s:;,%-]+", "[%s:;,]+$"
local function Edged(s)
    local uk
    local a = match(s, EDGE_L) or ""
    local z = match(s, EDGE_R) or ""
    if #a + #z > 0 and #a + #z < #s then
        local core = sub(s, #a + 1, #s - #z)
        uk = Whole(core) or Dressed(core)
        if uk then return a .. uk .. z end
    end
    return Workout(s) or Glued(s)
end
local function Atom(s) return Whole(s) or Dressed(s) or Edged(s) end

-- A piece whose literal also held the line breaks next to it ("text.\n\n" or "\ntext"): ours without them, since
-- they stay in the line as they are.
local function Trim(uk, lead)
    if lead then return (uk:gsub("^\n+", "")) end
    return (uk:gsub("\n+$", ""))
end
local function Piece(t, before, after)
    local uk = Atom(t)
    if uk then return uk end
    if after ~= "" then
        uk = P.Exact(t .. after) or (#after > 1 and P.Exact(t .. "\n")) or nil
        if uk then return Trim(uk, false) end
    end
    if before ~= "" then
        uk = P.Exact(before .. t) or (#before > 1 and P.Exact("\n" .. t)) or nil
        if uk then return Trim(uk, true) end
    end
    return nil
end

-- 5. The whole text cut at its colour codes and line breaks; each piece with letters ours, or nil.
local function Parts(s)
    local out, n, any, pos, len = {}, 0, false, 1, #s
    local function Add(x) n = n + 1 out[n] = x return n <= MAXPARTS end
    -- one run between colour codes: cut at its line breaks
    local function Run(r)
        local p, rl = 1, #r
        while p <= rl do
            local a, b = find(r, "\n+", p)
            local text = sub(r, p, (a or rl + 1) - 1)
            if text ~= "" then
                if not Wordy(text) then
                    if not Add(text) then return false end
                else
                    local before = (p > 1) and match(sub(r, 1, p - 1), "\n+$") or ""
                    local after = a and sub(r, a, b) or ""
                    local uk = Piece(text, before, after)
                    if not uk then return false end
                    any = true
                    if not Add(uk) then return false end
                end
            end
            if not a then break end
            if not Add(sub(r, a, b)) then return false end
            p = b + 1
        end
        return true
    end
    while pos <= len do
        local a, b = find(s, "|c%x%x%x%x%x%x%x%x", pos)
        local r1, r2 = find(s, "|r", pos, true)
        if r1 and (not a or r1 < a) then a, b = r1, r2 end
        local run = sub(s, pos, (a or len + 1) - 1)
        if run ~= "" and not Run(run) then return nil end
        if not a then break end
        if not Add(sub(s, a, b)) then return nil end
        pos = b + 1
    end
    return any and table.concat(out) or nil
end

W.Parts, W.Edged, W.Atom = Parts, Edged, Atom
