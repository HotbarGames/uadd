-- Lua side of flow_original_held.py: the show-original key over a page first shown while held,
-- a pin tooltip with the row wrapper cut, a Journey stand-in, a name two ids share, and a fight.
-- Each has a cut (the mutant) that must make its check fail. Names here are made up.
local H = HARNESS
local F = H.flow

local function M(name) return QuestieLoader:ImportModule(name) end
local function Q() return H.ns.UADD_Questie end

-- fn(f) on root and each shown frame under it.
local function Each(root, fn)
    if not root:IsVisible() then return end
    fn(root)
    for _, c in ipairs({ root:GetChildren() }) do Each(c, fn) end
end

-- { fs, text } of each shown FontString under root with a text keep(text) passes.
local function Texts(root, keep)
    local out = {}
    Each(root, function(f)
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText()
            if type(t) == "string" and t ~= "" and keep(t) then out[#out + 1] = { r, t } end
        end
    end)
    return out
end
local function Cyr(t) return t:find("[\208-\210]") ~= nil end

-- Questie's options page (its own window) shown for the first time since the key went down: the
-- canvas's OnShow (HeaderFont.lua) swaps its words. cut: O.Shown a no-op. Returns as F.optionsHold.
function F.optionsShown(cut)
    local E, O = M("QuestieOptionsEngine"), Q().Original
    local keyOf, twice = {}, {}
    for key, uk in pairs(Q().Locale.override.translations) do
        if keyOf[uk] and keyOf[uk] ~= key then twice[uk] = true end
        keyOf[uk] = key
    end
    E:ShowFrame()
    local canvas = rawget(_G, "QuestieOptionsTab_Popup_general")
    if not canvas then E:HideFrame(); return -1, 0, 0, 0, 0, 0 end
    canvas:Show()
    H.pump(20, nil, 0.05)
    local labels = Texts(canvas, Cyr)
    E:HideFrame(); H.pump(20, nil, 0.05)
    F.key("SHIFT", true); F.wait(0.3)
    local real = O.Shown
    if cut then O.Shown = function() end end
    E:ShowFrame()
    canvas:Show()                                   -- the client fires the canvas's OnShow here
    H.pump(20, nil, 0.05)
    O.Shown = real
    local keyed, english, half, font = 0, 0, 0, 0
    for _, l in ipairs(labels) do
        local now = l[1]:GetText()
        local key = not twice[l[2]] and keyOf[l[2]]
        if key and not key:find("%", 1, true) then
            keyed = keyed + 1
            if now == key then english = english + 1 end
        end
        if now ~= l[2] and type(now) == "string" and now:find("[\208-\210]") then half = half + 1 end
        if now ~= l[2] and not UADD.IsCyrFont((l[1]:GetFont())) then font = font + 1 end
    end
    F.key("SHIFT", false); F.wait(0.3)
    local back = 0
    for _, l in ipairs(labels) do back = back + ((l[1]:GetText() == l[2] and UADD.IsCyrFont((l[1]:GetFont()))) and 1 or 0) end
    E:HideFrame(); H.pump(20, nil, 0.05)
    return keyed, english, half, font, back, #labels
end

-- Questie's window opened while held: the search box's hint belongs to the window, not to a page, so
-- only the ShowFrame hook (OriginalWindows.lua) turns it English. cut: that hook's O.Shown call
-- dropped (the mutant). Returns: Cyrillic hints, hints English while held, hints Ukrainian after.
function F.windowHeld(cut)
    local E, O = M("QuestieOptionsEngine"), Q().Original
    E:ShowFrame(); H.pump(5, nil, 0.05)
    local hints = {}
    Each(E.popup, function(f)
        local h = f:GetObjectType() == "EditBox" and rawget(f, "Instructions")
        local t = h and h:GetText()
        if type(t) == "string" and Cyr(t) then hints[#hints + 1] = { h, t } end
    end)
    E:HideFrame(); H.pump(20, nil, 0.05)
    F.key("SHIFT", true); F.wait(0.3)
    local real = O.Shown
    if cut then O.Shown = function(f) if f ~= rawget(E, "popup") then real(f) end end end
    E:ShowFrame()
    H.pump(20, nil, 0.05)
    O.Shown = real
    local english, back = 0, 0
    for _, h in ipairs(hints) do
        local t = h[1]:GetText(); if type(t) == "string" and t ~= "" and not Cyr(t) then english = english + 1 end
    end
    F.key("SHIFT", false); F.wait(0.3)
    for _, h in ipairs(hints) do back = back + ((h[1]:GetText() == h[2] and UADD.IsCyrFont((h[1]:GetFont()))) and 1 or 0) end
    E:HideFrame(); H.pump(20, nil, 0.05)
    return #hints, english, back
end

-- Hover over each shown frame under root (its OnEnter, as _ApplyTooltip hooks it): the tooltip lines
-- English of ours (en[text]) and Cyrillic, counted.
local function Tips(root, en)
    local english, uk, gt = 0, 0, GameTooltip
    local realSet, realAdd, realMenu = rawget(gt, "SetText"), rawget(gt, "AddLine"), rawget(_G, "Menu")
    local function Read(_, text)
        if type(text) ~= "string" then return end
        if en[text] then english = english + 1 elseif Cyr(text) then uk = uk + 1 end
    end
    gt.SetText, gt.AddLine = Read, Read
    Menu = { GetManager = function() return { GetOpenMenu = function() return nil end } end }
    Each(root, function(f) local on = f:GetScript("OnEnter"); if on then pcall(on, f) end end)
    gt.SetText, gt.AddLine, Menu = realSet, realAdd, realMenu
    gt:Hide()
    return english, uk
end

-- A page of Questie's own window first built while the key is held (the owner, 2026-12-03: "release
-- Shift, it stays English"): Questie builds it once, in English then, and never again (lesson 71).
-- One popup tab not built yet: held, it is shown and built; hidden (true) or left shown, the key let
-- go; then it is shown and hovered. cut (mutants, must fail): "restore" O.Restore a no-op, "items"
-- O.UkrainianItem a no-op. Returns: the tab, its keyed labels English while held, labels left showing
-- an English key of ours, Cyrillic labels in a font without Cyrillic, Cyrillic labels, tooltip lines
-- English of ours while held, after release English of ours, Cyrillic; or nil when no tab is left.
local tabBuilt = {}
function F.tabBuiltHeld(hidden, cut)
    local E, O = M("QuestieOptionsEngine"), Q().Original
    local ukOf = {}
    for key, uk in pairs(Q().Locale.override.translations) do
        if not key:find("%", 1, true) then ukOf[key] = uk end
    end
    E:ShowFrame(); H.pump(5, nil, 0.05)
    local key, canvas
    for _, k in ipairs({ "tracker", "icons", "nameplate", "advanced", "auto", "map", "dbm", "profiles" }) do
        local c = rawget(_G, "QuestieOptionsTab_Popup_" .. k)
        if c and not tabBuilt[k] and not rawget(c, "UpdateLayout") and not rawget(c, "isBuildStarted") then
            key, canvas = k, c
            break
        end
    end
    if not canvas then E:HideFrame(); return nil end
    tabBuilt[key] = true
    local function Labels() return Texts(canvas, function() return true end) end
    for k in pairs(E.tabs) do local c = rawget(_G, "QuestieOptionsTab_Popup_" .. k); if c ~= canvas and c then c:Hide() end end
    F.key("SHIFT", true); F.wait(0.3)
    canvas:Show()                                   -- built now, while held
    H.pump(400, function() return rawget(canvas, "UpdateLayout") end, 0.05)
    H.pump(20, nil, 0.05)
    local heldEnglish = 0
    for _, l in ipairs(Labels()) do heldEnglish = heldEnglish + (ukOf[l[2]] and 1 or 0) end
    local heldTips = Tips(canvas, ukOf)
    if hidden then canvas:Hide() end
    local real, realItem = O.Restore, O.UkrainianItem
    if cut == "restore" then O.Restore = function() end end
    if cut == "items" then O.UkrainianItem = function() return 0 end end
    F.key("SHIFT", false); F.wait(0.3)
    O.Restore, O.UkrainianItem = real, realItem
    canvas:Show()
    H.pump(20, nil, 0.05)
    local tipEnglish, tipUk = Tips(canvas, ukOf)
    local english, boxes, uk = 0, 0, 0
    for _, l in ipairs(Labels()) do
        if ukOf[l[2]] then english = english + 1 end
        if l[2]:find("[\208-\210]") then
            uk = uk + 1
            if not UADD.IsCyrFont((l[1]:GetFont())) then boxes = boxes + 1 end
        end
    end
    canvas:Hide()
    E:HideFrame(); H.pump(20, nil, 0.05)
    return key, heldEnglish, english, boxes, uk, heldTips, tipEnglish, tipUk
end

-- F.pinNames with Original.lua's TooltipLayout.Render wrapper taken out (the mutant): the real
-- Render, read from the wrapper's upvalue. nil when there is no such wrapper.
function F.pinNamesCut(down)
    local TL = M("TooltipLayout")
    local wrapper, original = TL.Render, nil
    for i = 1, 40 do
        local name, value = debug.getupvalue(wrapper, i)
        if not name then break end
        if name == "original" then original = value end
    end
    if type(original) ~= "function" then return nil end
    TL.Render = original
    local a, b, c, d, e = F.pinNames(down)
    TL.Render = wrapper
    return a, b, c, d, e
end

-- Made-up names: one Ukrainian for two NPCs with different English (AMBIG), one for an NPC and an
-- item with the same English (SAME), and one that is also a Ukrainian of two Questie keys (KEYS).
local AMBIG, SAME, KEYS = "Хиткий Ґудзик", "Тихий Ґвинтик", "Сонний Кріль"
local FAKE = {
    Npc990001 = "Wobbly Button", Npc990002 = "Wobbly Toggle", Npc990003 = "Quiet Sprocket",
    Item990004 = "quiet sprocket", Npc990005 = "Drowsy Hare",
}

local function Copy(t)
    local c = {}
    for k, v in pairs(t or {}) do c[k] = v end
    return c
end

-- The Journey (QuestieJourneyFrame.frame) as a stand-in with five labels in our font. mode:
-- "open" shown before the key; "toggle" shown while held through QuestieJourney:ToggleJourneyWindow
-- (Questie not started, so only our hook acts); "fight" the same in a fight that ends with the key
-- held; "fight-let-go" the key let go before the fight ends. cut: nil, "names" (no name table),
-- "first" (a name of several ids takes its first id's English, as before the fix), "shown"
-- (O.Shown a no-op). Returns lines joined by "\n": held (in a fight: while it lasts), after the
-- fight (or the same), let go, wanted held, Ukrainian.
function F.journeyHold(mode, cut)
    local N, Lc, O = Q().Names, Q().Locale, Q().Original
    local npc, item = F.published("Npc"), F.published("Item")
    if not (npc and item) then return nil end
    local maps, realNames, realOver = { Npc = N.maps.Npc, Item = N.maps.Item }, N.EnglishNames, Lc.override
    N.maps.Npc, N.maps.Item = Copy(maps.Npc), Copy(maps.Item)
    N.maps.Npc[990001], N.maps.Npc[990002], N.maps.Npc[990003] = AMBIG, AMBIG, SAME
    N.maps.Item[990004], N.maps.Npc[990005] = SAME, KEYS
    N.EnglishNames = function(kind, id)
        local en = FAKE[tostring(kind) .. tostring(id)]
        if en then return en, en end
        return realNames(kind, id)
    end
    local over = Copy(realOver)
    over.translations = Copy(realOver.translations)
    over.translations["Sleepy Rabbit one"], over.translations["Sleepy Rabbit two"] = KEYS, KEYS
    Lc.override = over
    local real = { Back = O.Back, English = O.English, Shown = O.Shown }
    if cut == "names" then O.Back = function() return {} end end
    if cut == "first" then
        O.English = function(found)
            local fixed, raw = N.EnglishNames(found[1], found[2])
            return fixed or raw
        end
    end
    if cut == "shown" then O.Shown = function() end end

    local was = rawget(_G, "QuestieJourneyFrame")
    local frame = CreateFrame("Frame", nil, UIParent)
    QuestieJourneyFrame = { frame = frame }
    local uk = { "[12] " .. npc[1], item[1] .. " [ 3/7 ]", "|cFFFFFFFF" .. AMBIG .. "|r", SAME .. ":", KEYS }
    local want = { "[12] " .. npc[2], item[2] .. " [ 3/7 ]", uk[3], "Quiet Sprocket:", KEYS }
    local labels = {}
    for i, text in ipairs(uk) do
        local fs = frame:CreateFontString(nil, "OVERLAY")
        fs:SetFont("Fonts\\FRIZQT___CYR.TTF", 12)
        fs:SetText(text)
        labels[i] = fs
    end
    local function Read()
        local out = {}
        for i, fs in ipairs(labels) do out[i] = tostring(fs:GetText()) end
        return table.concat(out, "\n")
    end
    local function Toggle()
        local started = Questie.started
        Questie.started = false
        frame:Show()
        M("QuestieJourney"):ToggleJourneyWindow()
        Questie.started = started
    end

    local held, after, up
    if mode == "open" then
        frame:Show()
        F.key("SHIFT", true); F.wait(0.3)
        held = Read()
        after = held
    else
        frame:Hide()
        F.key("SHIFT", true); F.wait(0.3)
        if mode == "toggle" then
            Toggle()
            held = Read()
            after = held
        else
            H.combat = true
            H.fire("PLAYER_REGEN_DISABLED")
            Toggle()
            F.wait(1.2)                             -- the queued walk's timer ran in the fight
            held = Read()
            if mode == "fight-let-go" then F.key("SHIFT", false) end
            H.combat = false
            H.fire("PLAYER_REGEN_ENABLED")
            F.wait(1.2)
            after = Read()
        end
    end
    F.key("SHIFT", false); F.wait(0.3)
    up = Read()

    frame:Hide()
    QuestieJourneyFrame = was
    O.Back, O.English, O.Shown = real.Back, real.English, real.Shown
    N.maps.Npc, N.maps.Item, N.EnglishNames, Lc.override = maps.Npc, maps.Item, realNames, realOver
    return held, after, up, table.concat(want, "\n"), table.concat(uk, "\n")
end
