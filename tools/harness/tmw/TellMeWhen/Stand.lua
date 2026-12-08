-- Harness stand-in for TellMeWhen (not the addon): its AceLocale table, the registries it copies words into at load,
-- its StaticFormats-style rewrite, its print and its Options load, shaped like the real ones (tools/harness/flow_tmw.py).
-- The keys are the real TellMeWhen keys; the English is made up (nothing of the addon's text is kept here).
--   S.KEYS     role -> locale key (the flow reads them)
--   S.Snap()   every word the module may change, flat: L: locale table, C: conditions, K: categories, T: icon types,
--              E: event handlers
--   S.LoadOptions() the Options load: builds the editor (labels in GameFont*, a TellMeWhen_ButtonTemplate-like button),
--              then fires ADDON_LOADED and TMW_OPTIONS_LOADED; S.OpenMenu(list) a TMWUIDropDownMenu-like list
local S = {}
TellMeWhenStandIn = S
S.PREFIX = "|cff33ff99TellMeWhen|r: "
local H = rawget(_G, "HARNESS")

local AL = LibStub("AceLocale-3.0")     -- Libs.lua

-- ── Its enUS file (made-up English, real keys) ────────────────────────────────────────────────

local L = AL:NewLocale("TellMeWhen", "enUS", true, true)
local en = {
    ICONMENU_BUFF = "Wobbly buff", ICONMENU_BUFF_DESC = "Tracks a wobbly buff on a unit.",
    ICONMENU_REACTIVE = "Reactive gizmo", ICONMENU_REACTIVE_DESC = "Shows %s and %s when they light up.",
    ICONMENU_UNIT_DESC = "Units to watch. You are %s.",
    CONDITIONPANEL_PERCENT = "Percentage", CONDITIONPANEL_ABSOLUTE = "Absolute",
    CNDT_HEALTH_DESC = "Checks the unit's wobble.", CNDT_ALIVE = "Unit is alive", CNDT_ALIVE_DESC = "True while it plonks.",
    CNDTCAT_RESOURCES = "Resources",
    ANN_TAB = "Text", ANN_DESC = "Says a gizmo line.",
    ICONMENU_CHOOSENAME = "Gizmo to watch", ICONMENU_CHOOSENAME_DESC = "Type a gizmo name here.",
    ERROR_NOGROUP = "No wobbly group yet.", ERROR_NOGROUP_NAMED = "No wobbly group named %s.",
    LOSECONTROL_TYPE_SCHOOLLOCK = "Wobble school locked", LOSECONTROL_TYPE_DESC_USEUNKNOWN = "Watches an unknown wobble.",
    ERROR_MISSINGFILE_OPT = "Gizmo %s wants a full wobble first:\n\n%s did not plonk.",
    ERROR_MISSINGFILE_OPT_NOREQ = "Gizmo %s may want a full wobble:\n\n%s did not plonk.",
    ERROR_MISSINGFILE_REQFILE = "A needed gizmo file",
    -- Words it saves or compares (they stay English)
    CMD_ENABLE = "enable", GCD = "GCD", CHANGELOG = "Changelog", CHANGELOG_DESC = "What changed lately",
}
-- The flow may run the installed addon's enUS file first (TellMeWhenStandInReal): then its table is the real one.
local REAL = rawget(_G, "TellMeWhenStandInReal")
if not REAL then for k, v in pairs(en) do L[k] = v end end
local TMW = { L = L }
_G.TMW = TMW
S.KEYS = {
    type = "ICONMENU_BUFF", typeDesc = "ICONMENU_BUFF_DESC", cat = "CNDTCAT_RESOURCES", handler = "ANN_TAB",
    percent = "CONDITIONPANEL_PERCENT", absolute = "CONDITIONPANEL_ABSOLUTE", alive = "CNDT_ALIVE", aliveDesc = "CNDT_ALIVE_DESC",
    healthDesc = "CNDT_HEALTH_DESC", label = "ICONMENU_CHOOSENAME", tip = "ICONMENU_CHOOSENAME_DESC", row = "ICONMENU_REACTIVE",
    print = "ERROR_NOGROUP", printf = "ERROR_NOGROUP_NAMED", unitDesc = "ICONMENU_UNIT_DESC", reactDesc = "ICONMENU_REACTIVE_DESC",
    lcType = "LOSECONTROL_TYPE_SCHOOLLOCK", lcDesc = "LOSECONTROL_TYPE_DESC_USEUNKNOWN",
    pop = "ERROR_MISSINGFILE_OPT", popNo = "ERROR_MISSINGFILE_OPT_NOREQ", req = "ERROR_MISSINGFILE_REQFILE",
    stay = { "CMD_ENABLE", "GCD", "CHANGELOG", "CHANGELOG_DESC" },
}

-- Its callbacks (TMW:RegisterCallback / TMW:Fire)
local calls = {}
function TMW:RegisterCallback(event, func, arg)
    calls[event] = calls[event] or {}
    table.insert(calls[event], { func, arg })
end
function TMW:Fire(event, ...)
    for _, c in ipairs(calls[event] or {}) do
        if type(c[1]) == "function" then if c[2] ~= nil then c[1](c[2], event, ...) else c[1](event, ...) end end
    end
end

-- ── StaticFormats.lua: rewritten at load, formatted English (the player's name, spell names) ─────

HEALTH, MANA = HEALTH or "Health", MANA or "Mana"           -- game globals glued into condition lines
S.SPELLS = { [5308] = "Quixbolt", [24275] = "Zorp Strike" }  -- made-up names: nothing knows them in Ukrainian
if not rawget(_G, "C_Spell") then C_Spell = {} end
local spellInfo = C_Spell.GetSpellInfo
C_Spell.GetSpellInfo = function(id) return S.SPELLS[id] and { name = S.SPELLS[id], iconID = 1 } or (spellInfo and spellInfo(id)) end
local pname = UnitName and UnitName("player") or "Player"
S.static = { unit = "ICONMENU_UNIT_DESC", react = "ICONMENU_REACTIVE_DESC" }
if not REAL then      -- (real: the flow runs the addon's own StaticFormats.lua after this file)
    L["ICONMENU_UNIT_DESC"] = L["ICONMENU_UNIT_DESC"]:format(pname)
    L["ICONMENU_REACTIVE_DESC"] = L["ICONMENU_REACTIVE_DESC"]:format(C_Spell.GetSpellInfo(5308).name, C_Spell.GetSpellInfo(24275).name)
end

-- ── Registries copied at load: conditions (one glued line twice), a category, an icon type, an event handler ────

local CNDT = { ConditionsByType = {}, CategoriesByID = {} }
TMW.CNDT = CNDT
function CNDT:GetCategory(id, order, name)
    local c = CNDT.CategoriesByID[id] or { identifier = id, order = order }
    c.name = name
    CNDT.CategoriesByID[id] = c
    return c
end
function CNDT:RegisterCondition(order, id, t)
    t.identifier, t.order = id, order
    CNDT.ConditionsByType[id] = t
end
local cat = CNDT:GetCategory("RESOURCES", 3, L["CNDTCAT_RESOURCES"])
CNDT:RegisterCondition(1, "HEALTH", { text = HEALTH .. " - " .. L["CONDITIONPANEL_PERCENT"], tooltip = L["CNDT_HEALTH_DESC"], category = cat })
CNDT:RegisterCondition(2, "MANA", { text = HEALTH .. " - " .. L["CONDITIONPANEL_ABSOLUTE"], tooltip = L["CNDT_HEALTH_DESC"], category = cat })
CNDT:RegisterCondition(3, "ALIVE", { text = L["CNDT_ALIVE"], tooltip = L["CNDT_ALIVE_DESC"], category = cat })

TMW.Types = { buff = { type = "buff", name = L["ICONMENU_BUFF"], desc = L["ICONMENU_BUFF_DESC"] },
    reactive = { type = "reactive", name = L["ICONMENU_REACTIVE"], desc = L["ICONMENU_REACTIVE_DESC"] } }
local handlers = { Announcements = { handlerName = L["ANN_TAB"] } }
TMW.C = { EventHandler = { instancesByName = handlers } }

-- ── Print: one line, its prefix then the text (TMW:Print) ─────────────────────────────────────

function TMW:Print(...)
    local out = {}
    for i = 1, select("#", ...) do out[i] = tostring((select(i, ...))) end
    print(S.PREFIX .. table.concat(out, " "))
end
function S.Say(key, ...)            -- what a call site does: TMW:Print(L[key]:format(...))
    TMW:Print(select("#", ...) > 0 and L[key]:format(...) or L[key])
end

-- ── Its Options' "restart needed" question (TellMeWhen_Options.lua): its dialog entry made when it shows ──────
-- req: the file it needs (the text from L) or one it can do without (a file path).
TELLMEWHEN_VERSION_FULL = rawget(_G, "TELLMEWHEN_VERSION_FULL") or "11.2.9"
S.PATH = "TellMeWhen/Components/Core/Common/DogTags/config.lua"
function S.MissingFile(req)
    StaticPopupDialogs["TMWOPT_RESTARTNEEDED"] = { text = L[req and "ERROR_MISSINGFILE_OPT" or "ERROR_MISSINGFILE_OPT_NOREQ"],
        button1 = OKAY, timeout = 0, showAlert = true, whileDead = true, preferredIndex = 3 }
    return StaticPopup_Show("TMWOPT_RESTARTNEEDED", TELLMEWHEN_VERSION_FULL, req and L["ERROR_MISSINGFILE_REQFILE"] or S.PATH)
end

-- ── What the module may have changed, flat ───────────────────────────────────────────────────

function S.Snap()
    local out = {}
    for k, v in pairs(AL.apps["TellMeWhen"]) do if type(v) == "string" then out["L:" .. k] = v end end
    for id, c in pairs(CNDT.ConditionsByType) do
        out["C:" .. id .. ".text"], out["C:" .. id .. ".tooltip"] = c.text, c.tooltip
    end
    for id, c in pairs(CNDT.CategoriesByID) do out["K:" .. id] = c.name end
    for id, t in pairs(TMW.Types) do out["T:" .. id .. ".name"], out["T:" .. id .. ".desc"] = t.name, t.desc end
    for id, h in pairs(handlers) do out["E:" .. id] = h.handlerName end
    return out
end

-- ── The Options load (TellMeWhen_Options is load-on-demand): built after our module, reads L then ──────────

S.options = {}
local IE = CreateFrame("Frame", "TellMeWhen_IconEditor", UIParent)     -- one editor; its pages are children of IE.Pages
IE:SetSize(400, 300)
IE:SetPoint("CENTER")
IE:Show()
IE.Pages = CreateFrame("Frame", nil, IE)
IE.Initialized, IE.resized = true, 0
IE.CurrentTabGroup = { identifier = "OTHER" }
IE.CurrentTab = { GetPage = function() return S.page end }
function IE:ResizeTabs() self.resized = self.resized + 1 end
TMW.IE = IE
S.IE = IE
-- A page: labels set once when it is built (as TMW's XML does); RequestReload only counts.
local function BuildOptions(hidden)
    local f = CreateFrame("Frame", nil, IE.Pages)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    local o = { frame = f }
    o.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    o.label:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -10)
    o.label:SetText(L["ICONMENU_CHOOSENAME"])
    o.big = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    o.big:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30)
    o.big:SetText(L["ICONMENU_BUFF"])
    o.button = CreateFrame("Button", nil, f)         -- a TellMeWhen_ButtonTemplate-like button: its label inherits GameFontNormal
    o.button:SetSize(120, 22)
    o.button:SetNormalFontObject("GameFontNormal")
    o.button:SetText(L["ICONMENU_REACTIVE"])
    f.__title, f.__text = L["ICONMENU_CHOOSENAME"], L["ICONMENU_CHOOSENAME_DESC"]   -- TMW:TT(frame, title, text), kept once
    o.reloads = 0
    f.RequestReload = function() o.reloads = o.reloads + 1 end
    if hidden then f:Hide() else f:Show() end
    S.options[#S.options + 1] = o
    S.page = f
    return o
end
-- A copy its options make once, at their first load, from L (the Loss of Control icon type's Config.lua): a list
-- keyed by its shown word, each entry's text set to the key, its tip from L; the dropdown shows key and desc.
local function BuildOptionCopies()
    local ty = TMW.Types.buff
    if rawget(ty, "Config") then return end
    local Config = {}
    ty.Config = Config
    Config.Types = {
        [L["LOSECONTROL_TYPE_SCHOOLLOCK"]] = { value = "SCHOOL_INTERRUPT", desc = L["LOSECONTROL_TYPE_DESC_USEUNKNOWN"] },
        none = { value = "NONE" },
    }
    for k, v in pairs(Config.Types) do v.text = k end
end
function S.OptCopy()                                -- what its dropdown would show: { key, text, desc } of the entry
    local c = rawget(TMW.Types.buff, "Config")
    if not c then return nil end
    for k, v in pairs(c.Types) do
        if v.value == "SCHOOL_INTERRUPT" then return { key = k, text = v.text, desc = v.desc } end
    end
end
function S.LoadOptions(hidden)
    BuildOptionCopies()
    local o = BuildOptions(hidden)
    if H then H.fire("ADDON_LOADED", "TellMeWhen_Options") end
    TMW:Fire("TMW_OPTIONS_LOADED")
    return o
end
function S.Tip(o)                                   -- the tooltip of the editor's name box (the stored texts)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(o.frame.__title)
    GameTooltip:AddLine(o.frame.__text)
    GameTooltip:Show()
end

-- ── TMWUIDropDownMenu: its own list, rows reused, each row's font set again at each open (real: file kept, size set) ──

local ROW = "GameFontHighlightSmallLeft"
if not rawget(_G, ROW) then CreateFont(ROW):SetFont("Fonts\\FRIZQT__.TTF", 10, "") end
S.rows = {}
local LISTS = CreateFrame("Frame", "TMWDropDowns", UIParent)     -- the real lists' parent
function S.OpenMenu(list)
    for i, text in ipairs(list) do
        local b = S.rows[i]
        if not b then
            b = CreateFrame("Button", "TMWUIDropDownList1Button" .. i, LISTS, "UIPanelButtonTemplate")   -- the label comes with the template
            b.text = b:GetFontString()
            S.rows[i] = b
        end
        local path, size = _G[ROW]:GetFont()
        b.text:SetFont(path, size, "")
        b.text:SetText(text)
        b:Show()
    end
    for i = #list + 1, #S.rows do S.rows[i]:Hide() end
end
function S.Close() for _, b in ipairs(S.rows) do b:Hide() end end
