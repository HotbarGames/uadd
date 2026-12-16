-- Harness stand-in for Plater, part 3: its language list, for flow_pl_lang.py. None of the framework's code or words:
-- only the shape UADD_Plater/Language.lua relies on, as the pinned DetailsFramework languages.lua / dropdown.lua do it.
--   DetailsFramework.Language   SetCurrentLanguage (errors on a language not registered; then its callback),
--                               GetLanguageIdForAddonId, GetFontForLanguageID, CreateLanguageSelector.
--   the selector                a dropdown object (its frame has .MyObject): FixedValue = the addon id, languageLabel,
--                               label (a font string), func (the rows, asked at each open and each Select), and the
--                               methods Select / Selected on its metatable (rawget finds none). Selected sets the label
--                               text, then the font: the language's font when the language changed since the label's
--                               last one (it beats the row's own font), else the row's font. Each row's click:
--                               Selected, close, then the row's onclick(object, fixedValue, value).
--   Plater's own callback       PlaterLanguage.language = the code (S.langWrites lists each write).
--   S.OpenLang()                the options window and, in it, the selector (made with the window, as Plater does).
local S = PlaterStandIn
local FRIZ = S.FRIZ
local DF = S.DF
local L = {}
DF.Language = L

S.langWrites = {}
local registered = { enUS = "English", deDE = "Deutsch", esES = "Espanol" }
local order = { "enUS", "deDE", "esES" }
local current, callback = "enUS", nil
local ADDON = "Plater"

local function Err(e) if type(geterrorhandler) == "function" then return geterrorhandler()(e) end HARNESS.report("Plater language stand-in", tostring(e)) end

function L.GetLanguageIdForAddonId() return current end
function L.GetFontForLanguageID() return FRIZ end
function L.SetCurrentLanguage(addonId, id)
    if addonId ~= ADDON then error("addon id not registered") end
    if not registered[id] then error("language id not registered: " .. tostring(id)) end
    current = id
    if callback then xpcall(callback, Err, id, addonId) end
    S.langObj = S.langObj             -- (its registered objects would be redrawn here)
    return true
end

-- The dropdown object's methods (on its metatable, as the framework's).
local Meta = {}
Meta.__index = Meta
function Meta:Selected(opt)
    local label = self.label
    local lid = opt.languageId or L.GetLanguageIdForAddonId(ADDON)
    local override
    if lid ~= label.languageId then label.languageId = lid override = L.GetFontForLanguageID(lid) end
    label:SetText(opt.label)
    if override then label:SetFont(override, 10, "")
    elseif opt.font then label:SetFont(opt.font, 10, "")
    else label:SetFont(L.GetFontForLanguageID(current), 10, "") end
    self.last = opt
end
function Meta:Select(name)
    if not S.fromDF then S.selectsOurs = (S.selectsOurs or 0) + 1 end     -- (the flow counts Selects not from its own timer)
    local ok, rows = xpcall(self.func, Err, self)
    if type(rows) ~= "table" then error("rows are not a table") end
    for _, o in ipairs(rows) do
        if o.label == name or o.value == name then self:Selected(o) return true end
    end
    return false
end
function Meta:Open()
    local rows = self.func(self)
    local menu = self.menu
    if not menu then
        menu = CreateFrame("Frame", nil, self.dropdown)
        menu:SetSize(130, 100)
        self.menu = menu
        menu.rows = {}
    end
    for i, o in ipairs(rows) do
        local b = menu.rows[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetSize(120, 16)
            b.text = b:CreateFontString(nil, "OVERLAY")
            menu.rows[i] = b
        end
        b.table = o
        b.text:SetText(o.label)
        b.text:SetFont(o.font or FRIZ, 10, "")
        b:Show()
        b:SetScript("OnClick", function(btn)
            local t = btn.table
            self:Selected(t)
            menu:Hide()
            if t.onclick then xpcall(t.onclick, Err, self, self.FixedValue, t.value) end
        end)
    end
    for i = #rows + 1, #menu.rows do menu.rows[i]:Hide() end
    menu.count = #rows
    menu:Show()
end
function Meta:Close() if self.menu then self.menu:Hide() end end

function L.CreateLanguageSelector(addonId, parent, cb, selected)
    if addonId ~= ADDON then error("addon id not registered") end
    if type(parent) ~= "table" or not parent.CreateTexture then error("parent is not a frame") end
    callback = cb
    local onSelect = function(self, id, languageId)
        L.SetCurrentLanguage(id, languageId)
        C_Timer.After(0.5, function() S.fromDF = true pcall(self.Select, self, languageId) S.fromDF = false end)
    end
    local obj = setmetatable({}, Meta)
    obj.FixedValue = addonId
    obj.func = function()
        local out = {}
        for _, id in ipairs(order) do out[#out + 1] = { value = id, label = registered[id], onclick = onSelect, font = FRIZ } end
        return out
    end
    local f = CreateFrame("Button", nil, parent)
    f:SetSize(120, 20)
    f:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    f.MyObject = obj
    obj.dropdown = f
    obj.label = f:CreateFontString(nil, "OVERLAY")
    obj.label:SetFont(FRIZ, 10, "")
    obj.languageLabel = f:CreateFontString(nil, "OVERLAY")
    obj.languageLabel:SetText("Language:")
    f:SetScript("OnClick", function()
        if obj.menu and obj.menu:IsShown() then obj:Close() else obj:Open() end
    end)
    obj:Select(selected or current)
    S.langObj = obj
    return obj
end

-- Plater's load: its saved language read, a language it knows is the current one.
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, name)
    if name ~= ADDON then return end
    local saved = type(PlaterLanguage) == "table" and PlaterLanguage.language or nil
    current = registered[saved] and saved or "enUS"
end)

-- The window and its selector, once (Plater makes it with the window; its callback saves the language).
function S.OpenLang()
    local o = S.OpenOptions()
    if not S.langObj then
        L.CreateLanguageSelector(ADDON, o.frame, function(id)
            if type(PlaterLanguage) ~= "table" then PlaterLanguage = {} end    -- (made by its first write here)
            PlaterLanguage.language = id
            S.langWrites[#S.langWrites + 1] = id
        end, type(PlaterLanguage) == "table" and PlaterLanguage.language or nil)
    end
    return S.langObj
end
-- The player's click on the dropdown and on a row (by value; "ours" is the module's row).
function S.LangClick()
    local f = S.OpenLang().dropdown
    f:GetScript("OnClick")(f)
end
function S.LangRows()
    local o = S.OpenLang()
    return o.menu and o.menu.rows or {}
end
function S.LangPick(value)
    local o = S.OpenLang()
    if not (o.menu and o.menu:IsShown()) then S.LangClick() end
    for i = 1, o.menu.count do
        local b = o.menu.rows[i]
        if b.table.value == value then
            b:GetScript("OnClick")(b)
            return true
        end
    end
    o:Close()
    return false
end
