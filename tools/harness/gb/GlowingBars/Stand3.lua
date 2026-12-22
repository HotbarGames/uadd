-- Harness stand-in for Glowing Bars, part 3 (loads after Stand2.lua): its Profiles window's rows as the addon builds
-- them (OptionsTab createRow/addControl, the profile rows, the choice-menu ChoiceList):
--   * a NAMELESS row frame with its label (CreateFontString) and one UIPanelButtonTemplate button; the row gets
--     frame.optionVariable ("GlowingBars_<control>") only after its control is made, as addControl does;
--   * a drop-down list made at the button's first click: a nameless FULLSCREEN_DIALOG frame on UIParent anchored to its
--     button (TOPLEFT to BOTTOMLEFT), a scroll frame, a content frame, one button per line at y = -(i-1)*20 with a
--     label made by CreateFontString; lines kept for the next open, each set again then.
-- The profile names are the player's (two of them, "Tank" and "Healer", are words the module has Ukrainian for).
-- S.ProfileRows() builds them in the Profiles window (once) and returns { active, new, delete, copy, *Label };
-- S.RefreshProfiles() sets the buttons as the addon's refresh does.
local S = GlowingBarsStandIn
S.T.optActive, S.T.optNew = "Plonk set in use", "Plonk set for new gizmos"
S.T.optDelete, S.T.own, S.T.optCopy = "Unplonk a set", "Own gizmo set", "Plonk from a set"
S.profile = "Tank"
GlowingBarsDB.profiles = GlowingBarsDB.profiles or { Tank = {}, Healer = {}, Quix = {} }

local function ListFrame(owner)
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, 2)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -8)
    local content = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(content)
    frame:Hide()
    return { frame = frame, content = content, lines = {} }
end

local function Open(list, choices)
    for i, text in ipairs(choices) do
        local line = list.lines[i]
        if not line then
            local b = CreateFrame("Button", nil, list.content)
            b:SetHeight(20)
            b:SetPoint("TOPLEFT", list.content, "TOPLEFT", 0, -(i - 1) * 20)
            line = { button = b, label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
            list.lines[i] = line
        end
        line.label:SetText(text)
        line.button:Show()
    end
    for i = #choices + 1, #list.lines do list.lines[i].button:Hide() end
    list.frame:Show()
end

local function Menu(button, choices)
    button:SetScript("OnClick", function()
        if button.list and button.list.frame:IsShown() then return button.list.frame:Hide() end
        button.list = button.list or ListFrame(button)
        Open(button.list, choices())
    end)
end

local function Row(parent, y, text)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(380, 26)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", row, "LEFT", 0, 0)
    label:SetText(text)
    local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    button:SetSize(160, 22)
    button:SetPoint("LEFT", row, "LEFT", 200, 0)
    return row, label, button
end

local function Names()
    local t = {}
    for name in pairs(GlowingBarsDB.profiles) do t[#t + 1] = name end
    table.sort(t)
    return t
end

function S.RefreshProfiles()
    local P, db = S.pr, GlowingBarsDB
    P.active:SetText(S.profile)
    local new = db.newCharacterProfile
    P.new:SetText(new ~= nil and db.profiles[new] ~= nil and new or S.T.own)
end

function S.ProfileRows()
    local f = S.OpenProfiles()
    if S.pr then S.RefreshProfiles() return S.pr end
    local content = CreateFrame("Frame", nil, f)
    content:SetSize(400, 100)
    content:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -130)
    local P = {}
    local row
    row, P.activeLabel, P.active = Row(content, 0, S.T.optActive)
    Menu(P.active, Names)
    row.optionVariable = "GlowingBars_activeProfile"
    row, P.newLabel, P.new = Row(content, -30, S.T.optNew)
    P.new:SetText(S.T.own)                             -- the control shows its choice when made, before optionVariable
    Menu(P.new, function()
        local t = { S.T.own }
        for _, n in ipairs(Names()) do t[#t + 1] = n end
        return t
    end)
    row.optionVariable = "GlowingBars_newCharacters"
    row, P.deleteLabel, P.delete = Row(content, -60, S.T.optDelete)
    P.delete:SetText("...")
    Menu(P.delete, function()
        local t = {}
        for _, n in ipairs(Names()) do if n ~= S.profile then t[#t + 1] = n end end
        return t
    end)
    row.optionVariable = "GlowingBars_deleteProfile"
    row, P.copyLabel, P.copy = Row(content, -90, S.T.optCopy)
    P.copy:SetText("...")
    Menu(P.copy, function()
        local t = {}
        for _, n in ipairs(Names()) do if n ~= S.profile then t[#t + 1] = n end end
        return t
    end)
    row.optionVariable = "GlowingBars_copyProfile"
    S.pr = P
    S.RefreshProfiles()
    return P
end
