-- The journal's quest arrow (ForeverDungeonJournalArrow; journal 3.0.10, Systems/MapMarkers.lua). Its lines set
-- their font file by hand: Build, FDJ.ArrowGoalFont (the goal size, the arrow's resize grip) and Way.Bold read the
-- file of the font object (its Latin member) and pass it to SetFont, so the family's Cyrillic member no longer draws
-- them and our distance («499 ярдів») and the place names on its route line showed boxes (docs/LESSONS13.md lesson 95).
-- The arrow is in no root of the walk (Screen.lua): it redraws itself several times a second, and a look then would
-- walk every shown journal window (lesson 84). So its own redraw brings the look, over its own lines only:
--   * FDJ.ArrowOnWay runs at the start and at the end of each redraw (and makes the on-the-way line). Post-hooked:
--     each line of the arrow not ours yet gets our font through Fonts.Fix, which hooks its SetFont and
--     SetFontObject, so the journal's later SetFont by hand puts ours back at once and keeps its own for off.
--     A line already ours costs one table look (Fonts.Kept).
--   * Held: our font stays, English in it (the owner, 2026-11-27), as on every journal text.
--   * Off or another language: the arrow's lines whose text shows no Cyrillic any more get the journal's own font
--     back (Fonts.Restore, forced: an off path; lesson 45: English first, then the font). Records gone: one look.
-- The hooks cannot be removed; with the module off they only do the above. An error: reported, the arrow's own
-- font and English stay (U.SafeCall; lesson 19).
local _, ns = ...
local A = {}
ns.Arrow = A

-- The arrow's text lines, by the journal's own field names (read only). Measures too: they size its boxes.
A.LINES = { "title", "distance", "route", "hearth", "onWay", "onWayMeasure", "fdjMeasure", "fdjBoxMeasure",
    "fdjTitleMeasure" }

local function IsFontString(x)
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" then return false end
    local ok, kind = pcall(x.GetObjectType, x)
    return ok and kind == "FontString"
end

local function ShowsCyr(fs)
    local ok, t = pcall(fs.GetText, fs)
    t = ok and UADD.Plain(t) or nil
    return t ~= nil and t:find("[\208\209\210][\128-\191]") ~= nil
end

function A.Look(f)
    if type(f) ~= "table" then return end
    local Fonts = ns.Fonts
    if ns.Lang and ns.Lang.Wants() then
        local failed
        for _, k in ipairs(A.LINES) do
            local fs = rawget(f, k)
            if fs and not Fonts.Kept(fs) and IsFontString(fs) then
                local ok, err = pcall(Fonts.Fix, fs)
                if not ok then failed = failed or err end
            end
        end
        if failed then error(failed, 0) end
        return
    end
    -- Our language is gone: give back once a line with our font shows no Cyrillic (the redraw's English is on).
    -- A line still showing Cyrillic keeps ours (Fonts.Restore; the title is set only when the arrow picks a goal).
    local any = false
    for _, k in ipairs(A.LINES) do
        local fs = rawget(f, k)
        if fs and Fonts.Original(fs) and not ShowsCyr(fs) then any = true break end
    end
    if any then UADD.FontsForced(Fonts.Restore) end
end

local function OnWay(f) UADD.SafeCall(A.Look, f) end

local hooked = false
function A.Install(fdj)
    if not hooked and type(fdj) == "table" and type(fdj.ArrowOnWay) == "function" then
        hooked = true
        hooksecurefunc(fdj, "ArrowOnWay", OnWay)
    end
    -- An arrow made before us: its lines now.
    local f = rawget(_G, "ForeverDungeonJournalArrow")
    if f then OnWay(f) end
end
