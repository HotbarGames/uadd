-- The game's parts the real RareScanner needs, for flow_rarescanner_settings.py (after menu_compositor.lua and
-- bbf/real_menu.lua, before the game starts). None of RareScanner's own code or words is here: its files run as they
-- are, its XML elements come in as tables (H.rsx.Def, from the flow) and are made here, as the client makes them.
local H = HARNESS
local X = { defs = {}, menus = {}, reads = {} }
H.rsx = X

-- ── The game's own functions and mixins its files take at load ───────────────────────────────

for _, k in ipairs({ "StaticPopup_OnHide", "StaticPopup_SetUpPosition", "StaticPopup_EscapePressed" }) do
    _G[k] = rawget(_G, k) or function() end
end
for _, k in ipairs({ "ClearTextureSlice", "RemoveMaskTexture", "ClearNormalTexture", "ClearPushedTexture",
    "ClearHighlightTexture", "ClearModel", "SetClipsChildren",
    "SetPosition", "SetDisplayInfo", "GetBackdrop", "SetMaxBytes", "SetPlaying", "SetVertexOffset" }) do
    H.Widget[k] = rawget(H.Widget, k) or function() end
end
local getText = H.Widget.GetText                  -- an empty edit box says "", never nil
function H.Widget:GetText()
    local t = getText(self)
    if t == nil and rawget(self, "__type") == "EditBox" then return "" end
    return t
end
WorldMapFrame.OnFrameSizeChanged = WorldMapFrame.OnFrameSizeChanged or function() end
C_VignetteInfo = C_VignetteInfo or { GetVignettes = function() return {} end, GetVignetteInfo = function() end }
QuestDifficultyColors = QuestDifficultyColors or { impossible = { r = 1, g = 0, b = 0 }, trivial = { r = 0, g = 0, b = 0 } }
C_Item.GetItemClassInfo = C_Item.GetItemClassInfo or function(id) return "Class " .. id end
C_Item.GetItemSubClassInfo = C_Item.GetItemSubClassInfo or function(id, sub) return "Kind " .. id .. " " .. sub end
C_TaskQuest = C_TaskQuest or {}
C_TaskQuest.GetQuestsOnMap = C_TaskQuest.GetQuestsOnMap or function() return {} end
C_TaskQuest.GetQuestInfoByQuestID = C_TaskQuest.GetQuestInfoByQuestID or function() end
C_TaskQuest.IsActive = C_TaskQuest.IsActive or function() return false end
GetAreaPOIsForPlayerByMapIDCached = GetAreaPOIsForPlayerByMapIDCached or function() return {} end
ColorMixin, WowStyle2IconButtonMixin, TextureLoadingGroupMixin = ColorMixin or {}, WowStyle2IconButtonMixin or {}, {}
MapCanvasDataProviderMixin, MapCanvasPinMixin = MapCanvasDataProviderMixin or {}, MapCanvasPinMixin or {}
for _, s in ipairs({ "ENUS", "DEDE", "FRFR", "KOKR", "RURU", "ITIT", "PTBR", "ZHCN", "ZHTW", "ESES", "ESMX" }) do
    _G["LFG_LIST_LANGUAGE_" .. s] = s
end
STANDARD_TEXT_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
UISpecialFrames = UISpecialFrames or {}
function strcmputf8i(a, b) a, b = a:lower(), b:lower() return a < b and -1 or a > b and 1 or 0 end
function HideUIPanel(f) if f and f.Hide then f:Hide() end end
BaseScrollBoxEvents = BaseScrollBoxEvents or { OnScroll = "OnScroll" }
ScrollUtil = ScrollUtil or {}
ScrollUtil.InitScrollFrameWithScrollBar = ScrollUtil.InitScrollFrameWithScrollBar or function() end

C_Texture.GetAtlasInfo = function()
    return { width = 32, height = 32, file = "atlas", leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0,
        bottomTexCoord = 1 }
end
C_TooltipInfo = C_TooltipInfo or {}
C_TooltipInfo.GetHyperlink = C_TooltipInfo.GetHyperlink or function() end
InCinematic = InCinematic or function() return false end
IsInCinematicScene = IsInCinematicScene or function() return false end
GetMacroInfo, GetNumMacros = GetMacroInfo or function() end, GetNumMacros or function() return 0, 0 end
CreateMacro, EditMacro = CreateMacro or function() end, EditMacro or function() end
GetFileIDFromPath = GetFileIDFromPath or function() return 1 end
GetCreatureDifficultyColor = GetCreatureDifficultyColor or function() return { r = 1, g = 1, b = 0 } end
C_Calendar = C_Calendar or {}
C_Calendar.SetAbsMonth = C_Calendar.SetAbsMonth or function() end
C_Calendar.OpenCalendar = C_Calendar.OpenCalendar or function() end
C_Map.GetMapArtLayers = C_Map.GetMapArtLayers or function() end
C_Map.GetMapArtLayerTextures = C_Map.GetMapArtLayerTextures or function() end
ContinuableContainer = ContinuableContainer or { Create = function()
    return { AddContinuable = function() end, ContinueOnLoad = function(_, f) f() end }
end }
Item = Item or {}
Item.CreateFromItemID = Item.CreateFromItemID or function() return {} end
GetMacroIndexByName = GetMacroIndexByName or function() return 0 end

-- ── Templates of the game's that its window uses ─────────────────────────────────────────────

local GAME = {}
local function Nothing() end
function GAME.WowStyle1DropdownTemplate(w)
    if not rawget(w, "Text") then w.Text = w:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall") end
    w.Text:ClearAllPoints() w.Text:SetPoint("LEFT", w, "LEFT", 4, 0)
    H.bbfDropdown(w)
    X.menus[#X.menus + 1] = w
end
function GAME.UICheckButtonTemplate(w)
    w.Text = rawget(w, "Text") or w:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    w.Text:SetPoint("LEFT", w, "RIGHT", 2, 0)
end
function GAME.InputScrollFrameTemplate(w)
    w.EditBox = CreateFrame("EditBox", nil, w) w.EditBox:SetAllPoints(w)
    w.CharCount = w:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    w:SetScrollChild(w.EditBox)
end
function GAME.MinimalScrollBar(w)
    for _, k in ipairs({ "SetHideIfUnscrollable", "SetVisibleExtentPercentage", "SetPanExtentPercentage",
        "SetScrollPercentage", "RegisterCallback", "ScrollStepInDirection" }) do w[k] = w[k] or Nothing end
end
function GAME.DefaultPanelFlatTemplate(w)
    w.TitleContainer = CreateFrame("Frame", nil, w) w.TitleContainer:SetAllPoints(w)
    local t = w.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOP") w.TitleContainer.TitleText = t
    w.SetTitle = function(_, s) t:SetText(s) end
    w.GetTitleText = function() return t end
end
function GAME.RSSearchBoxTemplate(w) H.applyTemplate(w, "SearchBoxTemplate") end
function GAME.GameTooltipTemplate(w)
    local name, n = w:GetName(), 0
    for i = 1, 8 do
        for _, side in ipairs({ "TextLeft", "TextRight" }) do
            local fs = w:CreateFontString(name .. side .. i, nil, i == 1 and "GameTooltipHeaderText" or "GameTooltipText")
            fs:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -i) _G[name .. side .. i] = fs
        end
    end
    local function Line(_, t) n = n + 1 if n <= 8 then _G[name .. "TextLeft" .. n]:SetText(t) end end
    local function Clear() n = 0 for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) end end
    w.SetOwner, w.ClearLines, w.AddLine, w.NumLines = Clear, Clear, Line, function() return n end
    w.SetText = function(self, t) Clear() Line(self, t) end
    w.AddDoubleLine = Line
end

-- ── An XML element made as the client makes it: Def keeps a table, Fill puts its parts on a region ───────────────

local function Later(t) return type(t) == "table" and t.n or 0 end
local Fill
local function Part(parent, d, layer)
    local w
    if d.tag == "Texture" then w = parent:CreateTexture(nil, layer)
    elseif d.tag == "FontString" then w = parent:CreateFontString(nil, layer, d.inherits)
    else w = CreateFrame(d.tag, nil, parent, d.inherits) end
    if d.key then parent[d.key] = w end
    Fill(w, d, parent)
    if d.child and parent.SetScrollChild then parent:SetScrollChild(w) end
end
Fill = function(w, d, parent)
    for m in (d.mixin or ""):gmatch("[^,%s]+") do for k, v in pairs(_G[m]) do w[k] = v end end
    if d.w then w:SetWidth(d.w) end
    if d.h then w:SetHeight(d.h) end
    if d.point then w:SetPoint(d.point, parent or UIParent, d.rel or d.point, d.x or 0, d.y or 0)
    elseif parent then w:SetAllPoints(parent) end
    for i = 1, Later(d.parts) do Part(w, d.parts[i], d.parts[i].layer) end
    for i = 1, Later(d.scripts) do
        local s = d.scripts[i]
        if s.name ~= "OnLoad" then w:SetScript(s.name, function(self, ...) return self[s.method](self, ...) end) end
    end
    if d.hidden then w:Hide() end
    for i = 1, Later(d.scripts) do if d.scripts[i].name == "OnLoad" then w[d.scripts[i].method](w) end end
end
function X.Def(name, d) X.defs[name] = d end
function X.Make(name) H.call("xml " .. name, Fill, _G[name], X.defs[name], nil) end

local apply = H.applyTemplate
function H.applyTemplate(w, template)
    apply(w, template)
    if type(template) ~= "string" then return end
    for part in template:gmatch("[^,%s]+") do
        if GAME[part] then GAME[part](w) end
        if X.defs[part] then
            if X.defs[part].inherits then H.applyTemplate(w, X.defs[part].inherits) end
            Fill(w, X.defs[part], nil)
        end
    end
end

-- ── Which of its locale keys are read while its files load (never again): X.Record(true) .. X.Record(false) ──────

function X.Record(on)
    local L = LibStub("AceLocale-3.0").apps.RareScanner
    if on then
        X.L, X.meta = {}, getmetatable(L)
        for k, v in pairs(L) do X.L[k] = v end
        wipe(L)
        setmetatable(L, { __index = function(_, k)
            local v = X.L[k]
            if v ~= nil then X.reads[k] = X.reads[k] or debug.traceback("", 2):match("([%w_]+%.lua:%d+)") or "?" end
            return v == nil and k or v
        end })
    else
        setmetatable(L, X.meta)
        for k, v in pairs(X.L) do rawset(L, k, v) end
    end
end
