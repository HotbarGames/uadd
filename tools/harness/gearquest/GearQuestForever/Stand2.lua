-- Harness stand-in for GearQuest Forever, part 2 (the TOC loads it after Stand.lua): its hunt right-click menu and
-- copy box, its simulator page, context line and profession branch. Split out of Stand.lua for the size budget; it
-- shares Stand.lua's table (GearQuestStandIn) and feed (GearQuestStandInFeed). No English of GearQuest here.
-- S.Sim(spec)    the log window with its simulator page and context line for the spec label
-- S.Prof(names)  its source filter menu's profession branch for the names
-- S.Filter()     its filter window (1.5's Log:EnsureFilterWindow): a named panel under its log window, made once
local addonName, GQ = ...
local F = GearQuestStandInFeed or { win = {}, tabs = {}, opts = {}, pages = {} }
local S = GearQuestStandIn
local L = GQ.L

-- ── Its right-click menu, copy box and notices (as its Log and Orders, 1.3.4) ────────────────────
function GQ.Log:ShowHuntRowMenu(entry)
    local menu = GQ.Log.huntRowMenu or CreateFrame("Frame", "GearQuestHuntRowMenu", UIParent)
    GQ.Log.huntRowMenu = menu
    UIDropDownMenu_Initialize(menu, function()
        for i, key in ipairs(F.menu or {}) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.notCheckable = L[key], true
            if i == 2 then info.func = function() GQ.Log:CopyHuntName(entry) end end
            UIDropDownMenu_AddButton(info)
        end
    end, "MENU")
    C_Timer.After(0, function() ToggleDropDownMenu(1, nil, GQ.Log.huntRowMenu, "cursor", 0, 0) end)
end
function GQ.Log:CopyHuntName(entry)
    local box = self.copyNameBox
    if not box then
        box = CreateFrame("Frame", "GearQuestCopyName", UIParent)
        box:SetPoint("CENTER")
        box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        box.title:SetPoint("TOP")
        box.title:SetText(L[F.copy or "?"])
        box.edit = CreateFrame("EditBox", nil, box)
        box.edit:SetAutoFocus(false)
        self.copyNameBox = box
    end
    box.edit:SetText(entry.name)
    box:Show()
end
-- ── Its simulator page's headings and its context line (as 1.4.5's Log:EnsureSimulatorPage, whose headings are
-- calmed when made and then given their text, once; and Log:UpdateContextStatus with the selected spec's label) ──
function GQ.Spec:GetSelectedSpecLabel() return S.specLabel end
function GQ.Log:EnsureSimulatorPage(frame)
    if frame.simTitle then return end
    local child = CreateFrame("Frame", nil, frame)
    for i, name in ipairs({ "simTitle", "simFactionHeader", "simSpecHeader", "simLevelHeader" }) do
        local fs = child:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        GQ:CalmFont(fs)
        fs:SetText((F.heads or {})[i] or "")
        frame[name] = fs
    end
    -- Its faction buttons (a literal text each, 96 wide) and spec buttons (150 wide, given their labels later).
    for i, name in ipairs({ "simAllianceBtn", "simHordeBtn" }) do
        local b = CreateFrame("Button", "GearQuestSimFaction" .. i, child, "UIPanelButtonTemplate")
        b:SetSize(96, 22)
        b:SetText((F.factions or {})[i] or "")
        frame[name] = b
    end
    frame.simSpecButtons = {}
    for i = 1, 6 do
        local b = CreateFrame("Button", "GearQuestSimSpec" .. i, child, "UIPanelButtonTemplate")
        b:SetSize(150, 22)
        b:Hide()
        frame.simSpecButtons[i] = b
    end
end
-- As 1.4.5's RefreshSimulator: each spec button gets a label of the class's list (whole, as they fit here).
function GQ.Log:RefreshSimulator()
    local frame = self.frame
    if not frame or not frame.simSpecButtons then return end
    for i, b in ipairs(frame.simSpecButtons) do
        local opt = GQ.Spec.CLASS_SPECS.WARRIOR[i]
        b.specLabel = opt and opt.label or nil
        b:SetText(opt and opt.label or "")
        if opt then b:Show() else b:Hide() end
    end
end
-- As 1.4.5's PopulateProfessionBranch: a row per profession (its own label), the click area and the branch's
-- width measured on the text it set.
function GQ.Log:PopulateProfessionBranch(menu)
    local branch = menu.profBranch
    local width = 168
    for i, name in ipairs(S.profs or {}) do
        local row = branch.rows[i]
        if not row then
            row = CreateFrame("CheckButton", nil, branch)
            row:SetSize(22, 22)
            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            row.SetHitRectInsets = function(r, _, right) r.hitRight = right end
            branch.rows[i] = row
        end
        row.professionName = name
        row.label:SetText(name)
        row:SetHitRectInsets(0, -((row.label:GetStringWidth() or 90) + 28), -2, -2)
        row:Show()
        width = math.max(width, (row.label:GetStringWidth() or 80) + 68)
    end
    branch:SetSize(width, 68 + #(S.profs or {}) * 20)
end
function S.Prof(names)
    local frame = S.Sim(S.specLabel or "?")
    local menu = frame.sourceFilterMenu
    if not menu then
        menu = CreateFrame("Frame", "GearQuestSourceFilterMenu", UIParent)
        menu.profBranch = CreateFrame("Frame", nil, menu)
        menu.profBranch.rows = {}
        frame.sourceFilterMenu = menu
    end
    S.profs = names
    GQ.Log:PopulateProfessionBranch(menu)
    return menu.profBranch
end
function GQ.Log:UpdateContextStatus()
    if not self.frame or not self.frame.contextStatus then return end
    local spec = GQ.Spec:GetSelectedSpecLabel() or "?"
    self.frame.contextStatus:SetText(string.format(L[F.ctx or "%s"], spec))
end
function S.Sim(spec)
    local frame = GQ.Log.frame
    if not frame then
        frame = CreateFrame("Frame", "GearQuestLogFrame", UIParent)
        frame.contextStatus = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        GQ:CalmFont(frame.contextStatus)
        GQ.Log.frame = frame
    end
    S.specLabel = spec
    GQ.Log:EnsureSimulatorPage(frame)
    GQ.Log:RefreshSimulator()
    GQ.Log:UpdateContextStatus()
    frame:Show()
    return frame
end

-- ── Its filter window (as 1.5's Log:EnsureFilterWindow): a panel named GearQuestFilterWindow under its log window
-- (so no root of its own), set from L when made: its headings (odd) on the panel, calmed by file; its small labels
-- (even) on nameless buttons, on a game font object with no font call (as its "All" and "Only"). The last small
-- label is made and filled by its refresh (as its side rows), the rest when the window is made.
function GQ.Log:EnsureFilterWindow()
    local frame = self.frame
    if not frame then return nil end
    if frame.filterWindow then return frame.filterWindow end
    local panel = CreateFrame("Frame", "GearQuestFilterWindow", frame, "BackdropTemplate")
    panel.texts = {}
    local keys = F.filter or {}
    for i, key in ipairs(keys) do
        local head = i % 2 == 1
        if head or i ~= #keys - #keys % 2 then
            local host = head and panel or CreateFrame("Button", nil, panel)
            local fs = host:CreateFontString(nil, "OVERLAY", head and "GameFontNormal" or "GameFontNormalSmall")
            fs:SetText(L[key])
            if head then GQ:CalmFont(fs) end
            panel.texts[i] = fs
        end
    end
    frame.filterWindow = panel
    return panel
end
function GQ.Log:RefreshFilterWindow()
    local panel = self.frame and self.frame.filterWindow
    if not panel or not panel:IsShown() then return end
    local keys = F.filter or {}
    local n = #keys - #keys % 2                     -- its last small label
    if n > 0 and not panel.texts[n] then
        local row = CreateFrame("Button", nil, panel)
        panel.texts[n] = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        panel.texts[n]:SetText(L[keys[n]])
    end
end
function S.Filter()
    S.Sim(S.specLabel or "?")
    local panel = GQ.Log:EnsureFilterWindow()
    panel:Show()
    GQ.Log:RefreshFilterWindow()
    return panel
end

-- The installed addon's own Orders.lua and some of its Log.lua functions instead (flow_gq_orders.py reads them at
-- test time): S.Orders does nothing then, its page is opened as the addon does.
if GearQuestStandInReal then
    for i, code in ipairs(GearQuestStandInReal) do
        assert(loadstring(code, "@AddOns/GearQuestForever/" .. (i == 1 and "Orders.lua" or "Log.lua")))(addonName, GQ)
    end
    S.Orders = function() end
end
