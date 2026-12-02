-- Lua side of the show-original key checks (flow_original.py) and of the dungeon letter
-- after the level ("[34D]"). Strings are UTF-8 bytes here; flow_original.py converts them.
local H = HARNESS
local F = H.flow

local function M(name) return QuestieLoader:ImportModule(name) end

-- A Vengeful Fate (1102, Razorfen Kraul): its tag comes from Questie's own list,
-- {81, l10n("Dungeon")}, so the tag name is Ukrainian.
F.dungeonLog = {
    { title = "Razorfen Kraul", isHeader = true },
    { title = "A Vengeful Fate", level = 34, questID = 1102, objectives = {
        { text = "0/1 Razorfen Kraul Treasure", type = "item", numFulfilled = 0, numRequired = 1, finished = false } } },
}

-- Questie's tag id and name for 1102, its letter, and the tracker lines for the dungeon log.
function F.dungeon()
    local id, name = M("QuestieDB").GetQuestTagInfo(1102)
    local letter = M("QuestieLib"):GetQuestTypeSuffix(1102)
    F.questLog = F.dungeonLog
    local lines = F.drawTracker(true)
    F.resetQuestLog()
    return id, name, letter, lines
end

-- Presses (true) or lets go of (false) one modifier key, as the game reports it.
function F.key(name, down)
    H.keys[name] = down
    local side = name == "CTRL" and "LCTRL" or name == "ALT" and "LALT" or "LSHIFT"
    H.fire("MODIFIER_STATE_CHANGED", side, down and 1 or 0)
end

-- The key comes up with no event, as when it is let go outside the game window (Alt-Tab).
function F.keySilent(name, down) H.keys[name] = down end

-- Lets `seconds` of game time pass, 0.05 s a frame (timers and OnUpdate scripts run).
function F.wait(seconds)
    for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end
end

-- The text box that has the keyboard (chat while typing): F.focus when set, else the harness's own focus.
local realFocus = rawget(_G, "GetCurrentKeyBoardFocus")
function GetCurrentKeyBoardFocus()
    if F.focus ~= nil then return F.focus end
    return realFocus and realFocus() or nil
end

-- What the core told its listeners since F.toldReset(): "T" for true, "F" for false.
F.told = {}
UADD.OnOriginal(function(show) F.told[#F.told + 1] = show and "T" or "F" end)
function F.toldReset() F.told = {} end
function F.toldText() return table.concat(F.told) end
function F.polling() return UADD.originalPoll ~= nil end

-- What Questie shows for quest `id` now: its coloured name with the level, and an l10n string.
function F.shown(id)
    return M("QuestieLib"):GetColoredQuestName(id, true, false), M("l10n")("General")
end

-- Every name we passed to QuestieDB, as "kind id=name" lines.
function F.publishedNames()
    local out, maps = {}, H.ns.UADD_Questie.Names.maps
    for _, kind in ipairs({ "Quest", "Npc", "Item" }) do
        for id, name in pairs(maps[kind] or {}) do out[#out + 1] = kind .. " " .. id .. "=" .. tostring(name) end
    end
    return out
end

function F.setOriginalKey(key)
    UALLFSettingsDB = UALLFSettingsDB or {}
    UALLFSettingsDB.originalKey = key
end

-- UALLF's reverse mode on (true) or off (nil), as the player sets it in UALLF's options.
function F.setReverse(on)
    UALLFSettingsDB = UALLFSettingsDB or {}
    UALLFSettingsDB.reverseOriginal = on
end

-- The game says UALLF is not loaded (true), or tells the truth again (false). Its saved settings stay.
local realLoaded
function F.hideUALLF(hide)
    if hide and not realLoaded then
        realLoaded = C_AddOns.IsAddOnLoaded
        C_AddOns.IsAddOnLoaded = function(name)
            if name == "UALLF" then return false, false end
            return realLoaded(name)
        end
    elseif not hide and realLoaded then
        C_AddOns.IsAddOnLoaded, realLoaded = realLoaded, nil
    end
end

-- A Questie pin tooltip under the mouse on the open world map when the key goes down and is held
-- (true) or comes up (false). Returns the title its last drawing showed.
-- MapIconTooltip.ShowOnTooltip is replaced by one that works like Questie's: the title (here an
-- l10n string) is built when the tooltip is shown, _Rebuild only draws that title again, and a
-- second show within 0.05 s of a shown tooltip does nothing.
-- draw(tooltip), when given, fills the tooltip on each show instead of the title and returns what it shows.
function F.pinTooltip(down, draw)
    local tip, before = GameTooltip, QuestieCompat
    local compat = before or {}
    local real, wasShown = compat.MouseIsOver, WorldMapFrame:IsShown()
    QuestieCompat, compat.MouseIsOver = compat, function() return true end
    WorldMapFrame:Show()
    local MIT = M("MapIconTooltip")
    local realShow, last, seen = MIT.ShowOnTooltip, -1, nil
    MIT.ShowOnTooltip = function(icon, t, owner, icons)
        if GetTime() - last < 0.05 and t:IsShown() then return end
        last = GetTime()
        t._owner, t._showOwner, t._showIcons, t._showData = icon, owner, icons, icon.data
        t:SetOwner(owner or icon, "ANCHOR_CURSOR")
        local title = M("l10n")("General")
        t._Rebuild = function(self) self:ClearLines(); seen = title; self:AddLine(title) end
        if draw then t:ClearLines(); seen = draw(t) else t:_Rebuild() end
        t.ShownAsMapIcon = true
        t:Show()
    end
    local pin = CreateFrame("Frame")
    pin.data = { Id = 0 }
    pin.texture = { GetVertexColor = function() return 1, 1, 1, 1 end }
    -- Questie's GameTooltip OnUpdate (Tooltip.lua) asks what the tooltip shows while frames run:
    -- nothing (the harness tooltip has no such methods).
    local asks = {}
    for _, m in ipairs({ "GetUnit", "GetItem", "GetSpell" }) do
        if rawget(tip, m) == nil then asks[#asks + 1] = m; tip[m] = function() return nil end end
    end
    tip:Hide()
    MIT.ShowOnTooltip(pin, tip)
    F.key("SHIFT", down)
    if down then F.wait(0.3) end
    for _, m in ipairs(asks) do tip[m] = nil end
    MIT.ShowOnTooltip, compat.MouseIsOver, QuestieCompat = realShow, real, before
    tip._Rebuild, tip._owner, tip._showOwner, tip._showIcons, tip._showData = nil, nil, nil, nil, nil
    tip.ShownAsMapIcon = false
    tip:Hide()
    if not wasShown then WorldMapFrame:Hide() end
    return seen
end

-- A published name of `kind` with an English one that differs, used by no other id of any kind
-- (so one answer is right): { uk, en }, the lowest such id.
local function Published(kind)
    local N = H.ns.UADD_Questie.Names
    local uses = {}
    for _, k in ipairs(N.KINDS) do
        for _, uk in pairs(N.maps[k] or {}) do uses[uk] = (uses[uk] or 0) + 1 end
    end
    local best, bestEn
    for id, uk in pairs(N.maps[kind] or {}) do
        local fixed, raw = N.EnglishNames(kind, id)
        local en = type(fixed) == "string" and fixed ~= "" and fixed or raw
        if type(en) == "string" and en ~= "" and en ~= uk and uses[uk] == 1 and (not best or id < best) then
            best, bestEn = id, en
        end
    end
    return best and { N.maps[kind][best], bestEn } or nil
end
F.published = Published

-- A pin tooltip whose rows carry our NPC and item names the way MapIconTooltip.lua writes them
-- (a giver line with a rank icon, a giver double line, Shift's creature line with a level, an item
-- objective), drawn through Questie's real TooltipLayout:Render. Key held (true) or let go (false):
-- the lines drawn last, joined by "\n", then the NPC's and the item's Ukrainian and English.
function F.pinNames(down)
    local npc, item = Published("Npc"), Published("Item")
    if not (npc and item) then return nil end
    local TL = M("TooltipLayout")
    local function draw(t)
        local rows = TL:CreateRows()
        local indent = TL.CreateIndentUI(13.5)
        rows:AddLine(npc[1] .. " |TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0|t", 0.2, 1, 0.2)
        rows:AddDoubleLine(npc[1], "(Shift)", 0.2, 1, 0.2, 0.43, 0.43, 0.43)
        rows:AddLine(indent .. "|cFFDDDDDD" .. npc[1] .. " (12-14+)")
        rows:AddLine(indent .. "|cFFFFFF00" .. "0/8 " .. item[1])
        local got, a1, a2 = {}, rawget(t, "AddLine"), rawget(t, "AddDoubleLine")
        t.AddLine = function(_, text) got[#got + 1] = tostring(text) end
        t.AddDoubleLine = function(_, l, r) got[#got + 1] = tostring(l) .. " | " .. tostring(r) end
        local ok, err = pcall(TL.Render, TL, t, rows)
        t.AddLine, t.AddDoubleLine = a1, a2
        if not ok then return "error: " .. tostring(err) end
        return table.concat(got, "\n")
    end
    return F.pinTooltip(down, draw), npc[1], npc[2], item[1], item[2]
end

-- The options window open before the key (the owner, 2026-12-02: "questie still ua"): its shown
-- Ukrainian labels, held and let go. cut: Original.lua's Redraw is a no-op (the mutant, must fail).
-- Returns: labels with a Ukrainian of one Questie key, of them English (the key) while held, other
-- labels held that are half (Cyrillic changed but still Cyrillic), labels held in a non-Cyrillic
-- font, labels back to their exact Ukrainian after, of all the labels; a note.
function F.optionsHold(cut)
    local E, Lc = M("QuestieOptionsEngine"), H.ns.UADD_Questie.Locale
    local O = H.ns.UADD_Questie.Original
    local real = O.Redraw
    if cut then O.Redraw = function() end end
    E:ShowFrame()
    local canvas = rawget(_G, "QuestieOptionsTab_Popup_general")
    if canvas then
        canvas:Show()
        H.pump(400, function() return rawget(canvas, "UpdateLayout") or rawget(canvas, "UpdateScrollLayout") end, 0.05)
    end
    H.pump(20, nil, 0.05)
    local keyOf, twice = {}, {}
    for key, uk in pairs(Lc.override.translations) do
        if keyOf[uk] and keyOf[uk] ~= key then twice[uk] = true end
        keyOf[uk] = key
    end
    local labels = {}
    local function Walk(f)
        if not f:IsVisible() then return end
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText()
            if type(t) == "string" and t:find("[\208-\210]") then labels[#labels + 1] = { r, t } end
        end
        for _, c in ipairs({ f:GetChildren() }) do Walk(c) end
    end
    Walk(E.popup)
    F.key("SHIFT", true)
    F.wait(0.3)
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
    O.Redraw = real
    return keyed, english, half, font, back, #labels
end
