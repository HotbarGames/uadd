-- Harness stand-in for ForeverCore's own right-click menu (Libs/ForeverCore/UI/ContextMenu.lua; not the addon), drawn
-- the way it draws it: no game Menu, its own frames. No words here: the flow gives every text.
--   levels   a frame named "ForeverCoreContextMenu" (a submenu's: ...2, ...3) under UIParent, made on first use, with
--            `rows`, a ScrollFrame and its scroll child `body`
--   rows     a nameless Button on `body`, its label made by the row (CreateFontString), SetFontString,
--            SetNormalFontObject; on each draw: SetDisabledFontObject, then row:SetText(label), then the width measured
--            (GetUnboundedStringWidth), SetEnabled, its OnClick (a submenu row opens the next level at once; any other
--            closes the menu and acts), then every row as wide as the widest
-- S.ContextMenu(entries) opens level 1 (hides it first, as ns.ContextMenu does); S.MenuLevel(n) gives a level frame.
-- entries: { { text = ..., kind = "button"|"checkbox"|"radio"|"title", isSelected = fn, onClick = fn,
--              disabled = bool, entries = { ... } }, ... }
local S = ShortestPathForeverStandIn
local ROOT, PAD, BODY_MAX, ROW_HEIGHT = "ForeverCoreContextMenu", 16, 480, 20
local levels = {}
local Draw

local function HideFrom(depth)
    for i = depth, #levels do levels[i]:Hide() end
end

local function Ensure(depth)
    if levels[depth] then return levels[depth] end
    local frame = CreateFrame("Frame", depth == 1 and ROOT or ROOT .. depth, UIParent)
    frame.rows, frame.depth = {}, depth
    local scroll = CreateFrame("ScrollFrame", nil, frame)
    local body = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(body)
    frame.body, frame.scroll = body, scroll
    frame:Hide()
    levels[depth] = frame
    return frame
end

local function Open(depth, row, entry)
    HideFrom(depth + 1)
    if #entry.entries == 0 or not row:IsEnabled() then return end
    local frame = Ensure(depth + 1)
    Draw(frame, entry)
    frame:SetPoint("TOPLEFT", row, "TOPRIGHT")
    frame:Show()
end

function Draw(frame, root)
    frame.description = root
    local depth, y, bodyWidth = frame.depth, 0, 0
    for index, entry in ipairs(root.entries) do
        entry.entries = entry.entries or {}
        local row = frame.rows[index]
        if not row then
            row = CreateFrame("Button", nil, frame.body)
            local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            text:SetJustifyH("LEFT")
            text:SetMaxLines(1)
            row.label = text
            row:SetFontString(text)
            row:SetNormalFontObject("GameFontHighlight")
            row.tick = row:CreateTexture(nil, "ARTWORK")
            row.arrow = row:CreateTexture(nil, "ARTWORK")
            frame.rows[index] = row
        end
        local submenu = #entry.entries > 0
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetDisabledFontObject(entry.kind == "title" and "GameFontNormal" or "GameFontDisable")
        row:SetText(entry.text or "")
        local mark = (entry.kind == "checkbox" or entry.kind == "radio")
        row.tick:SetShown(mark and entry.isSelected and entry.isSelected() and true or false)
        row.arrow:SetShown(submenu)
        local left, right = mark and 18 or 0, submenu and 16 or 0
        local textWidth = row.label:GetUnboundedStringWidth()
        row.measured = textWidth
        bodyWidth = math.max(bodyWidth, math.min(left + textWidth + right + PAD, BODY_MAX))
        row:SetHeight(ROW_HEIGHT)
        row:SetEnabled(entry.kind ~= "title" and not entry.disabled)
        row:SetScript("OnClick", function(self)
            if #entry.entries > 0 then
                Open(depth, self, entry)
            else
                HideFrom(1)
                if entry.onClick then entry.onClick() end
            end
        end)
        row:Show()
        y = y + ROW_HEIGHT
    end
    for index = 1, #root.entries do frame.rows[index]:SetWidth(bodyWidth) end
    for index = #root.entries + 1, #frame.rows do frame.rows[index]:Hide() end
    frame.body:SetSize(bodyWidth, y)
    frame:SetSize(bodyWidth + 20, y + 20)
    frame.bodyWidth = bodyWidth
end

function S.ContextMenu(entries)
    local frame = Ensure(1)
    frame:Hide()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 300, -300)
    Draw(frame, { entries = entries })
    frame:Show()
    return frame
end
function S.MenuLevel(n) return levels[n] end
function S.MenuClose() HideFrom(1) end
