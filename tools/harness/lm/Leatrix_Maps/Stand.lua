-- Harness stand-in for Leatrix Maps (not the addon), made-up English, shaped as the addon where UADD touches it:
--   * a private table of texts (L) that returns the key it is given; no global points to it, and it is never written;
--   * helpers that apply L inside (checkbox with a glued "*" and a reload note in its tip, text, button sized from its
--     text, panel), each tip kept in .tiptext and read at hover;
--   * frames named at random each load ("F" and 16 letters), put in UISpecialFrames: the main page (PageF) and every
--     CreatePanel panel; all else nameless; the reload button has its hint label next to it;
--   * Print: DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) with no prefix; its own language choice in
--     LeaMapsDB.AddonLanguage (a number; nil, 1 automatic, 2 English);
--   * the three private tooltips, the zone menu row, the zone label and the discovery hover label: Tips.lua.
-- The short real labels the pins use (the module looks them up by their real English) are not written here: the flow's
-- Python reads them from the installed addon at run time and sets LeaMapsFeed before this file runs (a made-up
-- fallback when it is not set).
-- S.T the made-up texts by role (the flow reads them); S.F the fed labels by role
-- S.Late() a panel made after login; S.Hover(frame) the tooltip a frame shows; S.Print(text)
-- S.Redraw() every text set again; S.ShowPage() the page; the tooltips and map texts: Tips.lua
local ADDON, LM = ...
UISpecialFrames = UISpecialFrames or {}
LeaMapsDB = LeaMapsDB or {}

local L = setmetatable({}, { __index = function(_, key) return key end })
LM.L = L

local FEED = rawget(_G, "LeaMapsFeed") or {}
local S = {}
Leatrix_MapsStandIn = S
S.F = setmetatable({}, { __index = function(_, k) return FEED[k] or ("Gizmo " .. k) end })
S.T = { title = "Wobbly gizmo board", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo", cb = "Wibble the doohickey", note = "Needs a gizmo reboot.",
    hid = "Hidden wobble page", brand = "Wobbly Maps", hint = "Your gizmo wants a reboot.", cvs = "Wobbly canvas line",
    panel = "Wobbly config panel", tab = "Plonk tab" }
local T, F = S.T, S.F
local refresh = {}

local CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local function RandomName()
    local t = { "F" }
    for i = 2, 17 do local k = math.random(#CHARS) t[i] = CHARS:sub(k, k) end
    return table.concat(t)
end
S.RandomName = RandomName

local function Text(parent, font, key, x, y, suffix)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local function Set() fs:SetText(L[key] .. (suffix or "")) end
    Set()
    refresh[#refresh + 1] = Set
    return fs
end
local function MakeTx(parent, key, x, y) return Text(parent, "GameFontNormal", key, x, y) end

local function ShowTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine(self.tiptext, 1, 1, 1, true)
    GameTooltip:Show()
end
function S.Hover(frame) ShowTip(frame) end

-- A checkbox: its label (with a glued "*" when a reload is needed) and its tip (the reload note glued after "|n|n* ").
local function MakeCB(parent, caption, tip, reload, x, y)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.f = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cb.f:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    local function Set()
        if reload then
            cb.f:SetText(L[caption] .. "*")
            cb.tiptext = L[tip] .. "|n|n* " .. L[F.reloadNote]
        else
            cb.f:SetText(L[caption])
            cb.tiptext = L[tip]
        end
    end
    Set()
    refresh[#refresh + 1] = Set
    cb:SetScript("OnEnter", ShowTip)
    return cb
end

-- A button as wide as its text + 20, with the hint label next to it (the reload button and its hint).
local function CreateButton(parent, key, tip, x, y)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(25)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b.f = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.f:SetPoint("CENTER")
    b.f:SetText(L[key])
    b:SetWidth(b.f:GetStringWidth() + 20)
    b.tiptext = L[tip]
    b:SetScript("OnEnter", ShowTip)
    refresh[#refresh + 1] = function() b.f:SetText(L[key]) b.tiptext = L[tip] end
    return b
end

local function CreatePanel(key)
    local f = CreateFrame("Frame", RandomName(), UIParent)
    f:SetSize(260, 120)
    f:SetPoint("TOP")
    table.insert(UISpecialFrames, f:GetName())
    f.h = Text(f, "GameFontNormalLarge", key, 10, -8)
    return f
end

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", RandomName(), UIParent)
    f:SetSize(470, 440)
    f:SetPoint("CENTER")
    table.insert(UISpecialFrames, f:GetName())
    S.main = f
    if rawget(_G, "LEA_LANG") and LeaLangStand then       -- flow_lea_lang.py: its Language drop-down and list
        S.lang = LeaLangStand.Make({ kind = "maps", parent = f, saved = "LeaMapsDB", rows = LEA_LANG.rows })
    end
    S.brand =f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")       -- the addon's name: never L, stays
    S.brand:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
    S.brand:SetText(T.brand)
    S.title = MakeTx(f, T.title, 146, -40)
    S.reloadb = CreateButton(f, T.button, T.tip, 16, -420)
    S.hint = Text(f, "GameFontNormalSmall", T.hint, 120, -425)
    S.cb = MakeCB(f, T.cb, T.tip, true, 16, -100)
    S.cb2 = MakeCB(f, T.cb, T.tip, false, 225, -100)
    S.button = S.reloadb.f
    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Text(tab, "GameFontNormal", T.tab, 4, -2)
    S.tab = tab
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints(f)
    page.title = MakeTx(page, T.hid, 146, -40)
    page.cb = MakeCB(page, T.cb, T.tip, true, 16, -100)
    page:Hide()
    S.page = page
    f:Show()
    S.BuildTips()                       -- the private tooltips and the zone label (Tips.lua)
    -- a window of another addon in UISpecialFrames, with a text that looks the same
    local other = CreateFrame("Frame", "WobblyOtherAddonBoard", UIParent)
    other:SetSize(200, 40)
    other:SetPoint("LEFT")
    table.insert(UISpecialFrames, "WobblyOtherAddonBoard")
    S.otherText = other:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.otherText:SetPoint("TOPLEFT", other, "TOPLEFT", 6, -6)
    S.otherText:SetText(T.title)
    other:Show()
end

function S.Redraw()
    for _, f in ipairs(refresh) do f() end
    S.otherText:SetText(T.title)
end

function S.Late()
    if not S.late then
        S.late = CreatePanel(T.late)
        S.lateText = S.late.h
    end
    S.late:Show()
    return S.lateText
end

function S.Panel()                    -- one more config panel (each its own random name), shown
    local f = CreatePanel(T.late)
    f:Show()
    return f.h
end

-- An option panel made on a first click, as CreatePanel does: hidden, its own reload hint is a copy of the main one's
-- text as it shows now (GetText); shown by the caller.
function S.CopyPanel()
    local f = CreateFrame("Frame", RandomName(), UIParent)
    table.insert(UISpecialFrames, f:GetName())
    f:Hide()
    f:SetSize(470, 440)
    f:SetPoint("CENTER")
    local b = CreateFrame("Button", nil, f)
    b:SetSize(80, 25)
    b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 10)
    b.f = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    b.f:SetPoint("RIGHT", b, "LEFT", -10, 0)
    b.f:SetText(S.hint:GetText())
    return f, b.f
end

function S.ShowPage()
    S.page:Show()
    return S.page.title, S.page.cb
end

function S.Tip() ShowTip(S.cb2) end

function S.Print(text) DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) end
function S.FirstRun()                 -- "<word> |cff00ff00/ltm|r <sentence>": our word, a green command, our sentence
    DEFAULT_CHAT_FRAME:AddMessage(L[F.enter] .. " |cff00ff00/ltm|r " .. L[F.orClick], 1, .85, 0)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
