-- Lua helpers for flow_lea_lang.py: «Українська» in the Language drop-down of Leatrix Plus, Maps and Sounds, on the
-- drop-down stand-in (tools/harness/lea/LeaLang.lua, built by each addon's stand-in). Reached from Python as HARNESS.lea.
-- Run before the game starts; M.setup tells which addon this game is.
local H = HARNESS
local M = {}
H.lea = M

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

local UK_TITLE = "Хитка дошка гаджетів"
local CYR = "[\208-\210]"
local K, SG, DATA, SLASH, DB
local function S() return rawget(_G, SG) end
local function L() return S().lang end
local function Wait(n) for _ = 1, n do H.step(0.05) end end
local function Ns() return H.ns[K] end

function M.setup(module, stand, data, slash, db)
    K, SG, DATA, SLASH, DB = module, stand, data, slash, db
end

-- Its made-up Ukrainian for the stand-in's title, to see "its text whole" (ours or English).
function M.inject()
    local n, U = Ns(), UADD
    n[DATA]["Code." .. U.Hash(S().T.title)] = UK_TITLE
    if n.Words and n.Words.Forget then n.Words.Forget() end
    if n.Screen and n.Screen.W and n.Screen.W.Forget then n.Screen.W.Forget() end
    S().Redraw()
    Wait(2)
end
function M.title() return S().title:GetText() or "" end
function M.titleUk() return M.title() == UK_TITLE end
function M.titleEn() return M.title() == S().T.title end
function M.cyr() return (M.title():find(CYR)) and 1 or 0 end

function M.on() return Ns().On() == true end
function M.choice() return tostring(Ns().db.choice) end
function M.value() return L().value end
function M.face() return L().drop.Text:GetText() or "" end
function M.faceCyr() return UADD.IsCyrFont((L().drop.Text:GetFont())) and true or false end
function M.writes() return table.concat(L().writes, ",") end
function M.reloaded() return H.reloadRequested == true end
function M.drops() return Ns().Pick.Drops() end
function M.made() return L().list ~= nil end
function M.shown() return L().list ~= nil and L().list:IsShown() end
function M.height() return L().list:GetHeight() end
function M.entry() return Ns().Pick.Entry() ~= nil end
function M.extra()
    local n = 0
    for _, c in ipairs({ L().list:GetChildren() }) do if rawget(c, "uaddLang") then n = n + 1 end end
    return n
end

-- The button clicked (its list opens or closes), and the list opened if it is not.
function M.press() local d = L().drop d:GetScript("OnMouseDown")(d, "LeftButton") Wait(2) end
function M.open() if not M.shown() then M.press() end end
function M.close() if M.shown() then M.press() end end
local function Click(w) LeaLangStand.Click(w) Wait(2) end
function M.pickRow(i) M.open() Click(L().list.rows[i]) end
function M.pickOurs() M.open() Click(Ns().Pick.Entry()) end
function M.wheel(delta) M.open() local l = L().list l:GetScript("OnMouseWheel")(l, delta) Wait(2) end

function M.ticks()            -- our tick, its tick of the value now, its tick of row i (the list open)
    M.open()
    local e = Ns().Pick.Entry()
    local r = L().list.rows[L().value]
    return e and e.check:IsShown() and true or false, r.Check:IsShown() and true or false
end

-- Our row: its text, whether it is in a Cyrillic font.
function M.rowName()
    local e = Ns().Pick.Entry()
    if not e then return "", false end
    return e.label:GetText() or "", UADD.IsCyrFont((e.label:GetFont())) and true or false
end
function M.noCyrFont() UADD.CyrFix = function() return false end UADD.CyrOnLocked = function() return false end end

-- Its saved language, as Lua, for a /reload.
function M.dbValue() return tostring(rawget(_G, DB).AddonLanguage) end

-- The harness draws no colour: each SetColorTexture is kept on the texture, to read our flag back.
local W = H.Widget
local plain = W.SetColorTexture
W.SetColorTexture = function(self, r, g, b, a)
    rawset(self, "__ctex", { r, g, b, a })
    if plain then return plain(self, r, g, b, a) end
end
local function Near(c, r, g, b) return c and math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01 end
function M.flag()
    local e = Ns().Pick.Entry()
    local f = e and rawget(e, "flag")
    if type(f) ~= "table" or not f[1] or not f[2] then return "no flag" end
    if not Near(rawget(f[1], "__ctex"), 0, 0x57 / 255, 0xB7 / 255) then return "top not blue" end
    if not Near(rawget(f[2], "__ctex"), 1, 0xD7 / 255, 0) then return "bottom not yellow" end
    local p1, p2 = { f[1]:GetPoint(1) }, { f[2]:GetPoint(1) }
    if p1[1] ~= "BOTTOMLEFT" or p2[1] ~= "TOPLEFT" or p1[4] ~= p2[4] then return "halves not stacked" end
    if not UADD.IsCyrFont((e.label:GetFont())) then return "name not in a Cyrillic font" end
    return "ok"
end

function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end
function M.uadd(msg) return H.call("/uadd " .. SLASH .. " " .. msg, SlashCmdList.UADD, SLASH .. " " .. msg) end
