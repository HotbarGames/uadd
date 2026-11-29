-- The PvP rewards' level lines, for flow_dj_pvp_dots.py (docs/LESSONS6.md lesson 51). The journal joins a reward's
-- levels, each in its own colour, with a middle dot; UADD's Cyrillic file has none, so Glue.lua swaps it while the
-- line is drawn in that file. This file only reads the page the journal drew (flow_dj_pvp.lua opens it).
local H = HARNESS
local M = {}
H.djdots = M

local JOINED = "|r \194\183 |c"        -- the journal's glue between two coloured levels
local SWAPPED = "|r, |c"               -- ours (Glue.lua)
local DOT = "\194\183"

local function G() return H.ns.UADD_DungeonJournal.Glue end

-- A battleground's page in its Detailed view (a battleground opens in Compact view, whose level line is only in
-- the game's tooltip, in the game's own font; the player's Detailed pick is pvpBGDetailed).
function M.open(key, side)
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    ForeverDungeonJournalDB.pvpBGDetailed = true
    return H.djpvp.open(key, side, false)
end

-- The journal shut and shown again, as a player does (its OnShow brings our next look, Screen.lua).
function M.reshow()
    local f = _G.ForeverDungeonJournalFrame
    if not f then return false end
    f:Hide()
    f:Show()
    return f:IsShown()
end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end

local function Each(page, fn)
    local seen = {}
    local function walk(f)
        if type(f) ~= "table" or seen[f] or (f.IsShown and not f:IsShown()) then return end
        seen[f] = true
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
                local t = r:GetText()
                if type(t) == "string" and t ~= "" then fn(r, t) end
            end
        end
        for _, ch in ipairs({ f:GetChildren() }) do walk(ch) end
        local child = f.GetScrollChild and f:GetScrollChild()
        if type(child) == "table" then walk(child) end
    end
    walk(page)
end

-- The page now. Returns: level lines (the journal's text joins two levels or more), the Ukrainian ones, the ones
-- in our file, those of them swapped right (our text has no dot, the journal's is kept), the ones not in our file
-- that show the journal's exact text (no swap kept), shown texts in our file with a glyph that file lacks
-- (H.boxGlyph, boxes.lua), and a sample of the first fault.
function M.levels()
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    if not (page and page:IsShown()) then return 0, 0, 0, 0, 0, 0, "no page" end
    local n, uk, ours, swapped, own, hits, sample = 0, 0, 0, 0, 0, 0, ""
    local function bad(why, t)
        if sample == "" then sample = why .. " | " .. t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 60) end
    end
    Each(page, function(r, t)
        local why = H.boxGlyph(r)
        if why then
            hits = hits + 1
            bad(why, t)
        end
        local en = G() and G().Swapped(r)
        if not (en or t):find(JOINED, 1, true) then return end
        n = n + 1
        if Cyr(t) then uk = uk + 1 end
        if UADD.IsCyrFont((r:GetFont())) then
            ours = ours + 1
            if en and t:find(SWAPPED, 1, true) and not t:find(DOT, 1, true) then swapped = swapped + 1
            else bad("in our file, not swapped", t) end
        elseif en == nil and t:find(JOINED, 1, true) then
            own = own + 1
        else
            bad("its own file, our swap left", t)
        end
    end)
    return n, uk, ours, swapped, own, hits, sample
end

-- The box check's glyph rule on made-up texts in UADD's Cyrillic file, never shown or placed (no hit of its own):
-- returns what it says for each, in order.
local PROBES = { "\208\160\209\150\208\178\208\181\208\189\209\140 28 " .. DOT .. " 38",   -- a middle dot
    "x \195\151 2", "a \226\128\162 b",                                                     -- times sign, bullet
    "\208\160\209\150\208\178\208\181\208\189\209\140 |cff00ff0028|r, 38 \226\128\148 \226\132\150 5",  -- clean
    "|Hitem:1|h[\208\162\208\181\209\129\209\130]|h |TInterface\\X:0|t ||",                  -- codes out: clean
    "|cffffffff" .. DOT .. "|r" }                                                           -- a dot in a colour
function M.probe()
    local fs = UIParent:CreateFontString(nil, "OVERLAY")
    fs:Hide()
    fs:SetFont(UADD.CyrFontPath(), 12, "")
    local out = {}
    for i, t in ipairs(PROBES) do
        fs:SetText(t)
        out[i] = tostring(H.boxGlyph(fs))
    end
    fs:SetText("")
    return table.concat(out, ";")
end

-- The box check itself (Mark at SetText, Look at each step) on a shown, placed made-up dot line in our file:
-- (marked a suspect, Look made a "glyph U+00B7" hit). Quiet for that one look, so the made-up hit is never
-- reported; any other hit that look made is reported as Look would have, and kept.
function M.seen()
    local quiet, before = H.boxQuiet, #H.boxHits
    H.boxQuiet = true
    local fs = UIParent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(UADD.CyrFontPath(), 12, "")
    fs:SetPoint("CENTER")
    fs:Show()
    fs:SetText(PROBES[1])
    local marked = H.boxSuspects[fs] ~= nil
    pcall(H.boxLook)
    H.boxQuiet = quiet
    local hit, mine = false, PROBES[1]:sub(1, 40)
    for i = #H.boxHits, before + 1, -1 do
        local h = H.boxHits[i]
        if h.sample == mine then
            hit = hit or tostring(h.path):find("glyph U+00B7", 1, true) ~= nil
            table.remove(H.boxHits, i)
        elseif not quiet and H.boxReport then
            H.boxReport(h.name, h.path, h.sample)
        end
    end
    fs:SetText("")
    fs:Hide()
    return marked, hit
end

-- Glue.Drawable on each character of `list` (one per line): "1" or "0" each, for the check that it agrees with
-- tools/font_chars.py.
function M.drawable(list)
    local out = {}
    for c in (list .. "\n"):gmatch("(.-)\n") do out[#out + 1] = G().Drawable(c) and "1" or "0" end
    return table.concat(out)
end

local function Hits(root, fn)
    local hits, sample = 0, ""
    Each(root, function(r, t)
        if fn then fn(r, t) end
        local why = H.boxGlyph(r)
        if why then
            hits = hits + 1
            if sample == "" then sample = why end
        end
    end)
    return hits, sample
end

-- The journal's language menu, open now: its labels, those our file cannot draw (the journal's Korean, Chinese
-- and accented names), those of them in our file, and glyph hits (H.boxGlyph). Then shuts it.
function M.menu()
    local f = _G.ForeverDungeonJournalFrame
    local menu = f and f.languageMenu
    if not (menu and menu:IsShown()) then return 0, 0, 0, 0, "no menu" end
    local n, other, inOurs = 0, 0, 0
    local hits, sample = Hits(menu, function(r, t)
        n = n + 1
        if not G().Drawable(t) then
            other = other + 1
            if UADD.IsCyrFont((r:GetFont())) then inOurs = inOurs + 1 end
        end
    end)
    menu:Hide()
    return n, other, inOurs, hits, sample
end

-- Glyph hits on the journal's shown texts, and the language FDJ gives now.
function M.journal()
    local hits, sample = Hits(_G.ForeverDungeonJournalFrame)
    return hits, sample, ForeverDungeonJournal_NS.GetLanguage()
end
