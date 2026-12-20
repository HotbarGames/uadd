-- Missed texts: a text a module showed in English because it has no Ukrainian for it yet.
-- A tool for the owner and testers, OFF by default: "/uadd missed on" starts it. While on, each such
-- text is noted once in UADD_DB.missed (your own SavedVariables, never sent anywhere). After logout,
-- tools/missed.py lists them, so a test run shows what still needs words.
--   * Off: U.Missed returns at its first line (one boolean), and module start reads nothing. Turning it
--     off keeps what was noted; "/uadd missed clear" wipes it.
--   * A module calls U.Missed(key, text, fs) only where its lookup found nothing (its miss path), never in
--     combat. A text we translate costs nothing here.
--   * Quiet on purpose: values ("1,234", "12.3k", "4h 03m"), texts with no Latin word, texts with Ukrainian
--     letters, very long texts (prose), the target addon's own name, and what the module's `keep` says.
--     A module's STAY list (English on purpose) lives in tools/, so tools/missed.py drops those.
--   * Names are never noted inside a text: an item or player link becomes <link>, quoted text (a name
--     the player typed) becomes "<name>", and where the module has a template index (spec.index), a slot
--     that holds a name or a value becomes %s, so only the addon's own words around it are kept.
--   * A whole text that looks like a name (1 to 5 capitalised words) that a name route knows (a zone, an NPC,
--     an item, a spell, a quest) is a game name shown in English: it goes to the game bucket (U.MissedName,
--     with its kind and frame path; the name net, NameNet.lua, fills it too). It used to be dropped as "UALL
--     Forever's job", so names on a module's own frames reached the owner's check unseen. Other name-like
--     texts go to the names bucket (maybe names). Each bucket has its own cap, so names never push real
--     misses out. Old builds read only texts and names: the game bucket is one more field they leave alone.
--   * Numbers do not make new entries: "Level 5" and "Level 6" are one entry (digits count as one).
--   * At most MAX_MOD texts per module and MAX_ALL in all, MAX_NAMES names per module; past that only a
--     count of dropped ones. Bounded: under 1.5 MB of SavedVariables at the very most.
--   * An addon update does not clear a module's entries: each keeps the addon version it was seen with,
--     and an entry the module translates now is removed when the module starts (U.MissedModule).
--   * "/uadd missed": counts per module; "/uadd missed on|off|clear [module]".
--   * UADD's CPU record (Perf.lua) runs only while this is on: each change goes to U.PerfFollow.
--   * Last seen (lesson 107, tools/triage.py): l and lv set at a text's first note in a session (never on memo hits);
--     missed.loads: each session's load time, so a row is judged against the fix the player had loaded.

local U = UADD
local T = {}                     -- reading one text (Strip, Mask, NameLike, UallKind, Short, Shape, Worth):
U.MissedText = T                 -- MissedText.lua, loaded right after this file

local MAX_MOD, MAX_ALL, MAX_NAMES, MAX_LEN, SESS_MAX = 1000, 3000, 500, 300, 4000
local MAX_GAME, MAX_GAME_ALL, LOADS = 300, 1500, 60   -- LOADS: session load times kept

local function Utc() return type(date) == "function" and date("!%Y-%m-%d %H:%M") or "?" end
local loadAt, loadNoted = Utc(), false   -- when this session read UADD's files; is it in missed.loads
local on = false                 -- the one check on the miss path
local mods = {}                  -- key -> { addon = "Folder", version = "1.2", keep = fn, test = fn, index = fn }
local sess, sessSize = {}, 0     -- key -> { [text] = entry or false }: looked at this session
local last = setmetatable({}, { __mode = "k" })   -- FontString -> the last text noted for it
local total, gameTotal           -- texts / game names in all modules (counted once, then kept up to date)
local gameSeen, gameN = {}, 0    -- key .. "\1" .. name -> entry or false: game names looked at this session

-- UADD_DB.missed = { on = true|nil, mods = { [key] = { v = version, dropped = n, namesDropped = n,
--   texts = { ["len:hash"] = { t = text, n = times, d = "YYYY-MM-DD", v = version } }, names = { same },
--   gameDropped = n, game = { ["len:hash"] = { same, k = kind, w = whole line, p = frame path } } } },
--   loads = { UTC times } }; every entry also l = last seen (UTC), lv = UADD version then; texts also p.
local function Saved()
    local db = rawget(_G, "UADD_DB")
    local m = type(db) == "table" and db.missed
    return type(m) == "table" and m or nil
end

local function Store()
    local db = U.DB()
    local m = db.missed
    if type(m) ~= "table" then m = {} db.missed = m end
    if type(m.mods) ~= "table" then m.mods = {} end
    return m
end

local function Mod(m, key)
    local e = m.mods[key]
    if type(e) ~= "table" then e = {} m.mods[key] = e end
    if type(e.texts) ~= "table" then e.texts = {} end
    if type(e.names) ~= "table" then e.names = {} end
    if type(e.game) ~= "table" then e.game = {} end
    return e
end

local function Count(t) local n = 0 for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end return n end
local sizes = setmetatable({}, { __mode = "k" })   -- list -> its entries (counted once, then kept)
local function Size(list) local n = sizes[list] or Count(list) sizes[list] = n return n end

local function Total(m)
    if not total then
        total = 0
        for _, e in pairs(m.mods) do if type(e) == "table" then total = total + Count(e.texts) end end
    end
    return total
end

local function GameTotal(m)
    if not gameTotal then
        gameTotal = 0
        for _, e in pairs(m.mods) do if type(e) == "table" then gameTotal = gameTotal + Count(e.game) end end
    end
    return gameTotal
end

local function Key(t)
    local s = t:gsub("%d+", "#")
    return #s .. ":" .. (U.Hash(s) or "?")
end

local function Today() return type(date) == "function" and date("%Y-%m-%d") or "?" end

-- The game-bucket entry for name `name` in module `key` (made when there is room), or false.
local function GameEntry(key, spec, name, info)
    local m = Store()
    local mod = Mod(m, key)
    if spec then mod.v = spec.version end
    local list, hk = mod.game, Key(name)
    local e = list[hk]
    if e then return e end
    local size = Size(list)
    if size >= MAX_GAME or GameTotal(m) >= MAX_GAME_ALL then
        mod.gameDropped = (tonumber(mod.gameDropped) or 0) + 1
        return false
    end
    info = type(info) == "table" and info or {}
    e = { t = name, n = 0, d = Today(), v = spec and spec.version or nil, k = T.Short(info.k), w = T.Short(info.w),
          p = T.Short(info.p) }
    list[hk], sizes[list] = e, size + 1
    gameTotal = gameTotal + 1     -- counted by GameTotal() just above
    return e
end

local function PathOf(fs)
    local net = U.NameNet
    if not fs or type(net) ~= "table" or type(net.Path) ~= "function" then return nil end
    local ok, p = pcall(net.Path, fs)
    return ok and p or nil
end

-- The entry for `t` in module `key` (made when there is room), or false.
local function Entry(key, spec, t, fs)
    local m = Store()
    local mod = Mod(m, key)
    if spec then mod.v = spec.version end
    local plain = T.Strip(t):match("^%s*(.-)%s*$")
    local name = T.NameLike(plain)
    local kind = name and T.UallKind(plain)
    if kind then return GameEntry(key, spec, plain, { k = kind, p = PathOf(fs) }) end
    local list, hk = name and mod.names or mod.texts, Key(t)
    local e = list[hk]
    if e then return e end
    local size = Size(list)
    if name and size >= MAX_NAMES then
        mod.namesDropped = (mod.namesDropped or 0) + 1
        return false
    elseif not name and (size >= MAX_MOD or Total(m) >= MAX_ALL) then
        mod.dropped = (mod.dropped or 0) + 1
        return false
    end
    e = { t = t, n = 0, d = Today(), v = spec and spec.version or nil, p = T.Short(PathOf(fs)) }
    list[hk], sizes[list] = e, size + 1
    if not name then total = total + 1 end    -- counted by Total() just above
    return e
end

-- This session's load time goes into missed.loads (once a session, on its first note; the last LOADS kept).
function U.MissedLoad()
    if loadNoted or not on then return end
    loadNoted = true
    local m = Store()
    local l = m.loads
    if type(l) ~= "table" then l = {} m.loads = l end
    if l[#l] ~= loadAt then l[#l + 1] = loadAt end
    while #l > LOADS do table.remove(l, 1) end
end

-- Notes `text` for module `key` (fs: the FontString it showed on, so a text set again each tick counts once).
function U.Missed(key, text, fs)
    if not on then return end
    text = U.Plain(text)
    if not text or text == "" then return end
    if fs and last[fs] == text then return end
    local seen = sess[key]
    if not seen then seen = {} sess[key] = seen end
    local e = seen[text]
    if e == nil then
        local spec = mods[key]
        local t = text
        if spec and spec.index then
            local a, b = spec.index()
            t = T.Shape(a, text) or T.Shape(b, text) or text
        end
        t = T.Mask(t)
        e = T.Worth(spec, t) and Entry(key, spec, t, fs) or false
        if e then e.l, e.lv = Utc(), U.version U.MissedLoad() end   -- last seen: this session's first note
        if sessSize >= SESS_MAX then wipe(sess) sessSize = 0 seen = {} sess[key] = seen end
        seen[text], sessSize = e, sessSize + 1
    end
    if fs then last[fs] = text end
    if e then e.n = e.n + 1 end
end

-- Notes game name `name` (an item, an NPC, a zone, a spell, a quest a route knows) shown in English on module
-- `key`'s frames; the name net (NameNet.lua) calls it. info: { k = kind, w = the whole line it was part of,
-- p = a short frame path }. Each name once a session counts; true when it is (or was already) kept.
function U.MissedName(key, name, info)
    if not on then return false end
    name = U.Plain(name)
    if type(key) ~= "string" or not name or name == "" or #name > MAX_LEN then return false end
    local sk = key .. "\1" .. name
    local e = gameSeen[sk]
    if e == nil then
        e = GameEntry(key, mods[key], name, info) or false
        if e then e.l, e.lv = Utc(), U.version U.MissedLoad() end
        if gameN >= SESS_MAX then wipe(gameSeen) gameN = 0 end
        gameSeen[sk], gameN = e, gameN + 1
    end
    if e then e.n = e.n + 1 end
    return e and true or false
end

-- Drops the entries a started module translates now (only while on).
local function Prune(key, spec)
    local m = Saved()
    local mod = m and type(m.mods) == "table" and m.mods[key]
    if type(mod) ~= "table" then return end
    mod.v = spec.version
    if type(spec.test) ~= "function" then return end
    for _, list in ipairs({ mod.texts, mod.names, mod.game }) do
        for hk, e in pairs(type(list) == "table" and list or {}) do
            local ok, uk = pcall(spec.test, type(e) == "table" and e.t or "")
            if type(e) ~= "table" or (ok and uk) then list[hk], total, gameTotal = nil, nil, nil wipe(sizes) end
        end
    end
end

-- The name net (NameNet.lua, loaded after this file) runs only while the recorder is on.
local function Net(reset)
    local net = U.NameNet
    if type(net) ~= "table" then return end
    if reset and net.Reset then pcall(net.Reset) end
    if net.Sync then pcall(net.Sync) end
end

-- A module that notes its misses. spec: addon (its target addon's folder), keep(text, plain) -> true for
-- a text it keeps English on purpose, test(text) -> true when it translates the text now, index() -> its
-- UADD.TextIndex objects (one or two; to put %s for the names in a slot), roots (optional: a list of global
-- frame names or frames, or a function giving frames; the windows the name net reads; without it the net
-- takes the roots the module gave U.Walk, else the target addon's top frames by name). Off: only kept for
-- later, nothing read.
function U.MissedModule(key, spec)
    if type(key) ~= "string" or type(spec) ~= "table" then return end
    spec.version = spec.addon and U.Meta(spec.addon, "Version") or nil
    spec.title = spec.addon and U.Meta(spec.addon, "Title") or spec.addon
    if type(spec.title) == "string" then spec.title = T.Strip(spec.title):match("^%s*(.-)%s*$") end
    mods[key] = spec
    sess[key] = nil
    local m = Saved()
    on = m ~= nil and m.on == true
    if U.PerfFollow then U.PerfFollow(on) end     -- the CPU record runs only with this recorder (Perf.lua)
    if on then Prune(key, spec) Net() end
end

-- /uadd selftest (SelfTest.lua): the module's spec above (its test and keep), or nil. Read only.
function U.MissedSpec(key) return mods[key] end
-- The name net: every module's spec by key. Read only.
function U.MissedSpecs() return mods end

-- Records of play kept beside the missed texts (KeyJudge.lua, Watch.lua) wiped with them: fn(module key or "").
local clearers = {}
function U.OnMissedClear(fn) if type(fn) == "function" then clearers[#clearers + 1] = fn end end

-- /uadd missed [on|off|clear [module]]
function U.MissedCommand(arg)
    local word, which = (arg or ""):lower():match("^(%S*)%s*(%S*)")
    local m = Saved()
    if word == "off" and m then m.on = nil
    elseif word == "on" then
        m = Store()
        m.on = true
        for key, spec in pairs(mods) do Prune(key, spec) end
    elseif word == "clear" and m and type(m.mods) == "table" then
        if which ~= "" then m.mods[which] = nil else wipe(m.mods) end
    end
    if word == "clear" then for _, fn in ipairs(clearers) do pcall(fn, which) end end
    on = m ~= nil and m.on == true
    if U.PerfFollow then U.PerfFollow(on) end
    wipe(sess) sessSize, total, gameTotal = 0, nil, nil
    wipe(gameSeen) gameN = 0
    wipe(sizes)
    wipe(last)
    Net(word == "on" or word == "clear")
    local names, all = {}, 0
    for key, e in pairs(m and type(m.mods) == "table" and m.mods or {}) do
        local n = type(e) == "table" and Count(e.texts) + Count(e.names) + Count(e.game) or 0
        if n > 0 then
            local over = (tonumber(e.dropped) or 0) + (tonumber(e.namesDropped) or 0) + (tonumber(e.gameDropped) or 0)
            names[#names + 1] = ("%s %d"):format(key, n) .. (over > 0 and (" (+%d понад ліміт)"):format(over) or "")
            all = all + n
        end
    end
    table.sort(names)
    U.Print(("Пропущені написи (англійською, бо ще без перекладу): %s."):format(all > 0 and table.concat(names, ", ") or "жодного"))
    U.Print(on and "Запис увімкнено. Вимкнути: /uadd missed off; стерти: /uadd missed clear [модуль]"
        or "Запис вимкнено (так типово; записане лишається). Увімкнути: /uadd missed on")
    U.Print("  Список: після виходу з гри запустіть tools/missed.py")
end

-- For the checks.
function U.MissedSessionSize() return sessSize end
function U.MissedOn() return on end
