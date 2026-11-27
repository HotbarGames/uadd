-- The journal's PvP pages and the PvP icon's menu, for flow_dj_pvp.py. Both are the journal's own (its
-- Systems/PvP.lua, PvPRewards.lua); this file only opens them through the journal's own calls and reads them.
local H = HARNESS
local M = {}
H.djpvp = M

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
-- The words a text shows: colours, textures and links out.
local function Words(t)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", "")
    return t
end
local function Half(t)
    local w = Words(t)
    return Cyr(w) and w:find("%a") ~= nil
end

-- A battleground's page ("WSG", ...) or Honor & Ranks ("HONOR"), on a side, in the Compact view or not.
function M.open(key, side, compact)
    local fdj = FDJ()
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    ForeverDungeonJournalDB.pvpCompact = compact and true or nil
    if not (_G.ForeverDungeonJournalFrame and _G.ForeverDungeonJournalFrame:IsShown()) then fdj.ToggleJournal() end
    fdj.OpenPvPPage()
    fdj.OpenPvPRewards(key, side)
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    return page ~= nil and page:IsShown()
end

-- The page now: texts shown; half lines; Ukrainian lines; the first half line; the "where" line; lines with a
-- wide dot (the rank and cost lines) and how many of them are Ukrainian.
function M.page()
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    if not (page and page:IsShown()) then return 0, 0, 0, "", "", 0, 0 end
    local n, halves, uk, sample, dots, dotsUk = 0, 0, 0, "", 0, 0
    local seen = {}
    local function walk(f)
        if type(f) ~= "table" or seen[f] or (f.IsShown and not f:IsShown()) then return end
        seen[f] = true
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
                local t = r:GetText()
                if type(t) == "string" and (t:find("%a") or Cyr(t)) then
                    n = n + 1
                    if Cyr(t) then uk = uk + 1 end
                    if Half(t) then
                        halves = halves + 1
                        if sample == "" then sample = Words(t):sub(1, 60) end
                    end
                    if t:find("  \194\183  ", 1, true) then
                        dots = dots + 1
                        if Cyr(t) then dotsUk = dotsUk + 1 end
                    end
                end
            end
        end
        for _, ch in ipairs({ f:GetChildren() }) do walk(ch) end
        local child = f.GetScrollChild and f:GetScrollChild()
        if type(child) == "table" then walk(child) end
    end
    walk(page)
    local where = page.where and page.where:GetText() or ""
    return n, halves, uk, sample, Words(where), dots, dotsUk
end

-- A made-up "where" slot: the quartermaster line with a name FDJ.LocalizeFreeText knows (Ukrainian) and one
-- it does not. Returns both lines as FDJ.L builds them.
function M.quartermaster(known, unknown)
    local fdj = FDJ()
    return fdj.L("PVP_QUARTERMASTER", fdj.LocalizeFreeText(known)), fdj.L("PVP_QUARTERMASTER", fdj.LocalizeFreeText(unknown))
end
-- FDJ's own call for its English fails (here its GetLanguage throws while the module asks for English): the
-- quartermaster line with an unknown name, "Rank N" and the card swap line with an English name, as FDJ.L
-- builds them.
function M.noEnglish(unknown)
    local fdj = FDJ()
    local g = fdj.GetLanguage
    fdj.GetLanguage = function(...)
        if H.ns.UADD_DungeonJournal.held then error("flow: no English") end
        return g(...)
    end
    local ok, a, b, c = pcall(function()
        return fdj.L("PVP_QUARTERMASTER", fdj.LocalizeFreeText(unknown)), fdj.L("PVP_RANK", 5),
            fdj.L("REORDER_PLACE_TIP", "Wobbly Gizmo")
    end)
    fdj.GetLanguage = g
    return ok, a, b, c
end
function M.half(t) return type(t) == "string" and Half(t) end
function M.cyr(t) return Cyr(t) end

-- ── The PvP icon's right-click menu (ForeverDungeonJournalPvPMenu, on UIParent) ─────────────
local function Menu() return rawget(_G, "ForeverDungeonJournalPvPMenu") end

-- Opens it as a right-click on the icon does, on the journal's home page.
function M.menu()
    local f = _G.ForeverDungeonJournalFrame
    local fdj = FDJ()
    if not (f and f:IsShown()) then fdj.ToggleJournal() end
    local b = f and f.pvpButton
    if not b then return false end
    local m = Menu()
    if m then m:Hide() end
    H.call("OnClick", b:GetScript("OnClick"), b, "RightButton", false)
    m = Menu()
    if m then m.IsMouseOver = function() return true end end   -- the mouse stays on it (it hides 0.6 s after the mouse leaves)
    return m ~= nil and m:IsShown()
end

-- The menu now: shown, its label's text has Cyrillic, the label in a Cyrillic font, Cyrillic in a font without.
function M.menuState()
    local m = Menu()
    local fs = m and m.hide and m.hide.text
    if not fs then return false, false, false, false end
    local t = fs:GetText()
    local inCyr = UADD.IsCyrFont((fs:GetFont())) and true or false
    return m:IsShown(), Cyr(t), inCyr, Cyr(t) and not inCyr
end
