-- Steps on the search box of the real BetterBlizzFrames (flow_bbf_real.py; UADD_BetterBlizzFrames/Search.lua): a Ukrainian and
-- an English query, on and off, for its checkboxes and dropdowns ("search") and for its sliders ("sliders"). Last: its tooltips outside its windows.
local H, M = HARNESS, HARNESS.bbfr
local R, Res = M.R, M.Res

local KINDS = { CheckButton = true, DropdownButton = true, Slider = true }
local function Query(q)                            -- { kind = results }, { result's text = true }, the slider results
    if not M.box then
        for _, w in ipairs(H.widgets()) do
            if w:GetObjectType() == "EditBox" and w ~= SettingsPanel.SearchBox and w:GetParent() == SettingsPanel then M.box = w end
        end
    end
    M.box:SetText(q)
    M.box:GetScript("OnTextChanged")(M.box, true)
    M.wait(0.3)
    local n, texts, sliders = {}, {}, {}
    local function Go(f, d)
        if d > 10 or not f:IsShown() then return end
        local kind = f:GetObjectType()
        if KINDS[kind] then
            n[kind] = (n[kind] or 0) + 1
            texts[(f.Text:GetText() or "")] = true
            if kind == "Slider" then sliders[#sliders + 1] = f end
        end
        for _, k in ipairs(M.U.Children(f)) do Go(k, d + 1) end
    end
    Go(BBFSearchFrame, 0)
    return n, texts, sliders
end

R.search = function()
    local out, asks = {}, { CheckButton = {}, DropdownButton = {} }
    for _, f in ipairs(M.all()) do
        local kind = f:GetObjectType()
        local fs = (kind == "CheckButton" or rawget(f, "menuGenerator")) and rawget(f, "Text")
        local uk = asks[kind] and type(fs) == "table" and rawget(f, "searchExtraTerms") and fs:GetText()
        if uk and M.kind(uk) == "uk" and #uk > 16 and not uk:find("[|:]") and #asks[kind] < 12 then asks[kind][#asks[kind] + 1] = uk end
    end
    for kind, list in pairs(asks) do
        local miss = {}
        for _, q in ipairs(list) do if not Query(M.ns.Search.Lower(q))[kind] then miss[#miss + 1] = q end end
        Res(out, "Ukrainian words find a " .. kind, #list > 3 and #miss == 0, #list .. " asked; not found: " .. M.list(miss))
    end
    local q = asks.CheckButton[1]
    local _, texts = Query(q)
    Res(out, "the result reads Ukrainian", texts[q] ~= nil, q)
    -- a result's label with its place before it, and with the setting it hangs on in grey after it: whole Ukrainian
    local seen, placed, grey, bad = {}, 0, 0, {}
    for _, f in ipairs(M.all()) do
        local fs = rawget(f, "Text")
        local t = type(fs) == "table" and fs.GetText and fs:GetText()
        if M.kind(t) == "uk" and rawget(f, "searchContext") and not seen[t] then
            seen[t] = true
            local lone = t:gsub(":%s*[^:]*$", "")
            local ask = (M.ns.Words.Back(lone) or M.ns.Turn.English(lone) or "Grow Down"):lower()
            Query(ask)
            M.wait(2)                              -- its rows are made on first need: the walk reaches new ones a little later
            local _, rows = Query(ask)
            for row in pairs(rows) do
                if row:find("|cff909090(", 1, true) then grey = grey + 1 end
                if row:find(": ", 1, true) then placed = placed + 1 end
                if M.kind(row) == "mix" or M.kind(row) == "en" then bad[#bad + 1] = row end
            end
        end
    end
    Res(out, "a result's place and the setting it hangs on are ours too", grey > 0 and placed > 0 and #bad == 0,
        ("%d with a place, %d with a setting; not whole: %s"):format(placed, grey, M.list(bad, 20)))
    local en = M.ns.Words.Back(q) or M.ns.Turn.English(q)
    Res(out, "the English name still finds it", (Query(en).CheckButton or 0) > 0, en)
    M.uadd("off") M.wait(1)
    local n = Query(q)
    Res(out, "off: the Ukrainian words find nothing", next(n) == nil, "")
    Res(out, "off: the English name finds it", (Query(en).CheckButton or 0) > 0, "")
    Query("")
    M.uadd("on") M.wait(3)
    return out
end

-- ── Sliders: our words are in a field the addon reads for a slider and draws only beside a main text ─────────────────

local function Label(f) local t = f.Text:GetText() or "" return (t:gsub(":%s*[^:]*$", "")) end
local function Sliders()                           -- its own sliders with words in their label
    local list = {}
    for _, f in ipairs(M.all()) do
        if f:GetObjectType() == "Slider" and rawget(f, "bbfStep") and M.kind(Label(f)) then list[#list + 1] = f end
    end
    return list
end
-- Asks each label; how many sliders are found: a result with that label shows, or 15 results do (it draws no more).
local function Ask(list, name)
    local got, found, miss = {}, 0, {}
    for _, f in ipairs(list) do
        local q = name(f)
        if got[q] == nil then
            local n, _, res = Query(q)
            local yes = (n.Slider or 0) >= 15
            for _, s in ipairs(res) do if rawget(s, "original") == f then yes = true end end
            got[q] = yes
            if not yes then miss[#miss + 1] = q end
        end
        if got[q] then found = found + 1 end
    end
    return found, miss
end
local function Drawn(f, words)                     -- a line of the tooltip over f that holds what the field holds
    GameTooltip:Hide() GameTooltip:ClearLines()
    pcall(H.hover, f)
    local bad
    for _, fs in ipairs(H.bbfTip()) do
        local t = fs:GetText()
        M.look(fs, t)
        if words[t] then bad = t end
    end
    pcall(H.unhover, f)
    return bad
end

-- One walk to its end: until it has met no frame for 5 frames of the game (it asks Search.Seen for each it meets).
-- 35 frames when measured; false when it takes over twice that: a player would wait for our words.
local function Walked()
    local S, met, last, still, n = M.ns.Search, 0, 0, 0, 0
    local was = S.Seen
    S.Seen = function(f) met = met + 1 return was(f) end
    M.ns.Screen.Later()
    while still < 5 and n < 75 do
        H.step(0.05)
        n = n + 1
        if met == last then still = still + 1 else still, last = 0, met end
    end
    S.Seen = was
    return still >= 5 and met > 0, n
end

R.sliders = function()
    local out, all, plain, main, words, en = {}, Sliders(), {}, {}, {}, {}
    for _, f in ipairs(all) do
        local l = rawget(f, "tooltipMainText") == nil and plain or main
        l[#l + 1] = f
        local w = rawget(f, "tooltipCVarName")
        if w then words[w] = true end
    end
    local function Uk(f) return M.ns.Search.Lower(Label(f)) end
    local found, miss = Ask(plain, Uk)
    Res(out, "Ukrainian words find each slider with no main text", #plain > 200 and found == #plain,
        ("%d of %d; not found: %s"):format(found, #plain, M.list(miss)))
    local with, touched = Ask(main, Uk), 0
    for _, f in ipairs(main) do if M.Cyr(rawget(f, "tooltipCVarName")) then touched = touched + 1 end end
    Res(out, "a slider with a main text is left as it was: its English name only", #main > 0 and touched == 0,
        ("%d such; %d with our words; %d found in Ukrainian beside others of that label"):format(#main, touched, with))
    local drawn, tips = {}, 0
    for _, f in ipairs(all) do tips = tips + 1 drawn[#drawn + 1] = Drawn(f, words) end
    local asked = {}
    for _, f in ipairs(all) do
        local q = Uk(f)
        if not asked[q] then
            asked[q] = true
            local _, _, res = Query(q)
            for _, s in ipairs(res) do tips = tips + 1 drawn[#drawn + 1] = Drawn(s, words) end
        end
    end
    Res(out, "no tooltip draws the search words, on its pages or on a result", tips > #all and #drawn == 0,
        tips .. " tooltips; drawn: " .. M.list(drawn))

    M.uadd("off") M.wait(1)
    local left = 0
    for _, f in ipairs(all) do if M.Cyr(rawget(f, "tooltipCVarName")) then left = left + 1 end en[f] = Label(f):lower() end
    local uk = next(words)
    Res(out, "off: no slider holds a word of ours", left == 0 and uk ~= nil, left)
    Res(out, "off: Ukrainian words find no slider", uk and (Query(uk:match("^%S+")).Slider or 0) == 0, "")
    M.uadd("on") M.wait(3)
    local n, gone = Ask(all, function(f) return en[f] end)
    Res(out, "the English name still finds each slider", n == #all, ("%d of %d; not found: %s"):format(n, #all, M.list(gone)))

    -- A label written only after its slider was met; a tooltip the addon makes again.
    local f = plain[1]
    M.uadd("off") M.wait(1)
    local text = f.Text:GetText()
    f.Text:SetText("")
    M.uadd("on") M.wait(3)
    local before = rawget(f, "tooltipCVarName")
    f.Text:SetText(text) M.wait(0.5)
    Res(out, "a label that comes late is found too", before == nil and M.Cyr(rawget(f, "tooltipCVarName")),
        tostring(before) .. " -> " .. tostring(rawget(f, "tooltipCVarName")))
    f.tooltipCVarName = nil                        -- as its CreateTooltipTwo leaves it
    local whole, frames = Walked()                 -- its window may be hidden here: walked last
    Res(out, "a walk over all its pages ends within 75 frames", whole, frames)
    Res(out, "its tooltip made again: our words come back", M.Cyr(rawget(f, "tooltipCVarName")), rawget(f, "tooltipCVarName"))
    f.tooltipCVarName = "wobblyCVar"               -- a value of its own: never taken out
    M.uadd("off") M.wait(1)
    Res(out, "off: a value that is not ours stays", rawget(f, "tooltipCVarName") == "wobblyCVar", rawget(f, "tooltipCVarName"))
    f.tooltipCVarName = nil
    M.uadd("on") M.wait(3)
    Query("")
    return out
end

-- Its tooltips outside its own frames (Chat.lua Owner, XpBar): the hidden auras' button, a child of the game's buffs,
-- and the game's XP bar: its own part and mark there, and the lines it adds to the tooltip of the game's rest mark.
R.outside = function()
    local out, db, tip = {}, BetterBlizzFramesDB, GameTooltip
    local function Lines()
        local uk, all = 0, {}
        for _, fs in ipairs(H.bbfTip()) do
            local t = fs:GetText()
            all[#all + 1] = t
            if M.kind(t) == "uk" then uk = uk + 1 end
        end
        return uk, table.concat(all, " / ")
    end
    local function Hover(name, f, want)
        tip:Hide() tip:ClearLines()
        local ok, err = pcall(H.hover, f)
        local uk, all = Lines()
        pcall(H.unhover, f)
        Res(out, name, ok and uk == want, uk .. " of ours: " .. (ok and all or tostring(err)))
    end
    local icon = BBF.toggleAuraIcon
    if not icon then                               -- it makes it with the auras' own frames: here by the same lines
        icon = CreateFrame("Button", "ToggleHiddenAurasButton", UIParent)
        BBF.toggleAuraIcon = icon
        icon:SetScript("OnEnter", assert(loadstring([[local self = ...
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:AddLine(BBF.L["Tooltip_Filtered_Buffs_Icon"], 1, 1, 1, true)
            GameTooltip:Show()]], "@Interface/AddOns/BetterBlizzFrames/forever/modules/auras.lua")))
    end
    Hover("the hidden auras button's tooltip is ours", icon, 1)
    local bar, mark, owner = CreateFrame("StatusBar", "MainMenuExpBar", UIParent), CreateFrame("Button", "ExhaustionTick", UIParent), UIParent
    ExhaustionLevelFillBar = bar:CreateTexture()
    bar:SetSize(500, 10) mark:SetSize(10, 10)
    mark.IsMouseOver = function(self) return rawget(self, "__over") == true end
    mark.ExhaustionToolTipText = function() tip:SetOwner(owner, "ANCHOR_NONE") tip:SetText("Wobbly rest") tip:Show() end
    mark:SetScript("OnEnter", function(self) self:ExhaustionToolTipText() end)
    local was, max = db.questXpBar, UnitXPMax
    db.questXpBar, UnitXPMax = true, function() return 1000 end
    BBF.QuestXpBar()
    H.fire("TIME_PLAYED_MSG", 9000, 4000)
    M.wait(0.5)
    local own = {}
    for _, f in ipairs(M.U.Children(bar)) do if f:GetScript("OnEnter") then own[#own + 1] = f end end
    Res(out, "it puts its own part and mark on the XP bar", #own == 2, #own)
    for i, f in ipairs(own) do Hover("the XP bar's own part " .. i .. ": both lines ours", f, 2) end
    Hover("the rest mark, the screen its owner: its added line is ours", mark, 1)
    owner = mark
    Hover("the rest mark, its own owner: the same", mark, 1)
    owner = UIParent
    mark:ExhaustionToolTipText()                   -- the mouse is elsewhere: another tooltip on the whole screen
    local uk, all = Lines()
    Res(out, "the screen's tooltip with the mouse elsewhere is left alone", uk == 0, all)
    db.questXpBar, UnitXPMax = was, max
    BBF.QuestXpBar()
    tip:Hide()
    return out
end
