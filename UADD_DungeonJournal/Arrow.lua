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
    "fdjTitleMeasure", "fdjLineMeasure", "fdjShareMeasure" }
-- Its buttons (journal 4.0.3): not passed through FDJ.OwnFonts, so their state fonts are put here (lesson 46).
A.BUTTONS = { "nextSpawn", "shareSkip", "skipNow" }
-- Those whose word is set once, when the journal makes them: { field, its word's key, its width as made }.
A.ONCE = { { "shareSkip", "ARROW_SHARE_SKIP", 60 }, { "skipNow", "ARROW_SKIP_NOW", 130 } }
A.SKIP_ROOM = 16                        -- our word's room at both ends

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

-- A word set once is set again when our language comes or goes (held, off, on). Ours may be longer than the button as
-- made: it is widened for it and put back for the English.
local skipOf, skipOurs = {}, {}         -- field -> the button we did, and whether in our language
local function Skip(f)
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    local ours = ns.Lang ~= nil and ns.Lang.Active() and true or false
    for _, o in ipairs(A.ONCE) do
        local k, b = o[1], rawget(f, o[1])
        if b and (b ~= skipOf[k] or ours ~= skipOurs[k]) then
            b:SetText(fdj.L(o[2]))
            local w = ours and b:GetTextWidth()
            w = type(w) == "number" and not UADD.IsSecret(w) and w + A.SKIP_ROOM or 0
            b:SetWidth(math.max(o[3], w))
            skipOf[k], skipOurs[k] = b, ours
        end
    end
end

function A.Look(f)
    if type(f) ~= "table" then return end
    local Fonts = ns.Fonts
    local wants = ns.Lang and ns.Lang.Wants()
    for _, k in ipairs(wants and A.BUTTONS or {}) do
        local b = rawget(f, k)
        if b and not Fonts.Mine(b) then UADD.SafeCall(Fonts.Button, b) end
    end
    UADD.SafeCall(Skip, f)
    if wants then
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
    for _, k in ipairs(A.BUTTONS) do
        local b = rawget(f, k)
        if b and Fonts.Mine(b) and not ShowsCyr(b) then any = true end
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
