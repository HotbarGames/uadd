-- Helpers for flow_dj_off.py: what of ours is left on the journal's texts after another language or an off.
-- Loaded after flow_dj_module.lua; reached from Python as HARNESS.djleft.
--
-- A record whose text still has our Cyrillic file after Restore is fair in one case only (docs/LESSONS5.md
-- "Lesson 18 again: a font family hides its Cyrillic member"): the text shows the journal's own Russian now,
-- through UADD's Cyrillic font object (no file set by hand over it), and the journal's object in the record is a
-- font family. Giving that object back would be right, but core Back sees only the family's Latin file and keeps
-- ours (never boxes first). Every other record with ours left is a fault: our file stays after the off.
local H = HARNESS
local L = {}
H.djleft = L
local function ns() return H.ns.UADD_DungeonJournal end

local ROOTS = { "ForeverDungeonJournalFrame", "ForeverDungeonJournalRunTracker", "ForeverDungeonJournalRunLog",
    "ForeverDungeonJournalFavourites", "ForeverDungeonJournalLootFilterResults",
    "ForeverDungeonJournalOptionsPanel", "ForeverDungeonJournalModeChooser" }
-- The letters only Ukrainian has (і ї є ґ, both cases), as UA_ONLY in boxes.lua: a text with one is ours.
local UA_ONLY = { "\209[\148\150\151]", "\208[\132\134\135]", "\210[\144\145]" }

local function Russian(t)
    if type(t) ~= "string" or not t:find("[\208\209][\128-\191]") then return false end
    for _, pat in ipairs(UA_ONLY) do if t:find(pat) then return false end end
    return true
end

local function Why(r, recobj)
    local o = r:GetFontObject()
    if not UADD.OurObject(o) then return "not our object" end
    if rawget(r, "__hand") then return "a file set by hand" end
    if not r:IsVisible() then return "hidden" end
    if not Russian(r:GetText()) then return "no Russian text" end
    if not H.boxFamily(recobj) then return "its object no family" end
    return nil
end

local function Each(fn)
    local seen = {}
    local function walk(f)
        if type(f) ~= "table" or seen[f] then return end
        seen[f] = true
        if f.GetRegions then
            for _, r in ipairs({ f:GetRegions() }) do
                if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" and not seen[r] then
                    seen[r] = true
                    fn(r)
                end
            end
        end
        if f.GetChildren then for _, c in ipairs({ f:GetChildren() }) do walk(c) end end
        if f.GetScrollChild then walk(f:GetScrollChild()) end
    end
    for _, name in ipairs(ROOTS) do walk(rawget(_G, name)) end
end

-- Returns: F.Count() (records whose text has our file), the fair ones among them, the texts with our file and no
-- record, and up to 3 samples of the unfair ones ("why | text | object").
function L.left()
    local F = ns().Fonts
    local fair, bare, bad = 0, 0, {}
    Each(function(r)
        if not UADD.IsCyrFont((r:GetFont())) then return end
        if select("#", F.Original(r)) == 0 then bare = bare + 1 return end     -- no record: nothing returned
        local _, _, _, recobj = F.Original(r)
        local why = Why(r, recobj)
        if not why then fair = fair + 1 return end
        if #bad < 3 then
            local o = r:GetFontObject()
            bad[#bad + 1] = why .. " | " .. tostring(r:GetText()):sub(1, 40) .. " | "
                .. tostring(o and o.GetName and o:GetName())
        end
    end)
    return F.Count(), fair, bare, table.concat(bad, "; ")
end

-- After an off: BoxGuard looks at the title now (its ticker looks once a second, so the check raced it and failed
-- about 4 runs in 5 with the client's glyph widths). Returns whether the guard has to repair it: the title shows the
-- journal's own Russian and the journal's file `path` lacks Cyrillic letters, by the guard's own test (BoxGuard.lua
-- HasCyr). Then our file with its size, flags and object kept is right (lesson 39: box guards on or off).
function L.titleGuarded(path)
    local t = ForeverDungeonJournalFrame.dungeonTitle
    UADD.BoxCheck(t)
    local fs = CreateFrame("Frame"):CreateFontString(nil, "BACKGROUND")
    local function W(s) fs:SetFont(path, 20, "") fs:SetText(s) return fs:GetUnboundedStringWidth() end
    local n, w, ln, lw = W("іііііі"), W("шшшшшш"), W("iiiiii"), W("WWWWWW")
    return Russian(t:GetText()) and lw > ln * 1.2 and math.abs(w - n) <= 0.05 * w
end
