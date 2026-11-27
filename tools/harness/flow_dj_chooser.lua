-- The journal's first-run mode chooser (ForeverDungeonJournalModeChooser), for flow_dj_chooser.py.
-- It is the journal's own window, made and drawn by its FDJ.ShowModeChooser; this file only shows it and reads it.
local H = HARNESS
local M = {}
H.djch = M

local function Chooser() return rawget(_G, "ForeverDungeonJournalModeChooser") end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end

-- Shows it as the journal does at the first login (no journal mode chosen yet).
function M.show()
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    local c = Chooser()
    if not (c and c:IsShown()) then fdj.ShowModeChooser(true) end
    return Chooser() ~= nil and Chooser():IsShown()
end

function M.hide() local c = Chooser() if c then c:Hide() end end

-- Now: shown; texts with letters; Cyrillic texts; texts in a Cyrillic font; boxes (Cyrillic in a font without);
-- the first text with Cyrillic and the first without (samples).
function M.state()
    local c = Chooser()
    if not c then return false, 0, 0, 0, 0, "", "" end
    local n, cyr, ours, boxes, sampleC, sampleL = 0, 0, 0, 0, "", ""
    local seen = {}
    local function walk(f)
        if type(f) ~= "table" or seen[f] then return end
        seen[f] = true
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and not seen[r] then
                seen[r] = true
                local t = r:GetText()
                if type(t) == "string" and t:find("%a") or Cyr(t) then
                    n = n + 1
                    local inCyr = UADD.IsCyrFont((r:GetFont()))
                    if inCyr then ours = ours + 1 end
                    if Cyr(t) then
                        cyr = cyr + 1
                        if not inCyr then boxes = boxes + 1 end
                        if sampleC == "" then sampleC = t:sub(1, 24) end
                    elseif sampleL == "" then
                        sampleL = #t .. " letters"
                    end
                end
            end
        end
        for _, ch in ipairs({ f:GetChildren() }) do walk(ch) end
    end
    walk(c)
    return c:IsShown(), n, cyr, ours, boxes, sampleC, sampleL
end
