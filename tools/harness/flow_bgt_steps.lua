-- Steps 10-14 of flow_bgt.py (helpers and steps 1-9 are in flow_bgt.lua; they are read through H.bgt).
-- No English of Baganator here: the stand-in's texts are read from BaganatorStandIn.T.
local H = HARNESS
local M = H.bgt
local R, UK = M.R, M.UK
local Res, Uadd, Texts, Is, Show, CyrFont, LockText, Opts, Tip1 = M.Res, M.Uadd, M.Texts, M.Is, M.Show, M.CyrFont,
    M.LockText, M.Opts, M.Tip1
local function Ctx() return BaganatorStandIn, BaganatorStandIn.T, H.ns.UADD_Baganator end

-- 10 the toolbar button's tooltip (read from an XML-fed global when the button is made), the key binding name, the globals.
-- The module fills the binding name only; the BAGANATOR_L_* globals stay the addon's English or ours, whole.
R[10] = function()
    local S, T = Ctx()
    local out = {}
    S.Toolbar()
    S.Hover()
    local h1, h2 = Tip1(), GameTooltipTextLeft2:GetText()
    Res(out, "its tooltip header and text are ours", h1 == UK.glob and h2 == UK.tipText, tostring(h1) .. " | " .. tostring(h2))
    GameTooltip:Hide()
    M.key(true)
    S.Hover()
    Res(out, "held: its tooltip is English", Tip1() == T.glob and GameTooltipTextLeft2:GetText() == T.tipText, Tip1())
    GameTooltip:Hide()
    M.key(false)
    local function Clean(name, en)
        local v = _G[name]
        return v == en or v == UK[name == "BINDING_NAME_BAGANATOR_TOGGLE_BANK" and "bind" or (name == "BAGANATOR_L_SORT" and "glob" or "tipText")]
    end
    Res(out, "the game globals it fills are English or ours, whole", Clean("BAGANATOR_L_SORT", T.glob)
        and Clean("BAGANATOR_L_SORT_TEXT", T.tipText) and Clean("BINDING_NAME_BAGANATOR_TOGGLE_BANK", T.bind),
        tostring(BAGANATOR_L_SORT) .. " | " .. tostring(BINDING_NAME_BAGANATOR_TOGGLE_BANK))
    Uadd("off")
    Res(out, "off: the globals are its English, the binding too", BAGANATOR_L_SORT == T.glob and BAGANATOR_L_SORT_TEXT == T.tipText
        and BINDING_NAME_BAGANATOR_TOGGLE_BANK == T.bind, tostring(BAGANATOR_L_SORT) .. " | " .. tostring(BINDING_NAME_BAGANATOR_TOGGLE_BANK))
    S.Hover()
    Res(out, "off: its tooltip is English", Tip1() == T.glob, Tip1())
    GameTooltip:Hide()
    Uadd("on")
    S.Hover()
    Res(out, "on again: its tooltip is ours", Tip1() == UK.glob, Tip1())
    GameTooltip:Hide()
    local ns, b = H.ns.UADD_Baganator, S.toolbar
    local head = b.tooltipHeader
    -- a tooltip line of its text in one colour code (its bank tabs, currency panel, editor): ours, the code kept
    b.tooltipHeader = LINK_FONT_COLOR:WrapTextInColorCode(T.glob)
    S.Hover()
    Res(out, "a coloured tooltip line: ours inside, the colour kept", Tip1() == LINK_FONT_COLOR:WrapTextInColorCode(UK.glob), Tip1())
    GameTooltip:Hide()
    -- a header of ours copied into the tooltip's title (CategoryViews/Components.lua): our Cyrillic font, no boxes
    S.Redraw() M.wait(0.1)
    b.tooltipHeader = S.headers[1]:GetText()
    S.Hover()
    Res(out, "our header copied into the tooltip: as it came, in a Cyrillic font", Tip1() == b.tooltipHeader
        and Tip1():find("[\208-\210]") ~= nil and CyrFont(GameTooltipTextLeft1), tostring(Tip1()))
    GameTooltip:Hide()
    b.tooltipHeader = "Своя назва гравця"
    S.Hover()
    Res(out, "a Cyrillic line we did not make: left in its own font", Tip1() == b.tooltipHeader
        and not CyrFont(GameTooltipTextLeft1), tostring(Tip1()))
    GameTooltip:Hide()
    -- a section the player named like our text (sections are keyed by an id, the name in .name): stays as typed
    BAGANATOR_CONFIG = { Profiles = { DEFAULT = { category_sections = { ["7"] = { name = T.glob } } } } }
    ns.Words.Forget()
    b.tooltipHeader = T.glob
    S.Hover()
    Res(out, "a section named like our text: stays as the player typed it", Tip1() == T.glob, Tip1())
    GameTooltip:Hide()
    BAGANATOR_CONFIG = nil
    ns.Words.Forget()
    b.tooltipHeader = head
    -- its Settings page not found: asked again at most every 2 s, not on every game menu (Menu.lua asks each time)
    local was, n = Settings, 0
    Settings = { GetCategory = function() n = n + 1 return nil end }
    for _ = 1, 20 do ns.Screen.Canvas() end
    Settings = was
    Res(out, "no Settings page: 20 menus ask the game at most once", n <= 1, n)
    return out
end

-- 11 odd values: nothing throws, a text that is not ours stays as typed, a known text still works after them
R[11] = function()
    local S, T, ns = Ctx()
    local out = {}
    local fs, plain = S.title, S.main:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local long = ("Wobbly gizmo board "):rep(300)
    local odd = { { "empty", "" }, { "spaces", "   " }, { "a number text", "12345" }, { "5700 characters", long },
        { "percent and pipes", "%s %d || |cffzz|r |Hx|h" }, { "many lines", ("a\n"):rep(40) }, { "Cyrillic already", "Вже наше" },
        { "a lone colour code", "|cff33ccff" }, { "a link-like text", "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r" },
        { "the English with an edge space", " " .. T.title }, { "a control byte", "plonk\1gizmo" }, { "a nil", nil }, { "a table", {} } }
    local bad = {}
    for _, o in ipairs(odd) do
        local okP, eP = pcall(plain.SetText, plain, o[2])
        local ok, e = pcall(fs.SetText, fs, o[2])
        M.wait(0.06)
        if ok ~= okP then bad[#bad + 1] = o[1] .. " throws: " .. tostring(e) end
        if ok and type(o[2]) == "string" and fs:GetText() ~= plain:GetText() and o[1] ~= "the English with an edge space" then
            bad[#bad + 1] = o[1] .. " changed"
        end
    end
    Res(out, "odd texts: nothing throws, a text that is not ours stays as it came", #bad == 0, table.concat(bad, "; "):sub(1, 300))
    fs:SetText(T.title) M.wait(0.1)
    Res(out, "a known text is still ours after them", fs:GetText() == UK.title and ns.On(), fs:GetText())
    local okW, a, b = pcall(ns.Words.Translate, nil), pcall(ns.Words.Translate, {}), pcall(ns.Words.Translate, 42)
    Res(out, "Words.Translate takes nil, a table and a number", okW and a and b, "")
    -- its dialogs share one counter over every kind and skin: the 13th one is walked too
    local last
    for i = 1, 13 do
        last = _G["BaganatorDialog" .. i] or CreateFrame("Frame", "BaganatorDialog" .. i, UIParent)
    end
    local dl = last:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dl:SetText(T.title)
    last:Show()
    M.wait(0.2)
    Res(out, "its 13th dialog is walked: ours", dl:GetText() == UK.title, dl:GetText())
    -- a character's row in its character list (the row holds fullName): the name stays, even when it reads like ours
    local row = CreateFrame("Button", nil, S.main)
    row.fullName = "Quix-Gizmo"
    local rl = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rl:SetText(T.title)
    row:Show()
    M.wait(0.2)
    Res(out, "a character row's name stays as it is", rl:GetText() == T.title, rl:GetText())
    row:Hide() last:Hide()
    S.Redraw() M.wait(0.1)
    return out
end

-- 12 a window made in a fight: left English, ours when the fight ends; the lock compare works in a fight too
R[12] = function()
    local S, T = Ctx()
    local out, fight = {}, InCombatLockdown
    InCombatLockdown = function() return true end
    local f, tab = Opts(2)
    local mid = { S.optTitle:GetText(), LockText() }
    InCombatLockdown = fight
    Res(out, "in a fight: the lock compare finds its checkbox", S.optErr == nil and S.lockOk == true, S.optErr)
    Res(out, "in a fight: the new window is walked later, not now", mid[1] == T.opt and mid[2] == T.lock, tostring(mid[1]) .. " | " .. tostring(mid[2]))
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.2)
    Res(out, "the fight ends: the new window is ours", S.optTitle:GetText() == UK.opt and LockText() == UK.lock,
        S.optTitle:GetText())
    return out
end

-- 13 off and on 25 times, the window made and rebuilt between: ends whole, ours then English then ours, no growth
R[13] = function()
    local S, T = Ctx()
    local out = {}
    for i = 1, 25 do
        SlashCmdList.UADD("bgt off") H.step(0.05)
        if i % 5 == 0 then S.Options() S.OptionsTab(2) end
        SlashCmdList.UADD("bgt on") H.step(0.05)
    end
    M.wait(0.5)
    Res(out, "after 25 off/on: ours again, the compare never failed", Is(Texts(), UK) and S.optErr == nil and S.lockOk == true, Show(Texts()))
    Res(out, "after 25 off/on: the main window's font is Cyrillic", CyrFont(S.title) and CyrFont(S.tab.fs), "")
    Uadd("off")
    Res(out, "then off: English and the addon's own font", Is(Texts(), T) and not CyrFont(S.title) and not CyrFont(S.named), Show(Texts()))
    Uadd("on")
    Res(out, "and on: ours", Is(Texts(), UK), Show(Texts()))
    return out
end

R[14] = function()
    local S, T, ns = Ctx()
    local mt = getmetatable(ns.BGT)
    setmetatable(ns.BGT, { __index = function() error("bgt: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.BGT, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), T),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end
