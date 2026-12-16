-- Lua helpers for flow_questie_lang.py: «Українська» in Questie's own language list (its settings, Advanced,
-- "Select UI Locale"; UADD_Questie/Language.lua). Reached from Python as HARNESS.qlang. Run before the game starts.
local H = HARNESS
local M = {}
H.qlang = M

local DIALOG = "QUESTIE_LOCALE_CHANGE_CONFIRM_NATIVE"
local CYR = "[\208-\210]"

-- The proof that the flow has teeth: with M.cut set, one fix of UADD_Questie is taken out (in memory only).
M.cuts, M.cut, M.wasCut = {}, nil, false
function M.addCut(name, file, old, new) M.cuts[name] = { file, old, new } end
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Questie" and not M.standIn then M.standIn = true M.StandIn() end   -- under our wraps
    local c = M.cut and M.cuts[M.cut]
    if addon == "UADD_Questie" and c and path == c[1] then
        local a, b = code:find(c[2], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[3] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

-- Its reload popup and the reload: a stand-in that only counts (the flow plays the /reload itself).
M.asked, M.reloads = nil, 0
ReloadUI = function() M.reloads = M.reloads + 1 end

local function Popup() return QuestieLoader:ImportModule("QuestiePopup") end
local function L10n() return QuestieLoader:ImportModule("l10n") end
local function NS() return H.ns.UADD_Questie end
local function DB() return UADD_DB and UADD_DB.modules and UADD_DB.modules.questie or {} end

-- Its popup's Show, put in before UADD_Questie loads (H.runFile above), so our wrap of it stays on top.
function M.StandIn()
    Popup().Show = function(key) M.asked = key end
end

local function Canvas() return rawget(_G, "QuestieOptionsTab_Blizz_advanced") end

local function Built(canvas)
    canvas:Show()
    H.pump(400, function() return rawget(canvas, "UpdateLayout") or rawget(canvas, "UpdateScrollLayout") end, 0.05)
    H.pump(20, nil, 0.05)
end

-- The language row's control on the Advanced tab (built once shown).
local function Control()
    local canvas = Canvas()
    if not canvas then return nil end
    Built(canvas)
    for _, control in ipairs(canvas.controls or {}) do
        local item = rawget(control, "itemData")
        local ok, list = pcall(function() return type(item.options) == "function" and item.options() end)
        if ok and type(list) == "table" and list.enUS and list.deDE and list.auto then return control, item end
    end
end

-- The list as its menu shows it: "label|cyrFont" for our row ("" when absent), how many rows, the value in use.
function M.row()
    local control, item = Control()
    if not control then return "none|false|0|none" end
    local w = control.widget
    w:OpenMenu()
    H.pump(5, nil, 0.05)
    local ours, cyr, n = "", false, 0
    for _, e in ipairs(w.menu and w.menu.entries or {}) do
        if e:IsShown() then
            n = n + 1
            local t = e.fontString:GetText() or ""
            if t == "\208\163\208\186\209\128\208\176\209\151\208\189\209\129\209\140\208\186\208\176" or t == "Ukrainian" then
                ours, cyr = t, UADD.IsCyrFont((e.fontString:GetFont()))
            end
        end
    end
    w:CloseMenu()
    H.pump(2, nil, 0.05)
    return ("%s|%s|%d|%s"):format(ours, tostring(cyr), n, tostring(item.get()))
end

-- The dropdown's face (the chosen language's name, set only when the value changes: Questie's lastValue):
-- "text|in our font|box suspect (boxes.lua)".
function M.face()
    local control = Control()
    local fs = control and control.widget and control.widget.Text
    if not fs then return "none|false|false" end
    return ("%s|%s|%s"):format(tostring(fs:GetText()), tostring(UADD.IsCyrFont((fs:GetFont()))),
        tostring(H.boxSuspect(fs) and true or false))
end

-- A pick in its list, then (when it asks) the popup's "yes".
function M.pick(lang, accept)
    local _, item = Control()
    if not item then return "no list" end
    M.asked = nil
    item.set(lang)
    if M.asked and accept ~= false then
        local D = Popup().Dialogs[DIALOG]
        M.asked = nil
        D.OnAccept({})
        H.pump(2, nil, 0.05)
        return "accepted"
    elseif M.asked then
        Popup().Dialogs[DIALOG].OnCancel({})
        M.asked = nil
        return "cancelled"
    end
    H.pump(2, nil, 0.05)
    return "at once"
end

function M.locale() return tostring(L10n():GetUILocale()) end
function M.general() return tostring(L10n()("General")) end
function M.german() local t = L10n().translations["General"] return tostring(t and t.deDE) end
function M.state() return tostring(NS().Locale.state) end
function M.choice() return tostring(DB().choice) end
function M.enabled() return DB().enabled ~= false end
function M.saved()
    local g = Questie.db.global
    return tostring(g.questieLocale) .. "|" .. tostring(g.questieLocaleDiff)
end
function M.cyrGeneral() return M.general():find(CYR) ~= nil end
function M.noFont() UADD.CyrFontPath = function() return nil end end
function M.combat(on) H.combat = on H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
