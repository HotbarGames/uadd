-- UADD - Details! Damage Meter: game names in its rows, drawn only (lessons 9, 20, 25, 56). Spell, NPC and zone names
-- come from the routes (U.NameText: ClassicUA first, then UALL Forever); we write none. Only the drawn text changes:
-- what Details saves, compares or reports stays English (lesson 14; its spell cache is STAY_LOC in tools/dt_rules.py).
-- A name is known by its source, never by its words (lessons 13, 56):
--   * Row(en, fs): a row of a scroll box (fs -> its status bar -> the line -> the scroll box), read from the box's own
--     data for that line. The bar tooltip (DetailsDLC12TooltipFrame): a spell row is a spell, a row after its targets
--     head (it carries `data`) an NPC; heads are its words (Words.lua). The breakdown (a section's `sectionId`):
--     spells 1 a spell, segments 3 an NPC, targets 5 an NPC unless the row's own unit is no mob (a player healed);
--     players 2 and the rest never.
--   * Session(en): a line of its segments menu (the cooltip) that equals a combat session's name (an NPC) or the zone
--     its session info names. Not in a fight (lesson 36): the session list is read at most once a second.
-- Shapes: a name; "(!) " before it (the client's mark) kept; after it a pet's name in colour ("(|c..pet|r)",
-- "|c..|T..|t pet|r") or an icon ("|T..|t"), kept as it is: a pet's name is the player's (lesson 13). Any other shape,
-- an unknown name or one cut short: the English as it is (lesson 31). A "not now" answer: English, never kept
-- (lessons 34, 40). Cheap first (lessons 12, 84): the font string's name, then the row; answers kept by text in
-- U.NameText (lesson 53).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local N = {}
ns.Names = N

local WHOLE = { whole = true }
local MARK = "(!) "
local TAILS = { "^ %(|c%x%x%x%x%x%x%x%x[^|]*|r%)$", "^ |c%x%x%x%x%x%x%x%x|T[^|]*|t [^|]*|r$", "^ |T[^|]*|t$" }
local TIP = "DetailsDLC12TooltipFrameScrollbox"
local SECTION = { [1] = "spell", [3] = "npc" }          -- spells, segments; targets (5) by its row
local MAXLINES = 64

-- "(!) " and a leading icon before, a pet's name or an icon after (kept); the name between, or nil.
local function Parts(en)
    local pre = ""
    local icon = match(en, "^|T[^|]*|t ")
    if icon then pre, en = icon, sub(en, #icon + 1) end
    if sub(en, 1, 4) == MARK then pre, en = pre .. MARK, sub(en, 5) end
    local a = find(en, " |", 1, true)
    local b = find(en, " (|", 1, true)
    local cut = (a and b) and (a < b and a or b) or a or b
    if not cut then
        if find(en, "|", 1, true) then return nil end
        return pre, en, ""
    end
    local name, tail = sub(en, 1, cut - 1), sub(en, cut)
    if find(name, "|", 1, true) then return nil end
    for _, p in ipairs(TAILS) do
        if find(tail, p) then return pre, name, tail end
    end
    return nil
end

-- The name of a row through its route; the marks and the pet's name as they were. uk or nil, wait.
local function Named(en, kind)
    local pre, name, tail = Parts(en)
    if not name or name == "" then return nil end
    local uk, wait = U.NameText(name, kind, WHOLE)
    if not uk then return nil, wait end
    return pre .. uk .. tail
end
N.Named = Named

local function Call(t, m, ...)
    local f = type(t) == "table" and t[m]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, t, ...)
    if ok then return v end
end

-- The row a font string draws: its scroll box and the box's data for its line.
local function Row(fs)
    local bar = Call(fs, "GetParent")
    local line = Call(bar, "GetParent")
    local box = Call(line, "GetParent")
    local lines = Call(box, "GetLines")
    if type(lines) ~= "table" then return nil end
    local at
    for i = 1, MAXLINES do
        local l = lines[i]
        if l == nil then break end
        if l == line then at = i break end
    end
    local data = at and Call(box, "GetData")
    if type(data) ~= "table" then return nil end
    local row = data[at + (tonumber(Call(box, "GetOffsetFaux")) or 0)]
    if type(row) ~= "table" then return nil end
    return row, box
end

-- A breakdown target row: a creature unless the row's own unit (the first form) is no mob.
local function Mob(row)
    local d = type(row.data) == "table" and row.data.combatSpellDetails
    if type(d) == "table" and d.unitName == row.name then return d.isMob == true end
    return true
end

local function Kind(fs, en)
    local fname = U.Plain(Call(fs, "GetName"))
    if not fname then return nil end
    local tip = find(fname, "StatusBarSpellName$")
    if not (tip or find(fname, "StatusBarText2$")) then return nil end
    local row, box = Row(fs)
    if not row or row.name ~= en or row.isHeader then return nil end
    if tip then
        if U.Plain(Call(box, "GetName")) ~= TIP then return nil end
        return row.data ~= nil and "npc" or "spell"
    end
    local id = rawget(box, "sectionId")
    if id == 5 then return Mob(row) and "npc" or nil end
    return SECTION[id]
end

-- A row of its bar tooltip or breakdown: our Ukrainian for its name, or nil (and true: not now, ask again later).
function N.Row(en, fs)
    if type(en) ~= "string" or type(fs) ~= "table" then return nil end
    local ok, kind = pcall(Kind, fs, en)
    if not ok or not kind then return nil end
    return Named(en, kind)
end

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

-- Its combat sessions: name -> kind, read again at most once a second, never in a fight.
local sessions, readAt = {}, nil
local function Sessions()
    local now = type(GetTime) == "function" and GetTime() or 0
    if readAt and now - readAt < 1 then return sessions end
    readAt, sessions = now, {}
    local D = rawget(_G, "Details")
    local DM = type(D) == "table" and rawget(D, "DM")
    local list
    if type(DM) == "table" and type(DM.GetAvailableCombatSessions) == "function" then   -- the client's API: no self
        local ok, l = pcall(DM.GetAvailableCombatSessions)
        list = ok and l or nil
    end
    if type(list) == "table" then
        for i = 1, 200 do
            local s = list[i]
            if type(s) ~= "table" then break end
            local name = U.Plain(s.name)
            if name and name ~= "" then sessions[name] = "npc" end
        end
    end
    local hashes = type(D) == "table" and rawget(D, "apocalypse_hashes")
    if type(hashes) == "table" then
        for _, info in pairs(hashes) do
            local z = type(info) == "table" and U.Plain(info.zoneName)
            if z and z ~= "" then sessions[z] = sessions[z] or "zone" end
        end
    end
    return sessions
end

-- A line of its segments menu: our Ukrainian for a session's NPC or zone name, or nil.
function N.Session(en)
    if type(en) ~= "string" or Fighting() then return nil end
    local ok, list = pcall(Sessions)
    local kind = ok and list[en]
    if not kind then return nil end
    return Named(en, kind)
end

function N.Forget() sessions, readAt = {}, nil end
