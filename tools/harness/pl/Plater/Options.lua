-- Harness stand-in for Plater, part 2: the options window (see Stand.lua for the shared parts).
--   PlaterOptionsPanelFrame built at the first open; a tab container of 4 tab buttons (Friz, no Cyrillic) and 4 pages.
--   Page 1 is filled at once, page 2 by a timer while hidden, page 3 on its first OnShow, page 4 (Search, hidden until
--   a click) on its first OnShow: it reads the tab buttons' text with GetText and draws it as header labels in Friz.
local S = PlaterStandIn
local FS, DF, Cool, T, FRIZ = S.FS, S.DF, S.Cool, S.T, S.FRIZ

local TABS = { "tab1", "tab2", "tab3", "tab4" }
local PAGES = { "FrontPage", "TimerPage", "DemandPage", "SearchFrame" }

local function FillFront(p)
    local o = S.opt
    o.title1 = DF.NewLabel(p, T.tab1, -4)
    o.label = DF.NewLabel(p, T.label, -24)
    o.button = DF.NewButton(p, T.button, -44)
    o.dropLabel = DF.NewLabel(p, T.dropdown, -70)
    o.dropText = FS(p, FRIZ, 12, nil, "TOPLEFT", -88)
    o.dropText:SetText(T.modeA) DF.SetTemplate(o.dropText)
    o.switch = DF.NewLabel(p, T.switchOn, -110)       -- a DF switch label: "ON", its hash is the prompt "No" hash
    o.menu = CreateFrame("Frame", "PlaterOptionsPanelDropdownMenu", p)
    o.menu:SetSize(120, 40)
    o.menu:Hide()
    o.menuRows = {}
    -- the hover tip: an unnamed hit frame under the page, the host of the shared cooltip
    o.hit = CreateFrame("Frame", nil, p)
    o.hit:SetSize(100, 16) o.hit:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -24)
    o.hit:SetScript("OnEnter", function(self)
        Cool:Reset() Cool:SetHost(self)
        Cool:AddLine(T.tipHead, "") Cool:AddLine(T.tipLine, "12")
        Cool:ShowCooltip()
    end)
    o.hit:SetScript("OnLeave", function() Cool:Hide() end)
end
local function FillTimer(p)
    local o = S.opt
    o.title2 = DF.NewLabel(p, T.tab2, -4)
    o.timerLabel = DF.NewLabel(p, T.timerText, -24)
end
local function FillDemand(p)
    local o = S.opt
    o.title3 = DF.NewLabel(p, T.tab3, -4)
    o.demandLabel = DF.NewLabel(p, T.demandText, -24)
end
-- The Search page: its headers are the tab buttons' text read with GetText, drawn in the framework's font (Friz).
local function FillSearch(p)
    local o = S.opt
    o.title4 = DF.NewLabel(p, T.tab4, -4)
    o.headers, o.heads = {}, {}
    for i = 1, 3 do
        local text = o.buttons[i].text:GetText()
        o.heads[i] = text                                  -- kept as read, as its allTabHeaders list is
        o.headers[i] = DF.NewLabel(p, text, -24 - (i - 1) * 18)
    end
end
local FILL = { FillFront, FillTimer, FillDemand, FillSearch }

-- As DF:BuildMenuVolatile, which Enter in its search box calls on the Search page: result rows (headers read at the
-- page's build, setting names), its labels reused by index, a new one made only when more are needed; each text set,
-- then the template's Friz after it. Called through the global, as Plater does (DetailsFramework).
function DF:BuildMenuVolatile(parent, rows)
    local o = S.opt
    o.pool = o.pool or {}
    for i, text in ipairs(rows) do
        local w = o.pool[i]
        if w then w:SetText(text) w:SetTemplate() else o.pool[i] = DF.NewLabel(parent, text, -90 - i * 16) end
    end
    for i = #rows + 1, #o.pool do o.pool[i]:SetText("") end
end
DetailsFramework = DF
-- A search: round 1 a setting, then a header; round 2 a header on the label the setting had, the setting, a new label.
function S.Search(round)
    local o = S.opt
    local rows = round == 1 and { T.label, o.heads[1] } or { o.heads[2], T.label, o.heads[3] }
    DetailsFramework:BuildMenuVolatile(o.pages[4], rows)
    local out = {}
    for i, w in ipairs(o.pool) do out[i] = w.widget end
    return out
end

function S.OpenOptions()
    if S.opt then S.opt.frame:Show() return S.opt end
    local f = CreateFrame("Frame", "PlaterOptionsPanelFrame", UIParent)
    f:SetSize(460, 320)
    f:SetPoint("LEFT")
    local o = { frame = f, pages = {}, buttons = {}, built = {} }
    S.opt = o
    o.title = FS(f, FRIZ, 12, T.title, nil, -6)
    DF.SetTemplate(o.title)
    local container = CreateFrame("Frame", "PlaterOptionsPanelContainer", f)
    container:SetSize(440, 280) container:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30)
    o.container = container
    for i, key in ipairs(TABS) do
        local pname = PAGES[i]
        local b = CreateFrame("Button", "PlaterOptionsPanelContainerTabButton" .. pname, container)
        b:SetSize(108, 23)
        b:SetPoint("TOPLEFT", container, "TOPLEFT", (i - 1) * 108, 0)
        b.text = FS(b, FRIZ, 10, T[key], nil, -4, "PlaterOptionsPanelContainerTabButton" .. pname .. "_Text")
        DF.SetTemplate(b.text, 10)
        b:SetScript("OnClick", function() S.Select(i) end)
        o.buttons[i] = b
        local p = CreateFrame("Frame", "PlaterOptionsPanelContainer" .. pname, container)
        p:SetSize(430, 240)
        p:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -30)
        o.pages[i] = p
        p:SetScript("OnShow", function(self)
            if i >= 3 and not o.built[i] then o.built[i] = true FILL[i](self) end
        end)
    end
    FillFront(o.pages[1]) o.built[1] = true
    C_Timer.After(0.3, function() if not o.built[2] then o.built[2] = true FillTimer(o.pages[2]) end end)
    o.pages[2]:Hide() o.pages[3]:Hide() o.pages[4]:Hide()
    o.shown = 1
    f:Show()
    return o
end
function S.Select(i)
    local o = S.opt
    for n, p in ipairs(o.pages) do if n == i then p:Show() else p:Hide() end end
    o.shown = i
    S.RefreshOptions()
end
-- RefreshOptions at a tab click: widgets set their text again and their template again (Friz, after our text).
function S.RefreshOptions()
    local o = S.opt
    if not o then return end
    if o.label then
        o.label:SetText(T.label) o.label:SetTemplate()
        o.button.text:SetText(T.button) DF.SetTemplate(o.button.text)
        o.dropLabel:SetText(T.dropdown) o.dropLabel:SetTemplate()
    end
end
function S.OpenMenu()                         -- the dropdown's rows: made at each open
    local o = S.opt
    for n, key in ipairs({ "modeA", "modeB" }) do
        o.menuRows[n] = o.menuRows[n] or FS(o.menu, FRIZ, 11, nil, nil, -n * 14)
        o.menuRows[n]:SetText(T[key]) DF.SetTemplate(o.menuRows[n], 11)
    end
    o.menu:Show()
end
function S.CloseOptions() if S.opt then S.opt.frame:Hide() end end
function S.Headers()                          -- the Search page's headers, as drawn
    local o = S.opt
    local out = {}
    for i = 1, 3 do out[i] = o.headers and o.headers[i].widget:GetText() end
    return out
end
function S.TabTexts()
    local out = {}
    for i, b in ipairs(S.opt.buttons) do out[i] = b.text:GetText() end
    return out
end

-- A window made after login (the export alert, a root of the real addon).
function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "PlaterExportingProfileAlert", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = FS(f, FRIZ, 12, T.late, nil, -8)
        DF.SetTemplate(S.lateText)
    end
    S.late:Show()
    return S.lateText
end

-- Redraw: every text of everything built set again, the template's font after it (as a refresh does).
function S.Redraw()
    local o = S.opt
    if o then
        o.title:SetText(T.title) DF.SetTemplate(o.title)
        for i, b in ipairs(o.buttons) do b.text:SetText(T[TABS[i]]) DF.SetTemplate(b.text, 10) end
        S.RefreshOptions()
        if o.title1 then o.title1:SetText(T.tab1) o.title1:SetTemplate() end
        if o.timerLabel then o.title2:SetText(T.tab2) o.title2:SetTemplate() o.timerLabel:SetText(T.timerText) o.timerLabel:SetTemplate() end
        if o.demandLabel then o.title3:SetText(T.tab3) o.title3:SetTemplate() o.demandLabel:SetText(T.demandText) o.demandLabel:SetTemplate() end
        o.dropText:SetText(T.modeA) DF.SetTemplate(o.dropText)
        if o.switch then o.switch:SetText(T.switchOn) o.switch:SetTemplate() end
        if o.headers then
            for i = 1, 3 do o.headers[i]:SetText(T[TABS[i]]) o.headers[i]:SetTemplate() end
        end
    end
    if S.late then S.lateText:SetText(T.late) DF.SetTemplate(S.lateText) end
    if S.plate then S.PlateRefresh() end
    if S.RedrawScripts then S.RedrawScripts() end
end

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(T.tip)
    GameTooltip:Show()
end
