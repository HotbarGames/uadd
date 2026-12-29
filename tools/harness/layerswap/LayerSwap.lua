-- Not LayerSwap: a small stand-in for tools/harness/flow_lsw.py, shaped like it where UADD touches it:
-- its nameless panel (no name since 1.14.92) with a heading, a layer line and a button whose label it sets every second (font
-- object first, then the text, then a smaller font object when the label is too wide), two menus made
-- only when first opened (the layer menu with an age column, the settings menu with a tooltip on its
-- row), its chat lines through print with its name in front, and its minimap button's LibDBIcon
-- tooltip (at the end). Its texts are a few of its real
-- labels, kept in one table (EN) so the checks read them from here (UADD_LayerSwap/data/words.lua
-- has their hashes).
local S = {}
LayerSwapStandIn = S

local PREFIX = "|cff7fd4ffLayerSwap|r: "
local EN = {
    heading = "YOUR LAYER", swap = "Swap layer", leave = "Leave group", layer = "Layer ",
    ago = " min ago", now = "just now", options = "Options...", shift = "Shift + click to switch",
    nobody = "nobody to remove.",
}
S.PREFIX, S.EN = PREFIX, EN
S.texts = {}     -- name -> FontString (or a button's)

-- Its say(): print with its name in front (print goes to DEFAULT_CHAT_FRAME:AddMessage).
function S.say(msg) print(PREFIX .. msg) end

-- Its setButtonText.
local function setFonts(button, o)
    button:SetNormalFontObject(o)
    button:SetHighlightFontObject(o)
    button:SetDisabledFontObject(o)
end
local function setButtonText(button, text)
    setFonts(button, "GameFontNormal")
    button:SetText(text)
    local fs = button:GetFontString()
    if (fs:GetStringWidth() or 0) > button:GetWidth() - 14 then setFonts(button, "GameFontNormalSmall") end
end

-- ── The panel (hidden at first, refreshed every second while shown) ─────────────────────────
local p = CreateFrame("Frame", nil, UIParent)
p.bg, p.edges = p:CreateTexture(nil, "BACKGROUND"), {}
p.closeButton = CreateFrame("Button", nil, p)
p.lineButton = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
p:SetSize(260, 200)
p:SetPoint("CENTER")
p.h1 = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
p.h1:SetText(EN.heading)
p.layer = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
p.swapButton = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
p.hostButton = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
p.swapButton:SetSize(114, 24)
S.texts.heading, S.texts.layer, S.texts.swap = p.h1, p.layer, p.swapButton:GetFontString()
S.swapButton = p.swapButton
p:Hide()

S.state = { letter = "B", grouped = false }
function S.Refresh()
    p.layer:SetText(EN.layer .. S.state.letter)
    setButtonText(p.swapButton, S.state.grouped and EN.leave or EN.swap)
end
C_Timer.NewTicker(1, function() if p:IsShown() then S.Refresh() end end)
function S.Panel(show)
    if show then p:Show() S.Refresh() else p:Hide() end
end

-- The panel made after login, on the first /ls (its real way); `ours` false: another addon's frame of that look.
function S.LatePanel(name, ours)
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(260, 200)
    f:SetPoint("CENTER")
    f.bg, f.edges = f:CreateTexture(nil, "BACKGROUND"), {}
    f.closeButton = CreateFrame("Button", nil, f)
    if ours then
        for _, key in ipairs({ "lineButton", "swapButton", "hostButton" }) do
            f[key] = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        end
    end
    S.texts[name] = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    S.texts[name]:SetText(EN.heading)
    f:Show()
end

-- ── The layer menu: made when first opened, a row with a layer and an age ───────────────────
local menu
function S.Menu(show, minutes)
    if not menu then
        menu = CreateFrame("Frame", "LayerSwapMenu", UIParent)
        menu:SetSize(200, 40)
        local b = CreateFrame("Button", nil, menu)
        b:SetSize(190, 18)
        b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.age = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        S.texts.menuName, S.texts.menuAge = b.name, b.age
        menu:Hide()
    end
    if not show then return menu:Hide() end
    S.texts.menuName:SetText(EN.layer .. "C")
    S.texts.menuAge:SetText(minutes and minutes > 0 and (minutes .. EN.ago) or EN.now)
    menu:Show()
end

-- ── The settings menu: made when first opened, a row with a tooltip ─────────────────────────
local settings, row
function S.Settings(show)
    if not settings then
        settings = CreateFrame("Frame", "LayerSwapSettingsMenu", UIParent)
        settings:SetSize(200, 40)
        settings:Hide()
    end
    if not show then return settings:Hide() end
    settings:Show()
    if not row then
        row = CreateFrame("Button", nil, settings)
        row:SetSize(190, 18)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetText(EN.options)
        S.texts.options = row.label
        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(EN.shift, 1, 1, 1)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
end
function S.Hover() row:GetScript("OnEnter")(row) end
function S.Leave() row:GetScript("OnLeave")(row) end

-- ── Its minimap button: a LibDataBroker data object that LibDBIcon shows ────────────────────
-- The parts UADD meets: LibStub, LibDataBroker-1.1 (a data object reads and writes through a store, as the
-- real one's proxy does) and LibDBIcon's own tooltip (LibDBIconTooltip, lent to every addon's button):
-- on enter the button sets its owner (which clears it), calls the object's OnTooltipShow on it and shows
-- it; on leave it hides it. The object is made late (S.Minimap), as LayerSwap makes it at its login
-- setup. Its three lines come from S.MINI (the flow reads them from the installed LayerSwap; none here):
-- its name, the layer's title with the host mark glued on while hosting, and the click hint.
if not rawget(_G, "LibStub") then
    local libs = {}
    LibStub = setmetatable({ NewLibrary = function(_, n) libs[n] = libs[n] or {} return libs[n] end }, {
        __call = function(_, n, silent)
            if libs[n] == nil and not silent then error("no library " .. tostring(n), 2) end
            return libs[n]
        end })
end
local LDB = LibStub("LibDataBroker-1.1", true) or LibStub:NewLibrary("LibDataBroker-1.1")
local store, byName = setmetatable({}, { __mode = "k" }), {}
local proxy = {
    __index = function(o, k) return store[o][k] end,
    __newindex = function(o, k, v) store[o][k] = v end,
}
LDB.NewDataObject = LDB.NewDataObject or function(_, name, data)
    local o = setmetatable({}, proxy)
    store[o] = {}
    for k, v in pairs(data) do store[o][k] = v end
    byName[name] = o
    return o
end
LDB.GetDataObjectByName = LDB.GetDataObjectByName or function(_, name) return byName[name] end

local mtip = CreateFrame("GameTooltip", "LibDBIconTooltip", UIParent)
for i = 1, 8 do
    mtip:CreateFontString("LibDBIconTooltipTextLeft" .. i):SetFontObject(i == 1 and GameTooltipHeaderText or GameTooltipText)
    mtip:CreateFontString("LibDBIconTooltipTextRight" .. i):SetFontObject(GameTooltipText)
end
local function mclear(self)
    for i = 1, 8 do _G["LibDBIconTooltipTextLeft" .. i]:SetText(nil) _G["LibDBIconTooltipTextRight" .. i]:SetText(nil) end
    self.__lines = 0
end
mtip.SetOwner = function(self, owner) self.__owner = owner mclear(self) end
mtip.GetOwner = function(self) return self.__owner end
mtip.ClearLines = mclear
mtip.NumLines = function(self) return self.__lines or 0 end
mtip.AddLine = function(self, t)
    self.__lines = (self.__lines or 0) + 1
    _G["LibDBIconTooltipTextLeft" .. self.__lines]:SetText(t)
end
mtip:Hide()

local mbutton, mobj
S.MINI = {}
function S.Minimap()
    if mobj then return mobj end
    mobj = LDB:NewDataObject("LayerSwap", {
        type = "launcher",
        OnTooltipShow = function(tt)
            local m = S.MINI
            tt:AddLine("LayerSwap")
            tt:AddLine(m.title .. (S.state.hosting and m.host or ""))
            tt:AddLine(m.hint)
        end,
    })
    S.miniOwn = mobj.OnTooltipShow
    mbutton = CreateFrame("Button", "LibDBIcon10_LayerSwap", UIParent)
    mbutton:SetScript("OnEnter", function(self)
        mtip:SetOwner(self, "ANCHOR_NONE")
        local f = mobj.OnTooltipShow
        if f then f(mtip) end
        mtip:Show()
    end)
    mbutton:SetScript("OnLeave", function() mtip:Hide() end)
    return mobj
end
function S.MiniHover() mbutton:GetScript("OnEnter")(mbutton) end
function S.MiniLeave() mbutton:GetScript("OnLeave")(mbutton) end
