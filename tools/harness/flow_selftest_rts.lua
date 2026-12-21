-- Lua steps for flow_selftest_rts.py: the real Road to Sixty recipe (UADD_RoadToSixty/SelfTest.lua) run by
-- /uadd audit on the Road to Sixty stand-in (tools/harness/rts), after flow_rts.lua and flow_rts_mod.lua. Made-up
-- English only. The stand-in pieces the recipe needs are put in here, never in the shared stand-in (flow_rts.py's
-- steps see none of them), made the way the pinned code makes them: "/rts map" toggles the journey window
-- (Map.lua Toggle); the mode switch is 4 nameless Buttons on the window with `.mode`, `.text` and `.bg`, the lit one's
-- plaque at alpha 1 (Screens.lua Tab, SetTabOn, Attach); the side panel is a nameless frame with 3 nameless Buttons
-- with `.label` and `.underline` over 3 panes (Panel.lua Create, SelectTab); gear, stats and social are screens that
-- take the map's and the panel's place. Traps: a Button with `.mode` "gear" that is no tab (made first: a recipe
-- that tests only `.mode` takes it for the gear tab) and a "reset" Button on the panel with a `.label` but no
-- `.underline`; neither may ever be clicked. Planted: an English label on the panel's 2nd pane (no words of ours)
-- and a cut Ukrainian label on the social screen (its English fits), both hidden until their page shows.
-- HARNESS.rtsaudit.R[n]() runs step n and returns { {name, ok, detail} }.
local H = HARNESS
local M, U = H.rts, UADD
local S = RTSStandIn
local ns = H.ns.UADD_RoadToSixty
local A = { R = {}, clicks = {} }
H.rtsaudit = A
local R = A.R

local MODES = { { "map", "Zorp map" }, { "gear", "Gizmo gear" }, { "stats", "Quix stats" }, { "social", "Flim social" } }
local PANEL = { "Zorp history", "Quix people", "Flim pals" }
local SCREEN = { gear = "Gizmo gear shelf", stats = "Quix stats shelf", social = "Flim social shelf" }
local EN_LEFT, EN_CUT = "Wobbly roster shelf", "Flim social row"
local UK = { ["Zorp map"] = "Зорп-мапа", ["Gizmo gear"] = "Гаджет-спорядження", ["Quix stats"] = "Квікс-статистика",
    ["Flim social"] = "Флім-друзі", ["Zorp history"] = "Зорп-історія", ["Quix people"] = "Квікс-люди",
    ["Flim pals"] = "Флім-приятелі", ["Gizmo gear shelf"] = "Полиця спорядження", ["Quix stats shelf"] = "Полиця статистики",
    ["Flim social shelf"] = "Полиця друзів", [EN_CUT] = "Рядок друзів Флім" }

local tabs, ptabs, panes, screens = {}, {}, {}, {}
local mode = "map"

local function Label(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("CENTER", 0, 1)
    fs:SetText(text)
    return fs
end

local function SetTabOn(tab, on)
    tab.bg:SetAlpha(on and 1 or 0.7)
    tab.text:SetFontObject(on and GameFontHighlight or GameFontNormal)
end

local function SetMode(key)
    mode = key
    for _, t in ipairs(tabs) do SetTabOn(t, t.mode == mode) end
    A.panel:SetShown(mode == "map")
    for k, f in pairs(screens) do f:SetShown(k == mode) end
end

local function SelectTab(index)
    for i, tab in ipairs(ptabs) do
        local on = i == index
        tab.label:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6)
        tab.underline:SetShown(on)
        panes[i]:SetShown(on)
    end
end

local function Build(f)
    -- the trap made first: a Button with a mode field that is no tab
    local wipe = CreateFrame("Button", nil, f)
    wipe.mode = "gear"
    wipe:SetScript("OnClick", function() A.wiped = true end)
    A.panel = CreateFrame("Frame", nil, f)
    A.panel:SetSize(200, 300)
    for i, name in ipairs(PANEL) do
        local tab = CreateFrame("Button", nil, A.panel)
        tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        tab.label:SetPoint("CENTER", 0, 1)
        tab.label:SetText(name)
        tab:SetSize(80, 24)
        tab.underline = tab:CreateTexture(nil, "OVERLAY")
        tab.underline:SetHeight(2)
        tab:CreateTexture(nil, "HIGHLIGHT")
        tab:SetScript("OnClick", function() A.clicks[#A.clicks + 1] = "panel " .. i SelectTab(i) end)
        ptabs[i] = tab
        local pane = CreateFrame("Frame", nil, A.panel)
        pane:SetSize(180, 260)
        panes[i] = pane
    end
    local reset = CreateFrame("Button", nil, A.panel, "UIPanelButtonTemplate")
    reset.label = Label(reset, "Zap")
    reset:SetScript("OnClick", function() A.reset = true end)
    A.left = panes[2]:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    A.left:SetPoint("TOPLEFT", 4, -4)
    A.left:SetText(EN_LEFT)
    for _, k in ipairs({ "gear", "stats", "social" }) do
        local sc = CreateFrame("Frame", nil, f)
        sc:SetSize(400, 300)
        sc:Hide()
        Label(sc, SCREEN[k])
        screens[k] = sc
    end
    -- the pinned view's OnHide (SocialScreen.lua): the player's last look is written into the saved socialSeen
    screens.social:SetScript("OnHide", function()
        A.hides = (A.hides or 0) + 1
        RoadToSixtyDB.socialSeen = RoadToSixtyDB.socialSeen or {}
        RoadToSixtyDB.socialSeen.j1 = 999
    end)
    A.cut = screens.social:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    A.cut:SetPoint("TOPLEFT", 4, -20)
    A.cut:SetWidth(60)
    A.cut:SetText(EN_CUT)
    local real = A.cut.GetUnboundedStringWidth
    A.cut.IsTruncated = function(self) return (self:GetText() or ""):find("[\208\209]") ~= nil end
    A.cut.GetUnboundedStringWidth = function(self)
        if (self:GetText() or ""):find("[\208\209]") then return 140 end
        return math.min(real(self), 50)
    end
    for k, m in ipairs(MODES) do
        local tab = CreateFrame("Button", nil, f)
        tab:SetSize(94, 28)
        tab.bg = tab:CreateTexture(nil, "BACKGROUND")
        tab.text = Label(tab, m[2])
        tab:SetScript("OnClick", function() A.clicks[#A.clicks + 1] = m[1] SetMode(m[1]) end)
        tab.mode = m[1]
        tabs[k] = tab
    end
    SelectTab(1)
    SetMode("map")
end

local function Pieces()
    local open = S.OpenMap
    S.OpenMap = function()
        local was = RoadToSixtyJourneyFrame
        local f = open()
        if not was then Build(f) end
        return f
    end
    SlashCmdList.ROADTOSIXTY = function(msg)
        if msg ~= "map" then return end
        local f = RoadToSixtyJourneyFrame
        if f and f:IsShown() then f:Hide() else S.OpenMap() end
    end
    local function Key(en) return "Code." .. U.Hash(en) end
    H.rtsmod.inject()
    for en, uk in pairs(UK) do ns.RTS[Key(en)] = uk ns.SORT[Key(en)] = nil end
    ns.Words.Forget()
end

local function Res(out, name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } end
local function Find(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local t = type(e) == "table" and e.t or e
        if type(t) == "string" and t:find(s, 1, true) then return e end
    end
end
local function All(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        out[#out + 1] = type(e) == "table" and (tostring(e.k) .. ":" .. tostring(e.t) .. "@" .. tostring(e.p)) or tostring(e)
    end
    return table.concat(out, " / ")
end
local function Win() return RoadToSixtyJourneyFrame end
local function Shown() return Win() ~= nil and Win():IsShown() and true or false end
local function Panel() for i, t in ipairs(ptabs) do if t.underline:IsShown() then return i end end end

local function Audit()
    A.clicks = {}
    SlashCmdList.UADD("audit rts")
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    local rec = U.SelfTestLast() or {}
    return rec, (rec.modules or {}).rts or {}
end

-- 1: the window closed (never opened yet): every page opened, the planted texts listed, all put back
R[1] = function()
    local out = {}
    Pieces()
    Res(out, "the Road to Sixty recipe is registered", type(U.SelfTestRecipes().rts) == "table", "")
    RoadToSixtyDB.socialSeen = { j1 = 5, j2 = 7 }
    local seenTbl = RoadToSixtyDB.socialSeen
    A.hides = 0
    local rec, m = Audit()
    local s = RoadToSixtyDB.socialSeen
    Res(out, "after: socialSeen as before (the social screen's OnHide ran and wrote, the audit put it back)",
        (A.hides or 0) > 0 and s == seenTbl and s.j1 == 5 and s.j2 == 7 and next(s, next(s, next(s))) == nil,
        tostring(A.hides) .. " " .. tostring(s and s.j1) .. " " .. tostring(s and s.j2))
    Res(out, "the run ends, no error", rec.done == true and not rec.err and not m.err and not m.skip,
        tostring(rec.err) .. " " .. tostring(m.err) .. " " .. tostring(m.skip))
    local opened = table.concat(type(m.opened) == "table" and m.opened or {}, ",")
    local want = { "map: panel tab 1", "map: panel tab 2", "map: panel tab 3", "mode gear", "mode stats", "mode social" }
    local all = (m.pages or 0) == #want
    for _, w in ipairs(want) do all = all and opened:find(w, 1, true) ~= nil end
    Res(out, "every page opened: the 3 panel tabs and the gear, stats and social modes", all,
        opened .. " pages " .. tostring(m.pages))
    local clicks = table.concat(A.clicks, ",")
    Res(out, "each page really shown by its own tab", clicks:find("panel 2", 1, true) and clicks:find("panel 3", 1, true)
        and clicks:find("social", 1, true) and clicks:find("stats", 1, true) and clicks:find("gear", 1, true), clicks)
    Res(out, "never a click outside the allow-list (a mode Button that is no tab, a reset Button)",
        not A.wiped and not A.reset, tostring(A.wiped) .. " " .. tostring(A.reset))
    Res(out, "options and the compare window listed as not opened", type(m.unopened) == "table" and #m.unopened == 2
        and Find(m.unopened, "options") ~= nil and Find(m.unopened, "compare") ~= nil, All(m.unopened))
    local e = Find(m.left, EN_LEFT)
    Res(out, "the planted English on the panel's 2nd tab listed with its frame path", e ~= nil
        and tostring(e.p):find("RoadToSixtyJourneyFrame", 1, true) ~= nil, All(m.left))
    local c = Find(m.clip, UK[EN_CUT])
    Res(out, "the planted cut Ukrainian on the social screen flagged against its English", c ~= nil and c.k == "clip"
        and tostring(c.w):find(EN_CUT, 1, true) ~= nil, All(m.clip))
    Res(out, "after: the window hidden again, map mode, the panel's 1st tab", not Shown() and mode == "map"
        and Panel() == 1, tostring(Shown()) .. " " .. mode .. " " .. tostring(Panel()))
    Res(out, "after: the module on, the key let go", ns.On() and not U.originalShown, "")
    return out
end

-- 2: the window open in gear mode on the panel's 3rd tab: shown, gear and the 3rd tab after
R[2] = function()
    local out = {}
    SlashCmdList.ROADTOSIXTY("map")
    tabs[1]:GetScript("OnClick")(tabs[1])
    ptabs[3]:GetScript("OnClick")(ptabs[3])
    tabs[2]:GetScript("OnClick")(tabs[2])
    M.wait(0.1)
    local rec, m = Audit()
    Res(out, "the run ends, no error", rec.done == true and not rec.err and not m.err, tostring(rec.err) .. " " .. tostring(m.err))
    Res(out, "after: the window still shown, gear mode, the panel's 3rd tab", Shown() and mode == "gear" and Panel() == 3,
        tostring(Shown()) .. " " .. mode .. " " .. tostring(Panel()))
    return out
end

-- 3: an error mid-run (on the stats page): all put back all the same
R[3] = function()
    local out = {}
    local recipe = U.SelfTestRecipes().rts
    tabs[1]:GetScript("OnClick")(tabs[1])
    ptabs[2]:GetScript("OnClick")(ptabs[2])
    Win():Hide()
    local page = recipe.page
    recipe.page = function(id, state)
        if id == "mode stats" then error("planted") end
        return page(id, state)
    end
    local rec, m = Audit()
    recipe.page = page
    Res(out, "the error kept in the record", tostring(m.err):find("planted", 1, true) ~= nil, tostring(m.err))
    Res(out, "after: the window hidden, map mode, the panel's 2nd tab", not Shown() and mode == "map" and Panel() == 2,
        tostring(Shown()) .. " " .. mode .. " " .. tostring(Panel()))
    return out
end

-- 4: a protected tab is never clicked; in a fight nothing opens
R[4] = function()
    local out = {}
    local social = tabs[4]
    social.IsProtected = function() return true, true end
    local _, m = Audit()
    social.IsProtected = nil
    local clicks = table.concat(A.clicks, ",")
    Res(out, "a protected tab never clicked", not clicks:find("social", 1, true) and (m.pages or 0) > 0, clicks)
    M.combat(true)
    A.clicks = {}
    SlashCmdList.UADD("audit rts")
    H.pump(200, function() return not U.SelfTestBusy() end, 0.05)
    M.combat(false)
    Res(out, "in a fight: no window opened, no click", not Shown() and #A.clicks == 0, table.concat(A.clicks, ","))
    return out
end
