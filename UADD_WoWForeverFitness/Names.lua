-- UADD - WoW Forever Fitness: a player's name in its name position stays as typed (lesson 13). A player may be named
-- like a row of ours ("Squats", a rank), so the name is taken by its place in the line's shape or by its frame, never
-- by looking the word up.
--   * A board line (its leaderboards, UI.lua: a rank mark "|c<colour>#1|r" or "4.", a space, the name, in gold when it
--     is the player's own, " - ", then a number and maybe a tail): read only here, by our template of that shape
--     ("%s %s - %s<tail>"), each slot as it is; no template of ours: the line stays English. Words.lua asks here before
--     any of its own tries, for one line (Look1) and for each line of a longer text (Lines).
--   * Labels that show only a name, told by their frame (Screen.lua): the champion cards' names (ours only for the
--     addon's own placeholder rows shown while a card has nobody, known by their keys), the kill-on-sight toast's name, the account debt card's
--     name headers (its one-line texts), the heat map's list of names. They stay as drawn.
--   * The Live Feed's name after the dash: Feed.lua (ns.FeedNamed), where the addon's own word for the player ("You")
--     may use its row.
-- No English of WoW Forever Fitness is here: its rows are known by their keys.

local _, ns = ...
local U = UADD
local find, match, sub, gsub = string.find, string.match, string.sub, string.gsub

local N = {}
ns.Names = N

local MAXLINE, MAXLINES = 200, 80
local LABELS = { "guildChampionName", "hallChampionName", "hallHighlanderName", "pvpChampionName", "pvpImmortalName" }
local PLACE = { ["Code.0e3144e3"] = true, ["Code.e2e78031"] = true, ["Code.6296f4ca"] = true, ["Code.eea48b39"] = true }

local function Key(s) return "Code." .. U.Hash(s) end

-- (rank mark, name, number, tail) of a board line, or nil.
local function Shape(l)
    if #l > MAXLINE then return nil end
    local rank, rest = match(l, "^(|c%x%x%x%x%x%x%x%x#%d+|r) (.+)$")
    if not rank then rank, rest = match(l, "^(%d+%.) (.+)$") end
    if not rank then return nil end
    local at = find(rest, " - ", 1, true)
    if not at then return nil end
    local num, tail = match(sub(rest, at + 3), "^(%d[%d,%.]*)(.*)$")
    if not num then return nil end
    return rank, sub(rest, 1, at - 1), num, tail
end

-- A board line: ours (string), English (false), or nil when it is no board line.
function N.Board(l)
    local rank, name, num, tail = Shape(l)
    if not rank then return nil end
    local P = ns.Words and ns.Words.P
    local inner = match(name, "^|c%x%x%x%x%x%x%x%x([^|]+)|r$") or name
    if not P or find(inner, "|", 1, true) or not P.OneName(inner) or find(tail, "%", 1, true) then return false end
    local k = Key("%s %s - %s" .. tail)
    local tpl, sorts = ns.WFF[k], ns.SORT[k]
    if type(tpl) ~= "string" or type(sorts) ~= "string" or #sorts ~= 3 then return false end
    local vals, i = { rank, name, num }, 0
    local out = gsub(tpl, "%%s", function() i = i + 1 return vals[i] or "" end)
    if i ~= 3 or find(out, "%", 1, true) then return false end
    return U.Plural and U.Plural(out, true) or out
end

-- True when a line of a text of several lines is a board line.
function N.Has(s)
    if not find(s, " - ", 1, true) then return false end
    local pos, len, n = 1, #s, 0
    while pos <= len and n < MAXLINES do
        local a = find(s, "\n", pos, true)
        if Shape(sub(s, pos, (a or len + 1) - 1)) then return true end
        if not a then break end
        pos, n = a + 1, n + 1
    end
    return false
end

local function Field(frame, key)
    local f = rawget(_G, frame)
    return type(f) == "table" and rawget(f, key) or nil
end

-- True when this label shows a player's name (Screen.lua keeps it as drawn).
function N.Label(fs, en)
    if type(fs) ~= "table" or type(en) ~= "string" then return false end
    for _, g in ipairs(LABELS) do
        if rawget(_G, g) == fs then
            local s = U.Plain(en)
            return not (s and PLACE[Key(s)])
        end
    end
    if fs == Field("WFF_KOSToast", "name") or fs == Field("WFF_HeatMapFrame", "nameText") then return true end
    local box = rawget(_G, "accountDebtScrollFrame")
    if box == nil or find(en, "\n", 1, true) then return false end
    local ok, p = pcall(fs.GetParent, fs)
    if not ok or type(p) ~= "table" then return false end
    local ok2, pp = pcall(p.GetParent, p)
    return ok2 and pp == box
end
