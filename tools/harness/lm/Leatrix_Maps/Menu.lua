-- Harness stand-in (not Leatrix Maps): the two menu buttons on the World Map's title bar (its zone menus option),
-- shaped as the addon's: a nameless title bar on WorldMapFrame, a nameless holder on it, two nameless Buttons each
-- with a hover texture and a plain child label (.Text, not the button's own font string) that does not wrap.
-- Its fit: the label's width 0, its text set, measured (up to 200, or a fixed width), the label that wide, the button
-- 12 more; the continent button at a width measured once over every continent name, the zone button fitted to its
-- text; the holder sized from the two.
-- Its two short real words there (the zone button's word, the dungeon list) are fed by role (S.F.zones,
-- S.F.dungeons, read from the installed addon by flow_lm.py); every other text is a made-up game name.
-- S.Menus() the two buttons (made on the first call); S.UpdateMenus(cont, zone): cont nil = the dungeon list,
-- zone nil = its word. A button of the same shape made by other code: flow_lm3.lua makes its own.
local _, LM = ...
local S = Leatrix_MapsStandIn
local L, F = LM.L, S.F
local CONTS = { "Wobbly Eastern Gizmolands", "Plonkdor" }

local function MenuButton(holder)
    local b = CreateFrame("Button", nil, holder)
    b:SetHeight(20)
    b.Hover = b:CreateTexture(nil, "BACKGROUND")
    b.Hover:SetAllPoints()
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.Text:SetPoint("LEFT", 6, 0)
    b.Text:SetWordWrap(false)
    return b
end

local function Fit(b, text, fixed)
    b.Text:SetWidth(0)
    b.Text:SetText(text)
    local w = fixed or math.min(b.Text:GetStringWidth(), 200)
    b.Text:SetWidth(w)
    b:SetWidth(w + 12)
end

function S.Menus()
    if not S.bar then
        local bar = CreateFrame("Frame", nil, WorldMapFrame)
        bar:SetHeight(22)
        local holder = CreateFrame("Frame", nil, bar)
        holder:SetHeight(20)
        S.bar, S.holder = bar, holder
        S.cont, S.zone = MenuButton(holder), MenuButton(holder)
    end
    return S.cont, S.zone
end

function S.UpdateMenus(cont, zone)
    local c, z = S.Menus()
    if not S.contWidth then
        local w = 0
        local names = { CONTS[1], CONTS[2], L[F.dungeons] }
        for i = 1, #names do
            c.Text:SetWidth(0)
            c.Text:SetText(names[i])
            w = math.max(w, c.Text:GetStringWidth())
        end
        S.contWidth = math.min(math.ceil(w), 200)
    end
    Fit(c, cont or L[F.dungeons], S.contWidth)
    Fit(z, zone or L[F.zones])
    S.holder:SetWidth(9 + c:GetWidth() + 9 + z:GetWidth())
end
S.CONTS = CONTS
