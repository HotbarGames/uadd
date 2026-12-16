-- Harness stand-in for WoW Fitness's language setting (not the addon): shaped as its Locales.lua (LANGUAGE_OPTIONS,
-- ApplyLocale at its load), UI/Widgets.lua W.Dropdown and UI/SettingsTab.lua's Language row, with no code of its own
-- copied and made-up English where it has its own words.
--   * WoWFitness.LANGUAGE_OPTIONS: { value, text } in the list's order ("auto" first, then each language's own name).
--   * At its ADDON_LOADED: WoWFitness.settings = WoWFitnessDB.settings; WoWFitness.lang = the saved language
--     ("auto": the client's; one it has no words for: enUS). That is the language it draws until the next load.
--   * S.Settings(): its Settings page under the main window (made on first view): a DropdownButton from
--     WowStyle1DropdownTemplate, dd.options = LANGUAGE_OPTIONS, its generator one radio per option (text, IsSelected,
--     SetSelected, value). A pick of another value saves WoWFitnessDB.settings.language through this code only
--     (S.writes) and shows its reload box (S.confirms). The game's dropdown itself is the flow's (flow_wfit_lang.lua).
local S = WoWFitnessStandIn
local A = WoWFitness

A.LANGUAGE_OPTIONS = {
    { value = "auto", text = "Wobbly tongue" }, { value = "enUS", text = "English" },
    { value = "deDE", text = "Deutsch" }, { value = "frFR", text = "Français" }, { value = "ruRU", text = "Русский" },
}
local KNOWN = { enUS = true, deDE = true, frFR = true, ruRU = true }
S.writes, S.confirms = {}, 0

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["WOWFITNESS_RELOAD_LANGUAGE"] = { text = "Reload to plonk the tongue?", button1 = "Yes",
    button2 = "No", timeout = 0 }

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
    if name ~= "WoWFitness" then return end
    WoWFitnessDB = WoWFitnessDB or {}
    local db = WoWFitnessDB
    db.presets = db.presets or { { name = S.T.preset } }
    db.settings = db.settings or {}
    S.db = db
    A.settings = db.settings
    local lang = db.settings.language or "auto"
    if lang == "auto" then lang = GetLocale and GetLocale() or "enUS" end
    if not KNOWN[lang] then lang = "enUS" end
    A.lang = lang
end)

local function Get() return A.settings.language or "auto" end

function S.Settings()
    if S.langDD then return S.langDD end
    local main = S.Open()
    local page = CreateFrame("Frame", nil, main)
    page:SetSize(400, 60)
    page:SetPoint("TOPLEFT", 10, -100)
    local dd = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    dd:SetWidth(180)
    dd.options = A.LANGUAGE_OPTIONS
    local function IsSelected(v) return Get() == v end
    local function SetSelected(v)
        if v == Get() then return end
        A.settings.language = v
        S.writes[#S.writes + 1] = v
        S.confirms = S.confirms + 1
        StaticPopup_Show("WOWFITNESS_RELOAD_LANGUAGE")
    end
    dd:SetupMenu(function(_, root)
        for _, opt in ipairs(dd.options) do root:CreateRadio(opt.text, IsSelected, SetSelected, opt.value) end
    end)
    S.langDD = dd
    return dd
end
