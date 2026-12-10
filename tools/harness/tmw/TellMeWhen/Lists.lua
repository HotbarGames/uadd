-- Harness stand-in, not TellMeWhen (split from Stand.lua): its dropdown lists and its TMW:TT tips, made-up texts.
local S, TMW = TellMeWhenStandIn, TMW
local IE = TellMeWhen_IconEditor

-- ── TMWUIDropDownMenu: its own list, rows reused, each row's font set again at each open (real: file kept, size set) ──

local ROW = "GameFontHighlightSmallLeft"
if not rawget(_G, ROW) then CreateFont(ROW):SetFont("Fonts\\FRIZQT__.TTF", 10, "") end
S.rows = {}
local LISTS = CreateFrame("Frame", "TMWDropDowns", UIParent)     -- the real lists' parent
-- A row's OnEnter, as its XML: the tip from the fields AddButton copied from info.
local function RowEnter(self)
    if not self.tooltipTitle then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.tooltipTitle, 1, 1, 1)
    GameTooltip:AddLine(self.tooltipText)
    GameTooltip:Show()
end
-- list: texts, or infos { text, arg1, arg2, tooltipTitle, tooltipText } as TMW.DD:AddButton keeps them on the row.
function S.OpenMenu(list, owner)                   -- owner: the dropdown it opens from (TMW.DD.OPEN_MENU)
    TMW.DD = TMW.DD or {}
    TMW.DD.OPEN_MENU = owner
    for i, entry in ipairs(list) do
        local b = S.rows[i]
        if not b then
            b = CreateFrame("Button", "TMWUIDropDownList1Button" .. i, LISTS, "UIPanelButtonTemplate")   -- the label comes with the template
            b.text = b:GetFontString()
            b:SetScript("OnEnter", RowEnter)
            S.rows[i] = b
        end
        local info = type(entry) == "table" and entry or { text = entry }
        b.arg1, b.arg2, b.tooltipTitle, b.tooltipText = info.arg1, info.arg2, info.tooltipTitle, info.tooltipText
        local path, size = _G[ROW]:GetFont()
        b.text:SetFont(path, size, "")
        b.text:SetText(info.text)
        b:Show()
    end
    for i = #list + 1, #S.rows do S.rows[i]:Hide() end
end
function S.Close() for _, b in ipairs(S.rows) do b:Hide() end end

-- ── TMW:TT (Utils.lua): a tip filled at each hover from the frame's __title / __text; TMW:TT_Update leaves and enters
-- again while the mouse is on it. The icon type dropdown's title is a function of the shown type's name. ──────────

function TMW.get(value, ...) if type(value) == "function" then return value(...) end return value end
local function TTOnEnter(self)
    if not (self.__title or self.__text) then return end
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:AddLine(TMW.get(self.__title, self), 1, 1, 1)
    local text = TMW.get(self.__text, self)
    if text then GameTooltip:AddLine(text) end
    GameTooltip:Show()
end
local function TTOnLeave() GameTooltip:Hide() end
function TMW:TT_Update(f)
    if f:IsMouseMotionFocus() and f:IsMouseOver() and f:IsVisible() then
        f:GetScript("OnLeave")(f)
        f:GetScript("OnEnter")(f)
    end
end
function S.TypeDropdown()
    if S.typeDD then return S.typeDD end
    local f = CreateFrame("Frame", nil, IE)
    f:SetSize(150, 20)
    f:SetPoint("TOPLEFT")
    f.__title = function() return TMW.Types.cooldown.name end
    f.__ttHooked = 1
    f:HookScript("OnEnter", TTOnEnter)
    f:HookScript("OnLeave", TTOnLeave)
    f:Show()
    S.typeDD = f
    return f
end
