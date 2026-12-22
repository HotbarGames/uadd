-- UADD - Mastercraft: a tooltip line of ours, once our Cyrillic font is on it, through the core's CharFix (U.TipFix,
-- UADD/Hooks.lua; docs/LESSONS9.md lessons 76 and 77). Mastercraft joins parts with " · " (U+00B7: a time and how
-- long ago, TradeWatch.lua), and our file has no such mark: it drew a box (docs/OPEN-BOXES.md, 2026-12-22).
-- (a) a look-alike in the file drawn, (c) else the mark dropped; never a font switch on a game tooltip line (lesson 18).
-- A letter no file of ours draws there: nil, and Tooltip.lua's Put keeps the whole line English (never a box).
-- Loads before Tooltip.lua.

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
