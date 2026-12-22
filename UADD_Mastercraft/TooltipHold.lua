-- UADD - Mastercraft: a tooltip's lines of ours over time (docs/LESSONS8.md, lesson 32 again, 2026-12-02): the
-- tooltip cleared, filled again or turned off (Settle), and the hold key, its release and off on a tooltip already
-- shown (T.Sync, T.Restore). The lines and records are Tooltip.lua's (T.inner): each line of ours keeps the English
-- Mastercraft added it with (english), our Ukrainian (said) and, on its pickpocket row, the row's other side
-- (mate: a row is switched whole or not at all); lines added while the key was held wait (pending).
-- Only text and the tooltip's own Show (its size): nothing protected, so the same in combat.

local _, ns = ...
local U = UADD
local T = ns.Tooltip
local I = T.inner
local changed, said, english, mate, pending = I.changed, I.said, I.english, I.mate, I.pending
local NOFONT, CYR, Unfix = I.NOFONT, I.CYR, I.Unfix

-- Held, a line of ours shows its English in UADD's font (owner, 2026-11-27): through CharFix like ours (TipChar.lua,
-- lesson 76 again), as Mastercraft's " · " is not in our file. The English as shown, kept with the English it came
-- from (a new English on the line makes it stale): Want, Settle and off know it as that line's English.
local heldEn = setmetatable({}, { __mode = "k" })
local function Held(fs)
    local h = heldEn[fs]
    return h and h[1] == english[fs] and h[2] or nil
end
local function IsEn(fs, t) return t ~= nil and (t == english[fs] or t == Held(fs)) end

-- An error of ours on one tooltip: reported and counted (5 turn the module off, lesson 19); the others go on.
local function Try(fn, ...)
    local ok, out = pcall(fn, ...)
    if not ok then U.ReportError(out) U.Fault("mastercraft", out) return nil end
    return out
end

local function Shown(tip)                           -- a secret answer: not shown (lesson 98)
    local ok, yes = pcall(tip.IsShown, tip)
    return ok and U.Yes(yes)
end

-- The tooltip sized again for its new texts (its own Show; GameTooltip is no protected frame, also in combat).
local function Resize(tip)
    if Shown(tip) and type(tip.Show) == "function" then pcall(tip.Show, tip) end
end

-- The tooltips as a list first: a Show hook that adds a line may add a tooltip to the table being walked.
local function Tips(t)
    local out = {}
    for tip in pairs(t) do out[#out + 1] = tip end
    return out
end

-- Its font object back (U.CyrUnfix: never a pinned file, lesson 18). The font follows the text: FontBack keeps
-- ours on a shown line that still shows Cyrillic, and then the record stays until ours is off. how:
-- "clear": the tooltip was cleared, so no line of it is drawn (the client hides them): a line that still holds
-- our words is emptied first, and its object goes back whether the line is hidden yet or not. A line that does
-- not show our text now is the game's: its said and English go, so a refill with the same English never gets
-- ours on the release, also where our font stayed on it.
-- "add": a line added to the tooltip (filled again): a kept line that shows no Cyrillic now gets its own back
-- (while held, not one that shows the English T.Sync put on it). The pending lines of a tooltip stay.
-- "off": every line; one that still shows our Ukrainian gets the English it was added with, then its own font.
-- "clear" and "off" also drop the tooltip's pending lines (added while held).
local function Settle(tip, how)
    if how ~= "add" then pending[tip] = nil end
    local list = changed[tip]
    if not list then return end
    for fs in pairs(list) do
        local ok, t = pcall(fs.GetText, fs)
        t = ok and U.Plain(t) or nil
        local uk, en = said[fs], english[fs]
        if how == "clear" and t ~= nil and t == uk and pcall(fs.SetText, fs, "") then t = "" end
        -- off: a line that still shows ours gets the English it was added with first (lesson 45)
        if how == "off" and t ~= nil and (t == uk or t == Held(fs)) and type(en) == "string" then
            if pcall(fs.SetText, fs, en) then t = en end
        end
        -- add while held: a line of ours showing its English keeps our font (lesson 32 again), ours on release
        local held = how == "add" and U.originalShown and IsEn(fs, t) and uk ~= nil
        if how ~= "add" or not (t and (held or t:find(CYR) or t == uk)) then Unfix(fs, list) end
        if not list[fs] or (how == "clear" and t ~= uk) then said[fs], english[fs], mate[fs] = nil, nil, nil end
    end
    if next(list) == nil then changed[tip] = nil end
end
I.Settle = Settle

-- The English to show while held: as it is on a line with no font work (NOFONT), else through CharFix in our file
-- (TipChar.lua). nil when a letter there is beyond our file: the line then takes its own font back (Switch).
local function HeldText(fs, list, en)
    if list[fs] == NOFONT then return en end
    local s = ns.TipChar(fs, en)
    if s then heldEn[fs] = { en, s } end
    return s
end

-- One line now (want: ours, else its English): "same" when it shows that already; else the text to set, the one
-- it shows, and whether its own font goes back first. nil: it may not switch (no record, a text not ours, or ours
-- wanted where our font is gone).
local function Want(fs, list, want)
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    local uk, en = said[fs], english[fs]
    if type(t) ~= "string" or type(uk) ~= "string" or type(en) ~= "string" then return nil end
    if want then
        if t == uk then return "same" end
        if not IsEn(fs, t) then return nil end
        if list[fs] ~= NOFONT then                -- ours only while our font is still on it (else never boxes)
            local okf, ours = pcall(U.FontOursOn, fs)
            if not (okf and ours) then return nil end
        end
        return uk, t
    end
    if t ~= uk and not IsEn(fs, t) then return nil end
    local to = HeldText(fs, list, en)
    if not to then return en, t, true end         -- the English in its own font, never a box in ours
    if t == to then return "same" end
    return to, t
end

-- A line, or a pickpocket row's two sides, switched together: every side can, or none moves; a side whose
-- SetText throws puts each side back to what it showed, so a row is never half Ukrainian.
local function Switch(sides, list, want)
    local go = {}
    for _, fs in ipairs(sides) do
        local to, from, back = Want(fs, list, want)
        if not to then return false end
        if to ~= "same" then go[#go + 1] = { fs, to, from, back } end
    end
    for i, g in ipairs(go) do
        if not pcall(g[1].SetText, g[1], g[2]) then
            for j = 1, i do pcall(go[j][1].SetText, go[j][1], go[j][3]) end
            return false
        end
    end
    -- the English first, then its own font, also while held (U.FontsForced; lesson 45): ours is gone from it
    for _, g in ipairs(go) do if g[4] then U.FontsForced(Unfix, g[1], list) end end
    return #go > 0
end

local function SyncTip(tip, want)
    local list = changed[tip]
    if not list then return end
    local moved, seen = false, {}
    for fs in pairs(list) do
        if not seen[fs] then
            local m = mate[fs]
            local row = { fs }
            if m and mate[m] == fs and list[m] then row[2], seen[m] = m, true end
            seen[fs] = true
            moved = Switch(row, list, want) or moved
        end
    end
    if moved then Resize(tip) end
end

-- Lines added while held: ours now. A pickpocket row's two sides: both ours, or its English back on the one
-- that took ours.
local function Release(tip, list)
    local mates, put, moved = {}, {}, false
    for fs in pairs(list) do mates[fs] = mate[fs] end     -- Put forgets a line's mate: the rows read first
    for fs, r in pairs(list) do
        local ok, t = pcall(fs.GetText, fs)
        if ok and U.Plain(t) == r.en and Try(I.Put, tip, fs, r.uk, r.en) then moved, put[fs] = true, true end
    end
    for fs, m in pairs(mates) do
        if list[m] and mates[m] == fs then
            if put[fs] and put[m] then mate[fs] = m
            elseif put[fs] then Try(I.Back, tip, fs, list[fs].uk, list[fs].en) end
        end
    end
    if moved then Resize(tip) end
end

-- The hold key, its release, off and on while a tooltip with our lines shows (Module.lua). Words only: held, each
-- line of ours shows the English it was added with and keeps UADD's font (U.FontsKept); released, ours again only
-- while our font is still on the line (else it stays English: never boxes). Lines added while held get ours now.
function T.Sync()
    local want = ns.WordsWanted()
    for _, tip in ipairs(Tips(changed)) do Try(SyncTip, tip, want) end
    if not want then return end
    for _, tip in ipairs(Tips(pending)) do
        local list = pending[tip]
        pending[tip] = nil
        if list and Shown(tip) then Try(Release, tip, list) end
    end
end

-- Off (Module.lua End, inside U.FontsForced): the English first, then each line's own font (Settle "off").
function T.Restore()
    for tip in pairs(pending) do pending[tip] = nil end
    for _, tip in ipairs(Tips(changed)) do Try(Settle, tip, "off") Resize(tip) end
end
