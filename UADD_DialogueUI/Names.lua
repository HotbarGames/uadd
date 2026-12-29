-- Game names on Dialogue UI's quest window: the quest title at the top, quest titles in an NPC's list and
-- reward item names, through UADD's game-name routes (ClassicUA first, then UALL Forever; docs/LESSONS.md
-- lessons 25 and 56). For players with ClassicUA and no UALL Forever: Dialogue UI hides the game's quest
-- frame, so ClassicUA's own quest hooks never run there.
--   * Only while UALL Forever and the old Dialogue UI - UALL are both not loaded: their layer names these
--     itself (UALLF/DialogueUIHooks.lua), and its settings are the player's (docs/LESSONS.md lesson 3).
--   * A name is known by its source, never by its words: the header title equals the game's GetTitleText();
--     a list button is a quest button (its type and questID); a reward name equals the game's name for the
--     button's itemID. The same words on any other text stay English.
--   * A list button shows "<level> <title>": the level (a colour-coded number, or Dialogue UI's three spaces
--     while it is not known) is kept, only the title changes. Anything else before the title: English.
--   * No answer, or "not now" (ClassicUA not settled yet): English; Screen.lua's tick asks again while the
--     window shows. The quest's own text (description, objectives, progress) stays the game's: ClassicUA has
--     no route we can reach for it.
--   * The name under the quest's portrait (FrontFrame.QuestPortrait.Name) is an NPC's. UALL Forever's layer names it
--     too, but leaves some in English: a name still English there is asked here, with UALL Forever loaded as well.
-- Texts.lua calls N.Text right after Dialogue UI's SetText, so Dialogue UI measures our words.

local _, ns = ...
local U = UADD
local N = {}
ns.Names = N

local QUEST_BUTTON = { availableQuest = true, activeQuest = true }

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

-- UALL Forever's Dialogue UI layer, or the old Dialogue UI - UALL, names these: we leave them to it.
function N.Wanted() return not Loaded("UALLF") and not Loaded("DialogueUI_UALL") end

-- Dialogue UI's header title (DUIQuestFrame.FrontFrame.Header.Title, set by UpdateQuestTitle).
function N.Header()
    local q = rawget(_G, "DUIQuestFrame")
    local front = type(q) == "table" and rawget(q, "FrontFrame")
    local h = type(front) == "table" and rawget(front, "Header")
    local t = type(h) == "table" and rawget(h, "Title")
    return type(t) == "table" and t or nil
end

-- The portrait beside the quest: its Name is only ever an NPC's name (SetPortrait gives it).
local function IsPortrait(f)
    local q = rawget(_G, "DUIQuestFrame")
    local front = type(q) == "table" and rawget(q, "FrontFrame")
    return type(front) == "table" and rawget(front, "QuestPortrait") == f
end

local function Call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and v or nil
end

local function ItemName(id)
    local fn = C_Item and C_Item.GetItemInfo
    if type(fn) ~= "function" then fn = rawget(_G, "GetItemInfo") end
    if type(fn) ~= "function" then return nil end
    local ok, name = pcall(fn, id)
    return ok and type(name) == "string" and name or nil
end

-- "<level> <title>" (SetQuestName): the level part with all its spaces, and the title; nil when the part before is
-- no level. The level is "|cff..12|r " and the line "%s %s", so two spaces follow it; the title is asked without them.
local function Split(text)
    local pre, rest = text:match("^(|c%x%x%x%x%x%x%x%x[^|]*|r +)([^ ].*)$")
    if not pre then pre, rest = text:match("^(    +)([^ ].*)$") end
    if not pre then return "", text end
    local v = pre:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if not v:find("^[%d%s%+%?]*$") then return nil end
    return pre, rest
end

local function Whole(ua) return type(ua) == "string" and ua ~= "" and not ua:find("%a%a") and ua or nil end

-- The Ukrainian for one of Dialogue UI's texts that is a game name, or nil (English stays).
local function Lookup(fs, en)
    if fs == N.Header() then
        if en ~= Call("GetTitleText") then return nil end
        if not N.Wanted() then return nil end
        return Whole(UADD.UALL.Quest(Call("GetQuestID"), en))
    end
    local b = U.ParentOf(fs)
    if not b or rawget(b, "Name") ~= fs then return nil end
    if IsPortrait(b) then return Whole(UADD.UALL.Npc(en)) end
    local qid, iid = rawget(b, "questID"), rawget(b, "itemID")
    if QUEST_BUTTON[rawget(b, "type")] and type(qid) == "number" then
        local pre, title = Split(en)
        if not pre or not N.Wanted() then return nil end
        local ua = Whole(UADD.UALL.Quest(qid, title))
        return ua and pre .. ua or nil
    elseif type(iid) == "number" and iid > 0 then
        if ItemName(iid) ~= en or not N.Wanted() then return nil end
        return Whole(UADD.UALL.Item(en))
    end
    return nil
end

function N.Text(fs, en)
    if type(en) ~= "string" or en == "" or type(fs) ~= "table" then return nil end
    local ok, ua = pcall(Lookup, fs, en)
    return ok and ua or nil
end
