-- UADD - Mastercraft: a tooltip line of ours, once our Cyrillic font is on it, through the core's CharFix (U.TipFix,
-- UADD/Hooks.lua; docs/LESSONS9.md lessons 76 and 77). Mastercraft joins parts with " · " (U+00B7: a time and how
-- long ago, TradeWatch.lua), and our file has no such mark: it drew a box (docs/OPEN-BOXES.md, 2026-12-22).
-- (a) a look-alike in the file drawn, (c) else the mark dropped; never a font switch on a game tooltip line (lesson 18).
-- A letter no file of ours draws there: nil, and Tooltip.lua's Put keeps the whole line English (never a box).
-- Loads before Tooltip.lua. Below: the same for its own strings (Screen.lua).

local _, ns = ...
local U = UADD

function ns.TipChar(fs, uk)
    local CF = U.CharFix
    if not (U.TipFix and CF) then return uk end
    local s = U.TipFix(fs, uk, "mastercraft")
    if type(s) ~= "string" then return nil end
    -- the fixed text read again in the file drawn: any character still missing ("keep": a letter) is no take
    local ok, _, _, uses = pcall(CF.Fix, s, (fs:GetFont()), true)
    if not ok or type(uses) == "table" and uses[1] then return nil end
    return s
end

-- Mastercraft's own strings (Screen.lua Write: the game's setter, so the core's SetText hooks never see them;
-- docs/OPEN-BOXES.md, 2026-12-29). ns.LineChar: our Ukrainian as our file can draw it; nil: keep the line English.
-- ns.LineHeld, after each English write: held, the English stays in our file, so its " · " is swapped too, or its own
-- font goes back when a letter can't be drawn (`unfont`); our font gone: Mastercraft's exact text again (lesson 23).
local swapped = setmetatable({}, { __mode = "k" })   -- fs -> { its text, what we wrote in its place }

function ns.LineChar(fs, uk)
    swapped[fs] = nil
    if not (U.CharFix and U.CharFix.Need(uk)) then return uk end
    return ns.TipChar(fs, uk)
end

-- `t` read back from fs: Mastercraft's own text when it is what we wrote in its place.
function ns.LineReal(fs, t)
    local r = swapped[fs]
    return r and t == r[2] and r[1] or t
end

function ns.LineHeld(fs, unfont)
    local r = swapped[fs]
    if not (r or U.originalShown) then return end
    local t, ours = U.Plain(fs:GetText()), U.IsCyrFont((fs:GetFont()))
    if r and t == r[2] then
        if ours then return end
        swapped[fs] = nil
        fs.mcSetText(fs, r[1])
        return
    end
    swapped[fs] = nil
    if not ours or type(t) ~= "string" or not (U.CharFix and U.CharFix.Need(t)) then return end
    local s = ns.TipChar(fs, t)
    if not s then return U.FontsForced(unfont, fs, false) end
    if s == t then return end
    fs.mcSetText(fs, s)
    swapped[fs] = { t, s }
end
