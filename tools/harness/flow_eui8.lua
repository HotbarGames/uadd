-- Step 16 for flow_eui.py: the review of Typed.lua (EllesmereUI 10.0.8's Shown Communities picker, flow_eui7.lua's
-- stand-in dropdown and its pinned EllesmereUI_Communities.lua). Made-up names and words only.
-- A: another addon wraps C.List over ours and keeps it across "/uadd eui off" and "on" (lesson 37 again): on again,
--    a call, a picker build and an open give its own list, whole, with no error and no recursion (the stand-in wrapper
--    throws after 50 passes, so a loop fails fast, as a stack overflow would in the game).
-- B: lesson 13 by source: a community named exactly like one of our Ukrainian labels and one named like that label's
--    English. The real label (outside the picker) shows English held and off and ours again on release and on; the
--    picker's rows stay as typed throughout.
-- C: a community the player left is forgotten.
local H = HARNESS
local M = H.eui
local R = M.R

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

R[16] = function()
    local out = {}
    local U, ns, E = UADD, H.ns.UADD_EllesmereUI, EllesmereUI
    local C, T, clubs = M.comm, ns.Typed, M.clubs
    if not C then
        return Res(out, "the pinned EllesmereUI_Communities.lua ran", nil,
            "SKIP: not in the pin (python3 tools/pin_addons.py)")
    end
    local function Key(en) return "Code." .. U.Hash(en) end
    local function Forget() for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end end
    local function Boxes() local b = H.cyrBoxes(20) return #b == 0, table.concat(b, " | "):sub(1, 300) end
    local function Uadd(cmd) SlashCmdList.UADD(cmd) M.wait(0.3) end
    if not ns.On() then Uadd("eui on") end
    local errs = #H.errors
    local was = { E.BuildVisOptsCBDropdown, E.PanelPP, E.RegisterWidgetRefresh }
    E.BuildVisOptsCBDropdown = M.commDropdown
    E.PanelPP = E.PanelPP or { Point = function(f, ...) f:ClearAllPoints() f:SetPoint(...) end }
    E.RegisterWidgetRefresh = E.RegisterWidgetRefresh or function() end
    EllesmereUIDB = EllesmereUIDB or {}
    local EN, UK = "Plonk Gadget Shed", "Сарай плонк-гаджетів"          -- a label of ours, made up
    ns.EUI[Key(EN)] = UK
    Forget()
    local function Clubs(list)
        for k in pairs(clubs) do clubs[k] = nil end
        for i, n in ipairs(list) do clubs[i] = { clubId = 700 + i, clubType = 1, name = n } end
    end
    local function Rows(dd, n)
        local t = {}
        for i = 1, n do t[i] = dd.rows[i] and dd.rows[i]:GetText() or "?" end
        table.sort(t)
        return table.concat(t, " | ")
    end
    local below, passes = nil, 0
    local foreign = function(...)
        passes = passes + 1
        if passes > 50 then error("foreign wrapper: 50 passes, a loop") end
        return below(...)
    end
    local ok, err = pcall(function()
        -- A
        Clubs({ "Plonk Friends", "Gizmo Crew" })
        Res(out, "A on: ours on top of C.List and C.BuildPicker", T.OnTop("List") and T.OnTop("BuildPicker"))
        below = rawget(C, "List")
        C.List = foreign                                          -- another addon's wrapper over ours
        Uadd("eui off")
        Res(out, "A off: the other addon's wrapper stays on top, ours under it", rawget(C, "List") == foreign)
        Uadd("eui on")                                            -- no reset: its wrapper still reaches ours
        Res(out, "A on again: ours on top over it", T.OnTop("List"))
        passes = 0
        local okL, list = pcall(C.List)
        Res(out, "A one call: no error, its wrapper ran once (no recursion)", okL and passes == 1,
            okL and passes or list)
        Res(out, "A one call: its own list, whole", okL and type(list) == "table" and #list == 2
            and list[1].name == "Gizmo Crew" and list[2].name == "Plonk Friends", okL and #list or list)
        local rgn = CreateFrame("Frame", "EllesmereUIStandCommRow16", UIParent)
        rgn:SetSize(400, 40)
        rgn:SetPoint("TOP")
        rgn.GetFrameLevel = rgn.GetFrameLevel or function() return 1 end
        passes = 0
        local okB, errB = pcall(C.BuildPicker, rgn)
        local dd = rgn._control
        local okO, errO = pcall(function() dd.Open() end)
        Res(out, "A build and open: no error, no recursion", okB and okO and passes > 0 and passes <= 6,
            tostring(errB or errO) .. " passes=" .. passes)
        Res(out, "A build: the rows are its names, as typed", Rows(dd, 2) == "Gizmo Crew | Plonk Friends", Rows(dd, 2))
        Res(out, "A the names are known", T.Is("Plonk Friends") and T.Is("Gizmo Crew"))
        -- B: a real label of the addon, drawn through L before any community bore its words
        local lf = CreateFrame("Frame", "EllesmereUIStandTypedLabels", UIParent)
        lf:SetSize(300, 40)
        lf:SetPoint("CENTER")
        lf:Show()
        local la = lf:CreateFontString(nil, "OVERLAY")
        la:SetFont(E.ResolveFont("own"), 13, "")
        la:SetPoint("LEFT")
        la:SetText(E.L(EN))
        Res(out, "B the label: ours", la:GetText() == UK, la:GetText())
        Clubs({ UK, EN, "Plonk Friends" })                        -- named exactly like our word and like its English
        dd.Open()
        Res(out, "B the picker: each name as typed", Rows(dd, 3) == table.concat({ "Plonk Friends", EN, UK }, " | "),
            Rows(dd, 3))
        local function Same() return Rows(dd, 3) == table.concat({ "Plonk Friends", EN, UK }, " | ") end
        ns.Screen.Sync()
        Res(out, "B walk: the label ours, the rows as typed", la:GetText() == UK and Same(), la:GetText())
        M.key(true)
        Res(out, "B held: the label whole English", la:GetText() == EN, la:GetText())
        Res(out, "B held: the rows as typed (the one named like our word too)", Same(), Rows(dd, 3))
        M.key(false)
        Res(out, "B released: the label ours again", la:GetText() == UK, la:GetText())
        Res(out, "B released: the rows as typed (the one named like its English too)", Same(), Rows(dd, 3))
        Uadd("eui off")
        Res(out, "B module off: the label whole English", la:GetText() == EN, la:GetText())
        Res(out, "B module off: the rows as typed", Same(), Rows(dd, 3))
        Uadd("eui on")
        Res(out, "B on again: the label ours, the rows as typed", la:GetText() == UK and Same(),
            la:GetText() .. " / " .. Rows(dd, 3))
        Uadd("all off")
        Res(out, "B UADD off: the label whole English, the rows as typed", la:GetText() == EN and Same(),
            la:GetText() .. " / " .. Rows(dd, 3))
        Uadd("all on")
        -- C: the player leaves two communities; two lists later they are forgotten
        Clubs({ "Plonk Friends" })
        C.List()
        C.List()
        Res(out, "C a community the player left is forgotten", T.Is("Plonk Friends") and not T.Is(UK)
            and not T.Is(EN), tostring(T.Is(UK)) .. " " .. tostring(T.Is(EN)))
        Res(out, "no boxes", Boxes())
        Res(out, "the whole step: no error", #H.errors == errs, (H.errors[errs + 1] or {}).msg)
        dd.Close()
        rgn:Hide()
        lf:Hide()
    end)
    if not ok then Res(out, "the step ran", false, err) end
    -- clean: its own C.List back under ours, UADD on
    pcall(Uadd, "eui off")
    C.List = M.commList
    pcall(Uadd, "eui on")
    E.BuildVisOptsCBDropdown, E.PanelPP, E.RegisterWidgetRefresh = was[1], was[2], was[3]
    for k in pairs(clubs) do clubs[k] = nil end
    ns.EUI[Key(EN)] = nil
    pcall(T.Forget)
    Forget()
    return out
end
