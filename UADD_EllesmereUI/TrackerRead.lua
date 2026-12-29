-- UADD - EllesmereUI: the readers of its quest tracker's lines (Tracker.lua puts their answer on the line).
-- Ours for one English line, or nil (the whole line stays English); a second return true: a source said "wait".
--   * zone header: U.UALL.Zone.
--   * quest row: "[NN] " + title + " (tag)": the title by U.UALL.Quest (the line's quest ID; the client's title for
--     it must be in the line), the tag by our word, the level mark only digits and marks.
--   * objective: "- N/M <item>" or "- <item>: N/M" (and a " (N%)" end) by U.UALL.Item; "- " + its turn-in or failed
--     global by our word. Any other objective (a kill line, a sentence of the game's): U.UALL.Objective with the
--     row's quest ID (lesson 116), else English.
--   * the header: its Blizzard global by our word (Tracker.lua shows it only in a font with our letters).
-- A game name no source has, an unknown part: nil (lessons 6, 7, 9, 20, 34, 40). No English of EllesmereUI here;
-- the globals are the game's own, read at run time.

local _, ns = ...
local U = UADD

local CYR = "[\208-\210][\128-\191]"

-- Our words for its tag words (the Forever tracker writes the tag as "(" .. word .. ")"), by the game's global name.
-- The quest's own gender, as UALL Forever's Questie tracker words them (UALLF QuestieHooks.lua).
local TAGS = { ELITE = "Елітне", GROUP = "Групове", DUNGEON = "Підземелля", RAID = "Рейд", PVP = "PvP" }
-- Objective lines it writes from a global ("- " .. word), and the header. UALL Forever's tracker words (UI.lua; the
-- failed line as its own "- " line there); ClassicUA has no word for a failed quest.
local OBJ = { QUEST_WATCH_QUEST_READY = "Готово до здачі", FAILED = "Не вдалося" }
local HEADER = { TRACKER_HEADER_QUESTS = "Завдання" }

local function Global(name)
    local v = U.Plain(rawget(_G, name))
    return type(v) == "string" and v ~= "" and v or nil
end

local function Zone(en)
    local uk, wait = U.UALL.Zone(en)
    if type(uk) == "string" and uk:find(CYR) then return uk end
    return nil, wait
end

local function Tag(rest)
    if rest == "" then return "" end
    local word = rest:match("^ %((.+)%)$")
    if not word then return nil end
    for name, uk in pairs(TAGS) do
        if Global(name) == word then return " (" .. uk .. ")" end
    end
    return nil
end

local function Quest(en, id)
    if type(id) ~= "number" then return nil end
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and U.Plain(C_QuestLog.GetTitleForQuestID(id))
    if type(title) ~= "string" or title == "" then return nil end
    local a, b = en:find(title, 1, true)
    if not a then return nil end
    local prefix, rest = en:sub(1, a - 1), en:sub(b + 1)
    if prefix:find("%a") or prefix:find(CYR) then return nil end   -- the level mark: digits and marks only
    local tag = Tag(rest)
    if not tag then return nil end
    local uk, wait = U.UALL.Quest(id, title)
    if type(uk) ~= "string" or not uk:find(CYR) then return nil, wait end
    return prefix .. uk .. tag
end

-- body: "N/M <item>" or "<item>: N/M" -> ours, else nil (a second return true: "wait").
local function ItemLine(body)
    local have, need, item = body:match("^(%d+)/(%d+) (.+)$")
    local front = true
    if not have then
        item, have, need = body:match("^(.-): (%d+)/(%d+)$")
        front = false
    end
    if not item or item == "" then return nil end
    local uk, wait = U.UALL.Item(item)
    if type(uk) ~= "string" or not uk:find(CYR) then return nil, wait end
    if front then return have .. "/" .. need .. " " .. uk end
    return uk .. ": " .. have .. "/" .. need
end

local function Objective(en, id)
    local body = en:match("^%- (.+)$")
    if not body then return nil end
    for name, uk in pairs(OBJ) do
        if Global(name) == body then return "- " .. uk end
    end
    local pct = body:match("( %(%d+%%%))$") or ""
    if pct ~= "" then body = body:sub(1, #body - #pct) end
    local uk, wait = ItemLine(body)
    if uk then return "- " .. uk .. pct end
    if type(id) ~= "number" or not U.UALL.Objective then return nil, wait end
    local line, later = U.UALL.Objective(body, id)
    if type(line) ~= "string" or not line:find(CYR) then return nil, wait or later end
    return "- " .. line .. pct
end

-- role: "header" or "line"; line: the row (its kind and id, set by the tracker before its text).
function ns.TrackerRead(role, line, en)
    if role == "header" then
        for name, uk in pairs(HEADER) do
            if Global(name) == en then return uk end
        end
        return nil
    end
    local kind = rawget(line, "kind")
    if kind == "zone" then return Zone(en) end
    if kind == "quest" then return Quest(en, rawget(line, "id")) end
    if kind == "obj" then return Objective(en, rawget(line, "id")) end
    return nil                                     -- recipes, timers: the game's own texts, English
end
