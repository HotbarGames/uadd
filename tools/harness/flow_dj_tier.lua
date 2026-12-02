-- The journal's Tier sets page (its Systems/TierSets.lua), for flow_dj_tier.py. The page is the journal's own,
-- made and drawn by FDJ.OpenTierPage; this file only gives the game's class names, opens the page and reads it.
local H = HARNESS
local M = {}
H.djtier = M

-- The client's own class names (English on Forever); the journal reads them when it draws.
local NAMES = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
LOCALIZED_CLASS_NAMES_MALE = LOCALIZED_CLASS_NAMES_MALE or NAMES

local function Panel() return rawget(_G, "ForeverDungeonJournalTierPanel") end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
local function Inner(t) return type(t) == "string" and t:match("^|c%x%x%x%x%x%x%x%x([^|]+)|r$") or nil end

function M.open()
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    fdj.OpenTierPage()
    local p = Panel()
    if p and p.classes and p.classes.menu then p.classes.menu:Show() end   -- the class menu opened
    return p ~= nil and p:IsShown()
end

-- The page drawn again by the journal (as a size change does), with a second class picked so a new row is made.
function M.more()
    local p = Panel()
    for _, o in ipairs(p.classes.menu.options) do
        if o.token == "MAGE" then o:GetScript("OnClick")(o, "LeftButton") end
    end
end

-- Now: shown; class labels (shown rows and menu options); Ukrainian ones (the glossary word, in its colour);
-- English ones (the client's name, in its colour); samples. Boxes: the harness's own check (session.cyr_boxes).
function M.state()
    local p = Panel()
    if not p then return false, 0, 0, 0, "", "" end
    local labels = {}
    for _, row in ipairs(p.rows or {}) do
        if row:IsShown() then labels[#labels + 1] = row.label end
    end
    for _, o in ipairs(p.classes.menu.options or {}) do
        if o.token then labels[#labels + 1] = o.text end
    end
    local words = {}
    for token, en in pairs(NAMES) do
        words[en] = UADD.Glossary.Text("class." .. token:lower())
    end
    local uk, en, sampleU, sampleE = 0, 0, "", ""
    local back = {}
    for en_, ukw in pairs(words) do back[ukw] = en_ end
    for _, fs in ipairs(labels) do
        local t = Inner(fs:GetText())
        if t and back[t] then
            uk = uk + 1
            if sampleU == "" then sampleU = t end
        elseif t and words[t] then
            en = en + 1
            if sampleE == "" then sampleE = t end
        end
    end
    return p:IsShown(), #labels, uk, en, sampleU, sampleE
end
