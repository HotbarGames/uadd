-- Harness stand-in for Leatrix Plus (not the addon), made-up English, shaped as the addon where UADD touches it:
--   * a private table of texts (L) that returns the key it is given; no global points to it, and it is never written;
--   * helpers that apply L inside (checkbox with a glued "*" and a reload note in its tip, text, button sized from its
--     text, panel, tab), each tip kept in .tiptext and read at hover;
--   * frames named at random each load ("F" and 16 letters), put in UISpecialFrames; a few fixed global frames; a
--     nameless page that is hidden until its menu button is used; a nameless settings canvas;
--   * Print: DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) with no prefix; its own language choice in
--     LeaPlusDB.AddonLanguage (a number; nil or 1 = Automatic).
-- S.T the made-up texts by role (the flow reads them; real English is fed at run time by flow_lp.py)
-- S.Late() a panel made after login; S.Hover(frame) the tooltip a frame shows; S.Print(text), S.PrintQuest(title, id)
-- S.Redraw() every text set again; S.ShowPage(n) the hidden page; S.CopyPanel() a panel whose label copies the main
-- reload note (S.reload); S.TokenRow(token) a minimap list row with a typed name; S.SearchBox() its search box
local ADDON, LP = ...
UISpecialFrames = UISpecialFrames or {}
LeaPlusDB = LeaPlusDB or {}

local L = setmetatable({}, { __index = function(_, key) return key end })
LP.L = L

local S = {}
Leatrix_PlusStandIn = S
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo", cb = "Wibble the doohickey", note = "Needs a gizmo reboot.",
    hid = "Hidden wobble page", info = "Wobbly info card", cvs = "Wobbly canvas line", quest = "Wobbled.",
    card = "Wobbly card line", label = "Wobbly rate", reload = "Wobble reload wanted." }
local T = S.T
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

-- A checkbox: its label (with a glued "*" when a reload is needed) and its tip (with the reload note glued after "|n|n* ").
local function MakeCB(parent, caption, tip, reload, x, y)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.f = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cb.f:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    local function Set()
        if reload then
            cb.f:SetText(L[caption] .. "*")
            cb.tiptext = L[tip] .. "|n|n* " .. L[T.note]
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

-- A button as wide as its text and 20.
local function CreateButton(parent, key, tip, x, y)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(22)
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
S.CreateButton = CreateButton

local function CreatePanel(key)
    local f = CreateFrame("Frame", RandomName(), UIParent)
    f:SetSize(260, 120)
    f:SetPoint("TOP")
    table.insert(UISpecialFrames, f:GetName())
    f.h = Text(f, "GameFontNormal", key, 10, -8)
    return f
end

-- the main panel, made when this file loads (before UADD's module, as the addon does): a random name, a title text
-- that is the addon's name (`mt`)
S.early = CreateFrame("Frame", RandomName(), UIParent)
table.insert(UISpecialFrames, S.early:GetName())
S.early:Hide()

function S.Build()
    if S.main then return end
    -- the main panel: pages are nameless children, page 1 stays hidden until its menu button is used
    local f = S.early
    f:SetSize(570, 370)
    f:SetPoint("CENTER")
    f.mt = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    f.mt:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
    f.mt:SetText("Leatrix Plus")
    S.main = f
    if rawget(_G, "LEA_LANG") and LeaLangStand then       -- flow_lea_lang.py: its Language drop-down and list
        S.lang = LeaLangStand.Make({ kind = "plus", parent = f, saved = "LeaPlusDB", rows = LEA_LANG.rows })
    end
    S.title =MakeTx(f, T.title, 146, -16)
    S.button = CreateButton(f, T.button, T.tip, 16, -60).f
    S.cb = MakeCB(f, T.cb, T.tip, true, 16, -100)
    S.cb2 = MakeCB(f, T.cb, T.tip, false, 200, -100)
    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Text(tab, "GameFontNormal", T.tab, 4, -2)
    S.tab = tab
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints(f)
    page.title = MakeTx(page, T.hid, 146, -16)
    page.cb = MakeCB(page, T.cb, T.tip, true, 16, -100)
    page:Hide()
    S.page = page
    -- its reload note, as the addon's main panel has it (a GameFontNormalSmall label by its reload button)
    S.reload = Text(f, "GameFontNormalSmall", T.reload, 300, -330)
    f:Show()
    -- fixed global names
    local info = CreateFrame("Frame", "LeaPlusGlobalInfoButton", UIParent)
    info:SetSize(200, 60)
    info:SetPoint("BOTTOM")
    S.infoText = Text(info, "GameFontNormal", T.info, 6, -6)
    info:Show()
    S.infoFrame = info
    -- a window of another addon in UISpecialFrames, with a text that looks the same
    local other = CreateFrame("Frame", "WobblyOtherAddonBoard", UIParent)
    other:SetSize(200, 40)
    other:SetPoint("LEFT")
    table.insert(UISpecialFrames, "WobblyOtherAddonBoard")
    S.otherText = other:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.otherText:SetPoint("TOPLEFT", other, "TOPLEFT", 6, -6)
    S.otherText:SetText(T.title)
    other:Show()
    -- its settings canvas (nameless) with the game's Settings list
    local canvas = CreateFrame("Frame")
    canvas.name = "Leatrix Plus"
    S.canvasText = MakeTx(canvas, T.cvs, 16, -16)
    S.canvas = canvas
    if Settings and Settings.RegisterCanvasLayoutCategory then
        pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Leatrix Plus")
    end
end

-- its info card (made when first used, after login): game names and values, left English on purpose
function S.Card()
    if not S.card then
        local card = CreateFrame("Frame", "LeaPlusGlobalInfoCard", S.infoFrame)   -- under a walked frame: only the skip keeps it
        card:SetSize(200, 20)
        card:SetPoint("BOTTOMLEFT", S.infoFrame, "BOTTOMLEFT", 0, 0)
        S.cardText = Text(card, "GameFontNormal", T.card, 6, -6)
        S.card = card
    end
    S.card:Show()
    return S.cardText
end

function S.Redraw()
    for _, f in ipairs(refresh) do f() end
    S.tab.fs:SetText(L[T.tab])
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

-- An option panel made on a first click, as its CreatePanel does: made hidden, its own reload button gets a new
-- GameFontNormalSmall label that copies the main reload note's text as it shows now (GetText); shown by the caller.
function S.CopyPanel()
    local f = CreateFrame("Frame", RandomName(), UIParent)
    table.insert(UISpecialFrames, f:GetName())
    f:Hide()
    f:SetSize(570, 370)
    f:SetPoint("CENTER")
    local b = CreateFrame("Button", nil, f)
    b:SetSize(80, 25)
    b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 10)
    b.f = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    b.f:SetPoint("RIGHT", b, "LEFT", -10, 0)
    b.f:SetText(S.reload:GetText())
    return f, b.f
end

-- A row of its minimap button list under "not loaded": the name the player typed, in the row's `text`.
function S.TokenRow(token)
    local row = CreateFrame("Frame", nil, S.main)
    row:SetSize(200, 20)
    row:SetPoint("TOPLEFT", S.main, "TOPLEFT", 16, -200)
    row.entryToken = token
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.text:SetPoint("LEFT")
    row.text:SetText(token)
    row:Show()
    return row.text
end

-- Its options search box (an InputBoxTemplate text box on the main page) with a hint label in it (.ph, its own
-- FontString), set from L once; the typed text is the box's own.
function S.SearchBox()
    if not S.eb then
        local eb = CreateFrame("EditBox", nil, S.main, "InputBoxTemplate")
        eb:SetSize(150, 24)
        eb:SetPoint("TOPRIGHT", S.main, "TOPRIGHT", -16, -16)
        eb:SetAutoFocus(false)
        eb.ph = eb:CreateFontString(nil, "ARTWORK", "GameFontDisable")
        eb.ph:SetPoint("LEFT", 4, 0)
        eb.ph:SetText(L[T.title])
        S.eb = eb
    end
    return S.eb
end

function S.ShowPage()
    S.page:Show()
    return S.page.title, S.page.cb
end

function S.Tip() ShowTip(S.cb2) end

INVTYPE_HEAD, INVTYPE_FEET = INVTYPE_HEAD or "Head", INVTYPE_FEET or "Feet"       -- the game's
INVTYPE_WEAPONMAINHAND = INVTYPE_WEAPONMAINHAND or "Main Hand"
function S.SlotTip(slot, right)                   -- its durability tooltip: a title and one slot
    GameTooltip:SetOwner(S.cb, "ANCHOR_RIGHT")
    GameTooltip:AddLine("x")
    GameTooltip:AddDoubleLine(slot, right, 1, 1, 1, 1, 1, 1)
    GameTooltip:Show()
end
function S.Print(text) DEFAULT_CHAT_FRAME:AddMessage(L[text], 1, .85, 0) end
function S.PrintQuest(name, id)
    DEFAULT_CHAT_FRAME:AddMessage(name .. " (" .. id .. "):|cffffffff " .. L[T.quest], 1, .85, 0)
end

function S.PrintValue(value)          -- "<text>: |cffffffff<value>", a status line with a value in white
    DEFAULT_CHAT_FRAME:AddMessage(L[T.label] .. ": |cffffffff" .. value, 1, .85, 0)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
