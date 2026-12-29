-- A rare's name in RareScanner's map pin tooltips (simple and chat link), as a whole line (lessons 9, 20, 25).
--   * RareScanner draws the name alone, in one colour, in the first cell of its LibQTip tooltip. The name is a
--     game name: ours only from UADD.UALL.Npc (ClassicUA first, then UALL Forever; the core gives ClassicUA's
--     small-letter names a capital). We write none. No answer, or "not now": the line stays English.
--     UADD.UALL has no route by NPC id, so the English name is asked.
--   * Its own words for a nameless chest or event (CONTAINER, EVENT) are no game names: never asked.
--   * The cell's SetText hook (Fonts.lua Decide) swaps the line in the same call, before LibQTip measures it.
--     Its cells are hooked when the library makes them (LabelPrototype.InitializeCell, a library call: lesson 49).
--   * Held and off: the English line goes back, only while the cell still shows our line (lesson 23); on and
--     key up: the Decide pass of Fonts.lua Sync swaps it in again. The name itself is never changed in
--     RareScanner's data (it compares and saves it); the raid warning keeps it English. The alert window's title
--     goes the same way: its text is made in ButtonTitle.lua, its record is kept here.
--   * A tooltip built while the key was held, or while the module was off, is sized for the English name: on
--     release the longer Ukrainian name goes into that fixed-width cell until the pin is hovered again.

local _, ns = ...
local U = UADD
local N = {}
ns.Names = N

local HEAD, TAIL = "|cff3399FF", "|r"          -- the name line as RareScanner colours it
local OWN = { "CONTAINER", "EVENT" }           -- its own words in the name's place
local CYR = "[\208-\210]"
local MAX = 200                                -- longer: no name line
local lines = setmetatable({}, { __mode = "k" })   -- FontString -> { its English line, our line }
local cellHooked = false

-- A name line's Ukrainian, or nil.
local function Ours(t)
    if #t > MAX or t:sub(1, #HEAD) ~= HEAD or t:sub(-#TAIL) ~= TAIL then return nil end
    local name = t:sub(#HEAD + 1, -#TAIL - 1)
    if name == "" or name:find("|", 1, true) or name:find(CYR) then return nil end
    local L = ns.Locale()
    for _, key in ipairs(OWN) do
        if name == ns.English(key) or (L and name == rawget(L, key)) then return nil end
    end
    local route = U.UALL and U.UALL.Npc
    local uk = type(route) == "function" and route(name)
    if type(uk) ~= "string" or uk == "" or not uk:find(CYR) or uk:find("|", 1, true) then return nil end
    return HEAD .. uk .. TAIL
end

-- fs just got text t: when it is a name line we have, ours goes in (true: its SetText ran Decide again).
local function Swap(fs, t)
    local rec = lines[fs]
    if rec and t == rec[2] then return false end            -- ours, just set
    local title = ns.ButtonTitle.Is(fs)
    if title and t == "" then return false end               -- it sets the same text again next (ButtonTitle.lua)
    if rec and t ~= rec[1] then lines[fs] = nil end          -- the cell was lent to another line
    if not (title or t:find(HEAD, 1, true)) or not ns.WordsWanted() then return false end   -- cheap (lesson 12)
    local line
    if title then line = ns.ButtonTitle.Line(fs, t) else line = Ours(t) end
    if not line then return false end
    lines[fs] = { t, line }
    fs:SetText(line)
    return true
end

-- Never throws: an error of ours leaves the line as RareScanner drew it (a plain pcall, not U.Safe: lesson 19).
-- A SetText under ours may draw our line, then throw (lesson 26): what shows decides, so our line gets our font.
function N.Swap(fs, t)
    local ok, done = pcall(Swap, fs, t)
    if ok then return done == true end
    U.ReportError(done) U.Fault("rarescanner", done)
    local rec, okr, now = lines[fs], pcall(fs.GetText, fs)
    now = okr and U.Plain(now)
    if not (rec and now == rec[2]) then return false end
    U.SafeCall(ns.Fonts.Decide, fs)                          -- it reads our line: no swap, our font on
    return true
end

-- Held or off: RareScanner's English line back, only where our line still shows.
function N.Back()
    if ns.WordsWanted() then return end
    for fs, rec in pairs(lines) do
        if fs:GetText() == rec[2] then fs:SetText(rec[1]) end
    end
end

local function Cell(cell)
    local fs = type(cell) == "table" and rawget(cell, "fontString")
    if type(fs) == "table" and fs.GetText then ns.Fonts.Hook(fs) end
end

-- Its LibQTip's cells hooked as the library makes them, so a name is ours before the line is measured.
function N.Install()
    U.SafeCall(ns.ButtonTitle.Install)
    local qt = LibStub and LibStub("LibQTip-1.0RS", true)
    local proto = qt and qt.LabelPrototype
    if cellHooked or type(proto) ~= "table" or type(proto.InitializeCell) ~= "function" then return end
    cellHooked = true
    hooksecurefunc(proto, "InitializeCell", function(cell) U.SafeCall(Cell, cell) end)
end
