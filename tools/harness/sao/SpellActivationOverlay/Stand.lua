-- Harness stand-in for SpellActivationOverlay 3.1.5 (not the addon): its options panel as the real one is shaped, made-up English.
-- Real shapes kept: the global panel and its named children ($parentSpellAlert*Slider, ...TestButton), the unnamed class
-- CheckButtons (panel.additionalCheckboxes.alert / .glow, each with .Text) built on the FIRST OnShow, their label built
-- as " " .. "|T<icon>:0|t " .. spell name .. " (" .. words .. ")" and set again on every enable toggle, a dropdown, two
-- StaticPopupDialogs made lazily on the first ask, and the print lines (Info: one colour code around "SAO: " .. text).
-- Its own namespace is private: nothing here is a global but the panel, the popups and SpellActivationOverlayStandIn.
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_sao.py)
-- S.Open()   the first open of the panel: builds the class checkboxes and the dropdown (the late part); returns the first label
-- S.Late()   the same (a name the flow keeps); S.Tip() GameTooltip lines from this file; S.Say(text) one Info print
-- S.Ask(which) a popup, made on the first ask; S.Toggle(cb, on) the addon's enable toggle: the label is set again
local S = {}
SpellActivationOverlayStandIn = S
S.PREFIX = "|cff00ccffSAO: "
S.POST = "|r"
S.T = { title = "Wobbly gizmo board", tab = "Plonk Factor", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo", pop = "The gizmo clashes with plonking", none = "Nothing",
    dropdown = "Only for gizmos" }
S.SPELLS = { known = "Wobble Bolt", glow = "Gizmo Strike", other = "Zorp Surge" }   -- the stand-in's made-up spell names
S.WORD = "Plonk Up"                                   -- a made-up word of its own, put in parentheses
S.ICON = "|T135809:0|t "

local function Label(parent, text, y, name)
    local fs = parent:CreateFontString(name, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

-- The label the way options/overlayoptions.lua builds it: " " .. icon+name, then " (" .. words .. ")" each.
function S.LabelText(name, ...)
    local text = " " .. S.ICON .. name
    for _, w in ipairs({ ... }) do text = text .. " (" .. w .. ")" end
    return text
end
-- The glow form (glowoptions.lua): " " .. talent .. " +" .. " " .. spell [ " (" .. words .. ")" ].
function S.GlowText(talent, spell, ...)
    local text = " " .. S.ICON .. talent .. " + " .. S.ICON .. spell
    for _, w in ipairs({ ... }) do text = text .. " (" .. w .. ")" end
    return text
end

-- name: the stand-in's labels by role; each {kind, text(), cb}
function S.Labels()
    local K, G, O, W = S.SPELLS.known, S.SPELLS.glow, S.SPELLS.other, S.WORD
    return {
        { id = "known", kind = "alert", text = S.LabelText(K) },
        { id = "words", kind = "alert", text = S.LabelText(K, W) },
        { id = "glow", kind = "glow", text = S.LabelText(G) },
        { id = "glow2", kind = "glow", text = S.GlowText(K, G, W) },
        { id = "other", kind = "alert", text = S.LabelText(O, W) },          -- a spell no source knows: whole English
        { id = "oddword", kind = "alert", text = S.LabelText(K, "Wibble") }, -- a word of ours missing: whole English
    }
end

function S.Build()
    if S.panel then return end
    local f = CreateFrame("Frame", "SpellActivationOverlayOptionsPanel", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    f.additionalCheckboxes = { alert = {}, glow = {} }
    S.panel = f
    S.title = Label(f, S.T.title, -8, "SpellActivationOverlayOptionsPanelBuildInfo")      -- the header
    local sl = CreateFrame("Slider", "SpellActivationOverlayOptionsPanelSpellAlertScaleSlider", f)
    sl:SetSize(120, 16)
    sl:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -50)
    sl.Text = Label(sl, S.T.tab, 0, "SpellActivationOverlayOptionsPanelSpellAlertScaleSliderText")
    S.tab = { fs = sl.Text }                          -- the flow reads S.tab.fs
    S.slider = sl
    local b = CreateFrame("Button", "SpellActivationOverlayOptionsPanelSpellAlertTestButton", f)
    b:SetSize(120, 22)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -90)
    S.button = Label(b, S.T.button, 0, "SpellActivationOverlayOptionsPanelSpellAlertTestButtonText")
    S.testButton = b
    f:SetScript("OnShow", function() S.Open() end)
    f:Show()
end

-- The first OnShow: the class checkboxes and the dropdown, made once.
function S.Open()
    local f = S.panel
    if not f.optionsLoaded then
        f.optionsLoaded = true
        local y = -130
        S.boxes = {}
        for _, row in ipairs(S.Labels()) do
            local cb = CreateFrame("CheckButton", nil, f)
            cb:SetSize(24, 24)
            cb:SetPoint("TOPLEFT", f, "TOPLEFT", 10, y)
            y = y - 22
            cb.Text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            cb.Text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
            cb.row = row
            cb.Text:SetText(row.text)
            table.insert(f.additionalCheckboxes[row.kind], cb)
            S.boxes[row.id] = cb
        end
        local d = CreateFrame("Frame", "OptionSubValues_StandDropDown", f)       -- the addon's variant dropdowns are named so
        d:SetSize(140, 24)
        d:SetPoint("TOPLEFT", f, "TOPLEFT", 200, -130)
        d.Text = d:CreateFontString("OptionSubValues_StandDropDownText", "OVERLAY", "GameFontHighlightSmall")
        d.Text:SetPoint("LEFT", d, "LEFT", 4, 0)
        d.Text:SetText(S.T.dropdown)
        S.drop = d
    end
    return S.boxes.known.Text
end
S.Late = S.Open

-- The enable toggle: the label is set again (ApplyParentEnabling), with a colour.
function S.Toggle(cb, on)
    cb.Text:SetText(cb.row.text)
    if on then cb.Text:SetTextColor(1, 1, 1) else cb.Text:SetTextColor(0.5, 0.5, 0.5) end
end
function S.Redraw()
    S.title:SetText(S.T.title)
    S.tab.fs:SetText(S.T.tab)
    S.button:SetText(S.T.button)
    if S.boxes then for _, cb in pairs(S.boxes) do cb.Text:SetText(cb.row.text) end end
    if S.drop then S.drop.Text:SetText(S.T.dropdown) end
end

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end

-- Made on the first ask, as the addon makes its two dialogs (options/questions.lua): the buttons are the game's
-- globals; the first has only game words (no text of ours), its body a made-up stand-in for the game's global.
function S.Ask(which)
    if not StaticPopupDialogs["SAO_RESET_SETTINGS"] then
        StaticPopupDialogs["SAO_RESET_SETTINGS"] = { text = "Reset all?", button1 = OKAY, button2 = CANCEL }
        StaticPopupDialogs["SAO_DISABLE_GAME_ALERT"] = { text = S.T.pop, button1 = YES, button2 = NO }
    end
    return StaticPopup_Show(which or "SAO_DISABLE_GAME_ALERT", "SpellActivationOverlay")
end

function S.Say(text) print(S.PREFIX .. text .. S.POST) end
function S.Warn(text) print("|cffffd200!SAO! -mod- " .. text .. "|r") end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
