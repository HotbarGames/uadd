-- /uadd selftest and /uadd audit (SelfTest.lua): the run's totals and its one closing chat line, kept here for size.
-- A hold fault counts a module's key as failed: its hold check, or a text the audit's own hold did not put back
-- (m.counts.back, SelfTestAudit.lua).

local U = UADD
local T = U.SelfTestKit

local function Say(msg) U.Print("самоперевірка: " .. msg) end

function T.Totals(rec)
    local t = { mods = 0, texts = 0, boxes = 0, cut = 0, english = 0, hold = 0, offon = 0, none = 0, errs = 0, names = {} }
    for key, m in pairs(rec.modules) do
        if m.skip == "not shown" then t.none = t.none + 1
        elseif not m.skip then
            t.mods = t.mods + 1
            local spec = U.modules[key]                      -- the chat line names each checked module by its title
            t.names[#t.names + 1] = type(spec) == "table" and type(spec.title) == "string" and spec.title or tostring(key)
            t.texts = t.texts + (m.checked or 0)
            t.boxes = t.boxes + (m.counts.boxes or 0)
            t.cut = t.cut + (m.counts.cut or 0)
            t.english = t.english + (m.counts.english or 0)
            t.left = (t.left or 0) + (m.counts.left or 0)
            t.clip = (t.clip or 0) + (m.counts.clip or 0)
            if (m.hold and m.hold.result == "fail") or (m.counts.back or 0) > 0 then t.hold = t.hold + 1 end
            if m.offon and m.offon.result == "fail" then t.offon = t.offon + 1 end
            if m.err then t.errs = t.errs + 1 end
        end
    end
    table.sort(t.names)
    return t
end
U.SelfTestTotals = T.Totals                            -- for the checks

function T.Told(rec)
    local t = T.Totals(rec)
    local head = rec.stopped == "combat" and "зупинено: почався бій; що встигла, у звіті. "
        or rec.err and "зупинилась на помилці (вона у звіті). " or ""
    local function Fails(n) return n == 0 and "добре" or ("збої (" .. n .. ")") end
    Say(head .. ("модулів %d%s, написів %d. Квадратики: %d, обрізані: %d, англійська: %d, клавіша: %s, вимк./увімк.: %s")
        :format(t.mods, #t.names > 0 and (" (" .. table.concat(t.names, ", ") .. ")") or "", t.texts,t.boxes, t.cut, t.english, Fails(t.hold), Fails(t.offon))
        .. (rec.audit and (", лишилось англійською: %d, обрізано чи перенесено: %d"):format(t.left or 0, t.clip or 0) or "")
        .. (t.errs > 0 and (", помилки: " .. t.errs) or "")
        .. (t.none > 0 and ("; не на екрані: " .. t.none) or "")
        .. (rec.notOn and ("; не ввімкнувся: %s (/uadd %s on)"):format(tostring(rec.notOn), tostring(rec.notOn)) or "")
        .. (rec.saved and ". Звіт запишеться після /reload." or ". Звіт не записано: він пишеться лише з /uadd missed on."))
end

-- /uadd audit keeps each module's newest audit in its own entry, UADD_DB.health.audits[key] = { version, build,
-- client, at, done, stopped, err, only, audit, modules = { [key] = m } }: an audit of one module leaves the others'
-- (the owner's run of 2026-12-21: bgt, rts, then mastercraft, and the one slot kept only mastercraft's). A module the
-- run skipped (off, not shown) leaves an earlier real audit of it. The one-run slot before (health.audit) moves in
-- once. Each m is capped as the run caps it. Called only while opted in (SelfTest.lua's Finish).
local HEAD = { "version", "build", "client", "at", "done", "stopped", "err", "only" }
local function Put(slot, rec)
    if type(rec) ~= "table" or type(rec.modules) ~= "table" then return end
    for key, m in pairs(rec.modules) do
        local was = type(slot[key]) == "table" and type(slot[key].modules) == "table" and slot[key].modules[key]
        if type(key) == "string" and type(m) == "table" and not (m.skip and type(was) == "table" and not was.skip) then
            local e = { audit = true, modules = { [key] = m } }
            for _, f in ipairs(HEAD) do e[f] = rec[f] end
            slot[key] = e
        end
    end
end
function T.KeepAudit(h, rec)
    if type(h.audits) ~= "table" then h.audits = {} end
    if type(h.audit) == "table" then Put(h.audits, h.audit) end
    h.audit = nil
    Put(h.audits, rec)
end

-- "/uadd missed clear" (Missed.lua): the audits go with the other records of play (opt-in only, owner 2026-12-10;
-- a sample may hold a whisper), the old one-run slot too; "clear <module>": only that module's.
if U.OnMissedClear then
    U.OnMissedClear(function(which)
        local db = rawget(_G, "UADD_DB")
        local h = type(db) == "table" and type(db.health) == "table" and db.health
        if not h then return end
        if which == nil or which == "" then h.audits, h.audit = nil, nil return end
        if type(h.audits) == "table" then h.audits[which] = nil end
        if type(h.audit) == "table" and type(h.audit.modules) == "table" then h.audit.modules[which] = nil end
    end)
end
