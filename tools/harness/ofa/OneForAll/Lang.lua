-- Harness stand-in for OneForAll's language list (not the addon): shaped as its Settings > General > Language
-- (UI/Settings.lua) and its shared drop-down list (UI/Widgets.lua UI.OpenDropDown), with no code of its own copied.
--   * FLT.LANGUAGES: { key, label } in the list's order; the labels are each language's own name.
--   * UI.OpenDropDown(owner, options, current, onPick): ONE list frame for every drop-down, a nameless child of
--     UIParent, made on the first call (lazy, as the addon); its rows are reused, each open sets their texts, ticks,
--     colours and OnClick again; each label is measured right after it is set (the list grows to its longest); the
--     list is #options rows of 22 plus 8 tall, and remembers its owner.
--   * S.Settings(): its General box under the main window: the pick button (a label "<name>  |cff9d9d9dv|r", SetLabel),
--     whose click opens the list with FLT.LANGUAGES; a pick saves OneForAllDB.language through this code only
--     (S.writes) and offers a reload (S.confirms). The language drawn is the one saved at load (S.loaded).
--   * S.OtherList(): another of its drop-downs (made-up keys), on the same list frame.
local _, FLT = ...
local S = OneForAllStandIn
local UI = FLT.UI

FLT.LANGUAGES = { { key = "enUS", label = "English" }, { key = "deDE", label = "Deutsch" },
    { key = "frFR", label = "Français" }, { key = "esES", label = "Español" },
    { key = "ptBR", label = "Português (Brasil)" } }
function FLT.TextC(r, g, b, a) return r, g, b, a end
function FLT.NewFS(parent, name, layer, template) return parent:CreateFontString(name, layer, template) end

S.writes, S.confirms = {}, 0
local TAIL = "  |cff9d9d9dv|r"

local ddMenu, ddCatcher
function UI.OpenDropDown(owner, options, current, onPick, width)
    if not ddMenu then
        ddCatcher = CreateFrame("Button", nil, UIParent)
        ddCatcher:Hide()
        ddMenu = CreateFrame("Frame", nil, UIParent)
        ddMenu:Hide()
        ddMenu.rows = {}
        ddMenu:SetScript("OnHide", function() ddCatcher:Hide() end)
        S.ddMenu = ddMenu
    end
    if ddMenu:IsShown() and ddMenu.owner == owner then ddMenu:Hide() return end
    local w = width or owner:GetWidth() or 170
    for _, r in ipairs(ddMenu.rows) do r:Hide() end
    for i, o in ipairs(options) do
        local r = ddMenu.rows[i]
        if not r then
            r = CreateFrame("Button", nil, ddMenu)
            r:SetHeight(22)
            r.text = FLT.NewFS(r, nil, "OVERLAY", "GameFontHighlight")
            r.text:SetPoint("LEFT", 22, 0)
            r.check = r:CreateTexture(nil, "OVERLAY")
            r.check:SetSize(14, 14)
            r.check:SetPoint("LEFT", 5, 0)
            r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            ddMenu.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
        r.text:SetText(o.label)
        local need = (r.text:GetStringWidth() or 0) + 22 + (o.remove and 24 or 10) + 8   -- it grows to its longest
        if need > w then w = math.ceil(need) end
        local sel = not o.header and o.key == current
        r.check:SetShown(sel)
        if sel then r.text:SetTextColor(FLT.TextC(1, 0.82, 0.2)) else r.text:SetTextColor(0.92, 0.90, 0.84) end
        r:SetScript("OnClick", function() ddMenu:Hide() onPick(o.key) end)
        r:Show()
    end
    for i = 1, #options do ddMenu.rows[i]:SetWidth(w - 8) end
    ddMenu:SetSize(w, #options * 22 + 8)
    ddMenu.owner = owner
    ddCatcher:Show()
    ddMenu:Show()
end
function UI.Confirm() S.confirms = S.confirms + 1 end

S.loaded = FLT.Language()                -- the language it draws: the one saved at load

function S.Settings()
    if S.pick then return S.pick end
    S.Build()
    local box = CreateFrame("Frame", nil, S.main)
    box:SetSize(380, 60)
    box:SetPoint("TOPLEFT", 10, -100)
    local b = CreateFrame("Button", nil, box)
    b:SetSize(200, 24)
    b:SetPoint("TOPLEFT", 190, -2)
    b.label = FLT.NewFS(b, nil, "OVERLAY", "GameFontNormal")
    b.label:SetPoint("CENTER")
    function b:SetLabel(t) self.label:SetText(t) end
    local function refresh()
        local cur = FLT.Language()
        for _, l in ipairs(FLT.LANGUAGES) do if l.key == cur then b:SetLabel(l.label .. TAIL) end end
    end
    b:SetScript("OnClick", function(btn)
        UI.OpenDropDown(btn, FLT.LANGUAGES, FLT.Language(), function(key)
            if key == FLT.Language() then return end
            OneForAllDB.language = key
            S.writes[#S.writes + 1] = key
            refresh()
            UI.Confirm()
        end)
    end)
    refresh()
    S.pick = b
    return b
end

local other
function S.OtherList()
    other = other or CreateFrame("Button", nil, S.main)
    other:SetSize(120, 20)
    UI.OpenDropDown(other, { { key = "a", label = "Alpha" }, { key = "b", label = "Beta" } }, "a", function() end)
end

function S.Click(w)
    for _, s in ipairs({ "PreClick", "OnClick", "PostClick" }) do
        local fn = w:GetScript(s)
        if fn then fn(w, "LeftButton", false) end
    end
end
