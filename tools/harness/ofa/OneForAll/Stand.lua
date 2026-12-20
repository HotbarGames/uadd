-- Harness stand-in for OneForAll (not the addon): a few of its global frame names, made-up English.
-- Shaped as the addon where UADD_OneForAll looks: the addon table is _G.OneForAll (FLT), its chat lines go through
-- FLT.Msg (DEFAULT_CHAT_FRAME:AddMessage with its coloured name, never print), its language is FLT.Language()
-- from OneForAllDB.language ("game": the client's), and the player's profiles are OneForAllDB.profiles[name].
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_ofa.py)
-- S.Late()   one of its named windows made after login; S.Pin() a map pin (game names: left alone)
-- S.Tip()    GameTooltip lines from this file (S.Row(): T.tip and T.right as one row of two sides); S.Say(text) one chat line; S.Redraw() every text set again
local ADDON, FLT = ...
_G[ADDON] = FLT
FLT.DISPLAY_NAME = "OneForAll"
FLT.LANGUAGES = { { key = "enUS" }, { key = "deDE" }, { key = "frFR" }, { key = "esES" }, { key = "ptBR" } }
FLT.DUNGEONS = {}

OneForAllDB = OneForAllDB or {}
OneForAllDB.profiles = OneForAllDB.profiles or { Zorp = {} }

-- The game's font objects its frames use, at the client's own sizes (lesson 5 again, 2026-12-20: a stand-in that drew
-- GameFontNormalLarge at the harness's default 12 measured its buff card title at 110 where the client drew about 180)
for name, size in pairs({ GameFontNormalLarge = 16, GameFontHighlightLarge = 16, GameFontNormal = 12,
    GameFontHighlight = 12, GameFontNormalSmall = 10, GameFontHighlightSmall = 10, GameFontDisableSmall = 10 }) do
    if not rawget(_G, name) then CreateFont(name):SetFont("Fonts\\FRIZQT__.TTF", size, "") end
end

function FLT.Language()
    local lang = OneForAllDB.language or "game"
    if lang == "game" then lang = GetLocale() end
    for _, l in ipairs(FLT.LANGUAGES) do if l.key == lang then return lang end end
    return "enUS"
end

function FLT.Msg(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccff" .. tostring(FLT.DISPLAY_NAME or "OneForAll") .. ":|r " .. tostring(text))
end

local S = {}
OneForAllStandIn = S
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    pin = "Gizmo pin", say = "Gizmo plonked", tip = "Click to plonk a gizmo", profile = "Zorp" }

local function Label(parent, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", "OneForAllFrame", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    S.main = f
    S.title = Label(f, S.T.title, -8)
    local tab = CreateFrame("Button", "OneForAllFrameTab1", f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Label(tab, S.T.tab, -2)
    S.tab = tab
    S.button = Label(f, S.T.button, -40)
    S.profile = Label(f, S.T.profile, -70)          -- the chosen profile's name, as the player typed it
    f:Show()
end

function S.Redraw()
    S.title:SetText(S.T.title)
    S.tab.fs:SetText(S.T.tab)
    S.button:SetText(S.T.button)
    S.profile:SetText(S.T.profile)
end

function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "OneForAllWelcome", UIParent)     -- its welcome window: made on first open
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, S.T.late, -8)
    end
    S.late:Show()
    return S.lateText
end

function S.Pin()
    if not S.pin then
        local f = CreateFrame("Frame", "OneForAllMapPin1", S.main)       -- inside a walked window, so only the skip keeps it
        f:SetSize(20, 20)
        f:SetPoint("BOTTOM")
        S.pin = f
        S.pinText = Label(f, S.T.pin, -2)
    end
    S.pin:Show()
    return S.pinText
end

-- Its news window, made later inside a walked window, with a word that is ours on the main window's button.
function S.News()
    if not S.news then
        local f = CreateFrame("Frame", "OneForAllWhatsNew", S.main)
        f:SetSize(20, 20)
        f:SetPoint("TOP")
        S.news = f
        S.newsText = Label(f, S.T.button, -2)
    end
    S.news:Show()
    return S.newsText
end

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end

function S.Row()                                  -- a row of two sides, as its BiS rows (QoL.BisLines, 6.7.1)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddDoubleLine(S.T.tip, S.T.right)
    GameTooltip:Show()
end

function S.Say(text) FLT.Msg(text) end

-- Its "small caps" title (UI/Widgets.lua UI.SmallCaps, 6.3.0), the same shape: a holder frame, one font string per
-- letter group (a big first letter, the rest in capitals by UI.Upper), each font set by hand. Callers call it through
-- the table (UI.SmallCaps(...)) at the time they build, then place the holder.
FLT.UI = FLT.UI or {}
local UI = FLT.UI
function UI.Upper(s) return (s:upper()) end
-- Its pieces measured as the client draws them: the harness's glyph table (wow_glyphs.lua: the client's own widths of
-- each letter in the piece's file, at its size).
function UI.SmallCaps(parent, text, big, small, color, template)
    local holder = CreateFrame("Frame", nil, parent)
    local total, gap = 0, math.floor(small * 0.35 + 0.5)
    local function add(str, size, spacing)
        local fs = holder:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
        local font, _, flags = fs:GetFont()
        if font then fs:SetFont(font, size, flags) end
        fs:SetText(str)
        fs:SetTextColor(unpack(color))
        total = total + spacing
        fs:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", total, 0)
        total = total + (fs:GetStringWidth() or 0)
    end
    local first = true
    for word in tostring(text):gmatch("%S+") do
        local head = word:match("^[\1-\127\192-\255][\128-\191]*") or word:sub(1, 1)
        add(UI.Upper(head), big, first and 0 or gap)
        if #word > #head then add(UI.Upper(word:sub(#head + 1)), small, 0) end
        first = false
    end
    holder:SetSize(math.max(1, total), big + 2)
    return holder
end
S.SmallCaps = UI.SmallCaps          -- its own function, for the flow's "off gives it back" check (lesson 37)

-- Its zone level on the world map (UI/MapButton.lua zoneLevel, 6.18): a nameless 1x1 frame on the map's scroll
-- frame, made on first use, its font set by hand (outlined), its text set at each map change, map open and setting
-- toggle; no level: hidden. fmt: its L["Level %s"], fed by the flow (flow_ofa_born.lua).
local zoneText
function S.ZoneLevel(fmt, lo, hi)
    if not lo then if zoneText then zoneText:Hide() end return zoneText end
    if not zoneText then
        if not rawget(_G, "GameFontNormalLarge") then CreateFont("GameFontNormalLarge"):SetFont("Fonts\\FRIZQT__.TTF", 16, "") end
        local parent = WorldMapFrame.ScrollContainer or WorldMapFrame
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(1, 1) f:SetFrameStrata("HIGH") f:SetFrameLevel(510)
        f:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -12, -10)
        zoneText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        zoneText:SetPoint("TOPRIGHT")
        local font, size = zoneText:GetFont()
        if font then zoneText:SetFont(font, size or 15, "OUTLINE") end
    end
    zoneText:SetText(string.format(fmt, lo == hi and tostring(lo) or (lo .. " - " .. hi)))
    zoneText:Show()
    return zoneText
end

-- Its craft timer over the cast bar (QoLExtras.lua makeLabel): a nameless 200x16 frame on UIParent, its text set
-- each quarter second. fmt: its L["%d left - %d:%02d"], fed by the flow.
local craft
function S.CraftLeft(fmt, n, left)
    if not craft then
        craft = CreateFrame("Frame", nil, UIParent)
        craft:SetSize(200, 16) craft:SetFrameStrata("HIGH")
        craft.text = craft:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        craft.text:SetPoint("CENTER")
    end
    craft.text:SetText(string.format(fmt, n, math.floor(left / 60), math.floor(left % 60)))
    craft:Show()
    return craft.text
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
