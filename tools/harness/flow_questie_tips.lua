-- Lua helpers for flow_questie_tips.py: the objective lines Questie adds to tooltips. Reached from Python as
-- HARNESS.qtips. Run before the game starts. The routes are stubs on UADD.UALL with made-up answers.
local H = HARNESS
local M = {}
H.qtips = M

-- With M.cut set, UADD_Questie's TooltipLines.lua runs with one part taken out (in memory only).
local CUTS = {
    unit = { "        Guarded(Lines, key, lines)\n", "" },
    pin = { "        Guarded(Rows, tip, rows)\n", "" },
    id = { "if ua then return ua, kind end", "" },
    memo = { "if known ~= nil then return known and Fill(known, count) or nil end", "" },
    count = { "return ua:sub(1, a - 1) .. SLOT .. ua:sub(b + 1)", "return ua" },
    whole = { "if ua:find(\"[%a|\\n]\") or not ua:find(CYR) then return nil end", "" },
    wait = { "if not shape and wait then Later() return nil end", "" },
    hold = { "    U.OnOriginal(Sync, \"Questie\")\n", "" },
    held = { "db.enabled ~= false and not U.originalShown", "db.enabled ~= false" },
    off = { "    Forget()\n    Sync()\n", "" },
    guard = { "local ok, err = pcall(fn, a, b)", "local ok, err = true, fn(a, b)" },
    secret = { "    line = U.Plain(line)\n", "" },
    drop = { "cache.Invalidate() end", "end" },
    quest = { "UADD.UALL.Objective(body, quest)", "UADD.UALL.Objective(body)" },
    tail = { "if not (tail:find(\"^  |cFF999999\")", "if false and not (tail:find(\"^  |cFF999999\")" },
}
M.cut, M.wasCut = nil, false
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if addon == "UADD_Questie" and c and path == "TooltipLines.lua" then
        local a, b = code:find(c[1], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[2] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

local function Q(name) return QuestieLoader:ImportModule(name) end

-- One active quest (a real id, for its title), its objectives as the game words them. NPC 6 and item 750 are
-- real (QuestieDB has their names); the rest of the texts are made up.
local QUEST = 33
M.item = "Tough Wolf Meat"                                    -- item 750
local TEXTS = {
    { text = "3/4 " .. M.item, Type = "item", Id = 750 },
    { text = "2/8 Zzyzx Vermin slain", Type = "monster", Id = 6 },
    { text = "Zzyzx Gizmo: 1/5", Type = "item", Id = 990001 },
    { text = "1/3 Zzyzx Half", Type = "item", Id = 990002 },
    { text = "0/1 Zzyzx Unknown", Type = "object", Id = 990003 },
    { text = "0/2 Zzyzx |cff112233Gizmo|r", Type = "event", Id = 990004 },
}
local cached = { objectives = {} }
M.answers, M.waits, M.objAsked = {}, {}, 0

local function Route(en)
    if M.throw then error("flow: the route throws") end
    if H.combat or M.waits[en] then return nil, true end
    return M.answers[en]
end

function M.setup(answers)
    M.realTip()
    M.answers = answers
    M.noId = 0                                  -- asks that named no quest or another one (ClassicUA's line needs its id)
    UADD.UALL.Objective = function(en, quest)
        M.objAsked = M.objAsked + 1
        if quest ~= QUEST then M.noId = M.noId + 1 end
        return Route(en)
    end
    UADD.UALL.Item, UADD.UALL.Npc = Route, Route
    local list, objectives = {}, {}
    for i, t in ipairs(TEXTS) do
        cached.objectives[i] = { text = t.text, type = t.Type }
        local o = { Index = i, Id = t.Id, Type = t.Type, Description = "x", Collected = 1, Needed = 4, spawnList = {} }
        objectives[i] = o
        list["33 " .. i] = { questId = QUEST, objective = o }
    end
    Q("QuestLogCache").TryGetQuest = function(id) return id == QUEST and cached or nil end
    Q("ActiveQuests").Get = function(id) return id == QUEST and {} or nil end
    Q("QuestiePlayer").currentQuestlog = { [QUEST] = { Objectives = objectives } }
    Q("QuestieTooltips").lookupByKey["m_990100"] = list
    Q("QuestieDB").GetItemDroprate = function(id) if id == 750 then return { 42, "questie" } end end
    return M.wasCut
end

-- GameTooltip's lines with their text (the harness only counts them), and the asks of Questie's OnUpdate.
function M.realTip()
    local tip, n, MAX = GameTooltip, 0, 12
    for i = 1, MAX do
        local name = "GameTooltipTextLeft" .. i
        _G[name] = _G[name] or tip:CreateFontString(name, nil, "GameTooltipText")
        _G[name]:SetFontObject(i == 1 and GameTooltipHeaderText or GameTooltipText)     -- as the client (wow_fontfam.lua)
    end
    local function Clear() for i = 1, MAX do _G["GameTooltipTextLeft" .. i]:SetText(nil) end n = 0 end
    tip.ClearLines, tip.NumLines = Clear, function() return n end
    tip.AddLine = function(_, t) n = n + 1 _G["GameTooltipTextLeft" .. n]:SetText(t) end
    tip.AddDoubleLine = tip.AddLine
    for _, m in ipairs({ "GetUnit", "GetItem", "GetSpell" }) do tip[m] = function() return "Zzyzx", "x" end end
end

-- The published name of item 750 (nil: none), as Names.lua has it after its collecting.
function M.publish(ua) H.ns.UADD_Questie.Names.maps.Item = ua and { [750] = ua } or {} end
function M.setText(i, s) cached.objectives[i].text = s end
function M.cachedText(i) return cached.objectives[i].text end
function M.english() local t = {} for i, x in ipairs(TEXTS) do t[i] = x.text end return t end

-- The unit tooltip as Questie's TooltipHandler fills it: the lines of GetTooltip, each by AddLine. Its lines, by
-- objective (the title first is left out), sorted by the caller.
function M.unit()
    local tip = GameTooltip
    tip:Hide() tip:ClearLines()
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:AddLine("Zzyzx")
    for _, v in pairs(Q("QuestieTooltips").GetTooltip("m_990100") or {}) do tip:AddLine(v) end
    tip:Show()
    return M.shown()
end
function M.shown()
    local out = {}
    for i = 2, GameTooltip:NumLines() do out[#out + 1] = _G["GameTooltipTextLeft" .. i]:GetText() or "" end
    return out
end
function M.hide() GameTooltip:Hide() GameTooltip:ClearLines() end

-- A map pin's tooltip: Questie's own ShowOnTooltip on a listed icon. Its lines.
function M.pin(i)
    local icon = CreateFrame("Frame")
    icon.texture = icon:CreateTexture()
    icon.texture.GetVertexColor = function() return 1, 1, 1, 1 end
    icon.miniMapIcon, icon.x, icon.y, icon.AreaID = false, 1, 1, 1
    local o = Q("QuestiePlayer").currentQuestlog[QUEST].Objectives[i]
    o.Update = function() end
    icon.data = { Id = QUEST, Type = "monster", ObjectiveIndex = i, ObjectiveData = o, Name = "Zzyzx" }
    GameTooltip:Hide()
    H.flow.wait(0.1)
    H.call("map pin", Q("MapIconTooltip").ShowOnTooltip, icon, GameTooltip, UIParent, { icon })
    local out = {}
    for n = 1, GameTooltip:NumLines() do out[n] = _G["GameTooltipTextLeft" .. n]:GetText() or "" end
    GameTooltip.ShownAsMapIcon, GameTooltip._Rebuild, GameTooltip._owner = false, nil, nil
    M.hide()
    return out
end

-- Questie's built lines for hidden units: how often they were dropped.
M.dropped = 0
function M.watchDrop()
    local cache = Q("SecretUnitTooltipCache")
    local real = cache.Invalidate
    cache.Invalidate = function(...) M.dropped = M.dropped + 1 return real(...) end
end

-- A line the client hides (its text throws when looked into): given back as no answer, no error. And the error's text.
function M.secret()
    local line = "   |cFFEEEEEE3/4 " .. M.item
    H.secret[line] = true
    H.Secret(true)
    local ok, out = pcall(H.ns.UADD_Questie.TooltipLines.Line, line, false, function() return {} end)
    H.Secret(false)
    return ok and out == nil, tostring(out)
end

function M.hold(down)
    H.flow.key(UADD.OriginalKey and UADD.OriginalKey() or "SHIFT", down)
    H.flow.wait(0.5)
end
function M.combat(on) H.combat = on and true or false end
function M.wait(s) H.flow.wait(s) end
