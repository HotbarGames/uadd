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
    Put("Rummage, have a go at %s", "Порийтеся, наприклад %s", "f")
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
    -- the owner's shot of 2026-12-28: a default category named by an item class no route has
    local info, asked = C_Item.GetItemClassInfo, 0
    C_Item.GetItemClassInfo = function(i) return i == 0 and "Consumable" or i == 7 and "Trade Goods" or nil end
    A.Text = function(s)
        if s == "Trade Goods" then return "Товари для Ремесел" end
        if s == "Consumable" then asked = asked + 1 return nil, asked == 1 end
        return text(s)
    end
    ns.Words.Forget()
    ns.Screen.W.Forget()
    got = Drawn("|cffffffffConsumable|r")
    Res(out, "an item class while the route is not ready: English, asked again", got == "|cffffffffConsumable|r", got)
    S.title:SetText("x") M.wait(0.05)
    got = Drawn("|cffffffffConsumable|r")
    Res(out, "an item class no route has: the glossary's word, colour kept", got == "|cffffffffВитратне|r", got)
    got = Drawn("Consumable")
    Res(out, "the same class name alone: the glossary's word", got == "Витратне", got)
    got = Drawn("Trade Goods")
    Res(out, "an item class the route has: the route's word first", got == "Товари для Ремесел", got)
    C_Item.GetItemClassInfo = info
    A.Text = text

    -- the search box's hint, put in anew at each show; what is typed is never changed
    ns.Words.Forget()
    local box = S.box
    box.Instructions = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    box.Instructions:SetPoint("LEFT")
    box.Instructions:SetText("Rummage, have a go at plonk")
    box:SetText("Plonk Gizmos")
    ns.Screen.Later()
    M.wait(0.5)
    got = box.Instructions:GetText()
    Res(out, "the search box's hint: ours, the sample word as it is", got == "Порийтеся, наприклад plonk", got)
    box.Instructions:SetText("Rummage, have a go at wobble")
    got = box.Instructions:GetText()
    Res(out, "the hint put in anew: ours at once", got == "Порийтеся, наприклад wobble", got)
    box.Instructions:SetText("Rummage, have a go at ~wobble|plonk&<40")
    got = box.Instructions:GetText()
    Res(out, "a hint with the search's own signs: ours, the sample as it is", got == "Порийтеся, наприклад ~wobble|plonk&<40", got)
    got = Drawn("Rummage, have a go at wobble")
    Res(out, "the same words outside an edit box: no small-letter name in a slot", got == "Rummage, have a go at wobble", got)
    box.Instructions:SetText("Rummage, have a go at wobble")
    Res(out, "the typed text stays, though it is a text of ours", box:GetText() == "Plonk Gizmos", box:GetText())
    SlashCmdList.UADD("bgt off") M.wait(0.1)
    got = box.Instructions:GetText()
    Res(out, "off: the hint's English back", got == "Rummage, have a go at wobble", got)
    SlashCmdList.UADD("bgt on") M.wait(0.5)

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
