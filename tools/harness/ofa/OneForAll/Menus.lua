-- Harness stand-in for OneForAll's nameless windows on UIParent (not the addon): shaped as the pinned code builds them
-- (flow_ofa_menus.py's SHAPES checks the pinned files still do), with no code of its own copied. Each is made on its
-- first use, a nameless child of UIParent, outside every named window of its:
--   * UI.OpenCascadeMenu(owner, build, onPick, width) (UI/Widgets.lua): one menu per level, rows of 22 (text, check,
--     arrow); each label set, then measured (its width + 22 + 24 with an arrow, else 10, + 8): the menu grows to it.
--   * S.NeverList(owner, src) (UI/QoL.lua showNeverList): 300 wide, rows set before its texts; a gold title
--     "<title>  |  <n items>", a hint when empty, ten rows (item name, else "Item <id>", and an optional grey tail),
--     "Scroll for more" and a "Remove all" button.
--   * S.DungeonPop() (UI/DungeonMap.lua buildPop): "Settings" and two check boxes with labels on the panel itself;
--     at each open its width is measured from the labels: max(170, box + 8 + label + 26).
--   * S.BarMenu(opts) (UI/InfoBar.lua newMenu/fillMenu): its info bar's menu, rows of 22; label + 22 + (28 or 12).
-- Its shared drop-down list (UI.OpenDropDown) is in Lang.lua.
local _, FLT = ...
local S = OneForAllStandIn
local UI = FLT.UI

function UI.FramedPanel() end
function UI.GoldButton(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.label = FLT.NewFS(b, nil, "OVERLAY", "GameFontNormalSmall")
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    function b:SetLook() end
    return b
end

-- Its gear set note over the game's own question (QoL/SetGuard.lua deleteNote, 6.23.0): nameless, no mark, its layer and
-- its width set before its one text.
function S.GearNote(text)
    if not S.gearNote then
        local n = CreateFrame("Frame", nil, UIParent)
        n:SetFrameStrata("FULLSCREEN_DIALOG")
        n:SetWidth(320)
        UI.FramedPanel(n)
        n.text = FLT.NewFS(n, nil, "OVERLAY", "GameFontNormal")
        n.text:SetPoint("CENTER")
        n.text:SetWidth(296)
        S.gearNote = n
    end
    S.gearNote.text:SetText(text)
    S.gearNote:SetHeight((S.gearNote.text:GetStringHeight() or 14) + 24)
    S.gearNote:Show()
    return S.gearNote.text
end

local function Row(m, i)
    local r = m.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, m)
    r:SetHeight(22)
    r.text = FLT.NewFS(r, nil, "OVERLAY", "GameFontHighlight")
    r.text:SetPoint("LEFT", 22, 0)
    r.check = r:CreateTexture(nil, "OVERLAY")
    r.arrow = r:CreateTexture(nil, "OVERLAY")
    m.rows[i] = r
    return r
end

local cascade = { menus = {} }
function UI.OpenCascadeMenu(owner, build, _, width)
    local m = cascade.menus[1]
    if not m then
        m = CreateFrame("Frame", nil, UIParent)
        m:Hide()
        m.rows, m.level = {}, 1
        cascade.menus[1] = m
        S.cascade = m
    end
    local w, items = width or 170, build()
    for _, r in ipairs(m.rows) do r:Hide() end
    for i, it in ipairs(items) do
        local r = Row(m, i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
        r.text:SetText(it.label)
        local need = (r.text:GetStringWidth() or 0) + 22 + (it.children and 24 or 10) + 8
        if need > w then w = math.ceil(need) end
        r.arrow:SetShown(it.children and true or false)
        r:Show()
    end
    for i = 1, #items do m.rows[i]:SetWidth(w - 8) end
    m:SetSize(w, #items * 22 + 8)
    m.owner = owner
    m:Show()
    return m
end

local never
function S.NeverList(owner, src)
    if not never then
        local m = CreateFrame("Frame", nil, UIParent)
        m:Hide()
        m:SetWidth(300)
        m.rows = {}
        m.title = FLT.NewFS(m, nil, "OVERLAY", "GameFontNormal")
        m.title:SetPoint("TOPLEFT", 12, -10)
        m.empty = FLT.NewFS(m, nil, "OVERLAY", "GameFontDisableSmall")
        m.empty:SetPoint("TOPLEFT", 12, -32)
        m.empty:SetWidth(276)
        m.more = FLT.NewFS(m, nil, "OVERLAY", "GameFontDisableSmall")
        m.clear = UI.GoldButton(m, src.removeAll, 110, 22)
        for i = 1, 10 do
            local r = CreateFrame("Frame", nil, m)
            r:SetSize(280, 22)
            r:SetPoint("TOPLEFT", 10, -30 - (i - 1) * 24)
            r.text = FLT.NewFS(r, nil, "OVERLAY", "GameFontHighlight")
            r.text:SetPoint("LEFT", 26, 0)
            r.text:SetWidth(222)
            r.x = CreateFrame("Button", nil, r)
            m.rows[i] = r
        end
        never = m
        S.never = m
    end
    local m = never
    local ids = src.ids
    m.empty:SetText(src.empty)
    m.title:SetText(src.title .. "  |  " .. (#ids == 1 and src.one or string.format(src.many, #ids)))
    m.empty:SetShown(#ids == 0)
    for i, r in ipairs(m.rows) do
        local id = ids[i]
        if id then
            r.id = id
            local name = GetItemInfo(id)
            r.text:SetText((name or (src.item .. " " .. id)) .. (src.label and ("  |cffb8b0a0" .. src.label(id) .. "|r") or ""))
            r:Show()
        else
            r.id = nil
            r:Hide()
        end
    end
    if #ids > 10 then m.more:SetText(src.more) m.more:Show() else m.more:Hide() end
    m.owner = owner
    m:Show()
    return m
end

local pop
function S.DungeonPop(t)
    if not pop then
        pop = CreateFrame("Frame", nil, UIParent)
        pop._ofaNoBG = true
        pop:Hide()
        pop.head = FLT.NewFS(pop, nil, "OVERLAY", "GameFontNormal")
        pop.head:SetPoint("TOPLEFT", 12, -10)
        pop.head:SetText(t.head)
        pop.boxes = {}
        for i, text in ipairs(t.rows) do
            local cb = CreateFrame("CheckButton", nil, pop)
            cb:SetSize(20, 20)
            cb.label = FLT.NewFS(pop, nil, "OVERLAY", "GameFontHighlightSmall")
            cb.label:SetPoint("LEFT", cb, "RIGHT", 6, 0)
            cb.label:SetText(text)
            pop.boxes[i] = cb
        end
        S.pop = pop
    end
    local w = 0
    for _, cb in ipairs(pop.boxes) do w = math.max(w, (cb:GetWidth() or 22) + 8 + (cb.label:GetStringWidth() or 0)) end
    pop:SetSize(math.max(170, w + 26), 30 + #pop.boxes * 26)
    pop:Show()
    return pop
end

local bar
function S.BarMenu(opts)
    if not bar then
        bar = CreateFrame("Frame", nil, UIParent)
        bar:Hide()
        UI.FramedPanel(bar)
        bar.rows = {}
        S.bar = bar
    end
    local w = 170
    for _, r in ipairs(bar.rows) do r:Hide() end
    for i, o in ipairs(opts) do
        local r = Row(bar, i)
        r.text:SetText(o.label)
        local need = (r.text:GetStringWidth() or 0) + 22 + (o.sub and 28 or 12)
        if need > w then w = math.ceil(need) end
        r.arrow:SetShown(o.sub and true or false)
        r:Show()
    end
    for i = 1, #opts do bar.rows[i]:SetWidth(w - 8) bar.rows[i]:ClearAllPoints() bar.rows[i]:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22) end
    bar:SetSize(w, #opts * 22 + 8)
    bar:Show()
    return bar
end
