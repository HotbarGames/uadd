-- /uadd selftest: UADD looks over each module's windows by itself, so the owner's in-game check is one command.
-- Each module that is on: with a recipe (U.SelfTestRecipe, in the module's own SelfTest.lua) it opens the module's
-- windows and pages with the addon's own calls; without one it sweeps what the module shows now. It looks over every
-- shown text (SelfTestWalk.lua: boxes, cut, English it has Ukrainian for), then the hold key and the module off and
-- on (SelfTestKey.lua).
-- Safe by design: reads only, never in combat (a fight stops it and puts all back; what needs the fight's end waits
-- for it), every frame budgeted (as Glyphs.lua), every call under pcall. Each module runs in a coroutine of its own
-- (no yield inside a pcall: Lua 5.1), so its error ends only its part, kept in the report.
-- Fonts, keyboard and game frames only through the core (Original.lua, FontObject.lua, Guard.lua); a window it
-- opened is closed by the recipe, the module turned on again, the key's state told again. A module with no recipe
-- (all but OneForAll) is swept: what it shows now, no window opened (SelfTestSweep.lua); none shown: "not shown".
-- Report: UADD_DB.health.selftest = { version, build, client, at, done, stopped, err, only, modules = { [key] = {
--   how ("sweep" or nil: a recipe), roots, checked, pages, counts = { boxes, cut, english, errors }, boxes = {...},
--   cut = {...}, english = {...}, page, hold = { result, texts, bad, lines, kept }, offon = { result, texts, bad,
--   lines, other }, skip, err } }, restore, back, notOn } (lists capped; restore and back only while something waits
--   to be put back). Opt-in (owner, 2026-12-10; samples may hold a whisper): the record is saved only with /uadd
--   missed on. Without it the saved file holds only a mark { at, done, restore, back } while the run goes (what a
--   /reload needs), gone at the end; the run says its totals in chat (U.SelfTestLast keeps the record for the checks).
--   tools/health_report.py prints it.

local U = UADD
local T = U.SelfTestKit
local Cut, Wait, Roots, Command, On = T.Cut, T.Wait, T.Roots, T.Command, T.On
local Saving, Drop = T.Saving, T.Drop                -- opt-in (SelfTestSweep.lua)
local OPEN_WAIT, SETTLE, RECOVER, MAX_PAGES = 3, 0.5, 5, 20

local recipes = {}            -- key -> recipe (see U.SelfTestRecipe)
local run = nil               -- the walk now: { rec, st, keys, i, co, m, glyphs, only, fight, stopping }
local last = nil              -- the last run's record, saved or not (U.SelfTestLast)
local ev = CreateFrame("Frame")

-- A module's recipe: how its windows open and close. All fields are functions, all but open and frames optional:
--   open() -> state, ready: opens the module's main window (the addon's own toggle, never a protected frame) and
--     returns what close needs; ready() true once it shows (waited for up to OPEN_WAIT s).
--   frames(state) -> { root frames }: the windows to look over.
--   pages(state) -> { ids }: the pages to visit in turn (only ones the player can see); page(id, state) -> ready.
--   close(state): puts back what open and page changed (window shown or not, the page, what the addon saved).
--   on() -> true while the module translates; test(text), keep(text, plain): as U.MissedModule's.
--   saved(state) -> plain data, kept in the record while the window is open; recover(data) puts back what close
--     would (a /reload or crash mid-run: Recover, at the next login).
function U.SelfTestRecipe(key, recipe)
    if type(key) ~= "string" or type(recipe) ~= "table" or type(recipe.open) ~= "function" then return end
    recipes[key:lower()] = recipe
end
function U.SelfTestRecipes() return recipes end          -- for the checks
function U.SelfTestBusy() return run ~= nil end
function U.SelfTestLast() return run and run.rec or last end

local function Say(msg) U.Print("самоперевірка: " .. msg) end

local function InCombat()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

-- One module's part, in its own coroutine.
local function Module(st, key, recipe, m)
    local ctx = T.Ctx(key, recipe)
    local function Over(roots) return T.Over(m, ctx, roots) end   -- how many shown texts read Ukrainian
    local function Page(id, state)
        local okG, readyP = pcall(recipe.page, id, state)
        if not okG then error("page " .. tostring(id) .. ": " .. tostring(readyP), 0) end
        if type(readyP) == "function" then Wait(OPEN_WAIT, readyP) end
        Wait(SETTLE)
    end
    st.key, st.recipe = key, recipe
    local ok, state, ready = pcall(recipe.open)
    if not ok then error("open: " .. tostring(state), 0) end
    st.state, st.opened = state, true
    if type(recipe.saved) == "function" and type(st.rec) == "table" then   -- what Recover puts back after a /reload
        local okS, data = pcall(recipe.saved, state)
        if okS and data ~= nil then st.rec.back = { key = key, data = data } end
    end
    if type(ready) == "function" and not Wait(OPEN_WAIT, ready) then m.err = "open: the window did not show" return end
    Wait(SETTLE)
    Over(Roots(recipe, state))
    m.pages = 0
    local best, most, last = nil, -1, nil               -- the key and off/on run on the page with most Ukrainian
    if type(recipe.pages) == "function" and type(recipe.page) == "function" then
        local okP, pages = pcall(recipe.pages, state)
        for i, id in ipairs(okP and type(pages) == "table" and pages or {}) do
            if i > MAX_PAGES then break end
            Page(id, state)
            local n = Over(Roots(recipe, state))
            if n > most then best, most = id, n end
            last = id
            m.pages = m.pages + 1
        end
    end
    if best ~= nil and best ~= last then Page(best, state) end
    m.page = best ~= nil and Cut(best, 40) or nil
    local list = T.Snap(Roots(recipe, state))
    local hold, held = T.Hold(st, list)
    local offon, off = T.OffOn(st, key, recipe, list)
    T.Judge(hold, held, offon, off, list)
    m.hold, m.offon = hold, offon
end

-- Puts back what a module's part changed; each thing once, each under pcall. `final`: the walk's end (Finish tells
-- the key's own state). In combat lockdown the window waits for the fight's end (a secure button inside a window
-- makes its Hide a blocked action, lesson 57), and so does the module's "on" while a fight is on (it walks frames,
-- lesson 36). Returns true when all is back.
local function Restore(st, final)
    if st.held then
        st.held = false
        if not final then pcall(U.OriginalSet, false) end
    end
    local locked = InCombat()
    if st.off and not locked and not (run and run.fight) then
        local key = st.off
        local ok = Command(key, "on") or Command(key, "on")   -- once more: an "on" that threw left it off
        st.off = nil                                        -- tried: the walk goes on either way
        if ok then
            if type(st.rec) == "table" then st.rec.restore = nil end
        else st.notOn = key end                             -- rec.restore kept: Recover tries at the next login
    end
    if st.opened and not locked then
        st.opened = false
        if type(st.recipe) == "table" and type(st.recipe.close) == "function" then pcall(st.recipe.close, st.state) end
        if type(st.rec) == "table" then st.rec.back = nil end
    end
    return not st.off and not st.opened
end

local function Totals(rec)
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
            if m.hold and m.hold.result == "fail" then t.hold = t.hold + 1 end
            if m.offon and m.offon.result == "fail" then t.offon = t.offon + 1 end
            if m.err then t.errs = t.errs + 1 end
        end
    end
    table.sort(t.names)
    return t
end
U.SelfTestTotals = Totals                              -- for the checks

local function Told(rec)
    local t = Totals(rec)
    local head = rec.stopped == "combat" and "зупинено: почався бій; що встигла, у звіті. "
        or rec.err and "зупинилась на помилці (вона у звіті). " or ""
    local function Fails(n) return n == 0 and "добре" or ("збої (" .. n .. ")") end
    Say(head .. ("модулів %d%s, написів %d. Квадратики: %d, обрізані: %d, англійська: %d, клавіша: %s, вимк./увімк.: %s")
        :format(t.mods, #t.names > 0 and (" (" .. table.concat(t.names, ", ") .. ")") or "", t.texts,t.boxes, t.cut, t.english, Fails(t.hold), Fails(t.offon))
        .. (t.errs > 0 and (", помилки: " .. t.errs) or "")
        .. (t.none > 0 and ("; не на екрані: " .. t.none) or "")
        .. (rec.notOn and ("; не ввімкнувся: %s (/uadd %s on)"):format(tostring(rec.notOn), tostring(rec.notOn)) or "")
        .. (rec.saved and ". Звіт запишеться після /reload." or ". Звіт не записано: він пишеться лише з /uadd missed on."))
end

-- The walk is over (done, an error, a fight): all back, then the chat line. What waits for the fight's end comes
-- back at PLAYER_REGEN_ENABLED.
local function Finish()
    local r = run
    if not r then return end
    r.stopping = true
    pcall(U.OriginalSet, nil)                         -- what the key and the reverse setting say (Tell waits in combat)
    local mark = r.st.rec                             -- what the saved file holds now: the record, or the mark
    if not Restore(r.st, true) then
        mark.restore = r.st.off                       -- a logout before the fight ends: on again at the next login
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
        return
    end
    local notOn = r.st.notOn                          -- an "on" that failed twice: Recover tries again at login
    r.rec.notOn, mark.restore = notOn, nil
    run, last = nil, r.rec
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    if Saving() then
        r.rec.saved, r.rec.restore = true, notOn
        db.health.selftest = r.rec
    elseif db.health.selftest == mark then           -- not opted in: only what the next login puts back, no samples
        db.health.selftest = notOn and { at = r.rec.at, done = true, restore = notOn } or nil
    end
    pcall(ev.UnregisterEvent, ev, "PLAYER_REGEN_DISABLED")
    pcall(Told, r.rec)
end

-- The next module that is on: its recipe, else the sweep of what it shows (SelfTestSweep.lua); a module off is noted
-- as skipped. False when none is left.
local function NextModule(r)
    while true do
        r.i = r.i + 1
        local key = r.keys[r.i]
        if not key then return false end
        if not r.only or key == r.only then
            local recipe = recipes[key]
            local m = { checked = 0, counts = {}, boxes = {}, cut = {}, english = {} }
            r.rec.modules[key] = m
            if not On(key, recipe or {}) then
                m.skip = "off"
            else
                r.m = m
                r.co = coroutine.create(function()
                    if recipe then Module(r.st, key, recipe, m) else T.Sweep(r.st, key, m) end
                end)
                return true
            end
        end
    end
end

local function Tick()
    local r = run
    if not r or r.stopping then return end
    if InCombat() or r.fight then r.rec.stopped = "combat" return Finish() end
    T.Fresh()
    if not r.co and not NextModule(r) then r.rec.done = true return Finish() end
    local ok, err = coroutine.resume(r.co)
    if not ok or coroutine.status(r.co) == "dead" then
        if not ok then r.m.err = Cut(err, 300) end
        r.co, r.m = nil, nil
        if not Restore(r.st) then r.rec.err = "a module could not be put back" return Finish() end
        r.st.key, r.st.recipe, r.st.state = nil, nil, nil
    end
    if not pcall(C_Timer.After, 0, function()
        local okT, errT = pcall(Tick)
        if not okT and run then run.rec.err = Cut(errT, 300) pcall(Finish) end
    end) then
        r.rec.err = "C_Timer.After failed"
        Finish()
    end
end

local function Build()
    local ok, _, build, _, iface = pcall(GetBuildInfo)
    if not ok then return nil, nil end
    return iface, build ~= nil and tostring(build) or nil
end

-- A /reload, logout or crash in the middle of a run: at the next login the module it turned off goes on again
-- (rec.restore: that "off" was ours, not the player's) and the recipe puts back what its window saved (rec.back).
local function Recover()
    local db = rawget(_G, "UADD_DB")
    local rec = type(db) == "table" and type(db.health) == "table" and db.health.selftest
    if type(rec) ~= "table" or run then return end
    local key, back = rec.restore, rec.back
    if type(key) ~= "string" and type(back) ~= "table" then  -- a run cut short with nothing off: not opted in, gone
        if not Saving() and rec.done ~= true then Drop(rec) end
        return
    end
    if InCombat() then return pcall(C_Timer.After, RECOVER, function() pcall(Recover) end) end
    rec.restore, rec.back = nil, nil
    if type(key) == "string" and U.modules[key] then Command(key, "on") end
    local r = type(back) == "table" and type(back.key) == "string" and recipes[back.key]
    if r and type(r.recover) == "function" then pcall(r.recover, back.data) end
    if not Saving() then Drop(rec) end                -- a cut-short run's record, not opted in: all back, now gone
end

-- /uadd selftest [module]
function U.SelfTestCommand(arg)
    if run then return Say("вже йде, зачекайте кінця.") end
    if InCombat() then return Say("не працює в бою: спробуйте після бою.") end
    Recover()                                         -- a run cut short before: put it back, before a new record
    local only = (type(arg) == "string" and arg or ""):lower():match("^(%S+)")
    if only and not U.modules[only] then return Say("немає модуля " .. only .. ". Усі: /uadd selftest") end
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local iface, client = Build()
    local rec = { version = U.version, build = iface, client = client, at = time(), done = false, only = only,
                  modules = {} }
    local mark = Saving() and rec or { at = rec.at, done = false }   -- not opted in: no samples in the saved file
    db.health.selftest = mark
    local keys = {}
    for _, key in ipairs(U.order or {}) do keys[#keys + 1] = key end
    run = { rec = rec, st = { rec = mark }, keys = keys, i = 0, glyphs = T.Glyphs(), only = only }
    T.SweepStart()
    Say("відкриваю вікна модулів, кілька секунд. Не тисніть клавішу оригіналу.")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
    pcall(U.OriginalSet, false)                       -- ours shown for the walk, also in reverse mode
    Tick()
end

ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        pcall(C_Timer.After, RECOVER, function() pcall(Recover) end)
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Before the lockdown starts: the window closes now; the module's "on" waits for the fight's end.
        if run then
            run.fight = true
            if not run.stopping then run.rec.stopped = "combat" end
            pcall(Finish)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        pcall(self.UnregisterEvent, self, event)
        if run then run.fight = false end
        pcall(C_Timer.After, 1, function() pcall(Finish) end)
    end
end)
