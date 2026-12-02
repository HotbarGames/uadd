-- The client's font family on a Cyrillic text, for flow_dj_pvp_member.py (docs/LESSONS6.md lesson 51, the owner's shot
-- of 2026-11-29). ForeverDungeonJournal's ForeverDJ_* fonts are families (CreateFontFamily) with a Cyrillic member,
-- FRIZQT___CYR.TTF, the same file as UADD's. The level lines still showed «Рівень 28▯38▯48▯58» after the first fix,
-- which watched only texts our own font went on: so the client draws a Cyrillic text on such a family in that member
-- and GetFont names it (UADD.IsCyrFont: "the journal chose a Cyrillic font", Fonts.Fix put nothing of ours on and
-- watched nothing), and that file has no middle dot. The rest of the harness keeps the old model (GetFont always the
-- Latin member, boxes.lua). Only in this flow's game: a FontString on a family with a Cyrillic member and no hand-set
-- file gets, after each SetText and SetFontObject, the member its text needs (Cyrillic: FRIZQT___CYR.TTF, else the
-- family's Latin file); a text so drawn with a glyph that file lacks is a box check suspect (H.boxGlyph).
local H = HARNESS
local W = H.Widget
local M = { drawn = 0 }
H.djmember = M
local CYR = "Fonts\\FRIZQT___CYR.TTF"

local function Family(o)
    for _ = 1, 6 do
        if type(o) ~= "table" then return nil end
        if rawget(o, "__cyrMember") and type(rawget(o, "__font")) == "table" then return o end
        o = rawget(o, "__fontObject")
    end
    return nil
end

local function Member(fs)
    if type(fs) ~= "table" or rawget(fs, "__type") ~= "FontString" or rawget(fs, "__hand") then return end
    local fam, f = Family(rawget(fs, "__fontObject")), rawget(fs, "__font")
    if not fam or type(f) ~= "table" then return end
    local t = rawget(fs, "__text")
    local cyr = type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil
    fs.__font = { cyr and CYR or fam.__font[1], f[2], f[3] }
    if not cyr then return end
    M.drawn = M.drawn + 1
    if H.boxGlyph(fs) then H.boxSuspects[fs] = "the family's Cyrillic member" end
end

for _, m in ipairs({ "SetText", "SetFontObject" }) do
    local was = W[m]
    W[m] = function(self, ...)
        local r = { was(self, ...) }
        if type(self) == "table" then
            pcall(Member, rawget(self, "__type") == "FontString" and self or rawget(self, "__fs"))
        end
        return unpack(r)
    end
end

-- How many Cyrillic texts the model drew in the family's Cyrillic member so far (it is live: above 0).
function M.count() return M.drawn end

-- A row's first draw while our timed look waits (docs/LESSONS8.md lesson 54 again: «Рівень 20 ▯ 40» flashed on
-- a page's new rows until Screen.lua's next look, up to MIN_GAP later; the box check saw it in about 1 game of
-- 12, when the page opened within MIN_GAP of a look). Here always: a look runs, the next one is set to wait, the
-- page draws new rows, and one frame passes. `how`: "open" (FDJ.OpenPvPRewards on a page never built) or "detail"
-- (the page opened in its Compact view, then its own button to the Detailed view: the journal's own redraw).
-- Returns: new FontStrings the draw made (0 when "open" found the page built), the look still waits after the
-- frame, Cyrillic texts drawn in the member, shown texts with a glyph their file lacks, and a sample.
local function Page() return rawget(_G, "ForeverDungeonJournalPvPRewardsPage") end
local function Texts(page)
    local out, seen = {}, {}
    local function walk(f)
        if type(f) ~= "table" or seen[f] then return end
        seen[f] = true
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then out[r] = true end
        end
        for _, ch in ipairs({ f:GetChildren() }) do walk(ch) end
        local child = f.GetScrollChild and f:GetScrollChild()
        if type(child) == "table" then walk(child) end
    end
    if page then walk(page) end
    return out
end

function M.first(how, key, side)
    local S = H.ns.UADD_DungeonJournal.Screen
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    local page = Page()
    local had = Texts(page)
    local fresh = page == nil
    if not (_G.ForeverDungeonJournalFrame and _G.ForeverDungeonJournalFrame:IsShown()) then fdj.ToggleJournal() end
    if how == "open" then fdj.OpenPvPPage() end
    if how == "detail" then              -- the page in its Compact view first, looked over
        ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
        ForeverDungeonJournalDB.pvpBGDetailed = nil
        H.djpvp.open(key, side, false)
        page = Page()
        had = Texts(page)
    end
    for _ = 1, 30 do         -- a look set before runs first: its timer is not taken back by a direct Scan
        if not S.Pending() then break end
        H.step()
    end
    S.Scan()                 -- a look just ran ...
    S.Schedule()             -- ... so the next one waits MIN_GAP
    local drawn = M.drawn
    if how == "open" then
        H.djdots.open(key, side)
    else                                 -- the page's own button to its Detailed view: the journal's own redraw
        local b = page and page.compact
        local click = b and b:GetScript("OnClick")
        if click then click(b) end
    end
    local new = 0
    for fs in pairs(Texts(Page())) do if not had[fs] then new = new + 1 end end
    H.step()               -- one frame (boxes.lua looks after it)
    local waits = S.Pending()
    local hits, sample = 0, ""
    for fs in pairs(Texts(Page())) do
        if fs:IsVisible() and H.boxSuspects[fs] and H.boxGlyph(fs) then
            hits = hits + 1
            if sample == "" then sample = tostring(fs:GetText()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 60) end
        end
    end
    return (how ~= "open" or fresh) and new or 0, waits, M.drawn - drawn, hits, sample
end
