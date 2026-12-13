-- Steps 7-16 of flow_pl.py (flow_pl.lua has 1-6 and the helpers): Search headers, Cooltip, the prompt panel, the plate,
-- box cases, a fight, errors, and the fresh games (built while held, built while off, the scripting list).
local H = HARNESS
local M, R = H.pl, H.pl.R
local h = M.h
local CyrFont, Res, Show, Uadd, Cyr, Same, Drawn, Backs, Key, UK = h.CyrFont, h.Res, h.Show, h.Uadd, h.Cyr, h.Same, h.Drawn,
    h.Backs, h.Key, h.UK
local Page1, Page1Want, Page1Fonts, Plate0, Hover, Tips, TipWant = h.Page1, h.Page1Want, h.Page1Fonts, h.Plate0, h.Hover,
    h.Tips, h.TipWant
local S, ns, T

R[7] = function()                                      -- the Search page reads the tab buttons with GetText
    local out = {}
    S.Select(4) M.wait(0.4)
    local hd, tabs = S.Headers(), S.TabTexts()
    local function Whole(i)                             -- whole Ukrainian in a Cyrillic font, or whole English
        local t, fs = hd[i], S.opt.headers[i].widget
        return (t == UK["tab" .. i] and CyrFont(fs)) or (t == T["tab" .. i] and not Cyr(t))
    end
    Res(out, "Search headers (read from the tab buttons): whole Ukrainian in a Cyrillic font, or whole English",
        Whole(1) and Whole(2) and Whole(3), Show({ tostring(hd[1]), tostring(hd[2]), tostring(hd[3]) }))
    Res(out, "Search: the tab buttons still show ours", tabs[1] == UK.tab1 and tabs[4] == UK.tab4, Show(tabs))
    Res(out, "Search: no Cyrillic in a Latin font anywhere", #Drawn() == 0, table.concat(Drawn(), "; "))
    S.Select(1)
    return out
end

R[8] = function()
    local out = {}
    local hit = S.opt.hit
    for round = 1, 2 do
        Hover(hit) M.wait(0.3)
        local t = Tips()
        Res(out, "Cooltip on a Plater host, hover " .. round .. ": lines ours, in a Cyrillic font", Same(t, TipWant(UK))
            and CyrFont(S.Cool.lines[1].L) and CyrFont(S.Cool.lines[2].L), Show(t))
        S.Cool:Hide()
    end
    H.combat = true                                    -- no walk in a fight: a known line is answered by its own hooks
    Hover(hit) M.wait(0.3)
    Res(out, "Cooltip hover in a fight: no Cyrillic in a Latin font (its font set after the text)", #Drawn() == 0, table.concat(Drawn(), "; "))
    S.Cool:Hide()
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED") M.wait(0.3)
    Res(out, "Cooltip right column: a number stays", S.Cool.lines[2].R:GetText() == "12", S.Cool.lines[2].R:GetText())
    S.OtherTip(T.tipHead) M.wait(0.3)
    Res(out, "a Details-like host on the shared cooltip: the same text stays English, in the lib's own font",
        S.Cool.lines[1].L:GetText() == T.tipHead and S.Cool.lines[1].L:GetFont() == S.FRIZ, S.Cool.lines[1].L:GetText())
    S.Cool:Hide()
    M.key(true) Hover(hit) M.wait(0.3)
    Res(out, "Cooltip hover while held: English", Same(Tips(), TipWant(T)), Show(Tips()))
    S.Cool:Hide()
    M.key(false) M.wait(0.2)
    Hover(hit) M.wait(0.3)
    Res(out, "Cooltip hover after release: ours", Same(Tips(), TipWant(UK)), Show(Tips()))
    S.Cool:Hide()
    Uadd("off")
    Hover(hit) M.wait(0.3)
    Res(out, "Cooltip off: English, the lib's font", Same(Tips(), TipWant(T)) and S.Cool.lines[1].L:GetFont() == S.FRIZ, Show(Tips()))
    S.Cool:Hide()
    Uadd("on")
    return out
end

R[9] = function()
    local out = {}
    local function Want(w, m) return { m, w.yes, w.no, w.promptTitle } end   -- message, both buttons, the title bar
    local function Cyrs(p) return CyrFont(p.prompt) and CyrFont(p.button_true.text) and CyrFont(p.button_false.text) and CyrFont(p.TitleBar.text) end
    local function Latin(p) return p.prompt:GetFont() == S.FRIZ and p.button_true.text:GetFont() == S.FRIZ
        and p.button_false.text:GetFont() == S.FRIZ and p.TitleBar.text:GetFont() == S.FRIZ end
    local p = S.PromptPlater() M.wait(0.3)
    local t = S.PromptTexts()
    Res(out, "the prompt shown by Plater: message, both buttons and the title ours, in a Cyrillic font",
        Same(t, Want(UK, UK.promptPlater)) and Cyrs(p), Show(t))
    S.PromptClose()
    p = S.PromptOther() M.wait(0.3)
    t = S.PromptTexts()
    Res(out, "the prompt shown by another addon (the same panel): message, buttons and title English, the framework's font",
        Same(t, Want(T, T.promptOther)) and Latin(p), Show(t))
    S.PromptClose()
    p = S.PromptPlater() M.wait(0.3)
    t = S.PromptTexts()
    Res(out, "the same panel shown by Plater again: ours again", Same(t, Want(UK, UK.promptPlater)) and Cyrs(p), Show(t))
    M.key(true)
    t = S.PromptTexts()
    Res(out, "prompt while held: English", Same(t, Want(T, T.promptPlater)), Show(t))
    M.key(false)
    Uadd("off")
    t = S.PromptTexts()
    Res(out, "prompt off: English, the framework's font", Same(t, Want(T, T.promptPlater)) and Latin(p), Show(t))
    Uadd("on")
    S.PromptClose()
    return out
end

R[10] = function()
    local out = {}
    S.PlateRefresh() M.wait(0.3)
    Res(out, "the plate set again by Plater: text and font as Plater drew them", Plate0(), Show(S.PlateState()))
    H.combat = true
    S.PlateRefresh() M.wait(0.2)
    Res(out, "the plate in a fight: untouched", Plate0(), Show(S.PlateState()))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED") M.wait(0.3)
    Uadd("off") Uadd("on")
    S.PlateRefresh() M.wait(0.2)
    Res(out, "the plate after off and on: untouched", Plate0(), Show(S.PlateState()))
    return out
end

R[11] = function()
    local out, bad = {}, {}
    local cases = {}
    for _, t in ipairs(M.BOX_MARKS) do cases[#cases + 1] = t end
    cases[#cases + 1] = M.BOX_LONG
    local o = S.opt
    for i, text in ipairs(cases) do
        local en = "Wobbly boxcase " .. i
        ns.PL[Key(en)] = text
        ns.Words.Forget() ns.Screen.W.Forget()
        o.title:SetText(en) S.DF.SetTemplate(o.title)
        o.buttons[1].text:SetText(en) S.DF.SetTemplate(o.buttons[1].text, 10)
        S.Cool:Reset() S.Cool:SetHost(S.opt.hit) S.Cool:AddLine(en, "") S.Cool:ShowCooltip()
        M.wait(0.3)
        for what, fs in pairs({ title = o.title, tab = o.buttons[1].text, cool = S.Cool.lines[1].L }) do
            local t = fs:GetText()
            if not (type(t) == "string" and Cyr(t) and not t:find("[A-Za-z]") and CyrFont(fs)) then
                bad[#bad + 1] = i .. " " .. what .. ": " .. tostring(t)
            end
        end
    end
    Res(out, "box cases (marks, one long text) in the title, a Cooltip line and a tab button: whole Ukrainian, a Cyrillic font",
        #bad == 0, Show(bad))
    S.Cool:Hide() S.Redraw() M.wait(0.1)
    return out
end

R[12] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    H.combat = true
    Uadd("on")
    InCombatLockdown = fight
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.3)
    Res(out, "turned on in a fight: ours when the fight ends", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    return out
end

R[13] = function()
    local mt = getmetatable(ns.PL)
    setmetatable(ns.PL, { __index = function() error("pl: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.PL, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Same(Page1(), Page1Want(T)),
        tostring(ns.On()) .. " | " .. Show(Page1()))
end

-- Fresh game: the options window first built while the hold key is down (lesson 71): English, then ours on release.
R[14] = function()
    M.inject()
    local out = {}
    M.key(true)
    S.OpenOptions() M.wait(0.6)
    local held = Page1()
    Res(out, "built while held: English", Same(held, Page1Want(T)), Show(held))
    S.Select(3) M.wait(0.3)
    Res(out, "a page built while held: English", S.opt.demandLabel.widget:GetText() == T.demandText, S.opt.demandLabel.widget:GetText())
    S.Select(1)
    M.key(false) M.wait(0.3)
    Res(out, "released: the first page ours, in a Cyrillic font", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    S.Select(2) M.wait(0.3)
    local t2 = S.opt.timerLabel.widget
    Res(out, "released: a page built hidden while held is ours when shown, in a Cyrillic font",
        t2:GetText() == UK.timerText and CyrFont(t2), t2:GetText())
    S.Select(3) M.wait(0.3)
    local t3 = S.opt.demandLabel.widget
    Res(out, "released: a page built while held is ours when shown again, in a Cyrillic font",
        t3:GetText() == UK.demandText and CyrFont(t3), t3:GetText())
    S.Select(1)
    Res(out, "no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

-- Fresh game: the options window first built while the module is off, then on.
R[15] = function()
    M.inject()
    local out = {}
    Uadd("off")
    S.OpenOptions() M.wait(0.6)
    Res(out, "built while off: English, Plater's fonts", Same(Page1(), Page1Want(T)) and #Backs() == 0, Show(Page1()))
    Uadd("on")
    M.wait(0.3)
    Res(out, "on: ours, in a Cyrillic font", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    S.Select(4) M.wait(0.4)
    local hd = S.Headers()
    Res(out, "Search page built after on: headers whole Ukrainian in a Cyrillic font, or whole English",
        (hd[1] == UK.tab1 and CyrFont(S.opt.headers[1].widget)) or hd[1] == T.tab1, Show({ tostring(hd[1]), tostring(hd[2]), tostring(hd[3]) }))
    Res(out, "no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

-- Fresh game, lesson 13: a script and a mod the player named exactly as one of our texts stay as typed, in Plater's
-- font, while the same English on other pages is ours.
R[16] = function()
    M.inject()
    local out = {}
    S.OpenScripts() M.wait(0.8)
    local sc = S.opt.scripts
    local want = { T.label, "Gizmo script one", T.button }
    local function Stay()
        local names = S.ScriptNames()
        local fonts = true
        for _, row in ipairs(sc.rows) do fonts = fonts and not CyrFont(row.name) and row.name:GetFont() == S.FRIZ end
        for _, row in ipairs(sc.mods) do fonts = fonts and not CyrFont(row.name) and row.name:GetFont() == S.FRIZ end
        return Same(names, want) and fonts, Show(names)
    end
    Res(out, "the scripting list header and mod header are ours, in a Cyrillic font",
        sc.head.widget:GetText() == UK.scriptsHead and sc.modHead.widget:GetText() == UK.modsHead and CyrFont(sc.head.widget),
        tostring(sc.head.widget:GetText()))
    local ok, d = Stay()
    Res(out, "a script and a mod named as one of our texts stay as typed, in Plater's font", ok, d)
    S.Redraw() M.wait(0.5)
    ok, d = Stay()
    Res(out, "the list drawn again by Plater: the names stay as typed", ok, d)
    Res(out, "the same English on the first page is still ours", Same(Page1(), Page1Want(UK)) and Page1Fonts(), Show(Page1()))
    M.key(true)
    ok, d = Stay()
    Res(out, "held: the names stay as typed", ok, d)
    M.key(false)
    Uadd("off")
    ok, d = Stay()
    Res(out, "off: the names as typed, Plater's fonts back", ok and #Backs() == 0, d .. " | " .. table.concat(Backs(), "; "))
    Uadd("on")
    S.Redraw() M.wait(0.5)
    ok, d = Stay()
    Res(out, "on again: the names stay as typed", ok, d)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

-- Fresh game: the DF switch label "ON" has the hash of the prompt's "No" (Code.005974c2). Data must never hold it: the
-- switch stays "ON" in the framework's font, while the "No" button of a Plater prompt is ours by its exact text.
R[17] = function()
    M.inject()
    local out = {}
    S.OpenOptions() M.wait(0.6)
    local sw = S.opt.switch
    local function On() return sw.widget:GetText() == T.switchOn and sw.widget:GetFont() == S.FRIZ end
    Res(out, "the switch label stays ON after the walk, in the framework's font", On(), tostring(sw.widget:GetText()))
    S.Redraw() M.wait(0.4)
    Res(out, "the switch label drawn again by Plater: ON", On(), tostring(sw.widget:GetText()))
    S.Select(2) S.Select(1) M.wait(0.3)
    Res(out, "the switch label after a tab click: ON", On(), tostring(sw.widget:GetText()))
    M.key(true) M.key(false)
    Res(out, "the switch label after hold and release: ON", On(), tostring(sw.widget:GetText()))
    local p = S.PromptPlater() M.wait(0.3)
    Res(out, "the No button of a Plater prompt is ours (exact text), in a Cyrillic font",
        p.button_false.text:GetText() == UK.no and CyrFont(p.button_false.text), tostring(p.button_false.text:GetText()))
    Res(out, "the switch label is still ON with that prompt open", On(), tostring(sw.widget:GetText()))
    S.PromptClose()
    p = S.PromptOther() M.wait(0.3)
    Res(out, "the No button of another addon's prompt stays English", p.button_false.text:GetText() == T.no,
        tostring(p.button_false.text:GetText()))
    S.PromptClose()
    Uadd("off")
    Res(out, "off: the switch label is ON, the framework's font", On(), tostring(sw.widget:GetText()))
    Uadd("on")
    return out
end

-- The stand-in and the module are looked up when a step runs (the game starts after this file is read).
for n = 7, 17 do
    local f = R[n]
    R[n] = function()
        if not M.S then M.inject() end
        S, ns, T = M.S, M.ns, M.T
        return f()
    end
end
