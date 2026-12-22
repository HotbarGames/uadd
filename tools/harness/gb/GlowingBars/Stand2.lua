-- Harness stand-in for Glowing Bars, part 2 (loads after Stand.lua): the tooltip and print helpers, the shared notice,
-- the Settings canvas, the API and the slash command. Same private `S` (GlowingBarsStandIn).
local S = GlowingBarsStandIn

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end

function S.Say(text) print(S.PREFIX .. text) end

-- ── The shared notice (made at the first notice, as the addon's) ─────────────────────────────

function S.Col(hex, s) return "|cff" .. hex .. s .. "|r" end

-- One SetText of every owner's entries joined "\n". An entry: a string (owner "GlowingBars", as the addon's) or
-- { owner = "...", text = "..." } (another addon of the same author).
function S.Notice(lines)
    local entries, texts = {}, {}
    for i, l in ipairs(lines) do
        local e = type(l) == "table" and l or { owner = "GlowingBars", text = l }
        entries[i], texts[i] = { owner = e.owner, text = e.text, token = i }, e.text
    end
    lines = texts
    if not WowkitNotices then
        local fr = CreateFrame("Frame", nil, UIParent)
        fr:SetSize(700, 80)
        fr:SetFrameStrata("FULLSCREEN_DIALOG")          -- as the addon's (its notice frames)
        fr:SetPoint("TOP", UIParent, "TOP", 0, -200)
        local fs = fr:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        fs:SetPoint("CENTER")
        fs:SetWidth(700)
        WowkitNotices = { frame = fr, text = fs, entries = {} }
    end
    WowkitNotices.entries = entries
    WowkitNotices.text:SetText(table.concat(lines, "\n"))
    WowkitNotices.frame:Show()
    return WowkitNotices.text
end

-- The settings canvas and the API, as the addon does at login.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    S.Build()
    local panel = CreateFrame("Frame")                   -- nameless, as the addon's
    panel:Hide()
    panel.name = "Glowing Bars"
    S.canvasBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    S.canvasBtn:SetSize(220, 24)
    S.canvasBtn:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    S.canvasBtn:SetText(S.T.canvasButton)
    S.canvasBtn:SetScript("OnClick", function() S.OpenOptions() end)
    S.canvasBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(S.T.canvasTip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    S.canvasBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    S.panel = panel
    if Settings and Settings.RegisterCanvasLayoutCategory then
        S.category = Settings.RegisterCanvasLayoutCategory(panel, "Glowing Bars")
        if Settings.RegisterAddOnCategory then Settings.RegisterAddOnCategory(S.category) end
    end
end)

GlowingBarsAPI = {
    OpenConfig = function() S.OpenOptions() end,
    CloseConfig = function() if S.main then S.main:Hide() end end,
}
SLASH_GLOWINGBARS1, SLASH_GLOWINGBARS2 = "/gb", "/glowingbars"
SlashCmdList.GLOWINGBARS = function(msg)
    if (msg or ""):lower():find("^%s*settings%s*$") then
        S.OpenOptions()
    else
        S.OpenLooks()
    end
end
