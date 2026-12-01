-- Dungeon, wing, boss, quest NPC, quest and item names in Ukrainian, asked from UALL Forever
-- (UADD.UALL) in the background by the shared runner (UADD/Collector.lua).
--
-- The English names come from the journal's own data (ForeverDungeonJournal_NS.DB), read only.
-- A name with ": " is asked whole first ("Excavation Site: Wetlands", "Dire Maul: East"). Without
-- an answer, a wing ("Stratholme: Living") is the dungeon's name, ": " and the wing word: the
-- glossary's wing.* entry first, then UALL's word for the wing.
-- Names Questie's module already collected (UADD_DB.modules.questie.cache) are taken by id,
-- without asking UALL again, when that copy was made under the same UALL rules, versions, game
-- build and routes (N.Basis). A name UALL lacks stays English.
-- The results are saved in UADD_DB under a signature, like Questie's (UADD_Questie/Names.lua).

local _, ns = ...
local U = UADD
local C = U.Collector
local N = {}
ns.Names = N

N.KINDS = { "zones", "Npc", "Quest", "Item" }
N.maps = { zones = {}, Npc = {}, Quest = {}, Item = {} }   -- zones/Npc/Item by English, Quest by id
N.version = 0
local runner = C.New()

local function Journal() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Data()
    local fdj = Journal()
    return fdj and type(fdj.DB) == "table" and fdj.DB or {}
end

function N.Split(key)
    local base, wing = key:match("^(.-): (.+)$")
    return base or key, wing
end

local function Word(id)
    local e = U.Glossary and U.Glossary.entries[id]
    return e and e.uk or nil
end

-- ── Reading names (called while the journal draws) ────────────────────────────────────────────

function N.Dungeon(key)
    if type(key) ~= "string" then return nil end
    local z = N.maps.zones
    if z[key] then return z[key] end
    local base, wing = N.Split(key)
    if not wing then return nil end
    local b, w = z[base], Word("wing." .. wing:lower()) or z[wing]
    if b and w then return b .. ": " .. w end
    return nil
end

function N.Boss(en) return type(en) == "string" and N.maps.Npc[en] or nil end
function N.Quest(id) return N.maps.Quest[id] end
function N.Item(en) return type(en) == "string" and N.maps.Item[en] or nil end
function N.Npcs() return N.maps.Npc end
function N.Zones() return N.maps.zones end

-- ── The English names in the journal ──────────────────────────────────────────────────────────

-- Who gives or takes a quest: the part before the first comma, when it looks like a name.
local function Person(text)
    local who = type(text) == "string" and text:match("^([^,]+)")
    if not who then return nil end
    who = who:gsub("%s+$", "")
    if who:find("^%u") and not who:find("[:%(]") and not who:find(" the ") then return who end
    return nil
end

function N.Sources()
    local out = { zones = {}, Npc = {}, Quest = {}, Item = {} }
    local seen = { zones = {}, Npc = {}, Quest = {}, Item = {} }
    local function Add(kind, en, id)
        if type(en) ~= "string" or en == "" or seen[kind][en] then return end
        seen[kind][en] = true
        out[kind][#out[kind] + 1] = { en = en, id = id }
    end
    local function AddItem(t)
        if type(t) == "table" then Add("Item", t[2], t[1]) end
    end
    for key, d in pairs(Data()) do
        local base, wing = N.Split(key)
        Add("zones", base)
        if wing then
            Add("zones", key)            -- the whole name first: "Excavation Site: Wetlands" is one place
            Add("zones", wing)
        end
        if type(d) == "table" then
            for _, b in ipairs(type(d.bosses) == "table" and d.bosses or {}) do
                Add("Npc", b.name, b.npcID)
                for _, it in ipairs(type(b.loot) == "table" and b.loot or {}) do
                    AddItem(it)
                    if type(it) == "table" then AddItem(it.makes) end   -- the item two halves make (Built.lua)
                end
            end
            for _, q in ipairs(type(d.quests) == "table" and d.quests or {}) do
                if type(q.id) == "number" and type(q.name) == "string" and not seen.Quest[q.id] then
                    seen.Quest[q.id] = true               -- a quest can sit in two dungeons
                    out.Quest[#out.Quest + 1] = { en = q.name, id = q.id }
                end
                for _, it in ipairs(type(q.rewardItems) == "table" and q.rewardItems or {}) do AddItem(it) end
                AddItem(q.noteItem)
                AddItem(q.requiredItem)
                local help = type(q.summonHelp) == "table" and q.summonHelp      -- Built.lua, B.Summon
                if help then Add("Item", help.itemName, help.item) end
                Add("Npc", Person(q.pickup))
                Add("Npc", Person(q.turnin))
                for _, text in pairs({ q.pickup, q.turnin }) do   -- "Name, Town, Zone": the places after the name
                    for i, en in ipairs(ns.Content.Parts(text)) do if i > 1 and en:find("^%u") then Add("zones", en) end end
                end
            end
        end
    end
    -- Quest chain steps and the breadcrumbs before a chain's first step: the journal draws each step's
    -- title by its id (FDJ.LocalizeQuestField); a title no source has keeps its English.
    local fdj = Journal()
    for _, field in ipairs({ "QUEST_PREREQ_CHAINS", "QUEST_BREADCRUMBS" }) do
        local lists = type(fdj) == "table" and rawget(fdj, field)
        for _, list in pairs(type(lists) == "table" and lists or {}) do
            for _, step in ipairs(type(list) == "table" and list or {}) do
                if type(step) == "table" and type(step.id) == "number" and type(step.name) == "string"
                    and step.name ~= "" and not seen.Quest[step.id] then
                    seen.Quest[step.id] = true
                    out.Quest[#out.Quest + 1] = { en = step.name, id = step.id }
                end
            end
        end
    end
    for _, en in ipairs(ns.Content and ns.Content.PlaceNames() or {}) do Add("zones", en) end  -- where
    for _, en in ipairs(ns.PvP and ns.PvP.Npcs() or {}) do Add("Npc", en) end   -- the PvP quartermasters
    for _, e in ipairs(ns.PvP and ns.PvP.Items() or {}) do Add("Item", e.en, e.id) end   -- PvP reward rows
    for _, e in ipairs(ns.Prose and ns.Prose.Names() or {}) do   -- names in the long texts
        if e[1] ~= "Quest" then Add(e[1], e[2])
        elseif not seen.Quest[e[3]] then
            seen.Quest[e[3]] = true
            out.Quest[#out.Quest + 1] = { en = e[2], id = e[3] }
        end
    end
    for _, kind in ipairs(N.KINDS) do
        table.sort(out[kind], function(a, b)
            if a.id and b.id and kind == "Quest" then return a.id < b.id end
            return a.en < b.en
        end)
    end
    return out
end

-- ── The saved copy ────────────────────────────────────────────────────────────────────────────

function N.Signature()
    local parts = { "dj6", "rules=" .. tostring(U.UALL and U.UALL.RULES) }
    for _, addon in ipairs({ "UADD", "UADD_DungeonJournal", "ForeverDungeonJournal", "UALLF" }) do
        parts[#parts + 1] = addon .. "=" .. tostring(U.Meta(addon, "Version"))
    end
    local ok, version, build = pcall(GetBuildInfo)
    parts[#parts + 1] = ok and (tostring(version) .. "." .. tostring(build)) or "?"
    local okOff, off = pcall(function() return U.UALL.RoutesOff() end)
    if okOff and type(off) == "string" and off ~= "" then parts[#parts + 1] = "off=" .. off end
    pcall(function() local p = U.UALL.ProviderSig() if p ~= "" then parts[#parts + 1] = tostring(p) end end)
    return table.concat(parts, "|")
end

-- Takes the saved names into use. db.cache = { sig, zones, Npc, Quest, Item }.
function N.Load(db)
    local sig = N.Signature()
    if type(db.cache) ~= "table" or db.cache.sig ~= sig then db.cache = { sig = sig } end
    for _, kind in ipairs(N.KINDS) do
        N.maps[kind] = type(db.cache[kind]) == "table" and db.cache[kind] or {}
    end
    N.version = N.version + 1
    return db.cache
end

-- ── Collecting ────────────────────────────────────────────────────────────────────────────────

-- The parts of a saved copy's signature that decide what UALL answers: its rules, UADD's and
-- UALLF's versions, the game build and the routes switched off. A Questie copy is reused only when
-- all of them are the same as ours now (the rest of its signature is about Questie itself).
local function Basis(sig)
    local out = {}
    for part in tostring(sig):gmatch("[^|]+") do
        local key = part:match("^([%w_]+)=")
        if key == "rules" or key == "UADD" or key == "UALLF" or key == "off" or key == "ClassicUA" then
            out[#out + 1] = part
        elseif not key and part:find("^%d+%.[%d%.]+$") then
            out[#out + 1] = part                    -- the game build, "1.15.7.12345"
        end
    end
    return table.concat(out, "|")
end
N.Basis = Basis

local function QuestieCache()
    local m = type(UADD_DB) == "table" and type(UADD_DB.modules) == "table" and UADD_DB.modules.questie
    local c = type(m) == "table" and m.cache
    if type(c) ~= "table" or type(c.sig) ~= "string" or Basis(c.sig) ~= Basis(N.Signature()) then return {} end
    return c
end

-- The askers for each kind (N.ASK) and N.WingForm: Ask.lua, loaded next.

-- One kind's English names as a short mark: how many, and a hash of them all. A copy saved before a name
-- joined the sources holds no answer for it, and the signature cannot see that when no version changed (the
-- PvP pages' battlegrounds, 2026-11-28: the owner's game kept a copy saved by the build before them, so the
-- cards stayed English). A kind whose saved mark differs from the sources' now is collected again.
local function Mark(items)
    local h = 0
    for _, e in ipairs(items) do
        local s = tostring(e.id or "") .. "=" .. tostring(e.en) .. ";"
        for i = 1, #s do h = (h * 31 + s:byte(i)) % 4294967291 end
    end
    return #items .. ":" .. h
end
N.Mark = Mark

local function Task(kind, items, mark)
    local reuse = QuestieCache()[kind ~= "zones" and kind or "none"]
    reuse = type(reuse) == "table" and reuse or {}
    local task = { kind = kind, items = items, mark = mark }
    function task.lookup(e)
        local key = kind == "Quest" and e.id or e.en
        local had = e.id and reuse[e.id]
        if type(had) == "string" and had ~= "" then
            N.reused = (N.reused or 0) + 1
            return key, had
        end
        local uk, wait = C.Ask(N.ASK[kind], e)
        if uk == e.en then uk = nil end
        return key, uk, wait
    end
    return task
end

local function FinishTask(task, job)
    if task.partial then job.partial = true
    elseif not task.unsaved then
        job.cache[task.kind] = task.found
        if type(job.cache.marks) ~= "table" then job.cache.marks = {} end
        job.cache.marks[task.kind] = task.mark           -- the sources this copy answers (Mark)
    end
    N.maps[task.kind] = task.found
    N.version = N.version + 1
    if ns.OnNames then U.SafeCall(ns.OnNames) end
end

local function Finish(done)
    if done.onDone then U.SafeCall(done.onDone, done.partial and true or false) end
end

-- Starts collecting what the saved copy lacks (everything when `all`). Returns true, or false
-- and why: "busy", "no-uall", "done".
function N.Start(db, all, onDone)
    if runner.Busy() then return false, "busy" end
    if not C.IsAvailable() then return false, "no-uall" end
    local cache = N.Load(db)
    local sources, tasks = N.Sources(), {}
    local marks = type(cache.marks) == "table" and cache.marks or {}
    for _, kind in ipairs(N.KINDS) do
        local items = sources[kind] or {}
        local mark = Mark(items)
        -- No source names (the journal's data half built): nothing to ask, and the saved names and mark stay.
        if #items == 0 then mark = nil end
        if mark and (all or cache[kind] == nil or marks[kind] ~= mark) then tasks[#tasks + 1] = Task(kind, items, mark) end
    end
    if #tasks == 0 then return false, "done" end
    runner.Start({ tasks = tasks, cache = cache, onDone = onDone, finishTask = FinishTask, finish = Finish })
    return true
end

function N.Stop() runner.Stop() end
function N.Progress() return runner.Progress() end

-- How many names are Ukrainian now, by kind ("dungeons" counts whole journal entries).
function N.Counts()
    local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
    local dungeons, total = 0, 0
    for key in pairs(Data()) do
        total = total + 1
        if N.Dungeon(key) then dungeons = dungeons + 1 end
    end
    return { dungeons = dungeons, dungeonsTotal = total, Npc = Count(N.maps.Npc),
        Quest = Count(N.maps.Quest), Item = Count(N.maps.Item) }
end
