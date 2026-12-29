-- UADD core: a quest objective line ("0/2 <NPC> slain", "1/8 <item>") in Ukrainian, whole or nil.
--
-- The sources, in order; the first answer wins:
--   1. ClassicUA's API by the quest's id (cua_api.lua QuestLine), when the caller knows the id;
--   2. with ClassicUA active, an item line from UADD.UALL.Item and our count;
--   3. UALL Forever's own line, borrowed from a drawn tracker line (below): the best grammar, but only a bonus.
--      Another addon's tracker (Questie's) leaves no line to borrow, so it is never the only source (lesson 116);
--   4. our own line from the names (Build): "<NPC>: 0/2 вбито", "1/8 <item>". It answers at once while 3 is "not now".
-- No flicker: 2 to 4 are kept (Keep). A line of 4 made while 3 was "not now" may change once, to 3's; never back.
--
-- UALL Forever (UALLF) translates objective lines only in its own windows, and keeps its tables private.
-- Its quest tracker puts a SetText hook on each tracker line it meets (TrackerHooks.lua PinTrackerFS):
-- the hook reads the quest from the line's owner (the nearest parent with a number in .id) and writes
-- the Ukrainian back (ns.TranslateQuestLine: its own objective lines, then "<count> <item or NPC>").
-- As uall.lua does, we call that hook chain on a hidden font string of our own, whose parent's id is 0,
-- so UALLF answers only for the whole line, never with a quest's summary; we keep what it writes.
-- A tracker line is never written to. ClassicUA has no such hook on Forever (it walks the tracker after its
-- layout): hence 1 and 2 (lessons 25, 40).
--
-- U.Objective(text[, questId]) -> Ukrainian or nil; nil, true: not now (combat, a key held, no tracker line pinned
-- yet and no name for 4), never kept. A line with any Latin letter left is no answer: it stays English (lesson 6).
-- The players' settings count. UALLF's tracker (quests.tracker) or objectives (quests.objectives) off: no 3 and
-- no 4. UALLF off as a whole: 4 needs ClassicUA with its quest texts (translate_quest) on; 1 checks that itself.

local U = UADD.UALL
local MAX_LEN, MAX_CACHE, MAX_WALK = 200, 500, 400
local CANARY = { "0/10 Kobold Vermin slain", "0/8 Linen Cloth", "0/6 Defias Pillager slain" }

local cache, cacheN, sig = {}, 0, nil
local soft = {}                                       -- kept lines we built while UALLF's hook could not be asked
local verified, canaryAt, walkAt = false, nil, nil
local borrowed = setmetatable({}, { __mode = "k" })   -- the tracker line whose hook chain we call
local dud = setmetatable({}, { __mode = "k" })        -- lines whose hooks answered no canary: tried last
local mine                                            -- our hidden string; false: it could not be made
local probing, input, captured

local function Now() return GetTime and GetTime() or 0 end

local function OnSetText(self, text)
    if probing ~= self or captured or type(text) ~= "string" then return end
    if text ~= input then captured = text end
end

local function Mine()
    if mine == nil then
        mine = false
        local ok, fs = pcall(function()
            local f = CreateFrame("Frame")
            f:Hide()
            f.id = 0                                  -- UALLF's TrackerOwner: a number, no quest
            local s = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            hooksecurefunc(s, "SetText", OnSetText)
            return s
        end)
        if ok and type(fs) == "table" then mine = fs end
    end
    return mine or nil
end

local function Field(t, k)
    local ok, v = pcall(function() return t[k] end)
    if ok then return v end
end
local function Parent(f)
    local ok, p = pcall(f.GetParent, f)
    return ok and type(p) == "table" and p or nil
end

-- An objective line as UALLF's TrackerOwner sees it: a number id on one of its 4 nearest parents (the quest's
-- block). A header (a block's HeaderText, a tracker's or module's Header.Text: UALLF's header hook or another
-- addon's) is never one: its hook is never called on our string (lesson 19).
local function Owned(fs)
    local p = Parent(fs)
    local up = p and Parent(p)
    if p and Field(p, "Text") == fs and up and Field(up, "Header") == p then return false end
    for _ = 1, 4 do
        if not p then return false end
        if type(Field(p, "id")) == "number" then return Field(p, "HeaderText") ~= fs end
        p = Parent(p)
    end
    return false
end

-- A tracker objective line with a SetText of its own (a hook put on it), not forbidden.
local function Pinned(fs)
    if type(fs) ~= "table" or type(rawget(fs, "SetText")) ~= "function" then return false end
    if fs.IsForbidden then
        local ok, no = pcall(fs.IsForbidden, fs)
        if not ok or UADD.Secret(no) or no then return false end     -- secret: as forbidden (lesson 98)
    end
    local ok, isFS = pcall(fs.IsObjectType, fs, "FontString")
    return ok and UADD.Yes(isFS) and Owned(fs)
end

-- The first pinned line in the tracker: a short walk, at most every 10 s while none is found.
local function Line()
    local fs = next(borrowed)
    if fs and Pinned(fs) then return fs end
    wipe(borrowed)
    local now = Now()
    if walkAt and now - walkAt < 10 then return nil end
    walkAt = now
    local count, found, spare = 0, nil, nil
    local function Visit(f, depth)
        if found or depth > 8 or count > MAX_WALK or type(f) ~= "table" then return end
        count = count + 1
        for _, r in ipairs(UADD.Regions(f)) do
            if Pinned(r) then
                if not dud[r] then found = r return end
                spare = spare or r
            end
        end
        for _, c in ipairs(UADD.Children(f)) do Visit(c, depth + 1) end
    end
    pcall(Visit, _G.ObjectiveTrackerFrame, 0)
    found = found or spare
    if found then borrowed[found], walkAt = true, nil end
    return found
end

-- The hook chain of the tracker line, called on our string with en. Returns ua or nil, done.
local function Ask(en)
    if probing then return nil, false end
    local s, fs = Mine(), Line()
    if not (s and fs) then return nil, false end
    local okGet, chain = pcall(function() return fs.SetText end)
    if not okGet or type(chain) ~= "function" then return nil, false end
    probing, input, captured = s, en, nil
    local ok = pcall(chain, s, en)
    local ua = captured
    probing, input, captured = nil, nil, nil
    return ua, ok
end

local function Whole(en, ua)
    if type(ua) ~= "string" or ua == en or #ua > 4 * MAX_LEN then return nil end
    if ua:find("[%a\n|]") or not ua:find("[\208\209\210]") then return nil end   -- %a: Latin only, bytes
    return ua
end

local function Settings() return U.probe.Settings() end

local function Ready()
    if not U.UallfAvailable() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if IsLoggedIn and not IsLoggedIn() then return false end
    local s = Settings()
    if s["quests.tracker"] == false or s["quests.objectives"] == false then return false end
    if not s.reverseOriginal and U.probe.KeyHeld(s) then return false end
    return true
end

local function Gone()                                -- UALLF off, or one of its two settings off: no wait
    local s = Settings()
    return not U.UallfAvailable() or s["quests.tracker"] == false or s["quests.objectives"] == false
end

local sigAt
local function CheckSettings()                       -- once per frame at most: no string made per ask
    if sigAt == Now() and sigAt ~= 0 then return end
    sigAt = Now()
    local s = Settings()
    local now = tostring(s.enabled) .. tostring(s.reverseOriginal) .. tostring(s["quests.tracker"])
        .. tostring(s["quests.objectives"]) .. tostring(U.UallfAvailable()) .. tostring(U.ProviderSig and U.ProviderSig())
        .. tostring(U.cua and U.cua.QuestsOn and U.cua.QuestsOn())
    if now ~= sig then sig = now wipe(soft) wipe(cache) cacheN = 0 verified = false canaryAt = nil wipe(dud) end
end

-- A miss counts only once the route answered any canary line (lesson: uall.lua RouteWorks).
local function Works()
    if verified then return true end
    if canaryAt and Now() - canaryAt < 10 then return false end
    for _, en in ipairs(CANARY) do
        local ua, done = Ask(en)
        if done and Whole(en, ua) then verified = true return true end
    end
    canaryAt = Now()
    local fs = next(borrowed)                         -- another addon's hook, maybe: the next walk looks on
    if fs then dud[fs] = true wipe(borrowed) end
    return false
end

local function Uallf(en)
    if Gone() then return nil end
    if not Ready() then return nil, true end
    local ua, done = Ask(en)
    if not done then return nil, true end
    ua = Whole(en, ua)
    if ua then verified = true return ua end
    if not Works() then return nil, true end
    return nil, false
end

local function ClassicOn() return U.HasProvider and U.HasProvider("ClassicUA") end

-- "N/M <words>" or "<words>: N/M" -> words, count, true when the count is first; else nil.
local function Parts(en)
    local count, name = en:match("^(%d+/%d+) (.+)$")
    if count then return name, count, true end
    name, count = en:match("^(.-): (%d+/%d+)$")
    if name then return name, count, false end
end

-- "N/M <item>" or "<item>: N/M" from the Item route (ClassicUA first), else nil.
local function Items(en)
    local name, count, first = Parts(en)
    if not name or name:find(" slain$") or type(U.Item) ~= "function" then return nil end
    local ua, wait = U.Item(name)
    ua = Whole(name, ua)
    if not ua then return nil, wait end
    return first and (count .. " " .. ua) or (ua .. ": " .. count)
end

-- Our own line when no other source has one: a kill line from the Npc route, in ClassicUA's shape (it keeps the
-- name as the sources give it); an item line from the Item route. A player's switch stays a switch: with UALLF on
-- its two settings count (Gone), with ClassicUA alone its translate_quest.
local function May()
    if U.UallfAvailable() then return not Gone() end
    return ClassicOn() and U.cua.QuestsOn ~= nil and U.cua.QuestsOn()
end
local function Build(en)
    if not May() then return nil end
    local name, count = Parts(en)
    name = name and name:match("^(.+) slain$")
    if not name then return Items(en) end
    if type(U.Npc) ~= "function" then return nil end
    local ua, wait = U.Npc(name)
    ua = Whole(name, ua)
    if not ua then return nil, wait end
    return ua .. ": " .. count .. " вбито"
end

-- Kept by the line without its done number (the total stays: UALLF's words follow it), so a line keeps its shape
-- and its Ukrainian while the count grows, in combat too. "\1": the place of the count. -> key, count or nil.
local function Key(en)
    local name, count, first = Parts(en)
    if not name then return en end
    local total = count:match("/%d+$")
    return first and ("\1" .. total .. " " .. name) or (name .. ": \1" .. total), count
end
local function Put(kept, count)
    if not (kept and count) then return kept or nil end
    return (kept:gsub("\1", count))
end
local function Keep(en, ua, ours)
    local key, count = Key(en)
    if ua and count then
        local a, b = ua:find(count, 1, true)
        if a and not ua:find(count, b + 1, true) then ua = ua:sub(1, a - 1) .. "\1" .. ua:sub(b + 1)
        else key = en end                             -- the count is not there once: this one text only
    elseif not ua then
        key = en
    end
    if cacheN >= MAX_CACHE then wipe(cache) wipe(soft) cacheN = 0 end
    if cache[key] == nil then cacheN = cacheN + 1 end
    cache[key], soft[key] = ua or false, ours
end

local function Lookup(en, questId)
    if type(en) ~= "string" or en == "" or #en > MAX_LEN or en:find("[\n|]") or not en:find("%a") then return nil end
    CheckSettings()
    local wait
    if questId ~= nil and U.cua and U.cua.QuestLine then
        local ua, w = U.cua.QuestLine(questId, en)    -- never kept: it asks the player's options itself (lesson 103)
        ua = Whole(en, ua)
        if ua then return ua end
        wait = w
    end
    local key, count = Key(en)
    local hit = cache[key]
    if hit == nil then key, count, hit = en, nil, cache[en] end
    if hit ~= nil and soft[key] then                  -- ours so far: UALLF's hook, once it answers, has the last word
        local ua, w = Uallf(en)
        if ua then Keep(en, ua) return ua end
        if not w then soft[key] = nil end             -- it has no word for this line: ours stays
    end
    if hit ~= nil then return Put(hit, count) end
    local ua, w, ours
    if ClassicOn() then ua, w = Items(en) wait = wait or w end
    if not ua then
        ua, w = Uallf(en)
        wait = wait or w
        if not ua then ours, ua, w = w, Build(en) wait = wait or w end
    end
    if not ua and wait then return nil, true end
    Keep(en, ua, ua and ours or nil)
    return ua
end

function U.Objective(text, questId)
    local ok, ua, wait = pcall(Lookup, text, questId)
    if not ok then return nil end
    return ua, wait or nil
end
