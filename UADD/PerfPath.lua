-- UADD core: path timers that need the rest of the core (Perf.lua keeps the record). Opt-in only, as Perf.lua:
-- nothing runs or is kept unless /uadd missed on (U.PerfN.on).

local U = UADD
local C = U.PerfN or {}

-- The Lua memory's growth while the recorder is on (all addons: collectgarbage counts the whole Lua state): a look
-- every MEM s, the KB it grew since the last look summed (memUp) over its seconds (memS). Garbage made is CPU too.
local MEM, memTicker, memLast = 10, nil, nil
function U.PerfMemory(on)
    if memTicker then pcall(memTicker.Cancel, memTicker) memTicker, memLast = nil, nil end
    local T, gc = rawget(_G, "C_Timer"), rawget(_G, "collectgarbage")
    if not on or type(T) ~= "table" or type(T.NewTicker) ~= "function" or type(gc) ~= "function" then return end
    local ok, t = pcall(T.NewTicker, MEM, function()
        local okC, kb = pcall(gc, "count")
        if not okC or type(kb) ~= "number" or not C.on then return end
        if memLast then
            if kb > memLast then C.memUp = (C.memUp or 0) + (kb - memLast) end
            C.memS = (C.memS or 0) + MEM
        end
        memLast = kb
    end)
    memTicker = ok and t or nil
end

-- U.PerfFan(key, list, what, Throw, ...): Widgets.lua's fan-out while the recorder is on: each fn of list under a
-- plain pcall as there (an error to Throw under U.SafeCall), the whole fan timed once (key, labelled `what`, a
-- string Widgets.lua built once). One clock read per handler cost more than a cheap handler itself (about 20 us
-- noted for 1.9 us of work, 2026-12-13), so the record showed mostly its own clock: no per-handler times.
-- Recorder off, Widgets.lua runs its own lean loop and never comes here.
function U.PerfFan(key, list, what, Throw, ...)
    local t0 = U.PerfStart()
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then U.SafeCall(Throw, err) end
    end
    if t0 then U.PerfStop(key, t0, what) end
end

-- U.PerfHold(t0, show, why): Original.lua's key switch noted (holdMs), labelled with its slowest listener of this
-- switch (U.originalPerf, timed by Run itself). Only with a t0 from U.PerfStart (the recorder on).
function U.PerfHold(t0, show, why)
    local side, worst, who = show and "down" or "up", -1, nil
    for _, perf in ipairs(U.originalPerf or {}) do
        local ms = type(perf) == "table" and perf[side]
        if type(ms) == "number" and ms > worst then worst, who = ms, perf.name end
    end
    U.PerfStop("holdMs", t0, (why or side) .. ", slowest " .. tostring(who))
end

-- The name net (NameNet.lua) started in UADD's own name. The game bills a C_Timer chain to the addon whose code made
-- its first timer, and the first N.Sync comes from a module's ADDON_LOADED (U.MissedModule): the whole net showed in
-- that module's row (UADD_Auctionator 0.5% in the owner's CPU list, 2026-12-11; lesson 86). So while the addons
-- load (from UADD's ADDON_LOADED to the first frame drawn) N.Sync only notes the call; this UADD frame's first OnUpdate
-- puts the real N.Sync back and runs it once if it was asked. Any later call (/uadd missed on) runs at once, as before.
-- The net runs only with the recorder on, as before.
do
    local starter = CreateFrame("Frame")
    local asked = false
    starter:Hide()
    starter:SetScript("OnUpdate", function(self)
        self:Hide()
        local N = U.NameNet
        if type(N) ~= "table" or not N.SyncNow then return end
        N.Sync, N.SyncNow = N.SyncNow, nil
        if asked then U.SafeCall(N.Sync) end
    end)
    starter:RegisterEvent("ADDON_LOADED")
    starter:SetScript("OnEvent", function(self, _, name)
        if name ~= "UADD" then return end
        self:UnregisterEvent("ADDON_LOADED")
        local N = U.NameNet
        if type(N) ~= "table" or type(N.Sync) ~= "function" or N.SyncNow then return end
        N.SyncNow = N.Sync
        N.Sync = function() asked = true end
        self:Show()
    end)
end

-- Each /uadd command timed (cmdMs, its first 30 bytes): a module off and on, all off, selftest's start, missed on.
do
    local S = rawget(_G, "SlashCmdList")
    local run = type(S) == "table" and S.UADD
    if type(run) == "function" then
        S.UADD = function(msg)
            local t0 = U.PerfStart()
            run(msg)
            if t0 then U.PerfStop("cmdMs", t0, "/uadd " .. (type(msg) == "string" and msg:sub(1, 30) or "")) end
        end
    end
end
