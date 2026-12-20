-- Step 30 of flow_ofa.py (ofa_room.py; lesson 5 again, 2026-12-20): each OneForAll place a word of ours must fit,
-- built as its pinned code builds it (ofa_room.SITES), with the client's glyph widths (the WIDE game); the module's
-- answer for each, back to Python, which measures and judges.
--   caps   UI.SmallCaps through Caps.lua in a parent as wide as its own, placed as its caller places it right after
--          the call (its sort arrow made after the call too, its setup window's close button beside it); read after
--          the next frame: { ours, uk }
--   names  a card title (GameFontNormalLarge) or a flight stop (GameFontNormal) asked of Fit.Room with its real room
local H = HARNESS
local M = H.ofa

local function Cyr(s) return type(s) == "string" and s:find("[\208\209]") ~= nil end

local function Ours(hd)                              -- a shown twin piece in Cyrillic, its English letters hidden
    for _, r in ipairs(UADD.Regions(hd)) do if r:IsShown() then return false end end
    for _, k in ipairs(UADD.Children(hd)) do
        for _, r in ipairs(k:IsShown() and UADD.Regions(k) or {}) do
            if r:IsShown() and Cyr(r:GetText()) then return true end
        end
    end
    return false
end

function M.roomRun()
    local cases = M.roomCases
    local ns = H.ns.UADD_OneForAll
    local UI = OneForAll.UI
    local hand = H.glyphWidths                       -- the client's own glyph widths, not the flow's hand model
    H.glyphWidths = false
    local root = CreateFrame("Frame", nil, UIParent)
    root:SetSize(1000, 700) root:Show()
    local built = {}
    for _, c in ipairs(cases.caps) do
        local p = CreateFrame(c.kind, nil, root)
        p:SetSize(c.pw, 58)
        if c.close > 0 then
            local b = CreateFrame("Button", nil, p)
            b:SetSize(c.close, 20) b:SetPoint("TOPRIGHT", -12, -12) b:Show()
        end
        local hd = UI.SmallCaps(p, c.en, c.big, c.small, { 1, 0.82, 0.2 }, c.tpl)
        local aw = c.arrow and 16 or 0
        if c.how == "right" then hd:SetPoint("RIGHT", p, "RIGHT", -4 - aw, 0)
        elseif c.how == "center" then hd:SetPoint("LEFT", p, "CENTER", -math.floor((hd:GetWidth() + aw) / 2), 0)
        elseif c.y ~= 0 then hd:SetPoint("TOPLEFT", c.x, c.y)
        else hd:SetPoint("LEFT", c.x, 0) end
        if c.arrow then
            local a = p:CreateTexture(nil, "OVERLAY") a:SetSize(12, 12) a:SetPoint("LEFT", hd, "RIGHT", 3, 0) a:Show()
            p.arrow = a
        end
        built[c.i] = hd
    end
    M.wait(0.1)
    local out = { caps = {}, names = {} }
    for _, c in ipairs(cases.caps) do
        out.caps[c.i] = { ours = Ours(built[c.i]), uk = ns.Words.Translate(c.en) }
    end
    for _, c in ipairs(cases.names) do
        local fs = root:CreateFontString(nil, "OVERLAY", c.font)
        fs:SetText(c.en)
        out.names[c.kind .. ":" .. c.en] = ns.Fit.Room(fs, c.en, c.uk, c.room) == true
    end
    root:Hide()
    H.glyphWidths = hand
    return out
end
