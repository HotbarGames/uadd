-- Lua helpers for flow_pl_lang.py: «Українська» in Plater's language list, on the stand-in (tools/harness/pl/Plater/
-- Lang.lua). Reached from Python as HARNESS.pll. Run before the game starts, after flow_pl.lua (its inject()).
local H = HARNESS
local M = {}
H.pll = M

local CYR = "[\208-\210]"
local function S() return PlaterStandIn end
local function NS() return H.ns.UADD_Plater end
local function Wait(n) for _ = 1, n do H.step(0.05) end end
local function Lang() return DetailsFramework.Language end

-- The window with its list built, the made-up Ukrainian in the data, a moment for the walkers.
function M.open()
    H.pl.inject()
    S().OpenLang()
    Wait(8)
end

function M.on() return NS().On() == true end
function M.choice() return tostring(NS().db.choice) end
function M.cur() return Lang().GetLanguageIdForAddonId("Plater") end
function M.saved() return tostring(PlaterLanguage and PlaterLanguage.language) end
function M.writes() return table.concat(S().langWrites, ",") end
function M.selects() return S().selectsOurs or 0 end     -- Select calls that did not come from the framework's own timer
function M.resetSelects() S().selectsOurs = 0 end

-- Its window's own strings: the first page's label and its button; Cyrillic anywhere on them.
function M.label() return S().opt.label.widget:GetText() or "" end
function M.cyr()
    local n = 0
    local o = S().opt
    for _, t in ipairs({ M.label(), o.button.text:GetText() or "", o.dropLabel.widget:GetText() or "" }) do
        if t:find(CYR) then n = n + 1 end
    end
    for _, t in ipairs(S().TabTexts()) do if t:find(CYR) then n = n + 1 end end
    return n
end
function M.wantUk() return NS().PL["Code." .. UADD.Hash(S().T.label)] end

-- The dropdown's shown pick: its text and whether its font is a Cyrillic one.
function M.dd()
    local l = S().langObj.label
    return l:GetText() or "", UADD.IsCyrFont((l:GetFont())) and true or false
end
-- The list's rows: "value=label" each, and our row's name with its font.
function M.rows()
    local out = {}
    S().LangClick()
    local menu = S().langObj.menu
    for i = 1, menu.count do out[#out + 1] = menu.rows[i].table.value .. "=" .. menu.rows[i].table.label end
    S().LangClick()
    return table.concat(out, ",")
end
function M.ours()                                  -- our row's name, and whether its font is Cyrillic
    S().LangClick()
    local menu, name, cyr = S().langObj.menu, "", false
    for i = 1, menu.count do
        local b = menu.rows[i]
        if b.table.value == NS().Lang.VALUE then
            name, cyr = b.text:GetText() or "", UADD.IsCyrFont((b.text:GetFont())) and true or false
        end
    end
    S().LangClick()
    return name, cyr
end

-- A pick as the player does it: the dropdown, then the row; then the framework's own delayed Select runs.
function M.pick(value)
    local ok = S().LangPick(value)
    Wait(14)
    return ok
end
-- Plater's language set outside its list (a command, a profile): its own call, its callback.
function M.set(id) Lang().SetCurrentLanguage("Plater", id) Wait(4) end
function M.cmd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end

function M.noCyrFont() UADD.CyrFontPath = function() return nil end end
function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end
