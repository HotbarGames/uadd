-- Lua step 13 for flow_selftest.py, after flow_selftest.lua and flow_selftest6.lua: /uadd audit's own hold of the key
-- (UADD/SelfTestAudit.lua T.AuditEnglish), the moment it holds the key in code to read a cut label's English
-- (lessons 23, 67, 71, 85, 88). Labels of the test's own under the map pin prefix (the module leaves them alone).
--   a  every text of the page exactly as before (text and font, the same string) right after each hold; none listed
--   b  a text the release does not put back is listed in m.back (a hold fault)
--   c  an error mid-hold: the run lets the key go at once (st.held), before its end; the error kept in the report
--   d  a fight mid-hold: the key never held again in it, all back after it, the report says "combat"
--   e  called in a fight: no hold at all, the cut label left open (counted)
--   f  a wrap alone starts no hold; holds are capped per module
-- A counter whose Ukrainian changes during the hold is no fault (a) .
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD
local T = U.SelfTestKit

local function Drawn(parent, uk, en, trunc, w, box)
    local fs = M.Driven(parent, uk, en, "both")
    fs:SetWidth(box)
    fs:SetWordWrap(true)
    fs.IsTruncated = function() return trunc end
    local real = fs.GetUnboundedStringWidth
    fs.GetUnboundedStringWidth = function(self)
        local t = self:GetText() or ""
        if t:find("[\208\209]") then return w end
        return real(self)
    end
    fs.GetNumLines = function() return 1 end
    return fs
end

local function Face(fs)
    local p, s, f = fs:GetFont()
    return tostring(fs:GetText()) .. "|" .. tostring(p) .. "|" .. tostring(s) .. "|" .. tostring(f)
end

local function Find(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        if type(e) == "table" and type(e.t) == "string" and e.t:find(s, 1, true) then return e end
    end
end

-- U.OriginalSet logged: { show, in combat } per call; the real one still runs.
local function LogSet()
    local real, log = U.OriginalSet, {}
    U.OriginalSet = function(show)
        log[#log + 1] = { show = show, fight = H.combat and true or false }
        return real(show)
    end
    return log, function() U.OriginalSet = real end
end

local function Shows(log)
    local out = {}
    for _, e in ipairs(log) do out[#out + 1] = tostring(e.show) .. (e.fight and "!" or "") end
    return table.concat(out, ",")
end

local function Audit(arg)
    SlashCmdList.UADD("audit " .. arg)
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    return U.SelfTestLast()
end

R[13] = function()
    local out = {}
    local p = CreateFrame("Frame", "OneForAllMapPinhold", OneForAllFrame)
    p:SetSize(300, 200)
    local cut = Drawn(p, "Кнопочка", "Go", true, 120, 100)
    local plain = M.Driven(p, "Звичайний напис", "Plain words", "both")
    local labels = { cut, plain }
    -- a counter: its Ukrainian changes while held and stays changed (not a hold fault: still Ukrainian, same font)
    local counter = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    counter:SetFont(U.CyrFontPath(), 12, "")
    counter:SetText("Лічильник 1")
    local ticking, n = true, 1
    local function Tick()
        if not ticking then return end
        if U.originalShown then n = n + 1 counter:SetText("Лічильник " .. n) end
        C_Timer.After(0.05, Tick)
    end
    Tick()
    local function Snap()
        local s = {}
        for i, fs in ipairs(labels) do s[i] = Face(fs) end
        return s
    end

    -- a: right after each hold, every label exactly as before
    local realAE, holds, wrong = T.AuditEnglish, 0, {}
    T.AuditEnglish = function(st, recipe, roots)
        local b = (cut:IsVisible() and T.clips[cut]) and Snap() or nil
        realAE(st, recipe, roots)
        if b then
            holds = holds + 1
            local a = Snap()
            for i = 1, #b do if a[i] ~= b[i] then wrong[#wrong + 1] = b[i] .. " -> " .. a[i] end end
        end
    end
    local log, unlog = LogSet()
    local rec = Audit("oneforall")
    unlog()
    T.AuditEnglish = realAE
    local m = rec.modules.oneforall or {}
    Res(out, "st 13 the audit held the key for its cut label", holds >= 1 and Find(m.clip, "Кнопочка") ~= nil
        and Shows(log):find("true", 1, true) ~= nil, holds .. " " .. Shows(log))
    Res(out, "st 13 every text exactly back right after each hold", holds >= 1 and #wrong == 0,
        table.concat(wrong, " / "))
    Res(out, "st 13 nothing listed as not back", (m.counts and m.counts.back or 0) == 0 and m.back == nil, "")

    -- b: a label the release leaves English is listed
    local sticky = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    sticky:SetFont(U.CyrFontPath(), 12, "")
    sticky:SetText("Липкий напис")
    local live = true
    local function Poll()
        if not live then return end
        if U.originalShown then sticky:SetText("Sticky words") end
        C_Timer.After(0.05, Poll)
    end
    Poll()
    local rb = Audit("oneforall")
    live = false
    sticky:Hide()
    local mb = rb.modules.oneforall or {}
    Res(out, "st 13 a text not back after the hold is listed", Find(mb.back, "Липкий") ~= nil
        and (mb.counts.back or 0) >= 1 and U.SelfTestTotals(rb).hold >= 1, tostring(mb.counts and mb.counts.back))

    -- c: an error mid-hold
    local realSettle, thrown = T.Settle, false
    T.Settle = function(list, uk)
        if not thrown and uk == false then
            thrown = true
            coroutine.yield()
            log[#log + 1] = { show = "throw" }
            error("planted mid-hold", 0)
        end
        return realSettle(list, uk)
    end
    log, unlog = LogSet()
    local rc = Audit("oneforall")
    unlog()
    T.Settle = realSettle
    local mc = rc.modules.oneforall or {}
    local after
    for i, e in ipairs(log) do if e.show == "throw" then after = log[i + 1] end end
    H.step(0.2)
    Res(out, "st 13 an error mid-hold: the key let go at once, the error kept", thrown and after ~= nil
        and after.show == false and tostring(mc.err):find("planted mid-hold", 1, true) ~= nil, Shows(log) .. " "
        .. tostring(mc.err))
    Res(out, "st 13 an error mid-hold: all back", not U.originalShown and rc.done == true and cut:GetText() == "Кнопочка"
        and plain:GetText() == "Звичайний напис" and not OneForAllFrame:IsShown(), cut:GetText() .. " " .. plain:GetText())

    -- d: a fight mid-hold
    thrown = false
    T.Settle = function(list, uk)
        if not thrown and uk == false then
            thrown = true
            H.fire("PLAYER_REGEN_DISABLED")
            H.combat = true
        end
        return realSettle(list, uk)
    end
    log, unlog = LogSet()
    SlashCmdList.UADD("audit oneforall")
    H.pump(4000, function() return thrown end, 0.05)
    O.wait(2)
    local heldInFight = false
    for _, e in ipairs(log) do if e.fight and e.show == true then heldInFight = true end end
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
    O.wait(0.5)
    unlog()
    T.Settle = realSettle
    local rd = U.SelfTestLast() or {}
    Res(out, "st 13 a fight mid-hold: the key never held in it", thrown and not heldInFight, Shows(log))
    Res(out, "st 13 a fight mid-hold: all back after it, stopped by the fight", rd.stopped == "combat"
        and not U.originalShown and cut:GetText() == "Кнопочка" and plain:GetText() == "Звичайний напис"
        and not OneForAllFrame:IsShown(), tostring(rd.stopped) .. " " .. cut:GetText() .. " " .. plain:GetText())

    -- e: never held in a fight, even when called in one
    OneForAllFrame:Show()
    H.step(0.1)
    local fake = { counts = {} }
    T.clips[cut] = { m = fake, ours = { trunc = true, w = 120, box = 100, lines = 1, one = false }, sample = "x" }
    local st = {}
    log, unlog = LogSet()
    H.combat = true
    local co, heldSeen = coroutine.create(function() T.AuditEnglish(st, nil, { p }) end), false
    for _ = 1, 400 do
        local ok = coroutine.resume(co)
        if st.held then heldSeen = true end
        if not ok or coroutine.status(co) == "dead" then break end
        H.step(0.05)
    end
    H.combat = false
    unlog()
    T.clips[cut] = nil
    local setTrue = false
    for _, e in ipairs(log) do if e.show == true then setTrue = true end end
    Res(out, "st 13 never held in a fight: called in one, no hold, left open", not setTrue and not heldSeen
        and fake.counts.clipOpen == 1 and fake.clip == nil, Shows(log) .. " " .. tostring(fake.counts.clipOpen))
    pcall(U.OriginalSet, false)

    -- f: only a cut or one-line-overflow label starts a hold, at most HOLDS_CAP (5) a module
    local function Direct(ours, holds)
        local fm = { counts = {}, holds = holds }
        T.clips[cut] = { m = fm, ours = ours, sample = "x" }
        local lg, ul = LogSet()
        local co2 = coroutine.create(function() T.AuditEnglish({}, nil, { p }) end)
        for _ = 1, 400 do
            local ok = coroutine.resume(co2)
            if not ok or coroutine.status(co2) == "dead" then break end
            H.step(0.05)
        end
        ul()
        T.clips[cut] = nil
        local any = false
        for _, e in ipairs(lg) do if e.show == true then any = true end end
        pcall(U.OriginalSet, false)
        H.step(0.2)
        return any, fm
    end
    local CUT = { trunc = true, w = 120, box = 100, lines = 1, one = true }
    local h0 = Direct(CUT, nil)
    local h1, f1 = Direct({ trunc = false, w = 80, box = 100, lines = 2, one = false }, nil)
    local h2, f2 = Direct(CUT, 5)
    Res(out, "st 13 a cut label holds the key (control)", h0, "")
    Res(out, "st 13 a wrap alone holds nothing", not h1 and f1.counts.clipOpen == 1, tostring(f1.counts.clipOpen))
    Res(out, "st 13 holds capped per module", not h2 and f2.counts.clipOpen == 1, tostring(f2.counts.clipOpen))
    ticking = false
    OneForAllFrame:Hide()
    M.gen = M.gen + 1
    p:Hide()
    H.step(0.1)
    return out
end
