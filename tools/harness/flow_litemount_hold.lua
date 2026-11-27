-- Lua helpers for flow_litemount_hold.py: the hold key and LiteMount's fonts (owner, 2026-11-27; docs/LESSONS5.md
-- "the hold key keeps our font" and "our object under its own file"). Runs after flow_litemount.lua, on the same
-- HARNESS.litemount. Every text is made up or one of the module's own words.
local H = HARNESS
local M = H.litemount
local MOD = "UADD_LiteMount"
local function NS() return H.ns[MOD] end
local function Lc() return NS().Locale end

-- One fix cut out per mutant (in memory only): { addon, file, old, new, ... }. oldcore cuts the core, not the module.
local CUTS = {
    -- the hold key gives the font back (the rule before 2026-11-27): held, its own font and no record
    holdback = { MOD, "Fonts.lua", "    else pcall(UADD.CyrUnfix, fs, changed) end\n",
                 "    else pcall(UADD.FontsForced, UADD.CyrUnfix, fs, changed) end\n" },
    -- LiteMount sets its font while held: the record is kept, so an off puts the older font over it
    heldfont = { MOD, "Fonts.lua", " elseif not Cyrillic(fs) then F.Back(fs) end\n", " end\n" },
    -- the core before its fix (2026-11-27): ours counted on by our object's name under the line's own file
    -- (U.FontOursOn), our object left on in a give-back by path (OursOff), saved as a line's own (U.SaveFont), left
    -- under its file when it did not take (U.FontUndo): off kept records. Here any one of the four is enough, so
    -- this cut takes all four out; flow_button.py step 16 proves each alone (oursfile, undo, saveours).
    oldcore = { "UADD", "FontObject.lua", "    if p ~= nil then return U.IsCyrFont(p) end\n",
                "    if U.IsCyrFont(p) then return true end\n",
                "UADD", "Font.lua", "    if not was.object then OursOff(fs) end\n", "",
                "UADD", "Font.lua", "    if U.OurObject(o) then o, unsafe = nil, nil end\n", "",
                "UADD", "FontObject.lua", "    if U.Locked(fs) then return end\n    if before == nil",
                "    do return end\n    if before == nil" },
    -- no font took while held: the give-back not forced, so the English stays in our font with its record
    heldnone = { MOD, "Fonts.lua", "        F.Back(fs, true)\n    end\n    return false\n",
                 "        F.Back(fs)\n    end\n    return false\n" },
    -- the hook on LiteMount's SetFont raw again: its error goes into the game's error handler, not counted
    rawfont = { MOD, "Fonts.lua", "local OnFont = ns.Locale.Guard(function(fs)",
                "local OnFont = (function(f) return f end)(function(fs)" },
    -- a give-back while the module is off and the key held: not forced
    heldoff = { MOD, "Fonts.lua", "    if force or not (okOn and on) then pcall(UADD.FontsForced",
                "    if force then pcall(UADD.FontsForced" },
}
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    for i = 1, c and #c or 0, 4 do                 -- each patch: addon, file, old, new
        if addon == c[i] and path == c[i + 1] then
            local a, b = code:find(c[i + 2], 1, true)
            if a then code, M.wasCut = code:sub(1, a - 1) .. c[i + 3] .. code:sub(b + 1), true end
        end
    end
    return runFile(addon, path, code)
end

-- The labels we hold a font record for (Fonts.lua), each with the font it had before ours (its object, else its
-- file and size), kept from M.fontSnap.
local snap = {}
local function CyrText(fs)
    local t = UADD.Plain(fs:GetText())
    return type(t) == "string" and t:find("[\208-\211][\128-\191]") ~= nil
end
function M.fontSnap()
    local F = NS().Fonts
    snap = {}
    for _, fs in ipairs(F.Records()) do
        local p, s, _, o = F.Original(fs)
        if CyrText(fs) and UADD.IsCyrFont((fs:GetFont())) then
            snap[#snap + 1] = { fs = fs, path = p, size = s, object = o }
        end
    end
    return #snap
end
-- "labels records ours cyr own live": the snapped labels; all records now; of the labels: in our font, showing
-- Cyrillic, back in their own font (not ours, and their object again, or their file at their size); records whose
-- line still draws in our file. A line whose own file is back is not ours, even with our object's name on it
-- (core U.FontOursOn), so off leaves no record at all.
function M.fontsNow()
    local live = 0
    for _, fs in ipairs(NS().Fonts.Records()) do if UADD.IsCyrFont((fs:GetFont())) then live = live + 1 end end
    local ours, cyr, own = 0, 0, 0
    for _, e in ipairs(snap) do
        local fs = e.fs
        local p, s = fs:GetFont()
        local mine = UADD.IsCyrFont(p)
        if mine then ours = ours + 1 end
        if CyrText(fs) then cyr = cyr + 1 end
        if not mine and ((e.object and fs:GetFontObject() == e.object) or (not e.object and p == e.path and s == e.size)) then
            own = own + 1
        end
    end
    return ("%d %d %d %d %d %d"):format(#snap, #NS().Fonts.Records(), ours, cyr, own, live)
end
-- LiteMount sets another font object on one snapped label while held: that object is its own now. -> true when
-- ours went off it. The label: one that follows a font object (its record has one), not a button's (whose states
-- the core keeps), so the new object takes (a hand-set file stays over an object, as in the client).
local moved
function M.fontMove()
    for _, e in ipairs(snap) do
        local fs, up = e.fs, e.fs:GetParent()
        local btn = type(up) == "table" and type(up.GetFontString) == "function" and up:GetFontString() == fs
        if not btn and e.object then
            for _, n in ipairs({ "GameFontHighlightSmall", "GameFontNormalSmall", "GameFontHighlight" }) do
                local o = rawget(_G, n)
                if type(o) == "table" and o ~= e.object and o ~= fs:GetFontObject() then
                    fs:SetFontObject(o)
                    -- our file set by hand stays over it: ours still on, the record rightly kept; try the next
                    if not UADD.IsCyrFont((fs:GetFont())) then
                        e.object, moved = o, e
                        return true
                    end
                    break
                end
            end
        end
    end
    return false
end
-- The moved label shows LiteMount's latest object (no older font put over it).
function M.fontMoved() return moved ~= nil and moved.fs:GetFontObject() == moved.object and not UADD.IsCyrFont((moved.fs:GetFont())) end

-- ── The two give-backs forced while held (Fonts.lua F.Back) ─────────────────────────────────────────────────
local function Bad(list, ok, what) if not ok then list[#list + 1] = what end end
local function Font(fs)
    local p, s = fs:GetFont()
    local o = fs:GetFontObject()
    return ("%s %s %s %s"):format(tostring(p), tostring(s), type(o) == "table" and tostring(o:GetName()) or "none",
        NS().Fonts.Original(fs) and "record" or "no record")
end
-- A line of ours on a frame of our own (GameFontNormal), our font on it with a record.
local function Line(f, key)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(Lc().Word(key))
    NS().Fonts.Fix(fs)
    return fs
end
-- Its own font back and no record left.
local function Own(fs)
    return not UADD.IsCyrFont((fs:GetFont())) and fs:GetFontObject() == GameFontNormal and NS().Fonts.Original(fs) == nil
end
local function Press(on) M.hold(on) M.wait(1) end

-- No font took while held (Fonts.lua Fixed): its English back, then its own font, forced. -> what went wrong.
function M.forcedNone()
    local F, bad, key = NS().Fonts, {}, "LM_NEW_PROFILE"
    local f = CreateFrame("Frame", nil, UIParent)
    f:Show()
    local fs = Line(f, key)
    Bad(bad, F.Original(fs) ~= nil and UADD.IsCyrFont((fs:GetFont())), "none: ours did not take first: " .. Font(fs))
    Press(true)
    local fix = UADD.CyrFix
    UADD.CyrFix = function() return false end          -- no Cyrillic font takes now (Fix calls UADD.CyrFix)
    local ok, err = pcall(F.Settle, fs)
    UADD.CyrFix = fix
    Bad(bad, ok, "none: Settle threw: " .. tostring(err))
    Bad(bad, fs:GetText() == Lc().En(key), "none, held: not its English: " .. tostring(fs:GetText()))
    Bad(bad, Own(fs), "none, held: not its own font, or the record kept: " .. Font(fs))
    Press(false)
    f:Hide()
    return table.concat(bad, "; ")
end

-- A give-back while the module is off and the key held (a hook or a show after the off): forced. -> what went wrong.
function M.forcedOff()
    local F, bad, key = NS().Fonts, {}, "LM_RESET_PROFILE"
    local f = CreateFrame("Frame", nil, UIParent)
    f:Show()
    local fs = Line(f, key)
    M.uadd("litemount off")
    -- the line still shows Ukrainian (a text the off does not know): ours and its record stay (lesson 45)
    Bad(bad, F.Original(fs) ~= nil and UADD.IsCyrFont((fs:GetFont())), "off: the Ukrainian line lost ours: " .. Font(fs))
    Press(true)
    fs:SetText(Lc().En(key))
    local ok, err = pcall(F.Settle, fs)
    Bad(bad, ok, "off: Settle threw: " .. tostring(err))
    Bad(bad, Own(fs), "off, held: not its own font, or the record kept: " .. Font(fs))
    Press(false)
    M.uadd("litemount on")
    f:Hide()
    return table.concat(bad, "; ")
end

-- The hook on LiteMount's SetFont (Fonts.lua OnFont) throws inside: kept from the game's error handler, reported and
-- counted (lesson 19); the next SetFont gets ours on again. -> what went wrong.
function M.onFontThrows()
    local ns, bad, key = NS(), {}, "LM_NEW_PROFILE"
    local f = CreateFrame("Frame", nil, UIParent)
    f:Show()
    local fs = Line(f, key)
    Bad(bad, ns.Fonts.Original(fs) ~= nil, "no record first: " .. Font(fs))
    local n, faults, fault, want = #H.errors, 0, UADD.Fault, ns.WordsWanted
    UADD.Fault = function(k) if k == "litemount" then faults = faults + 1 end end    -- counted, never turned off
    ns.WordsWanted = function() error("harness: OnFont's work throws") end
    local ok, err = pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", 12, "")
    ns.WordsWanted, UADD.Fault = want, fault
    Bad(bad, ok, "SetFont threw: " .. tostring(err))
    Bad(bad, #H.errors == n, "into the game's error handler: " .. tostring((H.errors[n + 1] or {}).msg))
    Bad(bad, faults == 1, "faults counted: " .. faults)
    fs:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    Bad(bad, UADD.IsCyrFont((fs:GetFont())), "the next SetFont: ours not on again: " .. Font(fs))
    ns.Fonts.Back(fs, true)
    f:Hide()
    return table.concat(bad, "; ")
end
