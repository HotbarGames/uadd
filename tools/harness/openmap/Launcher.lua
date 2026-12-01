-- OpenMap's launcher, as the pin's Map/Launcher.lua builds its tooltip (OpenMap is MIT): the minimap button
-- (OpenMapMinimapButton on the minimap's edge, off by default), the addon compartment's OnEnter global, and a
-- LibDataBroker display (LibDBIcon: its own button owns GameTooltip, OnTooltipShow fills it, then it shows).
-- Each fills GameTooltip with Tip(owner): a title in OpenMap's accent colour and 2-3 key lines from L through
-- ns.GoldKeys. None of the owners is one of OpenMap's map windows.
local S, L = OpenMapStandIn, OpenMap.L
OpenMap.ACCENT = OpenMap.ACCENT or "e6b85c"

local function Gold(line) return OpenMap.GoldKeys and OpenMap.GoldKeys(line) or line end
local button

-- The harness GameTooltip only counts AddLine: the line's text is set here, as the client draws it.
local function Add(tooltip, text)
    tooltip:AddLine(text)
    local fs = _G[tooltip:GetName() .. "TextLeft" .. tooltip:NumLines()]
    fs:SetText(text)
    fs:Show()
end

local function Tip(owner)
    local brokerTooltip = owner == GameTooltip   -- (the pin: owner.AddLine; here every widget has AddLine)
    local tooltip = brokerTooltip and owner or GameTooltip
    if not brokerTooltip then tooltip:SetOwner(owner, "ANCHOR_LEFT") end
    Add(tooltip, "|cff" .. OpenMap.ACCENT .. "Open|rMap")
    Add(tooltip, Gold(L["Click: the map and its menu"]))
    Add(tooltip, Gold(L["Right-click: the options window"]))
    if owner == button then Add(tooltip, Gold(L["Drag: move it round the minimap"])) end
    if not brokerTooltip then tooltip:Show() end
end

_G.OpenMap_OnAddonCompartmentEnter = function(_, owner) Tip(owner) end

-- how: "button", "compartment" or "broker". The tooltip shown, as the player hovers that way in.
function S.LauncherTip(how)
    GameTooltip:Hide()
    for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) _G["GameTooltipTextLeft" .. i]:Hide() end
    if how == "button" then
        if not button then
            button = CreateFrame("Button", "OpenMapMinimapButton", Minimap)
            button:SetScript("OnEnter", Tip)
        end
        button:Show()
        button:GetScript("OnEnter")(button)
    elseif how == "compartment" then
        S.compartment = S.compartment or CreateFrame("Button", nil, UIParent)
        _G.OpenMap_OnAddonCompartmentEnter(nil, S.compartment)
    else
        S.broker = S.broker or CreateFrame("Button", "LibDBIcon10_OpenMap", Minimap)
        GameTooltip:SetOwner(S.broker, "ANCHOR_BOTTOMLEFT")
        Tip(GameTooltip)
        GameTooltip:Show()
    end
end
