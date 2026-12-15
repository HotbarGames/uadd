-- Harness support for flow_fpf.py (not an addon of the game): the game API the harness lacks, so the INSTALLED Flight Path
-- Fitness runs as it is. It holds no English of that addon; the flow reads its texts from the pinned copy at run time.
--   taxi map (the real taxi names have the shape "Place, Zone"), faction, TakeTaxiNode
--   UIDropDownMenu_* with the shared DropDownList1 (rows reused, as the game's list), a dropdown's Text
--   a UICheckButtonTemplate's .text, a text height that follows the text (GetStringHeight: the addon sizes its scroll
--   children by it right after SetText)
-- S.nodes {name, kind} is filled by the flow.
local H = HARNESS
local S = {}
FPFSupport = S

-- ── Taxi map ──────────────────────────────────────────────────────────────────────────────────
S.nodes, S.faction = {}, "Horde"
function NumTaxiNodes() return #S.nodes end
function TaxiNodeGetType(i) return S.nodes[i] and S.nodes[i].kind end
function TaxiNodeName(i) return S.nodes[i] and S.nodes[i].name end
function TakeTaxiNode() end
function GetTaxiMapID() return 1414 end
C_TaxiMap = C_TaxiMap or {}
C_TaxiMap.GetAllTaxiNodes = function() return {} end
function UnitFactionGroup() return S.faction end

-- ── A text's height from its width (12 a line, 6 a letter, long words not cut): enough to see a longer text grow ──
local function Letters(s) return select(2, s:gsub("[^\128-\191]", "")) end
function H.Widget:GetStringHeight()
    local fs = self.GetFontString and self:GetFontString() or self
    local t = fs.__text
    if not t or t == "" then return 0 end
    local per = math.max(1, math.floor((fs.__w or 0) / 6))
    local lines = 0
    for line in (t .. "\n"):gmatch("(.-)\n") do
        lines = lines + math.max(1, (fs.__w or 0) > 0 and math.ceil(Letters(line) / per) or 1)
    end
    return lines * 12
end

-- ── Templates the harness does not model ─────────────────────────────────────────────────────
local apply = H.applyTemplate
function H.applyTemplate(w, template)
    apply(w, template)
    if template == "UICheckButtonTemplate" then
        w.text = w:CreateFontString(w:GetName() and w:GetName() .. "Text", "ARTWORK", "GameFontNormal")
    end
    if template == "UIDropDownMenuTemplate" then
        w.Text = rawget(_G, (w:GetName() or "") .. "Text") or w:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    end
end

-- ── UIDropDownMenu and the game's shared list ────────────────────────────────────────────────
local ROW = "GameFontHighlightSmallLeft"
if not rawget(_G, ROW) then CreateFont(ROW):SetFont("Fonts\\FRIZQT__.TTF", 10, "") end
local drop = CreateFrame("Button", "DropDownList1", UIParent)
drop:Hide()
drop.numButtons = 0
S.menu, S.infos, S.opened = {}, {}, nil
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_Initialize(frame, fn) frame.initialize = fn end
function UIDropDownMenu_SetWidth(frame, w) frame.__ddw = w end
function UIDropDownMenu_SetSelectedValue(frame, v) frame.selectedValue = v end
function UIDropDownMenu_SetText(frame, text)
    if frame.Text then frame.Text:SetText(text) end
end
function UIDropDownMenu_AddButton(info)
    S.menu[#S.menu + 1] = info.text
    drop.numButtons = drop.numButtons + 1
    S.infos[drop.numButtons] = info
    local name = "DropDownList1Button" .. drop.numButtons
    local b = rawget(_G, name)
    if not b then
        b = CreateFrame("Button", name, drop)
        _G[name .. "NormalText"] = b:CreateFontString(name .. "NormalText", "ARTWORK", ROW)
    end
    _G[name .. "NormalText"]:SetText(info.text)
    b:Show()
end
function CloseDropDownMenus()
    drop:Hide()
    S.opened = nil
end
function ToggleDropDownMenu(level, _, frame)
    drop:Hide()
    drop.numButtons = 0
    for i = 1, 40 do
        local b = rawget(_G, "DropDownList1Button" .. i)
        if b then b:Hide() end
    end
    S.menu, S.infos, S.opened = {}, {}, frame
    frame.initialize(frame, level or 1)
    drop:Show()
end
-- The player opens a dropdown (the click on its button) and picks the n-th row.
function S.open(frame) ToggleDropDownMenu(1, nil, frame) end
function S.pick(n)
    local info = S.infos[n]
    if info and info.func then info.func(info, info.arg1, info.arg2) end
    CloseDropDownMenus()
end
