-- UADD core: ClassicUA's public API (ClassicUA_API, version 1) as its first way to answer a game name.
--
-- ClassicUA sets the global ClassicUA_API at PLAYER_LOGIN, once its texts are ready. Every function of it is
-- read-only, never throws and gives nil for "no translation". We use:
--   zones              GetZoneName(english)
--   NPCs, items, spells by id: GetNpcName(id, nil, english), GetItemName(id, english), GetSpellName(id, english)
--   quest titles by id GetQuestTitle(id); a quest's goal GetQuestObjective, its objective lines GetQuestObjectiveLine
-- The English, when given, lets ClassicUA fill a name template ("(Rank 2)") or an item's suffix ("of the Bear");
-- an item word by id that would drop a suffix of the English is no word (Word).
-- A route asks by id only when its caller gives one: UADD.UALL.Item(english, itemId) and the like.
--
-- The order stays: ClassicUA, then UALL Forever (uall_cua.lua Pick). This file only says what ClassicUA's
-- word is (U.cua.api.Word). With no API, an old ClassicUA, a function missing, no id, an error, or no word
-- from the API, the probe in uall_cua.lua asks by English, as before: the API only adds words, never loses one.
-- ClassicUA loaded with no API yet before login: "not now".
-- Any odd answer (not a string, secret, empty, long, no Cyrillic, a template mark) is no answer. Five errors:
-- the API is not asked again this session. No events, no OnUpdate; nothing of ClassicUA is written.
-- See docs/LESSONS15.md lesson 103.

local A = UADD
local U = A.UALL
if type(U) ~= "table" or type(U.cua) ~= "table" then return end
local cua = U.cua

local NAME = "ClassicUA"
local VERSION = 1            -- the API version we were written for; a later one keeps these functions
local MAX_LEN = 200          -- longer answers are no single name
local MAX_ERRORS = 5
local FN = { zone = "GetZoneName", npc = "GetNpcName", item = "GetItemName", spell = "GetSpellName",
             quest = "GetQuestTitle" }
-- The player's ClassicUA option for each kind (zones: its API checks translate_zone itself, and so does the probe)
local OPT = { npc = "translate_npc", item = "translate_item", spell = "translate_spell", quest = "translate_quest" }

local errors, dead = 0, false
local calls = 0              -- words the API gave (for the harness and the self-test)
local loaded, final, inGame = false, false, false

local function LoggedIn()               -- once in the game, it stays so (no client call per name)
    if not inGame then inGame = IsLoggedIn ~= nil and A.Yes(IsLoggedIn()) end
    return inGame
end

-- A yes stays; a no after login is final too (ClassicUA is no load-on-demand addon): with no ClassicUA, each name
-- would ask the client again (load_bench_mods "loaded", the hold cost).
local function Loaded()
    if loaded or final then return loaded end
    loaded = cua.Loaded() == true
    if not loaded and LoggedIn() then final = true end
    return loaded
end

-- ClassicUA's own switch for all of its texts. Each API function checks its own kind's option itself.
local function OptionsOk()
    local o = _G.ClassicUA_Options
    return type(o) == "table" and not o.disable_all_translation
end

-- The API table, when it is one we can use; else nil.
local function Api()
    local t = _G.ClassicUA_API
    if type(t) ~= "table" then return nil end
    local v = t.version
    if A.Secret(v) or type(v) ~= "number" or v < VERSION then return nil end
    return t
end

local function On()                    -- the API first: with none (an old ClassicUA, or none) one lookup per name
    if dead then return nil end
    local t = Api()
    return t and Loaded() and OptionsOk() and t or nil
end

-- ClassicUA is there but its API is not set yet: before login it may still come.
local function Waiting()
    return not dead and not LoggedIn() and Loaded() and OptionsOk() and Api() == nil
end

local function Id(v)
    if v == nil or A.Secret(v) or type(v) ~= "number" then return nil end
    if v <= 0 or v % 1 ~= 0 or v > 2147483647 then return nil end
    return v
end

-- The English we pass along: a plain one-line name, else nothing.
local function English(en)
    en = A.Plain(en)
    if not en or #en == 0 or #en > MAX_LEN or en:find("[|%c]") then return nil end
    return en
end

local function Good(v)
    if v == nil or A.Secret(v) or type(v) ~= "string" then return nil end
    local n = #v
    if n == 0 or n > MAX_LEN or not v:find("[\208\209\210]") or v:find("[{#|%c]") then return nil end
    return v
end

local function Call(kind, f, en, id)
    if kind == "zone" then return f(en) end
    if kind == "npc" then return f(id, nil, en) end
    if kind == "quest" then return f(id) end
    return f(id, en)
end

-- used, ua, wait: used false = the API has no word for this one (the probe asks); true = ua is ClassicUA's
-- word; wait true = not now.
local function Word(kind, en, id)
    local fn = FN[kind]
    if dead or not fn then return false end
    if kind == "zone" then
        en = cua.Fit(en)
        if not en then return false end
    else
        id = Id(id)
        if not id then return false end
        en = English(en)
    end
    local t = On()
    if not t then
        if Waiting() then return true, nil, true end
        return false
    end
    local f = t[fn]
    if type(f) ~= "function" then return false end
    -- The player turned this kind off in ClassicUA: no word of its, and no probe by English either (the probe
    -- reads only the zone option): UALL Forever's word, or English.
    local o = _G.ClassicUA_Options
    if OPT[kind] and type(o) == "table" and not A.Yes(o[OPT[kind]]) then return true, nil end
    -- Not cached here: ClassicUA checks the player's options on each call (one switched off mid-session counts
    -- at once), and the routes' callers keep their own answers (U.TextMemo, the name caches).
    local ok, ua = pcall(Call, kind, f, en, id)
    if not ok then
        errors = errors + 1
        if errors >= MAX_ERRORS then dead = true end
        return false
    end
    ua = Good(ua)
    if not ua then return false end
    -- A word by id must cover the whole English: a rank ("(Rank 2)") or any number in it must be in the word too.
    if en then
        if en:find("(", 1, true) and not ua:find("(", 1, true) then return false end
        for d in en:gmatch("%d+") do
            if not ua:find(d, 1, true) then return false end
        end
    end
    -- An item's English with " of " may carry a random suffix ("of the Bear", "of the Channeler"). ClassicUA adds
    -- the suffix only when it knows it and the game has the item cached; else it gives the bare name, which drops
    -- the suffix (a different item). Its word counts then only when it used the English: it differs from the bare.
    if kind == "item" and en and en:find(" of ", 1, true) then
        local okB, bare = pcall(f, id)
        if not okB or Good(bare) == ua then return false end
    end
    calls = calls + 1
    if en then ua = cua.Cap(en, ua) end
    return true, ua
end

-- ── For uall_cua.lua: never raise ─────────────────────────────────────────────────────────────

local function Version()
    local ok, v = pcall(function() return A.Meta(NAME, "Version") end)
    return tostring(ok and v or nil)
end

-- Before login, the API this ClassicUA version had last time (UADD_DB.cuaApi) counts as on: ClassicUA answers
-- ("not now" until login) and the cache signature is the same before and after login, also when its zone option
-- turns the probe off.
local function Expected()
    if not Waiting() then return false end
    local db = A.DB and A.DB()
    return type(db) == "table" and db.cuaApi ~= nil and db.cuaApi == Version()
end

cua.api = {
    On = function()
        local ok, t = pcall(On)
        if ok and t ~= nil and t ~= false then return true end
        local okE, e = pcall(Expected)
        return okE and e == true
    end,
    Waiting = function() local ok, w = pcall(Waiting) return ok and w == true end,
    Word = function(kind, en, id)
        local ok, used, ua, wait = pcall(Word, kind, en, id)
        if ok and used == true then return true, ua, wait end
        return false
    end,
    State = function() return dead, errors, calls end,
}

-- ── One objective line of a quest ("0/4 <NPC> slain"), by the quest's id ──────────────────────
-- For U.Objective (uall_obj.lua): cua.QuestLine(questId, line) -> ClassicUA's Ukrainian or nil; second: true = not now.
-- GetQuestObjectiveLine takes any real quest id: it knows the quest's own tasks, then the name in the line by English.
-- Both numbers of the count must be in its answer. Not kept here: it checks the player's options on each call.
-- cua.QuestsOn(): ClassicUA is active and the player has its quest texts on.
function cua.QuestsOn()
    local ok, yes = pcall(function()
        local o = _G.ClassicUA_Options
        return cua.Active() and type(o) == "table" and A.Yes(o[OPT.quest])
    end)
    return ok and yes == true
end
function cua.QuestLine(questId, line)
    local ok, ua, wait = pcall(function()
        local id, en = Id(questId), English(line)
        if not id or not en or not cua.QuestsOn() then return nil end
        local t = On()
        if not t then return nil, Waiting() or nil end
        if type(t.GetQuestObjectiveLine) ~= "function" then return nil end
        local fine, text = pcall(t.GetQuestObjectiveLine, id, en)
        if not fine then
            errors = errors + 1
            if errors >= MAX_ERRORS then dead = true end
            return nil
        end
        text = Good(text)
        local count = en:match("^%d+/%d+") or en:match("%d+/%d+$")
        if not text or (count and not text:find(count, 1, true)) then return nil end
        calls = calls + 1
        return (text:gsub("^[\208-\210][\128-\191]", A.UpperUk))     -- its names start small: "кобольд-шкідник: 0/6 вбито"
    end)
    if ok then return ua, wait end
    return nil
end

-- ── A quest's goal text, by the quest's id ────────────────────────────────────────────────────
-- UADD.UALL.QuestGoal(questId, english): the whole text a quest tells its goal with ("X wants you to kill 8 Y."), in
-- ClassicUA's Ukrainian, or nil; second: true = not now. Only ClassicUA gives it by id (GetQuestObjective); UALL Forever
-- shows it in the game's own quest windows alone. Not a name: longer, and it may hold line breaks.
local MAX_GOAL = 2000
function U.QuestGoal(questId, english)
    local ok, ua, wait = pcall(function()
        local id, en = Id(questId), A.Plain(english)
        if not id or not en or en == "" then return nil end
        local t = On()
        if not t then return nil, Waiting() or nil end
        local o = _G.ClassicUA_Options
        if type(t.GetQuestObjective) ~= "function" or not A.Yes(o[OPT.quest]) then return nil end
        local fine, text = pcall(t.GetQuestObjective, id, en)
        if not fine then
            errors = errors + 1
            if errors >= MAX_ERRORS then dead = true end
            return nil
        end
        text = A.Plain(text)
        if not text or #text > MAX_GOAL or not text:find("[\208\209\210]") or text:find("[{#|]") then return nil end
        return (text:gsub("^%s+", ""):gsub("%s+$", ""))
    end)
    if ok then return ua, wait end
    return nil
end

-- ── Public ────────────────────────────────────────────────────────────────────────────────────

local function UallfOn() local ok, on = pcall(cua.UallfOn) return ok and on == true end
local function Active() local ok, on = pcall(cua.Active) return ok and on == true end

-- The name sources UADD asks, in ask order: { "ClassicUA", "UALLF" }, one of them, or {}.
function U.Providers()
    local out = {}
    if Active() then out[#out + 1] = NAME end
    if UallfOn() then out[#out + 1] = "UALLF" end
    return out
end

function U.HasProvider(name)
    for _, p in ipairs(U.Providers()) do if p == name then return true end end
    return false
end

function U.IsAvailable() return Active() or UallfOn() end

-- Whether ClassicUA's words come through its API: now when it is there; before login, as last time with this
-- ClassicUA version (UADD_DB.cuaApi), since modules check their saved caches at load, before the API is set.
local function ApiSig(version)
    local db = A.DB and A.DB()
    if type(db) ~= "table" then db = {} end
    if cua.api.On() then
        if db.cuaApi ~= version then db.cuaApi = version end
        return true
    end
    if not LoggedIn() then return db.cuaApi == version end
    if db.cuaApi ~= nil then db.cuaApi = nil end
    return false
end

-- Part of the saved-cache signatures: "" without ClassicUA, so caches saved before it stay valid; "+api1" when
-- ClassicUA answers through its API (its words by id can differ from the probe's by English).
function U.ProviderSig()
    if not Active() then return "" end
    local version = Version()
    local okA, api = pcall(ApiSig, version)
    return NAME .. "=" .. version .. ((okA and api) and "+api" .. VERSION or "")
end
