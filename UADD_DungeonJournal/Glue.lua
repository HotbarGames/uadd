-- The journal's glue characters on a line drawn in UADD's Cyrillic file (docs/LESSONS6.md lesson 51): the core helper
-- U.Glue (UADD/Glue.lua) swaps them while our file draws the text and gives the journal's exact text back after.
-- The journal joins parts of a line with a middle dot (the PvP rewards' levels "28 · 38 · 48", "rank  ·  cost",
-- "class  ·  set"), a bullet (reward summaries) or a times sign (counts "x2"). Fonts.Fix watches each text after
-- Fonts.lua's own hooks; Fonts.Restore gives back the journal's own glue; Fonts.Fix leaves a text our file cannot
-- draw (the language menu) in the journal's font (Drawable).

local _, ns = ...
local G = UADD.Glue

ns.Glue = {
    Watch = function(fs) G.Watch(fs, "dj") end,
    Restore = function() G.Restore("dj") end,
    Drawable = G.Drawable,
    Swapped = G.Swapped,
    Swap = G.Swap,
    SWAPS = G.SWAPS,
}
