-- Harness stand-in for WoW Fitness (not the addon): the same global frame names and shapes, made-up English only
-- (the real addon has no licence; no bulk English here). It builds, as the real one does:
--   WoWFitnessMainFrame (made on FIRST OPEN, lazily): heading, 5 sidebar tab buttons, a button, a checkbox, a footer,
--     the Hall of Fame label (set once, never refreshed), a Settings edit box with its hint, a dropdown button, a
--     custom-exercise row (the player's own text), the preset button (a saved name)
--   WoWFitnessQuickPanel: title, an exercise line, the preset button, a quote
--   WoWFitnessAlertAnchor: 3 big FontStrings (GameFontNormalHuge) with one glued exercise line
--   a minimap tooltip (GameTooltip lines from this file), a StaticPopup dialog, a MenuUtil menu, chat prints
-- S.T          the made-up texts by role (the flow reads them; real English is fed at run time by flow_wfit.py)
-- S.Open()     open the main window (made on the first call)   S.Quick()  the quick panel   S.Alert()  the alert line
-- S.Redraw()   the texts the real addon sets again on each ns:Fire(); the set-once ones stay (lesson 15)
-- S.Tip()/S.MinimapTip()  GameTooltip lines from this file   S.Popup()  its dialog   S.Menu()  its menu
-- S.Say(text) one print with its prefix   S.Help() the bare help lines (two leading spaces, no prefix)
-- S.Line(...) the glued exercise line:  label .. ": " .. part (" + " part)*   part = amount .. unit .. name [(note)]
-- S.Custom(name) a custom exercise the player typed (shown as typed)
local S = {}
WoWFitnessStandIn = S
S.PREFIX = "|cffF2C44CWoW Fitness:|r "            -- the real prefix shape (colour inside, a space after the colon)
S.T = {
    title = "Wobbly gizmo board", hof = "Wobbly hall of plonk", button = "Plonk the gizmo", check = "Plonk when wobbly",
    hint = "Type a gizmo name", drop = "Wobble mode", foot = "Plonked today", qtitle = "Quick plonk",
    quote = "Plonk early, wobble late", popup = "Really plonk all gizmos?", menutitle = "Pause plonking",
    menu1 = "Plonk for an hour", menu2 = "Plonk until tomorrow", late = "Wobbly late gizmo", say = "Gizmo plonked",
    tip = "Click to plonk a gizmo", mtip = "Wobble pending", mhint = "Right-click to open the gizmo board",
    ev = "Wibble hit", ex1 = "gizmo lift", ex2 = "plonk squat", note = "per wobble", preset = "Default",
    tab1 = "Plonk tab", tab2 = "Wobble tab", tab3 = "Gizmo tab", tab4 = "Quix tab", tab5 = "Zonk tab",
}
S.TABS = { "tab1", "tab2", "tab3", "tab4", "tab5" }
S.CUSTOM = "Sprocket spin"          -- what the player typed (ASCII, as the real addon keeps it)
-- WoWFitnessDB: the real addon saves its preset name in English (db.presets[1].name) and shows it raw (lesson 14)
WoWFitnessDB = WoWFitnessDB or { presets = { { name = S.T.preset } } }
S.db = WoWFitnessDB
-- _G.WoWFitness = its ns (Core.lua 3): the language it draws, and C.EXERCISES with the player's own exercise in it
-- (custom = true, its name as typed), as the real one keeps them; customVersion goes up by 1 at each change of them
-- (Core's LoadCustomExercises).
WoWFitness = { lang = "enUS", customVersion = 1,
    C = { EXERCISES = { CUSTOM_1 = { name = S.CUSTOM, unit = "reps", custom = true } } } }

local function Label(parent, text, y, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

local function Button(parent, name, text, y, w)
    local b = CreateFrame("Button", name, parent)
    b:SetSize(w or 120, 22)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")     -- a label that inherits a game font object
    b.fs:SetPoint("CENTER")
    b.fs:SetText(text)
    return b
end

-- The glued exercise line (Core's FormatExercise shape): amount, then unit letters, a space, the name, a note.
function S.Part(amount, unit, name, note)
    return amount .. (unit or "") .. " " .. name .. (note and (" (" .. note .. ")") or "")
end
function S.Line(label, parts) return label .. ": " .. table.concat(parts, " + ") end
function S.Standard()
    local T = S.T
    return S.Line(T.ev, { S.Part(20, "s", T.ex1), S.Part(3, "", T.ex2, T.note) })
end
function S.Custom(name)
    S.CUSTOM = name or S.CUSTOM
    WoWFitness.C.EXERCISES.CUSTOM_1.name = S.CUSTOM
    WoWFitness.customVersion = WoWFitness.customVersion + 1
    if S.crow then S.crow:SetText(S.CUSTOM) end
    return S.CUSTOM
end

-- ── main window, made on first open ───────────────────────────────────────────────────────────

function S.Open()
    if not S.main then
        local T = S.T
        local f = CreateFrame("Frame", "WoWFitnessMainFrame", UIParent)
        f:SetSize(600, 420)
        f:SetPoint("CENTER")
        S.main = f
        S.title = Label(f, T.title, -8)
        S.tabs = {}
        for i, role in ipairs(S.TABS) do
            local tab = Button(f, "WoWFitnessMainTab" .. i, T[role], -30 - 24 * i, 158)
            S.tabs[i] = tab
        end
        S.button = Button(f, "WoWFitnessMainButton", T.button, -170, 120)
        S.check = CreateFrame("CheckButton", "WoWFitnessMainCheck", f)
        S.check:SetSize(24, 24)
        S.check:SetPoint("TOPLEFT", f, "TOPLEFT", 200, -170)
        S.check.text = S.check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        S.check.text:SetPoint("LEFT", S.check, "RIGHT", 4, 0)
        S.check.text:SetText(T.check)
        S.check.text:SetFontObject("GameFontHighlightSmall")           -- SetFontObject after the text (Widgets 119)
        S.hof = Label(f, T.hof, -200)                                 -- Hall of Fame: set once, never refreshed
        S.drop = Button(f, "WoWFitnessMainDrop", T.drop, -230, 140)
        S.edit = CreateFrame("EditBox", "WoWFitnessMainEdit", f)
        S.edit:ClearFocus()                  -- a new edit box must not hold the keyboard (it would block the hold key)
        S.edit:SetSize(180, 20)
        S.edit:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -260)
        S.edit.hint = S.edit:CreateFontString(nil, "OVERLAY", "GameFontDisable")   -- the placeholder (Settings 413)
        S.edit.hint:SetPoint("LEFT", S.edit, "LEFT", 4, 0)
        S.edit.hint:SetText(T.hint)
        local row = CreateFrame("Frame", nil, f)                       -- a My exercises row (Settings CustomRow)
        row:SetSize(300, 24)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -290)
        row.swatch = row:CreateTexture(nil, "ARTWORK")
        row.name = Label(row, S.CUSTOM, 0)                             -- a custom exercise name: the player's text
        S.crow = row.name
        -- The Settings event dropdown's button (Settings 175-176): an exercise's bare name, in a plain label
        S.evdrop = Button(f, "WoWFitnessMainEventDrop", S.CUSTOM, -350, 140)
        local prow = CreateFrame("Frame", nil, f)                      -- the preset row: its dropdown (.dd), Rename
        prow:SetSize(300, 24)
        prow:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -320)
        S.preset = Button(prow, "WoWFitnessMainPreset", S.db.presets[1].name, 0, 140)   -- a saved name, shown raw
        prow.dd, prow.rename = S.preset, CreateFrame("Button", nil, prow)
        S.foot = Label(f, T.foot, -380)
    end
    S.main:Show()
    return S.main
end

-- ── quick panel ───────────────────────────────────────────────────────────────────────────────

function S.Quick()
    if not S.quick then
        local T = S.T
        local f = CreateFrame("Frame", "WoWFitnessQuickPanel", UIParent)
        f:SetSize(240, 200)
        f:SetPoint("RIGHT")
        S.quick = f
        S.qtitle = Label(f, T.qtitle, -8)
        S.qline = Label(f, S.Standard(), -30, "GameFontHighlightSmall")     -- redrawn on each Fire
        S.qpreset = Button(f, "WoWFitnessQuickPreset", S.db.presets[1].name, -60, 140)
        S.qquote = Label(f, T.quote, -100, "GameFontDisable")                -- set once (C.QUOTE)
    end
    S.quick:Show()
    return S.quick
end

-- ── alert ─────────────────────────────────────────────────────────────────────────────────────

function S.Alert(line)
    if not S.alert then
        local f = CreateFrame("Frame", "WoWFitnessAlertAnchor", UIParent)
        f:SetSize(400, 90)
        f:SetPoint("TOP", UIParent, "TOP", 0, -80)
        S.alert = f
        S.alines = {}
        for i = 1, 3 do S.alines[i] = Label(f, "", -26 * (i - 1), "GameFontNormalHuge") end
    end
    S.alines[1]:SetText(line or S.Standard())
    S.alert:Show()
    return S.alines[1]
end

-- ── redraw: what the real addon sets again on each ns:Fire() (footer, rows, quick panel) ─────

function S.Redraw()
    if S.foot then S.foot:SetText(S.T.foot) end
    if S.qline then S.qline:SetText(S.Standard()) end
    if S.alines then S.alines[1]:SetText(S.Standard()) end
    if S.crow then S.crow:SetText(S.CUSTOM) end
end

-- ── a window made after the main one (a named window made later) ─────────────────────────────

function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", nil, S.Open())     -- a tab page built at its first view, after login (nameless)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, S.T.late, -8)
    end
    S.late:Show()
    return S.lateText
end

-- ── tooltips (from this file: the module reads the stack) ─────────────────────────────────────

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end
function S.MinimapTip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("WoW Fitness")                  -- the addon's name: stays
    GameTooltip:AddLine(S.T.mtip)
    GameTooltip:AddLine(S.T.mhint)
    GameTooltip:Show()
end

-- ── a dialog (made at file load: its text is set once) and a menu ─────────────────────────────

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["WOWFITNESS_RESET"] = { text = S.T.popup, button1 = "Yes", button2 = "No", timeout = 0 }
function S.Popup() return StaticPopup_Show("WOWFITNESS_RESET") end
function S.Menu()
    local T = S.T
    return MenuUtil.CreateContextMenu(S.Quick(), function(_, root)
        root:CreateTitle(T.menutitle)
        root:CreateButton(T.menu1, function() end)
        root:CreateButton(T.menu2, function() end)
    end)
end

-- ── chat ──────────────────────────────────────────────────────────────────────────────────────

function S.Say(text) print(S.PREFIX .. text) end
function S.Help()                                       -- 7 bare lines in the real addon: two leading spaces, no prefix
    print("  " .. S.T.say)
end
