-- Not Shortest Path Forever: a stand-in for tools/harness/flow_spfdots.py (docs/LESSONS8.md lesson 70). Shaped like
-- its World Map side panel (UI/ServicesPanel.lua in 1.51.5): a named panel, nameless frames down to a list, pooled
-- rows made when a list is drawn, each row's texts on game font families, a row's detail "name · title" (its
-- UI/Nearby.lua Detail). The name comes from the Questie database, Ukrainian once UADD_Questie wrote it there.
-- Also one frame of another addon with the same kind of line: not this addon's, never touched.
local S = {}
SpfDotsStandIn = S
local DOT = "%s \194\183 %s"

local panel = CreateFrame("Frame", "ShortestPathForeverServicesPanel", UIParent)
panel:SetPoint("CENTER")
panel:SetSize(320, 400)
local body = CreateFrame("Frame", nil, panel)
local viewport = CreateFrame("Frame", nil, body)
local scroll = CreateFrame("ScrollFrame", nil, viewport)
local scrollContent = CreateFrame("Frame", nil, scroll)
scroll:SetScrollChild(scrollContent)
local content = CreateFrame("Frame", nil, scrollContent)
local list = CreateFrame("Frame", nil, content)
for _, f in ipairs({ body, viewport, scroll, scrollContent, content, list }) do f:SetAllPoints(f:GetParent()) end
S.panel, S.rows = panel, {}

local function Row()
    local row = CreateFrame("Button", nil, list)
    row:SetSize(300, 30)
    row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.Label:SetPoint("TOPLEFT")
    row.Detail = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.Detail:SetPoint("BOTTOMLEFT")
    S.rows[#S.rows + 1] = row
    return row
end

-- Paints rows from entries { label, name, title } (title nil: the name alone), making rows as needed.
function S.Fill(entries)
    for i, e in ipairs(entries) do
        local row = S.rows[i] or Row()
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -30 * (i - 1))
        row.Label:SetText(e[1])
        row.Detail:SetText(e[3] and DOT:format(e[2], e[3]) or e[2])
        row:Show()
    end
    for i = #entries + 1, #S.rows do S.rows[i]:Hide() end
end

-- As its code fills a row with SetFormattedText.
function S.Formatted(i, name, title) S.rows[i].Detail:SetFormattedText(DOT, name, title) end

-- Its town-services map pin's tooltip (UI/TownServices.lua ServicePin:OnMouseEnter, AddTooltip, EntryLine): a title,
-- then "name · title" on a line of the game's tooltip. The pin is nameless, under no named frame of the addon.
local pin = CreateFrame("Frame", nil, UIParent)
function S.PinTip(head, name, title)
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip_SetTitle(GameTooltip, head)
    GameTooltip_AddColoredLine(GameTooltip, title and DOT:format(name, title) or name, HIGHLIGHT_FONT_COLOR)
    GameTooltip:Show()
end

-- One row drawn while the addon loads, before UADD does.
S.Fill({ { "Vendor", "\208\144\209\129\208\190\209\128\208\176\208\189", "General Goods Vendor" } })

-- Another addon's frame: the same kind of line, not this addon's.
local other = CreateFrame("Frame", "SpfDotsOtherAddonFrame", UIParent)
other:SetPoint("TOP")
other:SetSize(200, 20)
S.other = other:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
S.other:SetPoint("LEFT")
