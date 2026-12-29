-- Not EllesmereUI: its options' General page language row, for tools/harness/flow_eui_lang.py. None of the addon's
-- code or words: only the shape UADD_EllesmereUI/Language.lua relies on, as the pinned General options build it.
--   * EllesmereUI.Widgets:DualRow(parent, y, left, right): a row frame, a half frame per config, a dropdown in the
--     half whose config has type "dropdown" (a button with a label; its menu made on the first click, as it is).
--   * The language config (S.BuildPage): values (text, font; _noLoc), order, disabledValues, getValue, setValue. The
--     setter writes EllesmereUIDB.displayLocale as given ("auto" becomes nil: any other value as it is, as the real
--     one does) and asks for a reload (S.popups). S.writes lists each written value.
--   * A page built again (EllesmereUI:RefreshPage, InvalidatePageCache) builds the row again: S.builds.
--   S.latin: the builder sets its own Latin font on the button's label (it ignores the value's font).
local E = EllesmereUI
local S = { writes = {}, popups = 0, builds = 0, pages = 0 }
EllesmereUILangStandIn = S
E.Widgets = E.Widgets or {}
local W = E.Widgets
local PATH = "Fonts\\FRIZQT__.TTF"
local CODES = { "auto", "enUS", "deDE", "frFR", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }
S.CODES = CODES
local TEXT = { auto = "Auto (Client)", enUS = "English", deDE = "Deutsch", frFR = "Francais", esES = "Espanol",
    esMX = "Espanol LatAm", itIT = "Italiano", ptBR = "Portugues", ruRU = "Russkij", koKR = "Korean",
    zhCN = "Chinese", zhTW = "Chinese T" }

local function Paint(d)
    local cfg = d.cfg
    local v = cfg.values[cfg.getValue()]
    d.label:SetFont(S.latin and PATH or (v and v.font) or PATH, 12, "")
    d.label:SetText(v and v.text or "")
end

local function Menu(d)
    local cfg = d.cfg
    local m = CreateFrame("Frame", nil, d.half)
    m:SetSize(160, 20 * #cfg.order)
    d.menu, d.items = m, {}
    for i, key in ipairs(cfg.order) do
        local it = CreateFrame("Button", nil, m)
        it:SetSize(160, 20)
        it:SetPoint("TOPLEFT", m, "TOPLEFT", 0, -20 * (i - 1))
        local fs = it:CreateFontString(nil, "OVERLAY")
        local v = cfg.values[key]
        fs:SetFont(S.latin and PATH or v.font or PATH, 12, "")
        fs:SetText(v.text)
        local tick = it:CreateTexture(nil, "OVERLAY")
        tick:SetSize(8, 8)
        it.key, it.label, it.tick = key, fs, tick
        it:SetScript("OnClick", function()
            if cfg.disabledValues and cfg.disabledValues(key) then return end
            cfg.setValue(key)
            Paint(d)
            m:Hide()
        end)
        d.items[#d.items + 1] = it
    end
end

local function Dropdown(row, cfg, x)
    local half = CreateFrame("Frame", nil, row)
    half:SetSize(200, 30)
    half:SetPoint("TOPLEFT", row, "TOPLEFT", x, 0)
    local btn = CreateFrame("Button", nil, half)
    btn:SetSize(160, 24)
    btn:SetPoint("TOPLEFT", half, "TOPLEFT", 0, -3)
    local d = { half = half, btn = btn, cfg = cfg, label = half:CreateFontString(nil, "OVERLAY") }
    Paint(d)
    btn:SetScript("OnClick", function()
        if not d.menu then Menu(d) end                    -- made on the first click
        for _, it in ipairs(d.items) do it.tick:SetShown(cfg.getValue() == it.key) end
        d.menu:SetShown(not d.menu:IsShown())
    end)
    return d
end

function W:DualRow(parent, y, left, right)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(420, 30)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    row.dropdowns, row.cfgs = {}, { left, right }
    for i, cfg in ipairs({ left, right }) do
        if type(cfg) == "table" and cfg.type == "dropdown" then
            row.dropdowns[#row.dropdowns + 1] = Dropdown(row, cfg, (i - 1) * 210)
        else
            local half = CreateFrame("Frame", nil, row)
            half:SetSize(200, 30)
            half:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * 210, 0)
        end
    end
    S.last = row
    return row, 30
end

-- The language config as the General page makes it (each time it builds the page).
local function LangCfg(shape)
    local values = { _noLoc = true }
    for _, c in ipairs(CODES) do values[c] = { text = TEXT[c], font = PATH } end
    local order = {}
    for i, c in ipairs(CODES) do order[i] = c end
    if shape == "ukUA" then                               -- a Ukrainian of its own, after its Russian (10.2.7)
        values.ukUA = { text = "Українська", font = "Fonts\\FRIZQT___CYR.TTF" }
        table.insert(order, 10, "ukUA")
    end
    local cfg = { type = "dropdown", text = "Options Language", values = values, order = order,
        disabledValues = function() return false end,
        getValue = function() return (EllesmereUIDB and EllesmereUIDB.displayLocale) or "auto" end,
        setValue = function(v)
            if v == "auto" then v = nil end
            S.writes[#S.writes + 1] = tostring(v)
            if EllesmereUIDB then EllesmereUIDB.displayLocale = v end
            S.popups = S.popups + 1
        end }
    if shape == "noType" then cfg.type = "slider" end
    return cfg
end

function S.BuildPage()
    if S.page then S.page:Hide() end
    local page = CreateFrame("Frame", nil, UIParent)
    page:SetSize(440, 200)
    page:SetPoint("LEFT")
    S.page = page
    S.builds = S.builds + 1
    local ok, err = pcall(W.DualRow, W, page, -10, { type = "slider", text = "Scale" }, LangCfg(S.shape))
    if not ok then S.pageError = tostring(err) end
    S.row = S.last
    page:Show()
end

-- The panel's own page refresh, as Module.lua's Pages() calls it.
function E:InvalidatePageCache() end
-- S.closed: the panel is closed, a refresh builds nothing (the row is built on its next open).
function E:RefreshPage() S.pages = S.pages + 1 if S.page and not S.closed then S.BuildPage() end end

function S.Dd() return S.row and S.row.dropdowns[1] end
function S.Open()
    local d = S.Dd()
    if not (d.menu and d.menu:IsShown()) then d.btn:GetScript("OnClick")(d.btn) end
    return d
end
function S.Close()
    local d = S.Dd()
    if d.menu and d.menu:IsShown() then d.btn:GetScript("OnClick")(d.btn) end
end
function S.Item(key)
    for _, it in ipairs(S.Open().items) do if it.key == key then return it end end
end
-- A pick as the player does it: the button, then the row's click.
function S.Pick(key)
    local it = S.Item(key)
    if not it then S.Close() return false end
    it:GetScript("OnClick")(it)
    return true
end
