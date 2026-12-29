-- The parts of the game the real BetterBlizzFrames asks for and the harness lacks (flow_bbf_real.py runs this before
-- the game starts; the menus and the tooltip: real_menu.lua). No text of the addon here.
--   * Tables of client calls the harness does not have answer any field with a function that does nothing.
--   * A frame made from a template has that template's parts (labels, textures, the panels' title and close button).
--   * The game's unit frames are real frames whose parts appear when they are asked for.
local H = HARNESS
local function Any(name)
    if type(rawget(_G, name)) ~= "table" then rawset(_G, name, {}) end
    local t = rawget(_G, name)
    if not getmetatable(t) then setmetatable(t, { __index = function() return function() end end }) end
end
for _, n in ipairs({ "C_CreatureInfo", "C_TooltipInfo", "C_UnitAuras", "C_CVar", "C_NamePlate", "C_ActionBar", "AuraUtil" }) do Any(n) end
for _, n in ipairs({ "AuraContainerSortMethod", "AuraContainerSortDirection", "TextureKitConstants" }) do
    if not rawget(_G, n) then rawset(_G, n, setmetatable({}, { __index = function() return 1 end })) end
end

-- ── Frames ───────────────────────────────────────────────────────────────────────────────────

local create = CreateFrame
local PANEL = { SettingsFrameTemplate = true, DefaultPanelFlatTemplate = true, PortraitFrameTemplate = true }
local patched = {}
local function Loose(w)                         -- a setter the harness lacks (SetX, EnableX ...) does nothing
    local mt = getmetatable(w)
    if type(mt) ~= "table" or patched[mt] then return end
    patched[mt] = true
    local old = mt.__index
    mt.__index = function(t, k)
        local v
        if type(old) == "function" then v = old(t, k) elseif old then v = old[k] end
        if v == nil and type(k) == "string" and (k:find("^Set%u") or k:find("^Enable%u") or k:find("^Clear%u")
            or k:find("^Register%u") or k:find("^Adjust%u")) then
            return function() end
        end
        return v
    end
end
local function Label(f, font) return f:CreateFontString(nil, "OVERLAY", font or "GameFontNormal") end
local function Plain(f) rawset(f, "AddLine", false) return f end     -- only a tooltip has AddLine (U.Walk asks it)
H.bbfPlain = Plain

local function Panel(f)
    f.ClosePanelButton = Plain(create("Button", nil, f))
    f.CloseButton = f.ClosePanelButton
    f.NineSlice = Plain(create("Frame", nil, f))
    f.NineSlice.Text = Label(f.NineSlice)
    f.TitleContainer = Plain(create("Frame", nil, f))
    f.TitleContainer.TitleText = Label(f.TitleContainer)
    f.Bg = f:CreateTexture()
    f.SetTitle = function(self, t) self.TitleContainer.TitleText:SetText(t) end
end
local function Stepper(f)                        -- MinimalSliderWithSteppersTemplate: a slider and its five labels
    f.Slider = Plain(create("Slider", nil, f))
    f.Back, f.Forward = Plain(create("Button", nil, f)), Plain(create("Button", nil, f))
    local names = { "LeftText", "RightText", "TopText", "MinText", "MaxText" }
    for _, k in ipairs(names) do f[k] = Label(f, "GameFontNormalSmall") end
    local calls = {}
    f.Init = function(self, value, _, _, _, formatters)
        self.formatters, self.value = formatters or {}, value
        self:Format()
    end
    f.Format = function(self)
        for i, fn in pairs(self.formatters) do self[names[i]]:SetText(fn(self.value)) end
    end
    f.SetValue = function(self, v)
        self.value = v
        self:Format()
        for fn in pairs(calls) do fn(nil, v) end
    end
    f.RegisterCallback = function(_, _, fn) calls[fn] = true end
    f.UnregisterCallback = function() for fn in pairs(calls) do calls[fn] = nil end end
end
CreateFrame = function(kind, name, parent, template, ...)
    local f = create(kind, name, parent, template, ...)
    local t = template or ""
    if kind ~= "GameTooltip" then Plain(f) end
    f.RegisterForClicks = function(self, ...)     -- which clicks it hears (flow_bbf_pages.lua: R.windows)
        for _, k in ipairs({ ... }) do if tostring(k):find("Right") or k == "AnyUp" then rawset(self, "bbfRightClick", true) end end
    end
    if kind == "EditBox" then
        local zero = function() return 0 end
        for _, k in ipairs({ "GetMaxBytes", "GetMaxLetters", "GetCursorPosition" }) do f[k] = f[k] or zero end
        f.SetCursorPosition, f.IsMultiLine = f.SetCursorPosition or function() end, f.IsMultiLine or function() return false end
    end
    Loose(f) Loose(f:CreateTexture()) Loose(Label(f))
    for _, k in ipairs({ "Left", "Right", "Middle", "Bg", "Background", "Border" }) do
        if template and rawget(f, k) == nil then f[k] = f:CreateTexture() end
    end
    if t:find("CheckButton") and not rawget(f, "Text") then
        f.Text = Label(f, "GameFontNormalSmall")
        f.Text:SetPoint("LEFT", f, "RIGHT", 0, 1)
        f.text = f.Text
    end
    if kind == "DropdownButton" or t:find("Dropdown") then
        f.Arrow = f.Arrow or f:CreateTexture()
        if rawget(f, "Background") then f.Background:SetAllPoints(f) end   -- the template places it: its texts hang on it
        f.Text = rawget(f, "Text") or Label(f, "GameFontHighlightSmall")
        if H.bbfDropdown then H.bbfDropdown(f) end
    end
    if kind == "Button" and template and not rawget(f, "Text") then
        f.Text = f:GetFontString() or Label(f)
        if f.SetFontString then f:SetFontString(f.Text) end
        f.Text:SetPoint("CENTER", f, "CENTER", 0, 0)
    end
    if t:find("SliderTemplate") then
        for _, k in ipairs({ "Low", "High", "Text" }) do
            if not rawget(f, k) then f[k] = Label(f, "GameFontHighlightSmall") end
        end
    end
    if t == "MinimalSliderWithSteppersTemplate" then Stepper(f) end
    if t:find("ScrollFrameTemplate") and not rawget(f, "ScrollBar") then f.ScrollBar = Plain(create("Slider", nil, f)) end
    if PANEL[t] then Panel(f) end
    return f
end

local hook = hooksecurefunc                      -- a function the harness lacks: an empty one is made to hook
hooksecurefunc = function(a, b, c)
    if type(a) == "string" and type(_G[a]) ~= "function" then _G[a] = function() end
    elseif type(a) == "table" and type(a[b]) ~= "function" then a[b] = function() end end
    if c then return hook(a, b, c) end
    return hook(a, b)
end

-- ── The game's own frames ────────────────────────────────────────────────────────────────────

local function Deep(f, depth)                    -- PlayerFrame.PlayerFrameContent.X ...: a part made when asked for
    local old = getmetatable(f).__index
    return setmetatable(f, { __index = function(t, k)
        local v
        if type(old) == "function" then v = old(t, k) elseif old then v = old[k] end
        if v ~= nil or type(k) ~= "string" or depth > 5 then return v end
        if k:find("^Set%u") or k:find("^Get%u") or k:find("^Enable%u") or k:find("^Clear%u") then return function() end end
        if k:find("^%u%l") and not k:find("^On%u") and not k:find("^Is%u") then
            local kid = Deep(Plain(create("StatusBar", nil, f)), depth + 1)
            rawset(t, k, kid)
            return kid
        end
    end })
end
for _, n in ipairs({ "PlayerFrame", "TargetFrame", "FocusFrame", "TargetFrameToT", "FocusFrameToT", "PetFrame",
    "PartyFrame", "PlayerLevelText", "PlayerName", "LossOfControlFrame", "AlternatePowerBar", "ExternalDefensivesFrame" }) do
    rawset(_G, n, Deep(rawget(_G, n) or create("Frame", n, UIParent), 0))
end
for _, f in ipairs({ TargetFrame, FocusFrame, PetFrame }) do
    if not rawget(f, "name") then rawset(f, "name", Label(f)) end
    if not rawget(f, "totFrame") then rawset(f, "totFrame", f == TargetFrame and TargetFrameToT or f == FocusFrame and FocusFrameToT or nil) end
end
for _, n in ipairs({ "healthbar", "manabar" }) do
    if not rawget(PetFrame, n) then rawset(PetFrame, n, Deep(Plain(create("StatusBar", nil, PetFrame)), 1)) end
end
if not rawget(_G, "PartyMemberBuffTooltip") then create("Frame", "PartyMemberBuffTooltip", UIParent) end
C_SpellBook = rawget(_G, "C_SpellBook") or {}
for _, n in ipairs({ "IsSpellInSpellBook", "FindSpellBookSlotForSpell", "GetSpellBookItemInfo" }) do
    C_SpellBook[n] = C_SpellBook[n] or function() end
end
PlayerFrame_GetManaBar = PlayerFrame_GetManaBar or function() return PlayerFrame.ManaBar end
PlayerFrame_GetHealthBarContainer = PlayerFrame_GetHealthBarContainer or function() return PlayerFrame.HealthBarsContainer end
if not EditModeManagerFrame then
    EditModeManagerFrame = create("Frame", "EditModeManagerFrame", UIParent)
    EditModeManagerFrame.LayoutDropdown = create("Frame", nil, EditModeManagerFrame)
end
EditModeManagerFrame.UseRaidStylePartyFrames = EditModeManagerFrame.UseRaidStylePartyFrames or function() return false end
if not SettingsPanel then SettingsPanel = CreateFrame("Frame", "SettingsPanel", UIParent) end
local panel = SettingsPanel
panel.SearchBox = panel.SearchBox or Plain(create("EditBox", nil, panel))
panel.SearchBox.GetFontObject = function() return GameFontNormal end
panel.SearchBox.Instructions = panel.SearchBox.Instructions or Label(panel.SearchBox, "GameFontDisable")
panel.SearchBox.Instructions:SetText("Search")
SettingsPanelSearchIcon = rawget(_G, "SettingsPanelSearchIcon") or panel.SearchBox:CreateTexture()
panel.CloseButton = panel.CloseButton or Plain(create("Button", nil, panel))
panel.CloseButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)

-- Its pages under the main one, linked as the game links them (SettingsCategoryMixin), and the page a player opened.
Settings.RegisterCanvasLayoutSubcategory = function(parent, frame, name)
    local c, layout = Settings.RegisterCanvasLayoutCategory(frame, name)
    c.parentCategory = parent
    c.GetParentCategory = function(s) return s.parentCategory end
    parent.subcategories = parent.subcategories or {}
    table.insert(parent.subcategories, c)
    parent.GetSubcategories = function(s) return s.subcategories end
    return c, layout
end

Settings.OpenToCategory = function(id)            -- as the client: the window opens on that page
    local cat = id ~= nil and Settings.GetCategory(id)
    if not cat then return false end
    SettingsPanel:Show()
    if SettingsPanel.SelectCategory then SettingsPanel:SelectCategory(cat) end
    if cat.frame then cat.frame:Show() end
    return true
end

-- ── Functions and values ─────────────────────────────────────────────────────────────────────

RAID_CLASS_COLORS = rawget(_G, "RAID_CLASS_COLORS") or {}
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID" }
for _, token in ipairs(CLASSES) do
    if not rawget(RAID_CLASS_COLORS, token) then
        RAID_CLASS_COLORS[token] = { r = 0.5, g = 0.6, b = 0.7, colorStr = "ff8099b2", GetRGB = function() return 0.5, 0.6, 0.7 end,
            WrapTextInColorCode = function(_, t) return "|cff8099b2" .. t .. "|r" end }
    end
end
GetClassInfo = GetClassInfo or function(id)
    local token = CLASSES[id]
    return token and token:sub(1, 1) .. token:sub(2):lower(), token, id
end
local RACES = { "Human", "Orc", "Dwarf", "Night Elf", "Undead", "Tauren", "Gnome", "Troll", "Goblin", "Blood Elf", "Draenei" }
C_CreatureInfo.GetRaceInfo = function(id) return RACES[id] and { raceID = id, raceName = RACES[id] } or nil end
C_Spell = rawget(_G, "C_Spell") or {}
C_Spell.GetSpellTexture = function() return 1 end
C_Texture = rawget(_G, "C_Texture") or {}
C_Texture.GetAtlasInfo = function() return { width = 16, height = 16, file = 1 } end
MenuTemplates = rawget(_G, "MenuTemplates") or {}
MenuTemplates.AttachBasicButton = MenuTemplates.AttachBasicButton or function(b, w, h)
    local f = CreateFrame("Button", nil, b)
    f:SetSize(w or 16, h or 16)
    return f
end
GetClassAtlas = GetClassAtlas or function(c) return "classicon-" .. tostring(c):lower() end
ColorPickerFrame = rawget(_G, "ColorPickerFrame") or CreateFrame("Frame", "ColorPickerFrame", UIParent)
ColorPickerFrame.SetupColorPickerAndShow = ColorPickerFrame.SetupColorPickerAndShow or function() end
rawset(ExternalDefensivesFrame, "auraFrames", {})

-- Sizes as drawn: the addon's own font files join the harness's letter widths (flow_bbf_real.py reads them), a text
-- knows its height in its width, and SetAllPoints is remembered (flow_bbf_width.lua works out where things stand).
function H.bbfFont(path, size, widths)
    local t = H.GlyphTable()
    if not t or t[path] then return end
    local f = { size = size, w = {}, boxes = {} }
    for cp, w in widths:gmatch("(%d+):([%d%.]+)") do f.w[tonumber(cp)] = tonumber(w) end
    t[path] = f
end
H.Widget.SetScale = function(self, s) rawset(self, "bbfScale", tonumber(s)) end
local point = H.Widget.GetPoint                  -- SetPoint("TOP", x, y): the client answers the parent and the same corner
H.Widget.GetPoint = function(self, i)
    local p, rel, rp, x, y = point(self, i)
    if type(rel) == "number" then return p, self:GetParent(), p, rel, rp end
    if p and type(rp) ~= "string" then return p, rel or self:GetParent(), p, rp or 0, x or 0 end
    return p, rel, rp, x or 0, y or 0
end
H.Widget.SetAllPoints = function(self, rel) rawset(self, "bbfAll", type(rel) == "table" and rel or self:GetParent()) end
H.Widget.GetStringHeight = function(self)
    local fs = self:GetObjectType() == "FontString" and self or self:GetFontString()
    local t = fs and fs:GetText()
    if type(t) ~= "string" or t == "" then return 0 end
    local _, size = fs:GetFont()
    local w, lines = type(rawget(fs, "__w")) == "number" and fs.__w > 0 and fs.__w or nil, 0
    local full, longest = fs:GetStringWidth(), 1
    for line in (t .. "\n"):gmatch("([^\n]*)\n") do if #line > longest then longest = #line end end
    for line in (t .. "\n"):gmatch("([^\n]*)\n") do
        lines = lines + (w and math.max(1, math.ceil(full * #line / longest / w)) or 1)
    end
    return lines * (size or 12) * 1.2
end

UnitClassification = UnitClassification or function() return "normal" end
GetShapeshiftFormID = GetShapeshiftFormID or function() end
GetNumClasses = GetNumClasses or function() return 0 end
GetMouseFoci = GetMouseFoci or function() return {} end
if Settings and not Settings.CreateSliderOptions then
    Settings.CreateSliderOptions = function() return { SetLabelFormatter = function() end } end
end
PowerBarColor = PowerBarColor or { MANA = { r = 0, g = 0, b = 1 } }
AnchorUtil = AnchorUtil or {}
AnchorUtil.CreateAnchor = AnchorUtil.CreateAnchor or function(...) return { ... } end
MinimalSliderWithSteppersMixin = MinimalSliderWithSteppersMixin
    or { Event = { OnValueChanged = "OnValueChanged" }, Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 } }
IsSpellKnownOrOverridesKnown = IsSpellKnownOrOverridesKnown or function() return false end
if NORMAL_FONT_COLOR and not NORMAL_FONT_COLOR.GetRGBA then
    NORMAL_FONT_COLOR.GetRGBA = function(s) return s.r or 1, s.g or 0.82, s.b or 0, 1 end
end
local gmt = getmetatable(_G) or {}               -- the game's message texts, as their own names
local gold = gmt.__index
gmt.__index = function(t, k)
    local v
    if type(gold) == "function" then v = gold(t, k) elseif gold then v = gold[k] end
    if v == nil and type(k) == "string" and (k:find("^ERR_%u") or k:find("^COMBATLOG_%u") or k:find("^CHAT_%u+_UNKNOWN")
        or k == "DURABILITYDAMAGE_DEATH") then return k end
    return v
end
setmetatable(_G, gmt)
BetterBlizzFramesDB = BetterBlizzFramesDB or { hasCheckedUi = true }
