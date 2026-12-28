-- Steps on the game's settings window around the real BetterBlizzFrames's pages (flow_bbf_real.py): the names in the tree and
-- the search box's hint (Pages.lua), and the places the owner saw run over a neighbour (step fit). First the parts of that
-- window the harness lacks: a category's name can be set, the tree draws a row's label once from the name and uses its rows
-- again, a row's label gets the game's font object of its state each time it is drawn, hovered or picked, and opening a page
-- sets currentLayout and calls DisplayLayout, which the addon hooks. Step treefight: those rows in a fight, on and off.
local H, M = HARNESS, HARNESS.bbfr
local R, Res, P = M.R, M.Res, M.P
local panel = SettingsPanel

local register = Settings.RegisterCanvasLayoutCategory
Settings.RegisterCanvasLayoutCategory = function(frame, name)
    local c, layout = register(frame, name)
    c.SetName = function(s, n) s.name = n end
    return c, layout
end
local rows, box = {}, H.bbfPlain(CreateFrame("Frame", nil, panel))
panel.CategoryList = { ScrollBox = box }
box.ForEachFrame = function(_, fn) for _, r in ipairs(rows) do if r:IsShown() then fn(r) end end end
local list, still = {}, false
local function State(r, lit) r.Label:SetFontObject(lit and GameFontHighlight or GameFontNormal) end
local function Fill(i, cat)
    local r = rows[i]
    if not r then
        r = CreateFrame("Button", nil, box)
        r.Label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        r.GetElementData = function(s) return { data = { category = s.cat } } end
        rows[i] = r
    end
    r.cat = cat
    r.Label:SetText(cat:GetName())
    if not still then State(r, false) end
    r:Show()
end
function box:Update()                              -- a row for each category, its label from the name, once
    for i, cat in ipairs(list) do Fill(i, cat) end
    for i = #list + 1, #rows do rows[i]:Hide() end
end
local function Draw(l) list = l box:Update() end
function panel:DisplayLayout() end
local select = panel.SelectCategory
function panel:SelectCategory(cat)
    select(self, cat)
    self.currentLayout = { frame = cat.frame }
    self:DisplayLayout(self.currentLayout)
end

local function Main() return BBF.category end
local function All() return Main():GetSubcategories() end
local function Names() local t = {} for i, c in ipairs(All()) do t[i] = c:GetName() end return t end
local function Same(a, b) for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then return false end end return true end
local function Labels() local t = {} for i, c in ipairs(All()) do t[i] = rows[i].cat == c and rows[i].Label:GetText() or "?" end return t end
local function Font(i) return tostring((rows[i].Label:GetFont())) end

R.tree = function()
    local out, hint = {}, panel.SearchBox.Instructions
    local alien = Settings.RegisterCanvasLayoutCategory(CreateFrame("Frame"), "Wobbly gizmos")
    local word = BBF.L["Misc"]                      -- another addon's page with one of its names
    local twin = Settings.RegisterCanvasLayoutSubcategory(alien, CreateFrame("Frame"), word)
    M.uadd("off")
    local en = Names()
    Draw(All())
    local own, file, small = hint:GetText(), Font(1), hint:GetFont()
    M.uadd("on")
    Settings.OpenToCategory(All()[3]:GetID())
    M.wait(1)
    local uk, left = Names(), {}
    for i, n in ipairs(uk) do if not M.Cyr(n) then left[#left + 1] = n else M.look(rows[i].Label, rows[i].Label:GetText()) end end
    Res(out, "each page name in the settings tree is ours, but the one kept English", #uk > 7 and #left == 1, #uk .. " names; English: " .. M.list(left))
    Res(out, "the rows on screen follow, in a Cyrillic font", Same(Labels(), uk) and UADD.IsCyrFont(Font(3)) and file ~= Font(3), M.list(Labels()))
    Res(out, "another addon's page of the same name is not touched", twin:GetName() == word and alien:GetName() == "Wobbly gizmos", twin:GetName())
    Res(out, "the search box's hint on its page is ours, in a Cyrillic font", M.Cyr(hint:GetText()) and UADD.IsCyrFont((hint:GetFont())), hint:GetText())
    M.look(hint, hint:GetText())
    local seen = UADD.SelfTestRecipes().bbf.frames()
    local has = {}
    for _, f in ipairs(seen) do has[f] = true end
    Res(out, "the self-test reads the names and the hint", has[rows[3]] and has[panel.SearchBox], #seen)
    M.key(true) M.wait(0.5)
    Res(out, "held: the names, rows and hint are English", Same(Names(), en) and Same(Labels(), en) and hint:GetText() == BBF.L["Search_In_BBF"], hint:GetText())
    M.key(false) M.wait(0.5)
    Res(out, "released: ours again", Same(Names(), uk) and Same(Labels(), uk) and M.Cyr(hint:GetText()), hint:GetText())
    Settings.OpenToCategory(alien:GetID())
    M.wait(0.5)
    Res(out, "on another addon's page the game's own hint is back, in its font", hint:GetText() == BBF.L["Search"]
        and hint:GetFont() == small and not UADD.IsCyrFont(small), hint:GetText() .. " " .. small)
    Draw({ All()[3], alien, twin })                -- the list scrolled, no page picked: its rows show other pages at once
    Res(out, "scrolled: a row used again for another addon's page has the game's font, one now ours a Cyrillic one", Font(2) == file
        and Font(3) == file and rows[2].Label:GetText() == "Wobbly gizmos" and UADD.IsCyrFont(Font(1)), Font(1) .. " " .. Font(3))
    Draw(All())
    Settings.OpenToCategory(All()[3]:GetID())
    M.wait(0.5)
    H.combat = true
    M.uadd("off")
    local kept = Names()
    H.combat = false
    M.wait(2.5)
    Res(out, "no name is set in a fight, all are English after it", Same(kept, uk) and Same(Names(), en) and Same(Labels(), en), M.list(Names()))
    Res(out, "off: the hint and the fonts are the game's", (hint:GetText() == BBF.L["Search_In_BBF"] or hint:GetText() == own) and hint:GetFont() == small and Font(3) == file, hint:GetText())
    M.uadd("on")
    M.wait(2)
    panel:Hide()
    return out
end

-- The rows in a fight: each is drawn again, hovered and picked, and none may show our word in a font without its letters.
R.treefight = function()
    local out, alien = {}, Settings.RegisterCanvasLayoutCategory(CreateFrame("Frame"), "Wobbly gadgets")
    local U, bad = UADD, {}
    local function Look(when)                      -- at once: a box of one frame is a box
        for i, r in ipairs(rows) do
            local t = r.Label:GetText()
            if r:IsShown() and M.Cyr(t) and not U.IsCyrFont(Font(i)) then bad[#bad + 1] = when .. ": " .. t end
        end
    end
    local function Mouse(when)
        for _, lit in ipairs({ true, false, true }) do for _, r in ipairs(rows) do State(r, lit) end Look(when) end
    end
    local function Bad() local b = bad bad = {} return #b == 0, M.list(b) end
    M.uadd("off")
    panel:Show()
    local en = {}
    for i, c in ipairs(All()) do en[i] = c:GetName() end
    M.uadd("on") M.wait(1)
    local uk = Names()
    Draw(All())

    H.combat = true
    Mouse("hover") Draw(All()) Look("drawn") Mouse("hover after")
    local ok, what = Bad()
    Res(out, "on, in a fight: rows drawn again, hovered and picked keep a Cyrillic font", ok and Same(Labels(), uk) and M.Cyr(uk[3]), what)
    local path = U.CyrFontPath
    U.CyrFontPath = function() return nil end      -- no font of ours to be had
    Mouse("no font")
    local shown = Labels()
    Draw(All()) Look("no font, drawn")
    ok, what = Bad()
    Res(out, "a row that takes no font of ours shows its English", ok and Same(shown, en) and Same(Labels(), en), what .. " " .. M.list(shown))
    U.CyrFontPath = path
    Draw(All())
    Res(out, "a font again: ours again", Same(Labels(), uk) and U.IsCyrFont(Font(3)), M.list(Labels()))

    local face, size, flags = GameFontNormal:GetFont()
    local latin = "Fonts\\SKURRI.TTF"              -- a player's own Latin font on the game's texts
    GameFontNormal:SetFont(latin, size, flags)
    Draw(All())
    local ours = U.IsCyrFont(Font(3))
    M.uadd("off")
    Res(out, "off in a fight: the rows are English at once, in the game's font", ours and Same(Labels(), en) and Font(3) == latin, Font(3) .. " " .. M.list(Labels()))
    Draw(All()) Look("off, drawn") Mouse("off, hover")
    for _, r in ipairs(rows) do State(r, false) end
    ok, what = Bad()
    Res(out, "off in a fight: rows drawn again and hovered are English, in the game's font", ok and Same(Names(), uk) and Same(Labels(), en)
        and Font(3) == latin, what .. " " .. Font(3) .. " " .. M.list(Labels()))
    M.uadd("on")
    Draw(All())
    still = true                                   -- from here the list writes a row's words only, its font object stays
    Draw({ alien, All()[2], alien })
    Res(out, "on, in a fight: a row used again for another page has the game's font", Font(1) == latin and Font(3) == latin
        and U.IsCyrFont(Font(2)) and rows[1].Label:GetText() == "Wobbly gadgets", Font(1) .. " " .. Font(2) .. " " .. Font(3))
    Draw(All())
    M.uadd("off")
    Draw({ alien, All()[2], alien })
    Res(out, "off in a fight: so has it", Font(1) == latin and Font(2) == latin and Font(3) == latin, Font(1) .. " " .. Font(2) .. " " .. Font(3))
    H.combat = false
    M.wait(2.5)
    GameFontNormal:SetFont(face, size, flags)
    M.uadd("on") M.wait(1)
    Draw(All())

    M.key(true) M.wait(0.5)
    Draw({ alien, All()[2], alien })               -- the first row showed the name kept English, the third one of ours
    M.key(false) M.wait(0.5)
    still = false
    Res(out, "a row used again while the key was held has the game's font after it", Font(3) == face and U.IsCyrFont(Font(2)), Font(2) .. " " .. Font(3))
    panel:Hide()
    local n = #rows + 1
    Fill(n, All()[3])                              -- a row the hook on the list's Update never heard of
    panel:Show()
    Look("opened")
    ok, what = Bad()
    Res(out, "the window opened: a row drawn another way has a Cyrillic font", ok and M.Cyr(rows[n].Label:GetText()), what)
    rows[n]:Hide()
    rows[n] = nil
    panel:Hide()
    return out
end

-- The places of the owner's shots. ENDS: a label (its key) may end no further right than its English does, plus so much
-- (measured: Combat_OOC still ends at its frame's edge; what stands right of the two Castbar_Classic moves with them or has
-- room). The client draws the menus' words 1.21 times as wide as the harness's letter widths, the hint 1.25 times (measured on
-- the shots); the hint has 445 px before the window's button.
local ENDS = { Hide_Totem_Frame = 0, Tweak_Happiness = 0, Hide_Chat_Background = 0, Castbar_Classic = 7, Combat_OOC = 15,
    Kick_Popup_Sauce = 0, Hide_Icon = 2, Hide_Health_Loss_FX = 0, Welcome_Text = 0, Classic_Castbar = 0 }
local MENUS = { "Dark_Mode_Options", "Name_Bg_Options", "Texture_Options", "Color_Tooltips_Options", "Hide_Tooltip_Options" }

R.fit = function()
    local out, W, find, found = {}, M.ns.Words, {}, {}
    for k in pairs(ENDS) do find[W.Translate(BBF.L[k])] = k end
    local menus, tip, kick = {}, W.Translate(BBF.L["Right_Click_Slider_Tip"]), W.Translate(BBF.L["Kick_Popup"])
    for _, k in ipairs(MENUS) do menus[W.Translate(BBF.L[k])] = k end
    local cut, seen, blind, wide, title = {}, {}, {}, nil, nil
    for _, root in ipairs(M.ns.Screen.Roots()) do
        P.New()
        M.each(function(fs, f)
            local t = fs:GetText() or ""
            local a = find[t] and P.Shown(fs, root) and P.Rect(fs, root, 0)
            if a then found[#found + 1] = { fs, find[t], a[3], root } end
            if menus[t] and f:GetObjectType() == "DropdownButton" then
                local need, room = fs:GetStringWidth() * 1.21, f:GetWidth() - 34
                seen[menus[t]] = true
                if UADD.SelfTestRecipes().bbf.english(fs) ~= BBF.L[menus[t]] then blind[#blind + 1] = t end
                if need > room then cut[#cut + 1] = ("%s %.0f of %.0f"):format(t, need, room) end
            end
            if tip and t:find(tip, 1, true) then wide = math.max(wide or 0, fs:GetStringWidth() * 1.25) end
            if t == kick then title = math.max(title or 0, fs:GetStringWidth()) end
        end, { root })
    end
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    Res(out, "the option menus' buttons show their whole words", n == #MENUS and #cut == 0, n .. " menus; cut: " .. M.list(cut))
    Res(out, "the self-test knows the English of a word it does not hold the key for", #blind == 0, M.list(blind))
    Res(out, "the hint at the bottom ends before the button", wide and wide <= 445, wide)
    Res(out, "the kick popup's title is well inside its frame", title and title < 140, title)
    -- The labels too short to say it all: the fuller words in the tooltip's title and the title of the window one opens.
    local by, titles = {}, {}
    for _, f in ipairs(M.everyone()) do local k = rawget(f, "dbKey") if k and not by[k] then by[k] = f end end
    for key, k in pairs({ tweakPetHappiness = "Tweak_Happiness", classicCastbarsPlayer = "Classic_Castbar" }) do
        GameTooltip:Hide() GameTooltip:ClearLines()
        pcall(H.hover, by[key])
        local t, short = (H.bbfTip()[1]):GetText(), W.Translate(BBF.L[k])
        if not M.Cyr(t) or #t <= #short or by[key].Text:GetText() ~= short then titles[#titles + 1] = k .. ": " .. tostring(t) end
        pcall(H.unhover, by[key])
    end
    GameTooltip:Hide()
    local t = BBFPetHappinessOptionsFrame.TitleContainer.TitleText:GetText()
    if not M.Cyr(t) or t == W.Translate(BBF.L["Tweak_Happiness"]) then titles[#titles + 1] = "window: " .. tostring(t) end
    Res(out, "a label cut short has its fuller words as the title of its tooltip and window", #titles == 0, M.list(titles))
    local function Line() local _, _, _, x = by.hideTargetCastbar:GetPoint(1) return x or 0 end
    local ours = Line()
    M.key(true) M.wait(1)
    local held, far, keys, last = Line(), {}, {}, nil
    for _, x in ipairs(found) do
        if x[4] ~= last then P.New() last = x[4] end
        local a = P.Rect(x[1], x[4], 0)
        keys[x[2]] = true
        if a and x[3] > a[3] + ENDS[x[2]] + 0.5 then far[#far + 1] = ("%s: %.0f, English %.0f"):format(x[2], x[3], a[3]) end
    end
    M.key(false) M.wait(1)
    for k in pairs(ENDS) do if not keys[k] then far[#far + 1] = k .. " not found" end end
    Res(out, "the labels that ran over a neighbour end where the English does", #far == 0, #found .. " places; " .. M.list(far))
    local again = Line()
    M.uadd("off") M.wait(1)
    local off = Line()
    M.uadd("on") M.wait(2)
    Res(out, "two settings on one line start further left, and where the addon put them while held or off", ours < 0 and again == ours
        and held == 0 and off == 0, ("%s, held %s, again %s, off %s"):format(ours, held, again, off))
    return out
end
