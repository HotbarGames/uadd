-- UADD - PriceHead: its rows on the game's item tooltips ("PH ..." with a value on the right) and the text on its save
-- button's tooltip, through the core's one hook a tooltip method (U.TipFan, UADD/TipFan.lua).
--   * Cheap first (lesson 12): three bytes of the left text; every other line of the game ends there. Then the words,
--     kept by text (Words.lua, lesson 53); then the source, by the stack, once a fill.
--   * A row is switched whole: both sides are ours, or both stay English. A side with no words is never written.
--   * Our font goes on first (U.CyrFix: the line's own is saved, ours is read back), then our text, only with letters
--     that font draws (U.TipFix); else the row stays English.
--   * Each row's English is kept while the tooltip shows it: the hold key and off give it back exactly, the release
--     and on give ours again. Cleared: nothing of ours stays on the line, its own font goes back.
-- Its rows on other addons' tooltips and on the battle pet windows (Retail only) stay English.

local _, ns = ...
local U = UADD
local byte = string.byte

local T = {}
ns.Tooltip = T

local FROM = "AddOns[/\\]PriceHead[/\\]"
local TIPS = { "GameTooltip", "ItemRefTooltip" }
local LONG = 100                                   -- the save button's tooltip: whole texts longer than this

local W = ns.Words
local kept = setmetatable({}, { __mode = "k" })     -- line -> its own font (U.SaveFont), while ours is on
local shown = {}                                   -- tooltip -> its rows: { last = line number, { side, side } }
local ours = {}                                    -- tooltip -> true: this fill comes from PriceHead's code
local hooked, count = {}, 0
local Miss = U.TipMissed({ from = FROM, missed = "ph" })

local function Line(tip, side, i)
    local ok, name = pcall(tip.GetName, tip)
    name = ok and U.Plain(name)
    return name and rawget(_G, name .. side .. i) or nil
end
local function Text(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end

-- t with only letters the font on the line draws (a look-alike for a mark), or nil.
local function Drawn(fs, t)
    local CF = U.CharFix
    if not CF then return t end
    local s = U.TipFix(fs, t, "ph")
    if type(s) ~= "string" then return nil end
    if not CF.Need(s) then return s end
    local ok, _, _, uses = pcall(CF.Fix, s, (fs:GetFont()), true)
    return ok and not (type(uses) == "table" and uses[1]) and s or nil
end

-- One side { fs, en, uk, now }: now is what we wrote on it (ours, or its English while held), nil: nothing.
local function Mine(side)
    local t = Text(side.fs)
    return t ~= nil and (t == side.now or t == side.en)
end
local function Write(side, t)
    side.now = t
    return pcall(side.fs.SetText, side.fs, t)
end
local function Give(side)                           -- its English and its own font (inside U.FontsForced)
    if side.now and Text(side.fs) == side.now then pcall(side.fs.SetText, side.fs, side.en) end
    side.now = nil
    U.CyrUnfix(side.fs, kept)
end
local function GiveRow(row)
    row.on = false
    for _, side in ipairs(row) do Give(side) end
end

-- The whole row ours; a side that cannot take it: the whole row English.
local function Show(row)
    if row.on then return true end
    for _, side in ipairs(row) do if not Mine(side) then return false end end
    for _, side in ipairs(row) do
        local t = U.CyrFix(side.fs, kept) and Drawn(side.fs, side.uk)
        if not t or not Write(side, t) then
            U.FontsForced(GiveRow, row)
            return false
        end
    end
    row.on, count = true, count + 1
    return true
end
-- Held: the English in our font (the owner's rule); a mark our font has not: its own font then.
local function Hold(row)
    row.on = false
    for _, side in ipairs(row) do
        if side.now and Text(side.fs) == side.now then
            local t = U.FontOursOn(side.fs) and Drawn(side.fs, side.en)
            if not t or not Write(side, t) then U.FontsForced(Give, side) end
        end
    end
end

-- A row PriceHead added: its sides with words, or nil. right: the right text (nil: a line with one side).
local function Row(self, a, b, uk, right)
    local i = self:NumLines()
    if not U.Secret(i) and type(i) == "number" then
        local row = {}
        if uk ~= a then row[1] = { fs = Line(self, "TextLeft", i), en = a, uk = uk } end
        if b and right ~= b then row[#row + 1] = { fs = Line(self, "TextRight", i), en = b, uk = right } end
        for _, side in ipairs(row) do if type(side.fs) ~= "table" then return nil end end
        return row[1] and row or nil, i
    end
end

local function Clear(self)                          -- the lines are the game's again
    for _, row in ipairs(shown[self]) do
        for _, side in ipairs(row) do
            if side.now and Text(side.fs) == side.now then pcall(side.fs.SetText, side.fs, "") end
            side.now = nil
            U.CyrUnfix(side.fs, kept)
        end
    end
end
local function Cleared(self)
    ours[self] = nil
    if not shown[self] then return end
    U.SafeCall(U.FontsForced, Clear, self)
    shown[self] = nil
end

local function Added(self, a, b, s)
    if not a then return end
    local c1, c2, c3 = byte(a, 1, 3)
    local long = (c1 == 84 or c1 == 87) and #a > LONG
    if not long and not (c1 == 80 and c2 == 72 and c3 == 32) then return end
    if not ns.On() then return end
    local uk, right
    if long then uk = W.Translate(a) else uk, right = W.Row(a, b) end
    if not uk then
        if not long and not W.Waited() and U.MissedOn() then Miss(self, W.Left(a) and b or a, false, s) end
        return
    end
    if uk == a and right == b then return end
    if not ours[self] then
        if not s.CalledFrom(FROM) then return end
        ours[self] = true
    end
    local row, i = Row(self, a, b, uk, right)
    if not row then return end
    local rows = shown[self]
    if rows and i <= rows.last then                 -- filled again with no clear: the old rows are gone
        U.SafeCall(U.FontsForced, Clear, self)
        rows = nil
    end
    if not rows then rows = {} shown[self] = rows end
    rows.last, rows[#rows + 1] = i, row
    if ns.WordsWanted() then Show(row) end
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

local function Resize(tip)                          -- its own size again for the new texts
    local ok, yes = pcall(tip.IsShown, tip)
    if ok and U.Yes(yes) then pcall(tip.Show, tip) end
end
local function Each(fn)
    local list = {}
    for tip in pairs(shown) do list[#list + 1] = tip end
    for _, tip in ipairs(list) do
        for _, row in ipairs(shown[tip] or {}) do U.SafeCall(fn, row) end
        Resize(tip)
    end
end

function T.Install()
    if not ns.On() then return end
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        if type(tip) == "table" and tip.AddLine and not hooked[tip] then
            hooked[tip] = true
            U.SafeCall(U.TipFills, tip)
            U.TipFan(tip, Added, Cleared)
        end
    end
end
function T.Sync() Each(ns.WordsWanted() and Show or Hold) end
function T.Remove()
    Each(function(row) U.FontsForced(GiveRow, row) end)
end
function T.Count() return count end
function T.Rows(tip) return shown[tip] end          -- for the checks
