-- Harness stand-in for Details! Damage Meter (not the addon), made-up English: rows that draw game names.
--   bar tooltip   DetailsDLC12TooltipFrame: a scroll box (DF-like: GetLines, GetData, GetOffsetFaux) whose lines draw
--                 data rows (a head, spell rows, an empty row, a targets head with `isHeader`, target rows with `data`)
--                 in <box>Line<i>StatusBarSpellName, set as its refresh does (text, a cut by width, the text again)
--   breakdown     DetailsBreakdownMidnightMainPanel1: section boxes (`sectionId`), the name in <line>StatusBarText2
--   sessions      Details.DM.GetAvailableCombatSessions (the client's list, no self) and Details.apocalypse_hashes;
--                 S.SegmentMenu fills the cooltip with one line per session, as its segments menu does
local S = DetailsStandIn
local SMALL = S.SMALL

local Box = {}
function Box:GetLines() return self.lines end
function Box:GetData() return self.data end
function Box:SetData(d) self.data = d end
function Box:GetOffsetFaux() return self.offset or 0 end

local function NewBox(parent, name, n, field)
    local box = CreateFrame("Frame", name, parent)
    for k, f in pairs(Box) do box[k] = f end
    box.lines, box.data, box.offset = {}, {}, 0
    for i = 1, n do
        local line = CreateFrame("Button", "$parentLine" .. i, box)
        local bar = CreateFrame("StatusBar", "$parentStatusBar", line)
        local fs = bar:CreateFontString("$parent" .. field, "OVERLAY", "GameFontNormal")
        fs:SetFont(SMALL, 11, "")             -- not in S.Orig: a row keeps a pet's name as typed (the flow reads it)
        line.StatusBar, line.Name = bar, fs
        box.lines[i] = line
    end
    return box
end

-- Its refresh: the line's name text, then the width cut (a no-op here), then the text again.
local function Fill(box, data)
    box:SetData(data)
    for i, line in ipairs(box.lines) do
        local row = data[i + box.offset]
        local t = row and (row.name == "EMPTY" and "" or row.name) or ""
        line.Name:SetText(t)
        line.Name:SetText(t)
    end
end

function S.TipRows(data)
    if not S.tipRows then
        local f = CreateFrame("Frame", "DetailsDLC12TooltipFrame", UIParent)
        S.tipRows = NewBox(f, "$parentScrollbox", 8, "SpellName")
    end
    Fill(S.tipRows, data)
    return S.tipRows
end

function S.Section(id, data)
    S.sections = S.sections or {}
    if not S.sections[id] then
        local p = rawget(_G, "DetailsBreakdownMidnightMainPanel1") or CreateFrame("Frame", "DetailsBreakdownMidnightMainPanel1", UIParent)
        S.sections[id] = NewBox(p, "$parentSection" .. id, 6, "Text2")
        S.sections[id].sectionId = id
    end
    Fill(S.sections[id], data)
    return S.sections[id]
end

S.sessions, S.hashes = {}, {}
Details.DM = { GetAvailableCombatSessions = function(self)
    if self ~= nil then error("called with a self") end
    return S.sessions
end }
Details.apocalypse_hashes = S.hashes

function S.SegmentMenu(names)
    local Cool = S.Cool
    Cool:Reset()
    Cool:SetHost(S.rows[1])
    for _, n in ipairs(names) do Cool:AddLine(n, "1:23") end
    Cool:ShowCooltip()
end
