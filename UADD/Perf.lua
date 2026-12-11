-- UADD's share of the game's addon CPU time, from the client's own addon profiler (C_AddOnProfiler, the retail-style
-- one WoW Forever has), and cheap call counts in the core's busy paths. Read by tools/perf.py and /uadd cpu.
--   * Only for players who opted in (owner, 2026-12-10): the record runs with the missed recorder, the tester switch
--     "/uadd missed on" (Missed.lua, off by default, saved). Missed.lua tells us each change (U.PerfFollow), and the
--     saved switch is read at ADDON_LOADED, so the load is counted too. U.PerfN.on is the flag: while it is false the
--     counters and U.Timed do one table test and nothing else (no string, no clock). A session is saved only when the
--     recorder was on at some point in it; a player who never turns it on gets no `perf` key, and old records stay.
--   * /uadd cpu works on or off: the profiler's live numbers, read when asked.
--   * At PLAYER_LOGOUT (also on /reload) one session goes into UADD_DB.perf, the last KEEP kept, oldest first: its
--     date (d), length in seconds (s), UADD's version (v), all addons (all) and the game itself (app), the TOP addons by
--     session average (top) and every loaded folder whose name starts with "UADD" (uadd). A row is { n = folder,
--     a = session average, r = recent average, p = peak, e = encounter average }, in ms, 4 digits. A session under
--     SHORT seconds (a quick /reload) is not kept: it would push a real one out.
--   * U.PerfN: call counts (one n = n + 1 in Lines.lua, TipMissed.lua, Walk.lua, Widgets.lua, BoxGuard.lua; no string
--     built; each behind `if C.on`) and the slowest whole pass in ms (U.Timed, around a whole BoxGuard tick or Walk
--     pass, never per call). Saved with the session as cnt, and cs: the seconds the recorder was on (the counts'
--     time); per second = count / cs (old records: / s). The slowest pass's owner goes too (walkMsOf: a walker's
--     title, "(first 30 s)" at load), and the UADD folder's peak 30 s after login (peak30): equal to the session's
--     peak, that peak was load work.
--   * No profiler, or it is off: nothing is read and nothing is saved. Every call to it is guarded.
-- Loads right after Core.lua (TOC), so U.PerfN and U.Timed are there before any file that counts.

local U = UADD
local C = U.PerfN or {}
U.PerfN = C
local KEEP, TOP, SHOW, SHORT = 5, 30, 10, 60
local METRICS = { a = "SessionAverageTime", r = "RecentAverageTime", p = "PeakTime", e = "EncounterAverageTime",
                  h50 = "CountTimeOver50Ms", h100 = "CountTimeOver100Ms", h500 = "CountTimeOver500Ms" }  -- hitches;
-- a client without a hitch counter gives none (Row skips an id the client lacks)

local function Now()
    local f = rawget(_G, "GetTime")
    local ok, t = pcall(f)
    return ok and type(t) == "number" and t or 0
end
local started = Now()
C.on = false
local ever, onAt, onSecs = false, nil, 0          -- on at some point; since when; seconds on before that

-- The missed recorder is on (true) or off: Missed.lua calls this on each change, Perf.lua at ADDON_LOADED.
function U.PerfFollow(on)
    on = on == true
    if on == C.on then return end
    local t = Now()
    if on then ever, onAt = true, t else onSecs, onAt = onSecs + (t - (onAt or t)), nil end
    C.on = on
    if U.PerfMemory then U.PerfMemory(on) end       -- PerfPath.lua
end


-- U.PerfNote(key, ms, what): one timed call of a path family (key) while the recorder is on. Kept: the calls
-- (key.."N"), their ms in all (key.."T"), the slowest (key) and its `what` (key.."Of": whose call, a short string the
-- caller built once; "(first 30 s)" added while UADD loaded under 30 s ago), and the most ms one game frame spent on
-- that family (key.."F", its calls key.."Fn"): a burst of cheap calls (a window making 2000 frames) shows there, not
-- in the slowest call. Off: nothing. The profiler skips OnEnter/OnClick scripts and charges a hook on a game frame to
-- the frame's owner, so these timers are what names our own paths (docs/LESSONS12.md lesson 86).
local FK, fAt, fSum, fN = {}, {}, {}, {}
local function Clock()
    local f = rawget(_G, "debugprofilestop")
    return type(f) == "function" and f or nil
end
function U.PerfNote(key, ms, what)
    if not C.on or type(ms) ~= "number" then return end
    local k, t = FK[key], Now()
    if not k then k = { key .. "N", key .. "T", key .. "Of", key .. "F", key .. "Fn" } FK[key] = k end
    C[k[1]], C[k[2]] = (C[k[1]] or 0) + 1, (C[k[2]] or 0) + ms
    if ms > (C[key] or 0) then
        C[key] = ms
        if what then C[k[3]] = t - started < 30 and what .. " (first 30 s)" or what end
    end
    if fAt[key] == t then fSum[key], fN[key] = fSum[key] + ms, fN[key] + 1
    else fAt[key], fSum[key], fN[key] = t, ms, 1 end
    if fSum[key] > (C[k[4]] or 0) then C[k[4]], C[k[5]] = fSum[key], fN[key] end
end

-- t0 = U.PerfStart(): the clock while the recorder is on, else nil; U.PerfStop(key, t0, what) then notes it (nothing
-- for a nil t0). For coarse entry points only (a hook call, a key switch, a slash command), never per line.
function U.PerfStart()
    local clock = C.on and Clock()
    return clock and clock() or nil
end
function U.PerfStop(key, t0, what)
    local clock = t0 and C.on and Clock()
    if clock then U.PerfNote(key, clock() - t0, what) end
end

-- U.Timed(key, fn, what): fn() as before (an error goes on up). Recorder off: only that. On: U.PerfNote of its time.
function U.Timed(key, fn, what)
    local clock = C.on and Clock()
    if not clock then return fn() end
    local t0 = clock()
    fn()
    U.PerfNote(key, clock() - t0, what)
end

-- The profiler and its metric ids, or nil: missing, or switched off.
local function Profiler()
    local P = rawget(_G, "C_AddOnProfiler")
    if type(P) ~= "table" or type(P.GetAddOnMetric) ~= "function" then return nil end
    if type(P.IsEnabled) == "function" then
        local ok, on = pcall(P.IsEnabled)
        if not ok or not on then return nil end
    end
    local E = rawget(_G, "Enum")
    E = type(E) == "table" and E.AddOnProfilerMetric
    if type(E) ~= "table" then return nil end
    return P, E
end

local function Num(v)
    if type(v) ~= "number" or v ~= v or v < 0 or v > 1e9 then return nil end
    return tonumber(("%.4g"):format(v))
end

-- One row of metrics, read by `read` (with `name`: one addon's; without: the overall or application one).
local function Row(E, read, name)
    local row = {}
    if type(read) ~= "function" then return row end
    for k, metric in pairs(METRICS) do
        local id = E[metric]
        if id ~= nil then
            local ok, v
            if name then ok, v = pcall(read, name, id) else ok, v = pcall(read, id) end
            if ok then
                local okN, n = pcall(Num, v)
                row[k] = okN and n or nil
            end
        end
    end
    return row
end

-- Every loaded addon's folder name.
local function Loaded()
    local A, names = rawget(_G, "C_AddOns"), {}
    if type(A) ~= "table" or type(A.GetNumAddOns) ~= "function" or type(A.GetAddOnInfo) ~= "function" then
        return names
    end
    local ok, count = pcall(A.GetNumAddOns)
    if not ok or type(count) ~= "number" then return names end
    for i = 1, math.min(count, 2000) do
        local okI, name = pcall(A.GetAddOnInfo, i)
        name = okI and U.Plain(name) or nil
        if name and type(A.IsAddOnLoaded) == "function" then
            local okL, on = pcall(A.IsAddOnLoaded, name)
            if okL and on then names[#names + 1] = name end
        end
    end
    return names
end

-- All loaded addons' rows, sorted by `key` (largest first; ties by name).
local function Rows(P, E, key)
    local rows = {}
    for _, name in ipairs(Loaded()) do
        local r = Row(E, P.GetAddOnMetric, name)
        r.n = name
        rows[#rows + 1] = r
    end
    table.sort(rows, function(x, y)
        local a, b = x[key] or 0, y[key] or 0
        if a ~= b then return a > b end
        return x.n < y.n
    end)
    return rows
end

local function Ours(r) return r.n:sub(1, 4) == "UADD" end

-- The profiler as UADD begins to load (this file runs right after Core.lua): the overall and UADD folder rows. WoW
-- Forever's profiler is not reset by a /reload (2026-12-10: sessions 4 and 5, one /reload apart, had one all-addon
-- peak, 3779, and one UADD peak, 580.8), so a peak or hitch count equal to this is an earlier session's. A few C calls
-- for everyone, nothing kept: it goes out only inside a session, and one is saved only with the recorder on.
local base = {}
pcall(function()
    local P, E = Profiler()
    if P then base.all, base.uadd = Row(E, P.GetOverallMetric), Row(E, P.GetAddOnMetric, "UADD") end
end)

local function Session()
    local P, E = Profiler()
    if not P then return nil end
    local now = Now()
    local s = { s = math.floor(now - started), v = U.version, top = {}, uadd = {}, cnt = {},
                cs = math.floor(onSecs + (onAt and now - onAt or 0)) }
    local okD, d = pcall(rawget(_G, "date"), "%Y-%m-%d %H:%M")
    s.d = okD and type(d) == "string" and d or nil
    s.all, s.app = Row(E, P.GetOverallMetric), Row(E, P.GetApplicationMetric)
    if next(s.all) == nil then return nil end        -- the profiler gave no number: nothing to keep
    s.all0, s.uadd0 = base.all, base.uadd            -- as at UADD's load: a peak equal to it came before this session
    for i, r in ipairs(Rows(P, E, "a")) do
        if i <= TOP then s.top[#s.top + 1] = r end
        if Ours(r) then s.uadd[#s.uadd + 1] = r end
    end
    for k, v in pairs(C) do
        if type(k) == "string" and type(v) == "number" then s.cnt[k] = Num(v) end
        if type(k) == "string" and type(v) == "string" and k:sub(-2) == "Of" then s.cnt[k] = v:sub(1, 80) end
    end
    return s
end

local function Save()
    if not ever then return end                      -- the recorder was never on: no record, no profiler read
    local s = Session()
    if not s or s.s < SHORT then return end
    local db, list, n = U.DB(), {}, 0
    local old = type(db.perf) == "table" and db.perf or {}
    for i = 1, KEEP do                               -- the older ones, at most KEEP - 1, in order (no # on saved data)
        if type(old[i]) == "table" then n = n + 1 list[n] = old[i] end
    end
    n = n + 1
    list[n] = s
    while n > KEEP do table.remove(list, 1) n = n - 1 end
    db.perf = list
end

-- UADD's own folder's peak as it stood 30 s after login (cnt.peak30): the same as the session's peak, the peak was
-- load or login work (the profiler's peak has no time of its own).
local function Peak30()
    if not C.on then return end
    local P, E = Profiler()
    if P and E.PeakTime ~= nil then C.peak30 = Num(P.GetAddOnMetric("UADD", E.PeakTime)) end
end

do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:RegisterEvent("PLAYER_LOGIN")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(_, event, name)
        if event == "PLAYER_LOGIN" then
            if C_Timer and C_Timer.After then C_Timer.After(30, function() pcall(Peak30) end) end
            return
        elseif event == "ADDON_LOADED" then         -- the saved switch (Missed.lua's UADD_DB.missed.on), at load
            if name == "UADD" then
                local db = rawget(_G, "UADD_DB")
                local m = type(db) == "table" and db.missed
                U.PerfFollow(type(m) == "table" and m.on == true)
            end
            return
        end
        pcall(Save)
    end)
end

-- ── /uadd cpu: now, in chat ────────────────────────────────────────────────────────────────────

local function Ms(v) return v and ("%.3f"):format(v) or "—" end
local function Pct(a, b) return (a and b and b > 0) and ("%.1f%%"):format(100 * a / b) or "—" end
local function Rate(k, secs) return ("%.1f"):format((C[k] or 0) / math.max(secs, 1)) end

function U.CpuCommand()
    local P, E = Profiler()
    if not P then
        U.Print("Профайлер аддонів недоступний або вимкнений у цьому клієнті: нічого виміряти.")
        return
    end
    local all, rows = Row(E, P.GetOverallMetric), Rows(P, E, "r")
    local r, p, n = 0, 0, 0
    for _, x in ipairs(rows) do
        if Ours(x) then r, p, n = r + (x.r or 0), p + (x.p or 0), n + 1 end
    end
    U.Print("Процесор, мс на кадр (останні секунди / пік):")
    U.Print(("  усі аддони: %s / %s"):format(Ms(all.r), Ms(all.p)))
    U.Print(("  UADD (%d папок): %s / %s — %s від усіх аддонів"):format(n, Ms(r), Ms(p), Pct(r, all.r)))
    U.Print(("Найбільші %d:"):format(SHOW))
    for i = 1, math.min(SHOW, #rows) do
        local x = rows[i]
        local name = Ours(x) and ("|cff4fc3f7%s|r"):format(x.n) or x.n
        U.Print(("  %d. %s: %s / %s"):format(i, name, Ms(x.r), Ms(x.p)))
    end
    if not C.on then
        U.Print("Запис сесії для tools/perf.py ведеться лише з /uadd missed on")
        return
    end
    local secs = onSecs + Now() - (onAt or Now())     -- the counts' time: while the recorder was on
    U.Print(("Виклики UADD за секунду: підказки %s, чат %s, тексти %s, нові рамки %s, нові написи %s"):format(
        Rate("tip", secs), Rate("chat", secs), Rate("set", secs), Rate("frame", secs), Rate("font", secs)))
end
