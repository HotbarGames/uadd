-- UADD - Shortest Path Forever: the lines under its arrow (UI/Arrow.lua: Lines on the way, ArrivalLines at the stop), one
-- text of a few lines. Screen.lua asks here only for these two texts of its own arrow (owner proven, lesson 66). A line is
--   * a quest's live objective ("0/4 <NPC> slain", "<item>: 1/8", Core/Objectives.lua), a finished one in the tracker's
--     colour: the core's objective route with the quest's id (UADD/uall_obj.lua). The goal names its quests
--     (.questIDs, .questID); the line's own quest is the one whose objective reads the same now;
--   * the client's "ready" line (its global), our words for the same;
--   * a guide's action, "<quest title> (<turn in, pick up>)": the title from the quest route, by its quest's id;
--   * its walk instruction ("Descend into <cave>") or any other text of ours: Words.lua.
-- One line with no Ukrainian: the whole text stays English (lesson 6). A route's "not now" is never kept: the arrow does
-- not set a text again that did not change, so the walk is asked for again here, a few times a text, then left.

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local O = {}
ns.Objectives = O

local MAXLINES, MAXIDS, MAXTRIES = 12, 8, 6
local READY = "Code.3d412e2e"                          -- our words for the client's QUEST_WATCH_QUEST_READY
local ACTIONS = { ["Code.5730ae6e"] = true, ["Code.e73b0a3a"] = true }   -- "%s (turn in)", "%s (pick up)"
local waited = false
local tryFor, tries, armed = nil, 0, false

-- The goal's quests, whole numbers only, at most MAXIDS.
local function Ids(goal)
    local out = {}
    local function Add(v)
        if U.Secret(v) then return end
        v = tonumber(v)
        if v and v > 0 and v % 1 == 0 and #out < MAXIDS then out[#out + 1] = v end
    end
    if type(goal) ~= "table" then return out end
    local list = rawget(goal, "questIDs")
    if type(list) == "table" then for _, v in ipairs(list) do Add(v) end else Add(rawget(goal, "questID")) end
    return out
end

-- The quest whose objective reads as this line now, or nil (its count moved on: the routes that need no id still answer).
local function Quest(line, ids)
    local get = C_QuestLog and C_QuestLog.GetQuestObjectives
    if type(get) ~= "function" then return nil end
    for _, id in ipairs(ids) do
        local ok, list = pcall(get, id)
        if ok and not U.Secret(list) and type(list) == "table" then
            for _, o in ipairs(list) do
                if not U.Secret(o) and type(o) == "table" and U.Plain(o.text) == line then return id end
            end
        end
    end
    return nil
end

local function Title(id)
    local get = C_QuestLog and C_QuestLog.GetTitleForQuestID
    if type(get) ~= "function" then return nil end
    local ok, t = pcall(get, id)
    return ok and U.Plain(t) or nil
end

-- "<quest title> (<action>)": ours, true; nil, true when it is such a line and the title is not known.
local function Action(line, ids)
    local title, tail = match(line, "^(.+)( %([^()|]+%))$")
    local k = title and ns.Words.Key("%s" .. tail)
    local t = k and ACTIONS[k] and ns.SPF[k]
    if type(t) ~= "string" then return nil, false end
    local one = #ids == 1 and ids[1] or nil
    for _, id in ipairs(ids) do if Title(id) == title then one = id end end
    local uk, wait = U.UALL.Quest(one, title)
    if type(uk) ~= "string" or uk == "" or find(uk, "%a") then
        waited = waited or wait == true
        return nil, true
    end
    return ns.Journey.Put(t, uk), true
end

local function Line(line, ids)
    local lead, inner = match(line, "^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
    if lead and not find(inner, "|", 1, true) then
        local uk = Line(inner, ids)
        return uk and (lead .. uk .. "|r") or nil
    end
    if line == U.Plain(rawget(_G, "QUEST_WATCH_QUEST_READY")) then return ns.SPF[READY] end
    local id = Quest(line, ids)
    if id or find(line, "%d/%d") then
        local uk, wait = U.UALL.Objective(line, id)
        if not uk and wait then waited = true end
        return uk
    end
    local uk, mine = Action(line, ids)
    if mine then return uk end
    local ours, keep = ns.Words.Translate(line)
    if keep == false then waited = true end
    return ours
end

-- Asked again in a while: 1, 2, 4 ... seconds, MAXTRIES times for one text (the walk waits for the end of combat itself).
local function Again(text)
    if text ~= tryFor then tryFor, tries = text, 0 end
    if armed or tries >= MAXTRIES or not (C_Timer and C_Timer.After) then return end
    tries, armed = tries + 1, true
    C_Timer.After(2 ^ (tries - 1), function()
        armed = false
        if ns.On() then U.SafeCall(ns.Screen.Later) end
    end)
end

-- The whole text of one of the two, for the goal it was built from: ours or nil; a second value false: not kept.
function O.Translate(en, goal)
    local s = U.Plain(en)
    if not s or not find(s, "%a") then return nil end
    waited = false
    local ids, out, n, pos = Ids(goal), {}, 0, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        local uk = not find(one, "%a") and one or Line(one, ids)
        if not uk then
            if not waited then return nil end
            Again(s)
            return nil, false
        end
        out[n] = uk
        pos = e + 1
    end
    return table.concat(out, "\n")
end
