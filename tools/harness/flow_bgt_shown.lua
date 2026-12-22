-- Step 16 of flow_bgt.py (a game of its own): the shapes of the owner's check of 2026-12-21 (UADD_Baganator/Shown.lua)
-- and the options window's tabs fitted to our words on their first open (Screen.lua Refit). Made-up English, made-up
-- Ukrainian put into ns.BGT by "Code."..UADD.Hash(en), as the real data is keyed. The game's own words (its SEARCH
-- global, the hearthstone's item name) are the game's, set here as the client has them.
local H = HARNESS
local M = H.bgt
local R, Res = M.R, M.Res

R[16] = function()
    M.inject()
    local S, U, ns = BaganatorStandIn, UADD, H.ns.UADD_Baganator
    local out = {}
    local function Key(en) return "Code." .. U.Hash(en) end
    local function Put(en, uk, sort) ns.BGT[Key(en)] = uk if sort then ns.SORT[Key(en)] = sort end end
    Put("%s's Wobblers", "%s: хиталки", "f")
    Put("Plonk Gizmos", "Плонк-гаджети")
    Put("Wobbly Gizmos", "Хиткі гаджети")
    Put("Wobbly gold: %s", "Хитке золото: %s", "v")
    Put("Plonk", "Плонкування гаджетів")
    ns.Words.Forget()
    ns.Screen.W.Forget()
    local function Drawn(en) S.title:SetText(en) M.wait(0.1) return S.title:GetText() end

    local got = Drawn("Hoba Beshketnyk's Wobblers")
    Res(out, "a title with the player's name before 's: our template, the name as it is",
        got == "Hoba Beshketnyk: хиталки", got)
    got = Drawn("      |cffffffffPlonk Gizmos|r")
    Res(out, "an indented coloured row of its category list: indent and colour kept, ours inside",
        got == "      |cffffffffПлонк-гаджети|r", got)
    got = Drawn("|A:folder:0:0|a |cffffffffPlonk Gizmos|r")
    Res(out, "a section row behind a folder icon: the icon kept, ours after it", got == "|A:folder:0:0|a |cffffffffПлонк-гаджети|r", got)
    got = Drawn("Plonk Gizmos, Wobbly Gizmos")
    Res(out, "a list joined by commas: each part ours", got == "Плонк-гаджети, Хиткі гаджети", got)
    got = Drawn("Plonk Gizmos, Zorp Quix")
    Res(out, "a list with one unknown part: all English", got == "Plonk Gizmos, Zorp Quix", got)

    local was = rawget(_G, "SEARCH")
    SEARCH = "Search"
    ns.Words.Forget()
    got = Drawn("|Tsearch.png:13|t  Search")
    Res(out, "a heading behind an icon in the game's own word: the glossary's word", got == "|Tsearch.png:13|t  Пошук", got)
    SEARCH = "Пошук"
    ns.Words.Forget()
    ns.Screen.W.Forget()
    got = Drawn("|Tsearch.png:13|t  Search")
    Res(out, "the game's global no longer English: the drawn word left alone", got == "|Tsearch.png:13|t  Search", got)
    SEARCH = was

    local A = U.UALL
    local text, ready = A.Text, false
    A.Text = function(s)
        if s ~= "Hearthstone" then return text(s) end
        if not ready then return nil, true end
        return "Камінь Повернення"
    end
    ns.Words.Forget()
    got = Drawn("|cffffffffHearthstone|r")
    Res(out, "its hearthstone header before the name route is ready: English, asked again", got == "|cffffffffHearthstone|r", got)
    local row = "      |cffffffffHearthstone|r"
    got = Drawn(row)
    Res(out, "its indented hearthstone row before the route is ready: English", got == row, got)
    ready = true
    S.title:SetText("x") M.wait(0.05)
    got = Drawn("|cffffffffHearthstone|r")
    Res(out, "its hearthstone header: the item's name from the route, colour kept", got == "|cffffffffКамінь Повернення|r", got)
    got = Drawn(row)
    Res(out, "its indented hearthstone row once the route is ready: ours (no miss was kept)",
        got == "      |cffffffffКамінь Повернення|r", got)
    A.Text = text

    local tw = ns.TipWords()
    Res(out, "a gold line with its value left out: the tooltip gate lets it in", tw.Maybe("Wobbly gold: ") == true)
    got = tw.Translate("Wobbly gold: ")
    Res(out, "a gold line with its value left out: ours, the end kept", got == "Хитке золото: ", got)

    -- the options window: a tab sized to its English when it shows, our longer word put in after
    local f = S.Options()
    local tab = CreateFrame("Button", nil, f)
    tab:SetScript("OnShow", function(self) PanelTemplates_TabResize(self, 15, nil, 70) end)
    tab:SetText("Plonk")
    tab:GetScript("OnShow")(tab)
    f.Tabs[#f.Tabs + 1] = tab
    f.lastIndex = 1
    tab:Show()
    ns.Screen.Later()
    M.wait(0.5)
    local shown = tab:GetText()
    Res(out, "a tab of the options window shows ours", shown == "Плонкування гаджетів", shown)
    Res(out, "the tab is sized again to our word, the next frame", rawget(tab, "__fitText") == "Плонкування гаджетів",
        tostring(rawget(tab, "__fitText")))

    -- the bank window has tabs too (its own, sized by the bank): ours shows there, its width and tab size stay
    local bank = CreateFrame("Frame", "Baganator_CategoryViewBankViewFramedark", UIParent)
    bank:SetSize(300, 200) bank:SetPoint("CENTER")
    local bt = CreateFrame("Button", nil, bank)
    bt:SetScript("OnShow", function(self) PanelTemplates_TabResize(self, 15, nil, 70) end)
    bt:SetText("Plonk")
    bt:GetScript("OnShow")(bt)
    bank.Tabs, bank.lastIndex = { bt }, 1
    bank:Show() bt:Show()
    ns.Screen.Later()
    M.wait(0.5)
    shown = bt:GetText()
    Res(out, "a tab of the bank window shows ours", shown == "Плонкування гаджетів", shown)
    Res(out, "the bank window is not refitted: its width stays", bank:GetWidth() == 300, tostring(bank:GetWidth()))
    Res(out, "the bank window's tab keeps the bank's own sizing", rawget(bt, "__fitText") == "Plonk",
        tostring(rawget(bt, "__fitText")))
    bank:Hide()
    return out
end
