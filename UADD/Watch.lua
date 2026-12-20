-- UADD.Watch: the passive watch. While "/uadd missed on" is on, it looks at each text the name net reads (NameNet.lua's
-- 2-second pass over each module's windows, the popups and menus they opened, and the tooltip their rows own) and
-- notes what a player would see as broken. tools/health_watch.py prints the notes after logout (with «перевірив»).
--   * box: a Ukrainian text with a letter its font draws as a box (U.BoxChars, the one judge of boxes).
--   * english: a text with no Ukrainian that the module's own test (U.MissedModule's spec.test) translates now:
--     shown English though we have the words. Its keep texts are not noted.
--   * cut: a Ukrainian text the client draws cut ("..."), whose English on the same string is not cut: noted when
--     the original-text key is held (the English shown there, about half a second later). The English cut too is
--     the addon's own size, not ours: nothing noted.
--   * half: a Ukrainian text with a lower-case English word of 3 letters or more in it (colour codes and links out).
--     Report only (maybe = true): a name or a typed note may hold one.
-- A text is judged on its second look with the same text (one pass later), so a text the module translates a frame
-- after the addon set it is never judged in between; then once per FontString and text.
-- Saved: health.watch = { v, since, last, looks, n, more, list = { ["kind|mod|path"] = { kind, mod, path, font,
-- size, text, en, n, at (local time), l (UTC, lesson 107), maybe } }, halves }, at most MAX entries and HALF "half" ones besides (then `more` counts),
-- started again on a new UADD version, wiped by "/uadd missed clear".
-- Off it costs one boolean test (the net does not run either); any error in it counts, and ERRORS of them turn only
-- the watch off for the session. It only reads: no text or font is changed.

local U = UADD
local N = U.NameNet
if type(N) ~= "table" then return end
local W = {}
U.Watch = W

W.MAX = 60               -- entries kept in health.watch (box, english, cut)
W.HALF = 10              -- "half" entries kept, on their own (report only: they never take the others' room)
W.MEMO = 2000            -- English verdicts kept (key and text), wiped when full
W.CUTS = 20              -- cut texts waiting for the original-text key
W.CUT_WAIT = 0.5         -- seconds after the key is pressed before the English is read
W.TEXT = 80              -- bytes of a text kept in an entry
W.ERRORS = 5

local find, sub = string.find, string.sub
local seen = setmetatable({}, { __mode = "k" })     -- FontString -> the text judged on it
local pend = setmetatable({}, { __mode = "k" })     -- FontString -> the text seen once, judged on the next look
local cuts = setmetatable({}, { __mode = "k" })     -- FontString -> { key, text } drawn cut
local cutN, listening = 0, false
local verdict, verdictN = {}, 0                     -- key .. "\0" .. text -> true (english) / false
local errors, off = 0, false
W.stats = { looks = 0, judged = 0, notes = 0 }

local function Cyr(t) return find(t, "[\208\209][\128-\191]") ~= nil end
local function Short(t) return type(t) == "string" and sub(t, 1, W.TEXT) or nil end

local function Record()
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local w = db.health.watch
    if type(w) ~= "table" or w.v ~= U.version or type(w.list) ~= "table" then
        w = { v = U.version, since = date("%Y-%m-%d %H:%M"), looks = 0, n = 0, more = 0, list = {} }
        db.health.watch = w
    end
    return w
end

local function Note(kind, key, fs, t, en, maybe)
    local w = Record()
    local ok, path = pcall(N.Path, fs)
    path = ok and type(path) == "string" and path or "?"
    local id = kind .. "|" .. key .. "|" .. path
    local e = w.list[id]
    w.last = date("%Y-%m-%d %H:%M")
    local utc = date("!%Y-%m-%d %H:%M")
    if U.MissedLoad then U.MissedLoad() end         -- this session's load time, for tools/triage.py (lesson 107)
    if e then
        e.n, e.at, e.l, e.text, e.en = (tonumber(e.n) or 0) + 1, w.last, utc, Short(t), Short(en) or e.en
        return
    end
    local half, halves = kind == "half", tonumber(w.halves) or 0
    if (half and halves >= W.HALF) or (not half and (tonumber(w.n) or 0) - halves >= W.MAX) then
        w.more = (tonumber(w.more) or 0) + 1
        return
    end
    local okF, font, size = pcall(fs.GetFont, fs)
    w.list[id] = { kind = kind, mod = key, path = path, font = okF and type(font) == "string" and font or nil,
        size = okF and tonumber(size) or nil, text = Short(t), en = Short(en), n = 1, at = w.last, l = utc,
        maybe = maybe or nil }
    w.n = (tonumber(w.n) or 0) + 1
    if half then w.halves = halves + 1 end
    W.stats.notes = W.stats.notes + 1
end

-- English the module has words for: its spec's test says it translates the text now.
local function English(key, fs, t)
    local id = key .. "\0" .. t
    local v = verdict[id]
    if v == nil then
        local spec = U.MissedSpec and U.MissedSpec(key)
        v = false
        if type(spec) == "table" and type(spec.test) == "function" then
            local ok, yes = pcall(spec.test, t)
            v = ok and yes and true or false
            if v and type(spec.keep) == "function" then
                local okK, kept = pcall(spec.keep, t, t)
                if okK and kept then v = false end
            end
        end
        if verdictN >= W.MEMO then wipe(verdict) verdictN = 0 end
        verdict[id], verdictN = v, verdictN + 1
    end
    if v then Note("english", key, fs, t) end
end

-- The key is held: each cut Ukrainian text is read again; its English not cut: ours is too long.
local function CutsNow()
    if off or not U.originalShown or not (U.MissedOn and U.MissedOn()) then return end
    for fs, c in pairs(cuts) do
        cuts[fs] = nil
        local ok, en = pcall(fs.GetText, fs)
        en = ok and U.Plain(en)
        if en and en ~= "" and en ~= c.t and not Cyr(en) then
            local okT, cut = pcall(fs.IsTruncated, fs)
            if okT and cut == false then Note("cut", c.key, fs, c.t, en) end
        end
    end
    cutN = 0
end

local function OnKey(show)
    if off or not show or cutN == 0 then return end
    if C_Timer and C_Timer.After then C_Timer.After(W.CUT_WAIT, function() pcall(CutsNow) end) end
end

local function Cut(key, fs, t)
    if cuts[fs] or cutN >= W.CUTS then return end
    cuts[fs], cutN = { key = key, t = t }, cutN + 1
    if not listening and U.OnOriginal then listening = true U.OnOriginal(OnKey, "UADD Watch") end
end

local function Judge(key, fs, t)
    local w = Record()
    w.looks = (tonumber(w.looks) or 0) + 1
    W.stats.judged = W.stats.judged + 1
    if Cyr(t) then
        if U.BoxChars and U.BoxChars(fs, t, key) > 0 then Note("box", key, fs, t) end
        local ok, cut = pcall(fs.IsTruncated, fs)
        if ok and cut then Cut(key, fs, t) end
        local plain = N.Strip and N.Strip(t) or t
        if find(plain, "%f[%a][a-z][a-z][a-z]+%f[%A]") then Note("half", key, fs, t, nil, true) end
    elseif find(t, "%a%a") then
        English(key, fs, t)
    end
end

-- From N.Look (NameNetText.lua), for each text the net reads: `t` is the text, plain.
function N.Watch(key, fs, t)
    if off or not (U.MissedOn and U.MissedOn()) then return end
    if U.originalShown then return end                -- the key is held: English on purpose (CutsNow reads it)
    W.stats.looks = W.stats.looks + 1
    if seen[fs] == t then return end
    if pend[fs] ~= t then pend[fs] = t return end
    pend[fs], seen[fs] = nil, t
    local ok, err = pcall(Judge, key, fs, t)
    if ok then return end
    errors = errors + 1
    W.why = tostring(err)
    if errors >= W.ERRORS then
        off = true
        if U.ReportError then pcall(U.ReportError, "UADD Watch: " .. W.why) end
    end
end

-- "/uadd missed clear" and "on" (N.Reset): every text is judged again.
local reset = N.Reset
N.Reset = function(...)
    for fs in pairs(seen) do seen[fs] = nil end
    for fs in pairs(pend) do pend[fs] = nil end
    for fs in pairs(cuts) do cuts[fs] = nil end
    wipe(verdict) verdictN, cutN = 0, 0
    return reset(...)
end

-- "/uadd missed clear" (Missed.lua): the record wiped; "clear <module>": only that module's entries.
if U.OnMissedClear then
    U.OnMissedClear(function(which)
        local db = U.DB()
        local w = type(db.health) == "table" and db.health.watch
        if type(w) ~= "table" then return end
        if which == nil or which == "" then db.health.watch = nil return end
        if type(w.list) ~= "table" then return end
        local n, halves = 0, 0
        for id, e in pairs(w.list) do
            if type(e) == "table" and e.mod == which then w.list[id] = nil
            else
                n = n + 1
                if type(e) == "table" and e.kind == "half" then halves = halves + 1 end
            end
        end
        w.n, w.halves = n, halves
    end)
end

-- For the checks: turned off by errors, the last error.
function W.State() return off, W.why end
