-- UADD - Questie: the objective lines Questie adds to tooltips ("3/4 <item>") in Ukrainian.
--
-- Questie draws them from the game's own objective text (QuestLogCache), which is English on Forever, not from
-- QuestieDB's names, which UADD made Ukrainian (Names.lua): so they were English next to a Ukrainian tracker (the
-- owner, 2026-12-29). Two places: the lines QuestieTooltips.GetTooltip returns (unit, item and object tooltips, the
-- party's lines too), and the rows TooltipLayout.Render draws for a map pin. Both are made anew for each tooltip and
-- only drawn. Nothing else is touched: the cached text, the objectives and what goes to the party stay as they are.
--
-- A line is known by its shape, as Questie builds it: three spaces and a colour (a pin's row: an indent and two
-- colours), the text, then its own tail (drop rate, a player's name), kept as it is. The text's name comes, in order:
--   1. by the objective's id: its item or creature is the name in the line, and Names.lua has it (in combat too);
--   2. the core's objective route, for the whole text; 3. for an item or creature objective, its name route.
-- Whole Ukrainian or the English as it was. The count is always the line's own. "Not now" is never kept; an answer is
-- kept without its count, so a count that grows in combat keeps its Ukrainian line.
--
-- Held key, off: new tooltips are English, and lines already on a shown tooltip change by their text (lesson 88).
-- Questie keeps built lines for units the game hides (SecretUnitTooltipCache): dropped when our answers change.

local _, ns = ...
local U, L, N, T = UADD, ns.Locale, ns.Names, ns.Tracker
local Q = {}
ns.TooltipLines = Q

local MAX_LEN, MAX_NOTES, RETRY, SIG_EVERY = 200, 200, 3, 10
local CYR = "[\208\209\210]"
local COLOUR = "|c%x%x%x%x%x%x%x%x"
local SLOT = "\1"                                     -- the count's place in a kept answer
local KIND = { item = "Item", monster = "Npc" }       -- Questie's objective type -> our kind of name
local memo, memoN = {}, 0                             -- text without its count -> answer, or false
local notes, noteN = {}, 0                            -- our line -> its English; false: two Englishes
local db, sig, sigAt, timer
Q.asked = 0                                           -- route asks, for the harness

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local function On()
    return L.state == "on" and db ~= nil and db.enabled ~= false and not U.originalShown
end

local function Whole(en, ua)
    if type(ua) ~= "string" or ua == en or #ua > 4 * MAX_LEN then return nil end
    if ua:find("[%a|\n]") or not ua:find(CYR) then return nil end
    return ua
end

-- Our answers changed: Questie builds the lines for hidden units again.
local function DropBuilt()
    local cache = Module("SecretUnitTooltipCache")
    if cache and type(cache.Invalidate) == "function" then cache.Invalidate() end
end
local function Forget() wipe(memo) memoN = 0 end

local function Later()
    if timer then return end
    timer = true
    C_Timer.After(RETRY, function() timer = false U.SafeCall(DropBuilt) end)
end

local function CheckSource()
    local now = GetTime()
    if sigAt and now - sigAt < SIG_EVERY then return end
    sigAt = now
    local ok, s = pcall(function() return U.UALL.ProviderSig() .. tostring(U.UALL.cua.QuestsOn()) end)
    if not ok then s = "" end
    if s ~= sig then sig = s Forget() end
end

-- The line's parts: lead, text, tail; nil for any other line.
local function Split(line, pin)
    local lead
    if pin then
        local a, b = line:find(COLOUR .. COLOUR)
        if not a or line:sub(1, a - 1):gsub("|T[^|]*|t", ""):find("%S") then return nil end
        lead = line:sub(1, b)
    else
        lead = line:match("^   " .. COLOUR)
    end
    if not lead then return nil end
    local rest = line:sub(#lead + 1)
    local bar = rest:find("|", 1, true)
    local body, tail = rest, ""
    if bar then
        body = rest:sub(1, bar - 1)
        local cut = body:find("%s+%(?$") or bar
        body, tail = body:sub(1, cut - 1), rest:sub(cut)
        -- Only Questie's own tails: another code in the text would leave English behind it.
        if not (tail:find("^  |cFF999999") or tail:find("^ %(|c") or tail == "|r") then return nil end
    end
    if body == "" or #body > MAX_LEN or body:find("[%[%(\n]") or body:find("^%s") or body:find("%s$")
        or body:find(CYR) then return nil end
    return lead, body, tail
end

-- The name and count of a text, and the text with the count's place marked.
local function Count(body)
    local count, name = body:match("^(%d+/%d+) (.+)$")
    if count then return name, count, SLOT .. " " .. name end
    name, count = body:match("^(.+): (%d+/%d+)$")
    if count then return name, count, name .. ": " .. SLOT end
    return body, nil, body
end

local function Fill(shape, count)
    local at = count and shape:find(SLOT, 1, true)
    return at and shape:sub(1, at - 1) .. count .. shape:sub(at + 1) or shape
end

-- `ua` with its count's place marked, or nil: the count must be there exactly once.
local function Shape(ua, count)
    if not ua or not count then return ua end
    local a, b = ua:find(count, 1, true)
    if not a or ua:find(count, b + 1, true) then return nil end
    return ua:sub(1, a - 1) .. SLOT .. ua:sub(b + 1)
end

-- objectives: { { Type, Id }, of = { [it] = quest id } }. The named one's Names.lua name, kind, quest id (or the first's).
local function ById(name, objectives)
    local mob, of, kinds, first, quest = name:match("^(.+) slain$"), objectives.of or {}
    for _, o in ipairs(objectives) do
        local kind = type(o) == "table" and KIND[o.Type]
        first = first or of[o]
        if kind and type(o.Id) == "number" then
            local fixed, raw = N.EnglishNames(kind, o.Id)
            if name == fixed or name == raw then
                local ua = Whole(name, N.maps[kind] and N.maps[kind][o.Id])
                if ua then return ua, kind end
                kinds, quest = kind, of[o]
            elseif mob and (mob == fixed or mob == raw) then quest = of[o] end
        end
    end
    return nil, kinds, quest or first
end

-- The whole Ukrainian for a text, or nil. Get: gives the tooltip's objectives, only when a line needs them.
local function Answer(body, Get)
    local name, count, key = Count(body)
    if not name:find("%a") then return nil end
    local ua, kind, quest = ById(name, Get())
    if ua then                                        -- the name is in the key once, at its start or its end
        local at = key:find(name, 1, true)
        return Fill(key:sub(1, at - 1) .. ua .. key:sub(at + #name), count)
    end
    local known = memo[key]
    if known ~= nil then return known and Fill(known, count) or nil end
    Q.asked = Q.asked + 1
    local line, wait = UADD.UALL.Objective(body, quest)
    local shape = Shape(Whole(body, line), count)
    if not shape and kind then
        local one, wait2 = UADD.UALL[kind](name)
        one, wait = Whole(name, one), wait or wait2
        local at = key:find(name, 1, true)
        shape = one and key:sub(1, at - 1) .. one .. key:sub(at + #name) or nil
    end
    if not shape and wait then Later() return nil end
    if memoN >= 500 then Forget() end
    memo[key], memoN = shape or false, memoN + 1
    return shape and Fill(shape, count) or nil
end

-- A tooltip line in Ukrainian, or nil.
function Q.Line(line, pin, Get)
    line = U.Plain(line)
    if not line or #line > 4 * MAX_LEN then return nil end
    local lead, body, tail = Split(line, pin)
    local ua = lead and Answer(body, Get)
    if not ua then return nil end
    local out = lead .. ua .. tail
    if noteN >= MAX_NOTES then wipe(notes) noteN = 0 end
    if notes[out] == nil then noteN = noteN + 1 end
    notes[out] = (notes[out] == nil or notes[out] == line) and line
    return out
end

local function Once(fn)                               -- runs fn at the first call only
    local got
    return function() got = got or fn() return got end
end

local function OfKey(key)                             -- what Questie registered for this unit or item
    local tips = Module("QuestieTooltips")
    local out, list = { of = {} }, tips and type(tips.lookupByKey) == "table" and tips.lookupByKey[key]
    for _, t in pairs(type(list) == "table" and list or {}) do
        local o = type(t) == "table" and t.objective
        if o then out[#out + 1], out.of[o] = o, t.questId end
    end
    return out
end

local function OfQuests(quests)                       -- the objectives of the quests a pin lists
    local player, out = Module("QuestiePlayer"), { of = {} }
    local log = player and player.currentQuestlog
    for id in pairs(type(log) == "table" and type(quests) == "table" and quests or {}) do
        local list = type(log[id]) == "table" and log[id].Objectives
        for _, o in pairs(type(list) == "table" and list or {}) do out[#out + 1], out.of[o] = o, id end
    end
    return out
end

local function Lines(key, lines)
    local Get = Once(function() return OfKey(key) end)
    for i, line in ipairs(lines) do
        local ua = Q.Line(line, false, Get)
        if ua then lines[i] = ua end
    end
end

local function Rows(tip, rows)
    local Get = Once(function() return OfQuests(tip.questOrder) end)
    for _, row in ipairs(rows) do
        local ua = type(row) == "table" and row.kind == "line" and Q.Line(row.text, true, Get)
        if ua then row.text = ua end
    end
end

-- An error of ours leaves the lines as Questie made them (not U.Safe: lesson 19).
local function Guarded(fn, a, b)
    if type(a) == "nil" or type(b) ~= "table" or not On() then return end
    U.SafeCall(CheckSource)
    local ok, err = pcall(fn, a, b)
    if not ok then U.ReportError(err) U.Fault("questie", err) end
end

-- ── Lines already on a shown tooltip ──────────────────────────────────────────────────────────

local function EachLine(fn)
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
        local tip = rawget(_G, name)
        if type(tip) == "table" and U.CanRead(tip) and tip:IsShown() then
            for i = 1, math.min(tonumber(U.Plain(tostring(tip:NumLines()))) or 0, 60) do
                local fs = rawget(_G, name .. "TextLeft" .. i)
                local t = fs and U.Plain(fs:GetText())
                if t then fn(fs, t) end
            end
        end
    end
end

local put = setmetatable({}, { __mode = "k" })        -- line -> { the English we put back, ours }

local function Back()
    EachLine(function(fs, t)
        if notes[t] then
            put[fs] = { notes[t], t }
            fs:SetText(notes[t])
        end
    end)
end

local function Again()
    EachLine(function(fs, t)
        local p = put[fs]
        if p and p[1] == t then fs:SetText(p[2]) end   -- the line's font drew ours before the key: not touched
    end)
    wipe(put)
end

local function Sync()
    U.SafeCall(DropBuilt)
    U.SafeCall(On() and Again or Back)
end

-- ── Installing ────────────────────────────────────────────────────────────────────────────────

local installed
function Q.Install()
    if installed then return end
    local tips, layout = Module("QuestieTooltips"), Module("TooltipLayout")
    local get, render = tips and tips.GetTooltip, layout and layout.Render
    if type(get) ~= "function" or type(render) ~= "function" then return end
    installed, db = true, U.DB("questie")
    tips.GetTooltip = function(key, ...)
        local lines = get(key, ...)
        Guarded(Lines, key, lines)
        return lines
    end
    layout.Render = function(self, tip, rows, ...)
        Guarded(Rows, tip, rows)
        return render(self, tip, rows, ...)
    end
    U.OnOriginal(Sync, "Questie")
end

local install = T.Install                             -- as Recipes.lua: only with the module on (lesson 37)
function T.Install(...)
    local n = install(...)
    U.SafeCall(Q.Install)
    U.SafeCall(DropBuilt)
    return n
end

local switchOff = L.SwitchOff
function L.SwitchOff(...)
    local done = switchOff(...)
    Forget()
    Sync()
    return done
end
