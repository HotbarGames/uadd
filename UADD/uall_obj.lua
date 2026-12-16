-- UADD core: a quest objective line ("0/2 <NPC> slain", "1/8 <item>") in Ukrainian, whole or nil.
--
-- UALL Forever (UALLF) translates objective lines only in its own windows, and keeps its tables private.
-- Its quest tracker puts a SetText hook on each tracker line it meets (TrackerHooks.lua PinTrackerFS):
-- the hook reads the quest from the line's owner (the nearest parent with a number in .id) and writes
-- the Ukrainian back (ns.TranslateQuestLine: its own objective lines, then "<count> <item or NPC>").
-- As uall.lua does, we call that hook chain on a hidden font string of our own, whose parent's id is 0,
-- so UALLF answers only for the whole line, never with a quest's summary; we keep what it writes.
-- A tracker line is never written to. ClassicUA has no such hook on Forever (it walks the tracker after its
-- layout), so with ClassicUA active an item line ("1/8 <item>", "<item>: 1/8") is made from UADD.UALL.Item
-- (ClassicUA first) and our count; a kill line comes only from UALLF (lessons 25, 40).
--
-- U.Objective(text) -> Ukrainian or nil; nil, true: not now (combat, a key held, no tracker line pinned
-- yet), never kept. A line with any Latin letter left is no answer: the line stays English (lesson 6).
-- UALLF's own settings count: off as a whole, its tracker (quests.tracker) or its objectives
-- (quests.objectives) off: nil.

local U = UADD.UALL
local MAX_LEN, MAX_CACHE, MAX_WALK = 200, 500, 400
local CANARY = { "0/10 Kobold Vermin slain", "0/8 Linen Cloth", "0/6 Defias Pillager slain" }

local cache, cacheN, sig = {}, 0, nil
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
    if now ~= sig then sig = now wipe(cache) cacheN = 0 verified = false canaryAt = nil wipe(dud) end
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

-- With ClassicUA active: "N/M <item>" or "<item>: N/M" from the Item route (ClassicUA first), else nil.
local function Items(en)
    local has = U.HasProvider and U.HasProvider("ClassicUA")
    if not has or type(U.Item) ~= "function" then return nil end
    local count, name = en:match("^(%d+/%d+) (.+)$")
    local tail
    if not count then name, tail = en:match("^(.-): (%d+/%d+)$") end
    if not name or name:find(" slain$") then return nil end
    local ua, wait = U.Item(name)
    ua = Whole(name, ua)
    if not ua then return nil, wait end
    return count and (count .. " " .. ua) or (ua .. ": " .. tail)
end

local function Lookup(en)
    if type(en) ~= "string" or en == "" or #en > MAX_LEN or en:find("[\n|]") or not en:find("%a") then return nil end
    CheckSettings()
    local hit = cache[en]
    if hit ~= nil then return hit or nil end
    local ua, wait = Items(en)
    if not ua then
        local w2
        ua, w2 = Uallf(en)
        wait = wait or w2
    end
    if not ua and wait then return nil, true end
    if cacheN >= MAX_CACHE then wipe(cache) cacheN = 0 end
    cache[en], cacheN = ua or false, cacheN + 1
    return ua
end

function U.Objective(text)
    local ok, ua, wait = pcall(Lookup, text)
    if not ok then return nil end
    return ua, wait or nil
end
