-- Lua side of flow_original_held.py: the show-original key over a page first shown while held,
-- a pin tooltip with the row wrapper cut, a Journey stand-in, a name two ids share, and a fight.
-- Each has a cut (the mutant) that must make its check fail. Names here are made up.
local H = HARNESS
local F = H.flow

local function M(name) return QuestieLoader:ImportModule(name) end
local function Q() return H.ns.UADD_Questie end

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
    local labels = {}
    local function Walk(f)
        if not f:IsVisible() then return end
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText()
            if type(t) == "string" and t:find("[\208-\210]") then labels[#labels + 1] = { r, t } end
        end
        for _, c in ipairs({ f:GetChildren() }) do Walk(c) end
    end
    Walk(canvas)
    E:HideFrame()
    H.pump(20, nil, 0.05)
    F.key("SHIFT", true)
    F.wait(0.3)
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
    F.key("SHIFT", false)
    F.wait(0.3)
    local back = 0
    for _, l in ipairs(labels) do
        if l[1]:GetText() == l[2] and UADD.IsCyrFont((l[1]:GetFont())) then back = back + 1 end
    end
    E:HideFrame()
    H.pump(20, nil, 0.05)
    return keyed, english, half, font, back, #labels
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
        F.key("SHIFT", true)
        F.wait(0.3)
        held = Read()
        after = held
    else
        frame:Hide()
        F.key("SHIFT", true)
        F.wait(0.3)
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
    F.key("SHIFT", false)
    F.wait(0.3)
    up = Read()

    frame:Hide()
    QuestieJourneyFrame = was
    O.Back, O.English, O.Shown = real.Back, real.English, real.Shown
    N.maps.Npc, N.maps.Item, N.EnglishNames, Lc.override = maps.Npc, maps.Item, realNames, realOver
    return held, after, up, table.concat(want, "\n"), table.concat(uk, "\n")
end
