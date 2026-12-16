-- Harness stand-in for Leatrix Sounds (not the addon), made-up English, shaped as the addon where UADD touches it:
--   * a private table of texts (L) that returns the key it is given; no global points to it, and it is never written;
--   * one main panel (PageF) with a random name ("F" and 16 letters) in UISpecialFrames; every other window is a
--     nameless child of it: labels, a results header ("|cffffffaa<N> <word>"), sound rows (a path, read back by
--     GetText), a heading row (colour code), one help string glued from pieces ("|r|n", "|n|n", gold colour) that is
--     set again on every click, a role line joined by ", ", a menu hidden until its button is used;
--   * a window of another addon in UISpecialFrames with the same English; a settings canvas (nameless);
--   * Print: DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) with no prefix; raw kit and track lines;
--   * its own language choice in LeaSoundsDB.AddonLanguage (a number; nil or 1 = Automatic).
-- S.T the made-up texts by role (the flow reads them; real English is fed at run time by flow_ls.py)
-- S.Late() a panel made after login (random name); S.LateChild() a nameless label under the main panel made later
-- S.Print(text) S.PrintKit(n, count) S.PrintTrack(path); S.Redraw() every text set again; S.SetHelp() the help again
-- S.ShowMenu() the hidden menu; S.SetResults(n) the header; S.Roles(a, b) the role line
UISpecialFrames = UISpecialFrames or {}
LeaSoundsDB = LeaSoundsDB or {}

local L = setmetatable({}, { __index = function(_, key) return key end })

local S = {}
Leatrix_SoundsStandIn = S
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", hid = "Hidden wobble menu", child = "Wobbly late label", cvs = "Wobbly canvas line",
    h1 = "Wobble facts", b1 = "Plonk the gizmo twice.", h2 = "Gizmo tips", b2 = "Wibble when ready.",
    h3 = "Doohickey rules", b3 = "Never plonk alone.", role1 = "Wobble", role2 = "Plonk", role3 = "Doohickey",
    results = "wobbles", result = "wobble", resultsT = "%d wobbles", kit = "Wobble kit", sounds = "%d plonks",
    track1 = "wobble/plonk/gizmo_01.ogg #101", track2 = "wobble/plonk/gizmo_02.ogg #102", head = "Plonk group" }
local T = S.T
local refresh = {}

local CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local function RandomName()
    local t = { "F" }
    for i = 2, 17 do local k = math.random(#CHARS) t[i] = CHARS:sub(k, k) end
    return table.concat(t)
end
S.RandomName = RandomName

local function Text(parent, font, build, x, y)      -- build(): the text, set again on Redraw
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local function Set() fs:SetText(build()) end
    Set()
    refresh[#refresh + 1] = Set
    return fs
end
local function Key(key, ...) return function() return L[key] end end

local GOLD = "|cffffd200"
local function HelpString()
    return GOLD .. L[T.h1] .. "|r|n" .. L[T.b1] .. "|n|n" .. GOLD .. L[T.h2] .. "|r|n" .. L[T.b2] .. "|n|n"
        .. GOLD .. L[T.h3] .. "|r|n" .. L[T.b3]
end
S.HelpString = HelpString

local count = 3
local roles = { T.role1, T.role2 }
local function RoleString()
    local t = {}
    for i, r in ipairs(roles) do t[i] = L[r] end
    return table.concat(t, ", ")
end
local function ResultsString() return "|cffffffaa" .. count .. " " .. L[count == 1 and T.result or T.results] end

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", RandomName(), UIParent)    -- PageF
    f:SetSize(570, 370)
    f:SetPoint("CENTER")
    table.insert(UISpecialFrames, f:GetName())
    S.main = f
    if rawget(_G, "LEA_LANG") and LeaLangStand then       -- flow_lea_lang.py: its Language drop-down and list
        S.lang = LeaLangStand.Make({ kind = "sounds", parent = f, saved = "LeaSoundsDB", rows = LEA_LANG.rows })
    end
    S.title = Text(f, "GameFontNormal", Key(T.title), 146, -16)
    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Text(tab, "GameFontNormal", Key(T.tab), 4, -2)
    S.tab = tab
    local b = CreateFrame("Button", nil, f)
    b:SetSize(120, 22)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -60)
    b.f = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.f:SetPoint("CENTER")
    b.f:SetText(L[T.button])
    refresh[#refresh + 1] = function() b.f:SetText(L[T.button]) end
    S.button = b.f
    S.results = Text(f, "GameFontNormal", ResultsString, 300, -16)
    S.roles = Text(f, "GameFontHighlight", RoleString, 16, -90)
    -- sound rows: a path is the row's text, read back by GetText; a heading row has a colour code
    S.rows = {}
    for i, key in ipairs({ "track1", "track2" }) do
        local row = CreateFrame("Button", nil, f)
        row:SetSize(300, 18)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -120 - i * 20)
        row.f = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightLeft")
        row.f:SetPoint("LEFT")
        row.f:SetText(T[key])
        S.rows[i] = row.f
    end
    local head = CreateFrame("Button", nil, f)
    head:SetSize(300, 18)
    head:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -120)
    S.head = Text(head, "GameFontNormal", function() return GOLD .. L[T.head] end, 0, 0)
    -- the help, one string, set again on every click
    local help = CreateFrame("Frame", nil, f)
    help:SetSize(300, 150)
    help:SetPoint("TOPLEFT", f, "TOPLEFT", 280, -60)
    S.help = help:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    S.help:SetPoint("TOPLEFT")
    S.help:SetWidth(280)
    S.help:SetText(HelpString())
    -- a menu hidden until its button is used (the walk finds it on show)
    local menu = CreateFrame("Frame", nil, f)
    menu:SetAllPoints(f)
    menu.title = Text(menu, "GameFontNormal", Key(T.hid), 146, -300)
    menu:Hide()
    S.menu = menu
    f:Show()
    -- a window of another addon in UISpecialFrames, with a text that looks the same
    local other = CreateFrame("Frame", "WobblyOtherAddonBoard", UIParent)
    other:SetSize(200, 40)
    other:SetPoint("LEFT")
    table.insert(UISpecialFrames, "WobblyOtherAddonBoard")
    S.otherText = other:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.otherText:SetPoint("TOPLEFT", other, "TOPLEFT", 6, -6)
    S.otherText:SetText(T.title)
    other:Show()
    -- its settings canvas (nameless)
    local canvas = CreateFrame("Frame")
    canvas.name = "Leatrix Sounds"
    S.canvasText = Text(canvas, "GameFontNormal", Key(T.cvs), 16, -16)
    S.canvas = canvas
    if Settings and Settings.RegisterCanvasLayoutCategory then
        pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Leatrix Sounds")
    end
end

function S.Redraw()
    for _, f in ipairs(refresh) do f() end
    S.help:SetText(HelpString())
    S.otherText:SetText(T.title)
end

function S.SetHelp() S.help:SetText(HelpString()) end    -- as a checkbox click does
function S.SetResults(n) count = n S.results:SetText(ResultsString()) end
function S.Roles(...) roles = { ... } S.roles:SetText(RoleString()) end

function S.ShowMenu()
    S.menu:Show()
    return S.menu.title
end

function S.LateChild()                  -- a nameless label under the main panel, made after the first walk
    local f = CreateFrame("Frame", nil, S.main)
    f:SetSize(200, 20)
    f:SetPoint("BOTTOMLEFT", S.main, "BOTTOMLEFT", 16, 40)
    local fs = Text(f, "GameFontNormal", Key(T.child), 0, 0)
    f:Show()
    return fs
end

function S.Late()                       -- one more panel with its own random name, in UISpecialFrames
    if not S.late then
        local f = CreateFrame("Frame", RandomName(), UIParent)
        f:SetSize(260, 120)
        f:SetPoint("TOP")
        table.insert(UISpecialFrames, f:GetName())
        S.late = f
        S.lateText = Text(f, "GameFontNormal", Key(T.late), 10, -8)
    end
    S.late:Show()
    return S.lateText
end

function S.Panel()                      -- a new panel each call (for the combat step)
    local f = CreateFrame("Frame", RandomName(), UIParent)
    f:SetSize(260, 120)
    f:SetPoint("TOP")
    table.insert(UISpecialFrames, f:GetName())
    local fs = Text(f, "GameFontNormal", Key(T.late), 10, -8)
    f:Show()
    return fs
end

function S.Popup()                      -- a nameless pop-up on UIParent with a nameless button, as its language list
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(196, 60)
    f:SetPoint("CENTER")
    local b = CreateFrame("Button", nil, f)
    b:SetSize(180, 20)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -8)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("LEFT")
    fs:SetText(L[T.late])
    f:Show()
    return fs
end
function S.AddLine(text) DEFAULT_CHAT_FRAME:AddMessage(text) end   -- a raw line from this file

function S.Print(text) DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) end
function S.PrintKit(n, c)               -- "<kit> <n> (<c> plonks)", a raw line, not through Print
    DEFAULT_CHAT_FRAME:AddMessage(L[T.kit] .. " " .. n .. " (" .. string.format(L[T.sounds], c) .. ")")
end
function S.PrintTrack(path) DEFAULT_CHAT_FRAME:AddMessage(path) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
