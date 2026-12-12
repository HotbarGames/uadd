-- The game stand-ins and small helpers of flow_sao.lua (loaded first by flow_sao.py): a tooltip that keeps its lines,
-- StaticPopup_Show and four popup frames as the game has them, chat helpers and the box-case texts. No English of
-- SpellActivationOverlay 3.1.5 here.
local H = HARNESS
local M = {}
H.sao = M

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip and StaticPopup1..4 as the game has them (font strings by name), so U.TipLines and U.Popups work.
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end
function M.Tip1() return GameTooltipTextLeft1:GetText() end

local pops, shown = {}, nil
StaticPopupDialogs = StaticPopupDialogs or {}
for i = 1, 4 do
    local d = CreateFrame("Frame", "StaticPopup" .. i, UIParent)
    d:Hide()
    d.text = d:CreateFontString("StaticPopup" .. i .. "Text", nil, "GameFontHighlight")
    _G["StaticPopup" .. i .. "Text"] = d.text
    for b = 1, 4 do d["button" .. b] = CreateFrame("Button", "StaticPopup" .. i .. "Button" .. b, d) end
    pops[i] = d
end
function StaticPopup_Show(which, a1, a2)
    local info = StaticPopupDialogs[which]
    if not info then return end
    local d = pops[1]
    for _, p in ipairs(pops) do if p.which == which or not p:IsShown() then d = p break end end
    d.which = which
    d.text:SetText(string.format(info.text, a1 or "", a2 or ""))
    for b = 1, 4 do d["button" .. b]:SetText(info["button" .. b]) end
    d:Show()
    shown = d
    return d
end
function StaticPopup_Hide(which) for _, p in ipairs(pops) do if p.which == which then p:Hide() p.which = nil end end end
function M.popup() local d = shown if not d then return nil end
    return { which = d.which, text = d.text:GetText(), b1 = d.button1:GetText(), b2 = d.button2:GetText() } end

-- The game's button globals the addon's popups use, as the client has them (the harness client leaves them unset).
local GLOBAL_IDS = { OKAY = "ui.ok", CANCEL = "ui.cancel", YES = "ui.yes", NO = "ui.no" }
for g, w in pairs({ OKAY = "Okay", CANCEL = "Cancel", YES = "Yes", NO = "No" }) do
    if rawget(_G, g) == nil then _G[g] = w end
end
-- A shown popup's two buttons: the game's globals b1, b2 in English, or (uk) their glossary words.
function M.buttons(p, b1, b2, uk)
    local function Want(g) return uk and UADD.Glossary.Text(GLOBAL_IDS[g]) or rawget(_G, g) end
    return p ~= nil and p.b1 == Want(b1) and p.b2 == Want(b2) and p.b1 ~= nil and p.b2 ~= nil
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat SpellActivationOverlayStandIn.Say(msg) return H.chat[n + 1] end
function M.warn(msg) local n = #H.chat SpellActivationOverlayStandIn.Warn(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
for _, c in ipairs({ { "cut", "components/util.lua:134" }, { "cut", "options/variants.lua:74" }, { "input", "components/util.lua:608" },
    { "menu", "options/classoptions.lua:22" }, { "menu", "options/classoptions.lua:24" }, { "menu", "options/classoptions.lua:26" },
    { "menu", "options/classoptions.lua:29" }, { "menu", "options/classoptions.lua:31" } }) do
    M.BOX_CASES[#M.BOX_CASES + 1] = { risk = c[1], at = c[2], text = M.BOX_LONG }
end
