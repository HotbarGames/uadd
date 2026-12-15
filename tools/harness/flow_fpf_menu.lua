-- Steps 4-6 of flow_fpf.py (after flow_fpf.lua, which holds the helpers in M.h): dropdowns, route lines, chat lines.
local H = HARNESS
local M, R = H.fpf, H.fpf.R
local h = M.h
local Res, Cyr, Plain, CyrFont, DB, Seen, Shown = h.Res, h.Cyr, h.Plain, h.CyrFont, h.DB, h.Seen, h.Shown
local Latin, Audit, Show, Page, Clear, Chat, ChatAudit = h.Latin, h.Audit, h.Show, h.Page, h.Clear, h.Chat, h.ChatAudit
local ORG, TB = h.ORG, h.TB
local U, ns, S, EN
local function Init() h.Init() U, ns, S, EN = h.U, h.ns, h.S, h.EN end

-- 4  dropdowns: rows ours while our list is open, closed: the game's list untouched
R[4] = function()
    Init()
    local out = {}
    Page(EN.pages[4])
    local dd = FPFEquipmentDropdown or FPFshortDifficulty
    Res(out, "the settings page has its dropdowns", dd ~= nil and FPFshortDifficulty ~= nil, "")
    if not dd then return out end
    S.open(dd)
    local row1 = S.menu[1]                                   -- the English of its first row (from the installed addon)
    M.wait(0.3)
    local rows = Shown(Seen({ "DropDownList1" }))
    local halves, fonts, ours = Audit(rows)
    Res(out, "open: rows are ours", ours > 0 and ours == #rows, ours .. " of " .. #rows)
    Res(out, "open: rows whole, in our font", #halves == 0 and #fonts == 0, Show(halves) .. Show(fonts))
    local sel = FPFEquipmentDropdown.Text:GetText()
    Res(out, "the selected text is ours", Cyr(sel) and CyrFont(FPFEquipmentDropdown.Text), Plain(sel))
    S.pick(2)
    M.wait(0.2)
    Res(out, "a pick saves the English key", DB().exerciseSettings.equipmentLabel == "dumbbells", tostring(DB().exerciseSettings.equipmentLabel))
    Res(out, "a pick shows its label ours", Cyr(FPFEquipmentDropdown.Text:GetText()), Plain(FPFEquipmentDropdown.Text:GetText()))
    -- the game's own list after ours: another addon's menu is English, in the game's font
    CloseDropDownMenus()
    local game = { initialize = function(_, level) local i = UIDropDownMenu_CreateInfo() i.text = "Wobbly gizmo menu" UIDropDownMenu_AddButton(i, level) end }
    ToggleDropDownMenu(1, nil, game)
    M.wait(0.3)
    local fs = DropDownList1Button1NormalText
    Res(out, "closed: another addon's menu stays English in the game's font", fs:GetText() == "Wobbly gizmo menu" and not CyrFont(fs),
        tostring(fs:GetText()) .. " " .. tostring(fs:GetFont()))
    CloseDropDownMenus()
    -- one dropdown frame, first under its window (ours), then moved to another addon: its next menu is decided anew
    local f = CreateFrame("Frame", nil, FlightPathFitnessMainFrame)
    f.initialize = function(_, level) local i = UIDropDownMenu_CreateInfo() i.text = row1 UIDropDownMenu_AddButton(i, level) end
    ToggleDropDownMenu(1, nil, f)
    M.wait(0.3)
    local ctl = Cyr(DropDownList1Button1NormalText:GetText())
    CloseDropDownMenus()
    f:SetParent(UIParent)
    ToggleDropDownMenu(1, nil, f)
    M.wait(0.3)
    Res(out, "a frame moved to another addon: its next menu stays English in the game's font",
        ctl and type(row1) == "string" and fs:GetText() == row1 and not CyrFont(fs),
        tostring(ctl) .. " " .. tostring(fs:GetText()) .. " " .. tostring(fs:GetFont()))
    CloseDropDownMenus()
    S.open(FPFshortDifficulty)
    M.wait(0.2)
    CloseDropDownMenus()
    Page(EN.pages[1])
    return out
end

-- 5  route lines: real taxi names ("Place, Zone"), a nil half ("Unknown"); saved keys stay English
R[5] = function()
    Init()
    local out, c0 = {}, #H.chat
    Clear()
    M.fly(ORG, TB, 2)
    local lines = Chat(c0)
    Res(out, "route chat lines are whole", #ChatAudit(lines) == 0, Show(ChatAudit(lines)))
    Res(out, "the saved route key is English as the addon wrote it", DB().routes[ORG .. " -> " .. TB] ~= nil, "")
    c0 = #H.chat
    M.fly(ORG, nil, 2)
    S.nodes = { { name = ORG, kind = "CURRENT" }, { kind = "REACHABLE" } }
    lines = Chat(c0)
    Res(out, "a route with an unknown half is whole", #ChatAudit(lines) == 0, Show(ChatAudit(lines)))
    for _, page in ipairs({ EN.pages[2], EN.pages[3], EN.pages[1] }) do
        Page(page)
        local list = Shown(Seen({ "FlightPathFitnessMainFrame" }))
        local halves, fonts = Audit(list)
        Res(out, "page " .. page .. " with routes: whole lines, our font", #halves == 0 and #fonts == 0, Show(halves) .. Show(fonts))
    end
    -- Ukrainian names for both ends (the zone route stubbed, as UALL Forever or ClassicUA give them): the route lines are
    -- ours, the saved keys English. One zone with no name: the whole line stays English.
    local zone = U.UALL.Zone
    local names = { Orgrimmar = "Оргриммар", Durotar = "Дуротар", ["Thunder Bluff"] = "Громовий Обрив", Mulgore = "Мулгор" }
    local function Stub(skip)
        U.UALL.Zone = function(n) if n ~= skip then return names[n] end end
        ns.Words.Forget() if ns.Routes then ns.Routes.Forget() end
        pcall(U.NameForget)
    end
    local function RouteLine(list)
        for _, l in ipairs(list) do if l:find("->", 1, true) then return l end end
    end
    Stub()
    DB().routes = {}
    c0 = #H.chat
    M.fly(ORG, TB, 2)
    local l = RouteLine(Chat(c0))
    Res(out, "both ends known: the route line is ours, whole", l ~= nil and l:find("Дуротар", 1, true) ~= nil and not Latin(l), Plain(l))
    Res(out, "both ends known: the saved key is still English", DB().routes[ORG .. " -> " .. TB] ~= nil, "")
    Page(EN.pages[2])
    local routes = Shown(Seen({ "FlightPathFitnessMainFrame" }))
    local found = false
    for _, x in ipairs(routes) do if x[2]:find("Дуротар", 1, true) then found = true end end
    Res(out, "both ends known: the Routes page is ours", found, "")
    Stub("Mulgore")
    c0 = #H.chat
    M.fly(ORG, TB, 2)
    l = RouteLine(Chat(c0))
    Res(out, "one zone unknown: the whole route line stays English", l ~= nil and not Cyr(l), Plain(l))
    c0 = #H.chat
    S.nodes = { { name = ORG, kind = "CURRENT" }, { kind = "REACHABLE" } }
    H.fire("TAXIMAP_OPENED")
    TakeTaxiNode(2)
    H.fire("PLAYER_CONTROL_LOST")
    M.wait(0.3)
    Stub()
    H.fire("PLAYER_CONTROL_GAINED")
    l = RouteLine(Chat(c0))
    Res(out, "an unknown half (Unknown): the line is whole", l ~= nil and #ChatAudit({ l }) == 0, Plain(l))
    -- a source answers a mixed place ("<Ukrainian> Plains"): that half is unknown, the whole route line stays English
    local en = ORG .. " -> " .. TB
    names.Mulgore = "Мулгор Plains"
    Stub()
    local got = ns.Routes.Line(en)
    c0 = #H.chat
    M.fly(ORG, TB, 2)
    l = RouteLine(Chat(c0))
    Res(out, "a mixed answer from a source: the whole route line stays English", got == nil and l ~= nil and not Cyr(l),
        Plain(got) .. " / " .. Plain(l))
    -- the kept hits follow the name sources (lesson 40): same route, a new source signature, the new answer
    names.Mulgore = "Мулгор"
    Stub()
    local sig, psig = "", U.UALL.ProviderSig
    U.UALL.ProviderSig = function() return sig end
    local a = ns.Routes.Line(en)
    names.Mulgore = "Мулгорщина"
    local same = ns.Routes.Line(en)
    sig = "ClassicUA=late"
    local b = ns.Routes.Line(en)
    U.UALL.ProviderSig = psig
    names.Mulgore = "Мулгор"
    Res(out, "a route hit is kept while the sources stay", a ~= nil and same == a, Plain(a) .. " / " .. Plain(same))
    Res(out, "a new source signature: the route is asked again", b ~= nil and b:find("Мулгорщина", 1, true) ~= nil, Plain(b))
    U.UALL.Zone = zone
    -- the stub's names gone: every cache forgets them (also the walker's last look-ups), so later steps see the real ones
    ns.Words.Forget() if ns.Routes then ns.Routes.Forget() end
    ns.Screen.W.Forget()
    pcall(U.NameForget)
    Page(EN.pages[1])
    return out
end

-- 6  chat lines of each prefix shape
R[6] = function()
    Init()
    h.TYPED["12 plonk jumps"] = true   -- the workout text this step types
    local out, c0 = {}, #H.chat
    local fpf = SlashCmdList.FLIGHTPATHFITNESS
    for _, cmd in ipairs({ "difficulty advanced", "difficulty nonsense", "equipment all", "equipment band", "equipment nonsense", "help",
        "workouts", "setshort 12 plonk jumps", "setmedium", "routes", "settings" }) do
        fpf(cmd)
    end
    local lines = Chat(c0)
    Res(out, "the /fpf commands wrote lines", #lines > 8, #lines)
    Res(out, "every chat line is whole Ukrainian or whole English", #ChatAudit(lines) == 0, Show(ChatAudit(lines)))
    local n = 0
    for _, l in ipairs(lines) do if Cyr(l) then n = n + 1 end end
    Res(out, "some lines are ours", n > 0, n .. " of " .. #lines)
    local typed = false
    for _, l in ipairs(lines) do if l:find("12 plonk jumps", 1, true) then typed = true end end
    Res(out, "the workout text the player typed stays as typed", typed, "")
    fpf("setshort 10 calf raises")
    H.fire("PLAYER_CONTROL_LOST")
    return out
end
