-- Lua helpers for flow_eui_lang.py: «Українська» in EllesmereUI's language row, on the row stand-in
-- (tools/harness/eui/EllesmereUIOptionsLang/Lang.lua). Reached from Python as HARNESS.eul. Run before the game starts.
local H = HARNESS
local M = {}
H.eul = M

local EN = "Plonk speed"                        -- a made-up English text of the stand-in; ours comes by its hash
local UK = "Швидкість плонку"
local function S() return rawget(_G, "EllesmereUILangStandIn") end
local function NS() return H.ns.UADD_EllesmereUI end
local function Wait(n) for _ = 1, n do H.step(0.05) end end
M.EN, M.UK = EN, UK

function M.inject()
    NS().EUI["Code." .. UADD.Hash(EN)] = UK
    NS().Words.Forget() NS().Forget()
end

-- The General page built (the options opened, or the page built again).
function M.build(shape, latin)
    S().shape, S().latin = shape ~= "" and shape or nil, latin and true or false
    S().BuildPage()
    Wait(2)
end

function M.on() return NS().On() == true end
function M.choice() return tostring(NS().db.choice) end
function M.disp() return tostring(EllesmereUIDB and EllesmereUIDB.displayLocale) end
function M.writes() return table.concat(S().writes, ",") end
function M.popups() return S().popups end
function M.builds() return S().builds end
function M.pages() return S().pages end
function M.pageError() return tostring(S().pageError) end
function M.word() return EllesmereUI.L(EN) end

function M.label()
    local d = S().Dd()
    return d.label:GetText() or "", UADD.IsCyrFont((d.label:GetFont())) and true or false
end
function M.noDd() return S().Dd() == nil end
function M.closed(on) S().closed = on and true or false end
function M.cfgHasOurs()
    for _, cfg in ipairs(S().last.cfgs) do
        if type(cfg.values) == "table" and cfg.values["uadd-ukUA"] ~= nil then return true end
    end
    return false
end
function M.nvalues() return #S().Dd().cfg.order end
function M.hasOurs() return S().Dd().cfg.values["uadd-ukUA"] ~= nil end
function M.nitems() S().Open() local n = #S().Dd().items S().Close() return n end
function M.lastItem(key)                         -- key: that row instead of the last
    S().Open()
    local its = S().Dd().items
    local it = its[#its]
    for _, x in ipairs(its) do if x.key == key then it = x end end
    local text, cyr = it.label:GetText() or "", UADD.IsCyrFont((it.label:GetFont())) and true or false
    S().Close()
    return it.key, text, cyr
end
-- The rows with a tick when the menu is opened.
function M.ticks()
    S().Open()
    local t = {}
    for _, it in ipairs(S().Dd().items) do if it.tick:IsShown() then t[#t + 1] = it.key end end
    S().Close()
    return table.concat(t, ",")
end
function M.pick(key) local ok = S().Pick(key) Wait(3) return ok end
function M.cyrOnRow()                            -- Cyrillic text on its own (other) rows
    local n = 0
    S().Open()
    for _, it in ipairs(S().Dd().items) do
        if it.key ~= "uadd-ukUA" and (it.label:GetText() or ""):find("[\208-\210]") then n = n + 1 end
    end
    S().Close()
    return n
end

function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end
-- No Cyrillic font takes on a label: no path, and no font set on a font string.
function M.noCyrFont() UADD.CyrFontPath = function() return nil end UADD.CyrOnLocked = function() return false end end
-- A file that opens, but a font string that will not take it.
function M.noTake() UADD.CyrOnLocked = function() return false end UADD.CyrOnOwn = function() return false end end
function M.uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
