-- The journal's RPG Mode note (ForeverDungeonJournalRPGIntro, its Systems/RPGMode.lua ShowIntro), for
-- flow_dj_intro.py. The note is the journal's own: it shows it over the home cards when RPG Mode comes on, and
-- sets its texts each time it shows it. This file only turns RPG Mode on through the journal's own call and reads it.
local H = HARNESS
local M = {}
H.djintro = M

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Note() return rawget(_G, "ForeverDungeonJournalRPGIntro") end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end

-- RPG Mode on, as the options' box does: the journal clears "note seen" and redraws home, which shows the note.
function M.show()
    local fdj = FDJ()
    local f = _G.ForeverDungeonJournalFrame
    if not (f and f:IsShown()) then fdj.ToggleJournal() end
    f = _G.ForeverDungeonJournalFrame
    if f and f.currentView ~= "home" and type(fdj.ShowHome) == "function" then pcall(fdj.ShowHome) end
    fdj.SetJournalMode("gamer")
    fdj.SetJournalMode("rpg")
    return Note() ~= nil and Note():IsShown()
end

-- The journal window shut and opened again (the note stays shown under it).
function M.toggle()
    local fdj = FDJ()
    fdj.ToggleJournal()
    local f = _G.ForeverDungeonJournalFrame
    return f ~= nil and f:IsShown()
end

-- Now: shown; texts with letters; Cyrillic texts; texts in a Cyrillic font; boxes (Cyrillic in a font without);
-- the first Cyrillic text and the first without (samples).
function M.state()
    local c = Note()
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
    local shown = c:IsShown() and c.IsVisible and c:IsVisible() or false
    return shown, n, cyr, ours, boxes, sampleC, sampleL
end
