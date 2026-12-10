-- UADD's share of the game's addon CPU time, from the client's own addon profiler (C_AddOnProfiler, the retail-style
-- one WoW Forever has), and cheap call counts in the core's busy paths. Read by tools/perf.py and /uadd cpu.
--   * At PLAYER_LOGOUT (also on /reload) one session goes into UADD_DB.perf, the last KEEP kept, oldest first: its
--     date (d), length in seconds (s), UADD's version (v), all addons (all) and the game itself (app), the TOP addons by
--     session average (top) and every loaded folder whose name starts with "UADD" (uadd). A row is { n = folder,
--     a = session average, r = recent average, p = peak, e = encounter average }, in ms, 4 digits. A session under
--     SHORT seconds (a quick /reload) is not kept: it would push a real one out.
--   * U.PerfN: call counts (one n = n + 1 in Lines.lua, TipMissed.lua, Walk.lua, Widgets.lua, BoxGuard.lua; no string
--     built) and the slowest whole pass in ms (U.Timed, around a whole BoxGuard tick or Walk pass, never per call).
--     Saved with the session as cnt; per second = count / s.
--   * No profiler, or it is off: nothing is read and nothing is saved. Every call to it is guarded.
-- Loads right after Core.lua (TOC), so U.PerfN and U.Timed are there before any file that counts.

local U = UADD
local C = U.PerfN or {}
U.PerfN = C
local KEEP, TOP, SHOW, SHORT = 5, 30, 10, 60
local METRICS = { a = "SessionAverageTime", r = "RecentAverageTime", p = "PeakTime", e = "EncounterAverageTime" }

local function Now()
    local f = rawget(_G, "GetTime")
    local ok, t = pcall(f)
    return ok and type(t) == "number" and t or 0
end
local started = Now()

-- U.Timed(key, fn): fn() as before (an error goes on up); its time in ms kept in U.PerfN[key] when the slowest yet.
function U.Timed(key, fn)
    local clock = rawget(_G, "debugprofilestop")
    if type(clock) ~= "function" then return fn() end
    local t0 = clock()
    fn()
    local ms = clock() - t0
    if ms > (C[key] or 0) then C[key] = ms end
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

local function Session()
    local P, E = Profiler()
    if not P then return nil end
    local s = { s = math.floor(Now() - started), v = U.version, top = {}, uadd = {}, cnt = {} }
    local okD, d = pcall(rawget(_G, "date"), "%Y-%m-%d %H:%M")
    s.d = okD and type(d) == "string" and d or nil
    s.all, s.app = Row(E, P.GetOverallMetric), Row(E, P.GetApplicationMetric)
    if next(s.all) == nil then return nil end        -- the profiler gave no number: nothing to keep
    for i, r in ipairs(Rows(P, E, "a")) do
        if i <= TOP then s.top[#s.top + 1] = r end
        if Ours(r) then s.uadd[#s.uadd + 1] = r end
    end
    for k, v in pairs(C) do
        if type(k) == "string" and type(v) == "number" then s.cnt[k] = Num(v) end
    end
    return s
end

local function Save()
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

do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:SetScript("OnEvent", function() pcall(Save) end)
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
    local secs = Now() - started
    U.Print(("Виклики UADD за секунду: підказки %s, чат %s, тексти %s, нові рамки %s, нові написи %s"):format(
        Rate("tip", secs), Rate("chat", secs), Rate("set", secs), Rate("frame", secs), Rate("font", secs)))
end
