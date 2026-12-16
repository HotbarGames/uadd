-- Lua helpers for flow_ofa_lang.py: «Українська» in OneForAll's language list (UADD_OneForAll/Language.lua), on the
-- stand-in's list (tools/harness/ofa/OneForAll/Lang.lua). Reached from Python as HARNESS.ofl. Run before the game
-- starts, after flow_ofa.lua (its inject() puts made-up Ukrainian for the stand-in's main window).
local H = HARNESS
local M = {}
H.ofl = M

local CYR = "[\208\209]"
local function S() return OneForAllStandIn end
local function NS() return H.ns.UADD_OneForAll end
local function Wait(n) for _ = 1, n do H.step(0.05) end end

function M.start()
    H.ofa.inject()
    S().Settings()
    Wait(6)
end

local function Index(key)
    for i, l in ipairs(OneForAll.LANGUAGES) do if l.key == key then return i end end
end
local function Shown() local m = S().ddMenu return m ~= nil and m:IsShown() end

function M.open() if not Shown() then S().Click(S().pick) end Wait(1) end
function M.close() if Shown() then S().ddMenu:Hide() end end

-- A row picked as the player does it: the button (when the list is shut), then the row (PreClick, OnClick).
function M.pick(key)
    M.open()
    local w = key == "uk" and NS().Lang.Entry() or S().ddMenu.rows[Index(key)]
    if w then S().Click(w) else M.close() end   -- no such row: the list shut again
    Wait(4)
end

function M.on() return NS().On() == true end
function M.choice() return tostring(NS().db.choice) end
function M.saved() return tostring(OneForAllDB.language) end
function M.writes() return table.concat(S().writes, ",") end
function M.confirms() return S().confirms end
function M.title() return S().title:GetText() or "" end
function M.label() return S().pick.label:GetText() or "" end
function M.labelCyr() return UADD.IsCyrFont((S().pick.label:GetFont())) and true or false end
function M.entry()
    local e = NS().Lang.Entry()
    return e ~= nil and e:IsShown() and Shown()
end
function M.height() return S().ddMenu and S().ddMenu:GetHeight() or 0 end

-- With the list open: (our tick shown, its English row's tick shown, the tick of row `key` shown).
function M.ticks(key)
    M.open()
    local e = NS().Lang.Entry()
    local ours = e and e.check:IsShown() or false
    local en = S().ddMenu.rows[Index("enUS")].check:IsShown()
    local other = key and S().ddMenu.rows[Index(key)].check:IsShown() or false
    M.close()
    return ours and true or false, en and true or false, other and true or false
end

-- Cyrillic on the stand-in's own texts (our row aside).
function M.cyr()
    local n = 0
    for _, fs in ipairs({ S().title, S().tab.fs, S().button }) do if (fs:GetText() or ""):find(CYR) then n = n + 1 end end
    if M.label():find(CYR) then n = n + 1 end
    return n
end

function M.rowName()
    local e = NS().Lang.Entry()
    if not e then return "", false end
    return e.label:GetText() or "", UADD.IsCyrFont((e.label:GetFont())) and true or false
end
function M.noCyrFont() UADD.CyrOnLocked = function() return false end end

function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end

function M.otherList() S().OtherList() Wait(1) end
function M.uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
