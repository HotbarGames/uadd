-- Step 15 for flow_eui.py (EllesmereUI 10.0.8): its Shown Communities picker. flow_eui.py loads the pinned parent
-- file EllesmereUI_Communities.lua (and EllesmereUI_MailContacts.lua, which draws nothing of ours) right after the
-- stand-in's files, as the client loads it before UADD; its English is read there at run time, never written down.
-- The checkbox dropdown it hands its rows to is a stand-in here, shaped as the pinned one
-- (EllesmereUI_Widgets_CheckboxDropdowns.lua): rows and the summary through EllesmereUI.L on each open, fonts set by
-- hand from the fallback read at build, the menu on the gamepad overlay layer (a named root the walker sees).
-- Proves: its empty-list row turns ours in a Cyrillic font; whole English held, with the module off and with UADD
-- off; the player's community names stay as typed through L and through the walk, and are never noted as missed,
-- even one named like a text of ours (lesson 13 again); off gives its own C.List back, and leaves another addon's
-- hook on top alone (lesson 37); no boxes, no errors.
local H = HARNESS
local M = H.eui
local R = M.R

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

-- Before the pinned files run: the two helpers they take at load (as EllesmereUI_SharedHelpers.lua has them).
function M.commPrep()
    local E = EllesmereUI
    M.commErrs = #H.errors
    E.IS_FOREVER = true
    E.IsSecret = E.IsSecret or function(v) return v ~= nil and issecretvalue(v) end
    E.PlainString = E.PlainString or function(v)
        if type(v) == "string" and not issecretvalue(v) and v ~= "" then return v end
        return nil
    end
end
function M.commLoaded()
    local C = EllesmereUI.Communities
    M.commLoadErrs = #H.errors - (M.commErrs or 0)
    M.comm = type(C) == "table" and C or nil
    M.commList = M.comm and rawget(M.comm, "List") or nil     -- its own function, before UADD loads
end

local clubs = {}
C_Club = C_Club or {}
C_Club.GetSubscribedClubs = function() return clubs end
C_Club.GetClubMembers = C_Club.GetClubMembers or function() return {} end
C_Club.GetMemberInfo = C_Club.GetMemberInfo or function() return nil end

-- The stand-in dropdown: rgn is a row of its options page (under a named root).
local function Dropdown(parent, w, lvl, items, getFn)
    local E = EllesmereUI
    local itemsFn = type(items) == "function" and items or nil
    local list = itemsFn and itemsFn() or items
    local font = E.ResolveFont("own")                   -- its fontPath = EllesmereUI.EXPRESSWAY, read at build
    local dd = CreateFrame("Button", nil, parent)
    dd:SetSize(w, 30)
    dd:SetPoint("RIGHT")
    local lbl = dd:CreateFontString(nil, "OVERLAY")
    lbl:SetFont(font, 13, "")
    lbl:SetPoint("LEFT")
    local function Summary()
        local n, total = 0, 0
        for _, item in ipairs(list) do
            if not item.isHeader then
                total = total + 1
                if getFn(item.key) then n = n + 1 E.L(item.label) end
            end
        end
        if n == 0 then return E.L("None") elseif n == total then return E.L("All") end
        return E.Lf("%1$d of %2$d", n, total)
    end
    local function Update() lbl:SetText(Summary()) end
    Update()
    local layer = _G.EllesmereUI_PadOverlayLayer or CreateFrame("Frame", "EllesmereUI_PadOverlayLayer", UIParent)
    layer:SetAllPoints(UIParent)
    layer:Show()
    local menu = CreateFrame("Frame", nil, layer)
    menu:SetSize(w, 300)
    menu:SetPoint("CENTER")
    menu:Hide()
    dd.rows = {}
    function dd.Open()                                   -- the menu rebuilds on every open (items read again)
        if itemsFn then list = itemsFn() end
        for _, fs in ipairs(dd.rows) do fs:Hide() end
        for i, item in ipairs(list) do
            local fs = dd.rows[i]
            if not fs then
                fs = menu:CreateFontString(nil, "OVERLAY")
                fs:SetFont(font, item.isHeader and 10 or 13, "")
                fs:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -18 * i)
                dd.rows[i] = fs
            end
            fs:SetText(E.L(item.label))
            fs:Show()
        end
        Update()
        dd._ddMenu = menu                                -- as the pinned one keeps it (ddBtn._ddMenu = menu)
        menu:Show()
    end
    function dd.Close() menu:Hide() end
    dd.menu, dd.label = menu, lbl
    return dd, Update
end
M.commDropdown, M.clubs = Dropdown, clubs               -- for step 16 (flow_eui8.lua)

R[15] = function()
    local out = {}
    local U, ns, E = UADD, H.ns.UADD_EllesmereUI, EllesmereUI
    local C = M.comm
    if not C then
        return Res(out, "the pinned EllesmereUI_Communities.lua ran", nil,
            "SKIP: not in the pin (python3 tools/pin_addons.py)")
    end
    Res(out, "its two new files load with no error", M.commLoadErrs == 0, M.commLoadErrs)
    local function Key(en) return "Code." .. U.Hash(en) end
    local function Forget() for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end end
    local function Boxes() local b = H.cyrBoxes(20) return #b == 0, table.concat(b, " | "):sub(1, 300) end
    if not ns.On() then SlashCmdList.UADD("eui on") M.wait(0.3) end
    local errs = #H.errors
    local was = { E.BuildVisOptsCBDropdown, E.PanelPP, E.RegisterWidgetRefresh, U.Missed, E.OverlayParent }
    E.BuildVisOptsCBDropdown = Dropdown
    E.PanelPP = E.PanelPP or { Point = function(f, ...) f:ClearAllPoints() f:SetPoint(...) end }
    E.RegisterWidgetRefresh = E.RegisterWidgetRefresh or function() end
    local missed = {}
    U.Missed = function(key, text, ...)
        if key == "eui" and type(text) == "string" then missed[text] = true end
        return was[4](key, text, ...)
    end
    EllesmereUIDB = EllesmereUIDB or {}
    for k in pairs(clubs) do clubs[k] = nil end
    local none = C.PickerItems()[1]
    local EMPTY = type(none) == "table" and none.label or nil          -- its own English, from the pinned file
    local EMPTY_UK, OLD = "Тест: порожній список гаджетів", EMPTY and ns.EUI[Key(EMPTY)]
    local NAMED, NAMED_UK = "Wobble Guild Hall", "Зала хиткої гільдії"   -- a text of ours a player may name a community
    local PLAIN = "Plonk Friends"                                          -- a name with nothing of ours
    if EMPTY then ns.EUI[Key(EMPTY)] = EMPTY_UK end
    ns.EUI[Key(NAMED)] = NAMED_UK
    Forget()
    local ok, err = pcall(function()
        Res(out, "its empty list gives one header row", EMPTY ~= nil and none.isHeader == true, EMPTY)
        Res(out, "on: C.List is ours on top (installed at load, lesson 37)", ns.Typed.OnTop() and C.List ~= M.commList)
        local rgn = CreateFrame("Frame", "EllesmereUIStandCommRow", UIParent)
        rgn:SetSize(400, 40)
        rgn:SetPoint("TOP")
        rgn.GetFrameLevel = rgn.GetFrameLevel or function() return 1 end
        C.BuildPicker(rgn)
        local dd = rgn._control
        Res(out, "its picker builds through the dropdown", type(dd) == "table" and dd.Open ~= nil)
        dd.Open()
        local row = dd.rows[1]
        Res(out, "no communities: its header row is ours", row:GetText() == EMPTY_UK, row:GetText())
        Res(out, "no communities: in a Cyrillic font", U.IsCyrFont((row:GetFont())), tostring((row:GetFont())))
        Res(out, "no communities: no boxes", Boxes())
        M.key(true)
        dd.Open()
        Res(out, "held: its header row whole English", row:GetText() == EMPTY, row:GetText())
        M.key(false)
        dd.Open()
        Res(out, "released: ours again", row:GetText() == EMPTY_UK, row:GetText())
        SlashCmdList.UADD("eui off") M.wait(0.3)
        Res(out, "module off: its own C.List back (lesson 37)", rawget(C, "List") == M.commList)
        dd.Open()
        Res(out, "module off: its header row whole English", row:GetText() == EMPTY, row:GetText())
        SlashCmdList.UADD("eui on") M.wait(0.3)
        Res(out, "module on again: ours on top again", ns.Typed.OnTop())
        SlashCmdList.UADD("all off") M.wait(0.3)
        dd.Open()
        Res(out, "UADD off: its header row whole English", row:GetText() == EMPTY, row:GetText())
        SlashCmdList.UADD("all on") M.wait(0.3)
        -- the player's communities, one named like a text of ours
        clubs[1] = { clubId = 501, clubType = 1, name = NAMED }
        clubs[2] = { clubId = 502, clubType = 1, name = PLAIN }
        Forget()
        dd.Open()
        local got = {}
        for i = 1, 2 do got[i] = dd.rows[i]:GetText() end
        local texts = { got[1], got[2] }
        table.sort(texts)
        Res(out, "communities: each name stays as typed in its row (lesson 13 again)",
            texts[1] == PLAIN and texts[2] == NAMED, table.concat(texts, " | "))
        Res(out, "communities: a name like a text of ours stays as typed through L", E.L(NAMED) == NAMED, E.L(NAMED))
        Res(out, "communities: not noted as missed", not missed[PLAIN] and not missed[NAMED],
            tostring(missed[PLAIN]) .. " " .. tostring(missed[NAMED]))
        ns.Screen.Sync()
        local swapped = false
        for i = 1, 2 do if dd.rows[i]:GetText() ~= got[i] then swapped = true end end
        Res(out, "communities: the walk leaves the names as typed", not swapped, dd.rows[1]:GetText())
        M.key(true)
        M.key(false)
        Res(out, "communities: held and released, the names as typed", dd.rows[1]:GetText() == got[1]
            and dd.rows[2]:GetText() == got[2], dd.rows[1]:GetText())
        -- another addon hooks over ours: off leaves its hook on top
        local other = function(...) return M.commList(...) end
        C.List = other
        SlashCmdList.UADD("eui off") M.wait(0.3)
        Res(out, "off under another addon's hook: its hook stays on top", rawget(C, "List") == other)
        C.List = M.commList
        SlashCmdList.UADD("eui on") M.wait(0.3)
        Res(out, "on again: ours on top, the names known again", ns.Typed.OnTop() and #C.List() == 2
            and E.L(NAMED) == NAMED)
        Res(out, "communities: no boxes", Boxes())
        Res(out, "the whole step: no error", #H.errors == errs, (H.errors[errs + 1] or {}).msg)
        dd.Close()
        rgn:Hide()
    end)
    if not ok then Res(out, "the step ran", false, err) end
    E.BuildVisOptsCBDropdown, E.PanelPP, E.RegisterWidgetRefresh, U.Missed = was[1], was[2], was[3], was[4]
    for k in pairs(clubs) do clubs[k] = nil end
    if EMPTY then ns.EUI[Key(EMPTY)] = OLD end
    ns.EUI[Key(NAMED)] = nil
    pcall(ns.Typed.Forget)
    Forget()
    return out
end
