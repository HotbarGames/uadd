-- Not ForeverXP Bar: a stand-in for its language menu only (flow_fxpb_lang.py runs this file alone). Shaped as its
-- code makes it, with no text or code of it: a language core (FXPB_LANG, the resolver, the setter, called at its
-- load from its saved language), and its options window made on the first open (S.Open), with a flag button
-- (.flag, .caret) and a menu of rows (.code, .hl, .sel, .flag, .name), a sibling of the button. A row's click
-- hides the menu, does nothing for the language in use, else saves it, paints, and asks for a /reload (a popup).
-- Its saved data: ForeverXPBarDB.language ("auto", "en", "fr", ...).
local S = { asks = 0, writes = {} }
FXPBLangStandIn = S

FXPB_LANG = "en"
function FXPB_ResolveLanguage(choice)
    if choice == "en" or choice == "fr" or choice == "es" or choice == "ko" then return choice end
    return "en"                                         -- an English client
end
function FXPB_SetLanguage(choice) FXPB_LANG = FXPB_ResolveLanguage(choice) end

local CODES = { "auto", "en", "fr", "es", "ko" }
local ROW_H, MENU_W = 28, 210

local w = CreateFrame("Frame")
w:RegisterEvent("ADDON_LOADED")
w:SetScript("OnEvent", function(_, _, name)
    if name ~= "ForeverXPbar" then return end
    ForeverXPBarDB = ForeverXPBarDB or { language = "auto" }
    FXPB_SetLanguage(ForeverXPBarDB.language)
end)

local function Build()
    local db = ForeverXPBarDB
    local panel = CreateFrame("Frame", "ForeverXPBarOptionsFrame", UIParent)
    panel:SetSize(600, 400)
    panel:Hide()
    S.label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")   -- one of its labels (S.text, the flow's)
    S.label:SetText(S.text or "")
    local btn = CreateFrame("Button", nil, panel)
    btn:SetSize(60, 26)
    btn.flag = btn:CreateTexture(nil, "ARTWORK")
    btn.flag:SetSize(30, 20)
    btn.flag:SetPoint("LEFT", btn, "LEFT", 7, 0)
    btn.caret = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    btn.caret:SetText("v")
    local menu = CreateFrame("Frame", nil, panel)
    menu:SetSize(MENU_W, #CODES * ROW_H + 8)
    menu:Hide()
    local rows = {}
    local function refresh()
        local cur = db.language or "auto"
        btn.flag:SetTexture("flag_" .. cur)
        for _, r in ipairs(rows) do
            local on = r.code == cur
            r.sel:SetShown(on)
            if on then r.name:SetTextColor(0.56, 0.90, 0.87, 1) else r.name:SetTextColor(1, 1, 1, 1) end
        end
    end
    for i, code in ipairs(CODES) do
        local r = CreateFrame("Button", nil, menu)
        r:SetSize(MENU_W - 8, ROW_H)
        r:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * ROW_H)
        r.code = code
        r.hl = r:CreateTexture(nil, "BACKGROUND")
        r.hl:Hide()
        r.sel = r:CreateTexture(nil, "BACKGROUND", nil, 1)
        r.sel:SetSize(34, 24)
        r.sel:SetPoint("LEFT", r, "LEFT", 3, 0)
        r.flag = r:CreateTexture(nil, "ARTWORK")
        r.flag:SetSize(30, 20)
        r.flag:SetPoint("LEFT", r, "LEFT", 5, 0)
        r.flag:SetTexture("flag_" .. code)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetText("[" .. code .. "]")
        r.name:SetPoint("LEFT", r, "LEFT", 46, 0)
        r:SetScript("OnClick", function()
            menu:Hide()
            if (db.language or "auto") == code then return end
            db.language = code
            S.writes[#S.writes + 1] = code
            refresh()
            FXPB_SetLanguage(db.language)
            S.asks = S.asks + 1
        end)
        rows[#rows + 1] = r
    end
    btn:SetScript("OnClick", function()
        if menu:IsShown() then menu:Hide() else refresh() menu:Show() end
    end)
    refresh()
    panel:HookScript("OnShow", refresh)
    S.panel, S.btn, S.menu, S.rows = panel, btn, menu, rows
end

-- Its options window: made on the first open, then shown.
function S.Open()
    if not S.panel then Build() end
    S.panel:Show()
end
-- A click as the game runs it: PreClick, OnClick, PostClick.
function S.Click(w)
    for _, s in ipairs({ "PreClick", "OnClick", "PostClick" }) do
        local fn = w:GetScript(s)
        if fn then fn(w, "LeftButton", false) end
    end
end
-- A row picked as a player does: the button opens the menu, the row is clicked. `row`: a row not of its own.
function S.Pick(code, row)
    S.Open()
    if not S.menu:IsShown() then S.Click(S.btn) end
    if row then S.Click(row) return true end
    for _, r in ipairs(S.rows) do if r.code == code then S.Click(r) return true end end
end
