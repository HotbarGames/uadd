-- UADD.WalkJob(o): the frame side of the core walker (Walk.lua keeps the text side): which frames a walk visits, and
-- every walk done a slice a frame. A 4000-frame walk in one frame was a 72 ms stutter in the owner's game, and a
-- module's own walk of one page (W.Walk) still was one frame of 19.5M steps (docs/LESSONS12.md, lesson 84 again).
--   * A job keeps the frames to visit, shown ones first (nf), hidden ones after (hf), each with its depth; counts
--     kept by hand (lesson 61). A visit hooks the frame's texts (o.Text), a button's label (o.Button), a text box's
--     hints only (o.Hints, with spec.hints); never a text box, a tooltip (U.TipLines), a frame forbidden, protected
--     (lesson 57) or skipped (lesson 13), nor past spec.depth (12) or spec.maxFrames (4000) frames in one walk.
--   * J.Work(j, budget): true when done, false when `budget` units (a frame visited, a text hooked) are spent; and
--     the units spent. An error in a visit goes to o.Fault and ends the job, as the walk's one pcall did before.
--   * One share a frame for the walker (spec.perFrame units, PER_FRAME), its roots' walk and its parts together;
--     and one real-time budget a frame (U.WalkMS) for all walkers together (docs/LESSONS12.md, lesson 84 again).
--   * J.Start(): the roots' walk, the rest on the next frame (C_Timer.After(0)), never in combat (U.AfterCombat,
--     lesson 36). Asked while one goes on: that one ends first, then o.Again(). o.On() false drops it (and the parts).
--   * J.Part(f): f's own subtree (a page shown), each its own job (its own 4000) in one queue: what the frame's share
--     still allows now (shown frames first: a small page, a cooltip or a card is done in the call), the rest on the
--     next frames, never in combat; the part nearest its end first (a new one, a card, before a page's rest). The
--     same frame asked again once its job began: walked again after it (not begun: once). Asked from inside a visit
--     (busy): only queued. The roots walk and the parts each get a least share a frame (Least).
--     Each text is hooked and set whole in one go, so a text is all English or all ours, never half.
--     o.Slice(fn) / o.PartSlice(fn): fn guarded and timed (Walk.lua: U.Timed "walkMs", the walker's name).

local U = UADD
local F = U.WalkFrames
local Forbidden, Kind = F.Forbidden, F.Kind
local isSecret = U.IsSecret                 -- asked straight on every frame (lesson 98; its pcall'd U.Secret: lesson 84)
-- In load_bench_walk.py a unit is about 1700 VM steps: 200 units a frame are about 340k steps (the 4000-frame
-- window's walk, 19.5M steps, at 72 ms in the owner's game: about 1.3 ms). But the owner's record showed 400-unit
-- slices at 14-78 ms (0.04-0.2 ms a unit: the client's C work, SetFont, SetText, GetChildren), so units alone can
-- not bound a stutter: real time does. All walkers together spend at most U.WalkMS (3 ms: under a fifth of a 60 fps
-- frame, the game keeps the rest) of a frame, read every EVERY units (debugprofilestop differences only); a slice
-- may pass it by at most EVERY units. The units stay as a backstop. Tests that count frames lift it (lesson 22 again).
local PER_FRAME, EVERY = 200, 4
U.WalkMS = U.WalkMS or 3
local msAt, msUsed = nil, 0                           -- the frame (GetTime) and the ms all walkers spent in it
local function Clock()
    local c = debugprofilestop
    if type(c) ~= "function" then return nil end
    local ok, v = pcall(c)
    return ok and type(v) == "number" and v or nil
end
local function MsLeft()
    local now = type(GetTime) == "function" and GetTime() or nil
    if now == nil or now ~= msAt then msAt, msUsed = now, 0 end
    return (tonumber(U.WalkMS) or 3) - msUsed
end
-- The least a walker's roots walk, and its parts, get a frame whatever the time left (EVERY units, or the one visit
-- it starts), while all walkers together spent under twice U.WalkMS: the first walker of a frame never holds the
-- others for seconds, nor a roots walk its own parts (review, 2026-12-11). A frame's walks stay under 2 x U.WalkMS
-- and a visit each.
local function Least(room, spent)
    if room >= EVERY - spent then return room end
    if MsLeft() <= -(tonumber(U.WalkMS) or 3) then return room end
    return EVERY - spent
end

function U.WalkJob(o)
    local spec, J = o.spec, {}
    local DEPTH, MAX, SHARE = spec.depth or 12, spec.maxFrames or 4000, spec.perFrame or PER_FRAME
    local capped, shown = false, {}                   -- shown: roots with our OnShow hook
    -- Units spent in the frame `at` (GetTime: one value a frame): all, the roots walk's, the parts'.
    local used, ru, pu, at = 0, 0, 0, nil
    local function Room()
        local now = type(GetTime) == "function" and GetTime() or nil
        if now == nil or now ~= at then at, used, ru, pu = now, 0, 0, 0 end
        if MsLeft() <= 0 then return 0 end            -- this frame's walk time is spent (all walkers)
        return SHARE - used
    end
    function J.New() return { seen = { n = 0 }, nf = {}, nd = {}, nn = 0, hf = {}, hd = {}, hn = 0 } end
    function J.Shows(f)
        local ok, yes = pcall(function() return f:IsShown() end)
        return not ok or isSecret(yes) or yes and true or false   -- no answer, a secret one (98): as shown
    end
    function J.Push(j, f, depth, hid)
        if hid then j.hn = j.hn + 1 j.hf[j.hn], j.hd[j.hn] = f, depth
        else j.nn = j.nn + 1 j.nf[j.nn], j.nd[j.nn] = f, depth end
    end

    -- One frame: its texts hooked, its children pushed (in their order). Returns the units of work it took.
    local function Visit(j, f, depth, hid)
        if depth > DEPTH or Forbidden(f) then return 1 end
        local seen = j.seen
        if seen.n >= MAX then
            if not capped and U.debug then U.Print(o.label .. ": обхід вікна зупинився на " .. MAX .. " рамках") end
            capped, j.stop = true, true
            return 1
        end
        seen.n = seen.n + 1
        if F.Skip(spec, f, F.Name(f)) or F.Protected(f) then return 1 end
        local kind, n = Kind(f), 1
        if kind == "EditBox" and spec.hints then return 1 + o.Hints(f) end
        if kind == "EditBox" or type(f.AddLine) == "function" then return 1 end   -- a text box; a tooltip (U.TipLines)
        o.known[f] = true
        if kind == "Button" or kind == "CheckButton" then o.Button(f) end
        for _, r in ipairs(U.Regions(f)) do
            if not Forbidden(r) and Kind(r) == "FontString" then o.Text(r) n = n + 1 end
        end
        local kids = U.Children(f)
        for i = #kids, 1, -1 do J.Push(j, kids[i], depth + 1, hid or not J.Shows(kids[i])) end
        return n
    end

    -- Each call adds its real time to the frame's (MsLeft); it stops once that is spent.
    local function Work(j, budget, t0, room)
        local units, mark = 0, 0
        while units < budget do
            if j.stop then return true, units end
            local f, d, hid
            if j.nn > 0 then
                f, d = j.nf[j.nn], j.nd[j.nn]
                j.nf[j.nn], j.nd[j.nn], j.nn = nil, nil, j.nn - 1
            elseif j.hn > 0 then
                f, d, hid = j.hf[j.hn], j.hd[j.hn], true
                j.hf[j.hn], j.hd[j.hn], j.hn = nil, nil, j.hn - 1
            else
                return true, units
            end
            local ok, n = pcall(Visit, j, f, d, hid)
            if not ok then o.Fault(n) return true, units end
            units = units + n
            if t0 and units - mark >= EVERY then
                mark = units
                local now = Clock()
                if now and now < t0 then t0 = now end -- the clock was reset (another addon's debugprofilestart)
                if now and now - t0 >= room then break end
            end
        end
        return j.stop or (j.nn == 0 and j.hn == 0), units
    end
    function J.Work(j, budget)
        j.began = true
        local t0 = budget > 0 and Clock() or nil
        local done, units = Work(j, budget, t0, t0 and MsLeft() or 0)
        local now = t0 and Clock()
        if now and now > t0 then msUsed = msUsed + (now - t0) end   -- a reset clock adds nothing, never takes back
        return done, units
    end

    -- The roots, each with our OnShow hook (a walk on show); a hidden root after the shown frames.
    local function Roots()
        local j, roots = J.New(), {}
        for _, f in ipairs(F.Roots(spec)) do roots[#roots + 1] = f end
        for i = #roots, 1, -1 do
            local f = roots[i]
            if not Forbidden(f) then
                if not shown[f] and f.HookScript then
                    shown[f] = true
                    pcall(f.HookScript, f, "OnShow", o.OnShow)
                end
                J.Push(j, f, 0, not J.Shows(f))
            end
        end
        return j
    end
    -- fn() on the next frame (fn itself waits for the end of combat).
    local function Later(fn)
        if C_Timer and C_Timer.After then C_Timer.After(0, fn) else fn() end
    end

    -- busy: a walk of this walker goes on now; a W.Walk from inside a visit (another addon's SetText hook) only
    -- queues its part, never walks the same queue mid-visit (lesson 73: it removed a page twice, one stayed English).
    local job, waiting, Next, busy = nil, false, nil, false
    local function Slice()
        local j = job
        if not j or not o.On() then job = nil return end
        local STEP = Room()
        STEP = Least(STEP, ru)
        busy = true
        local done, spent = J.Work(j, STEP)
        busy = false
        used, ru = used + spent, ru + spent
        if not done then if not waiting then waiting = true Later(Next) end return end
        job = nil
        if j.again then o.Again() end
    end
    local SafeSlice = o.Slice(Slice)
    Next = function()
        if U.AfterCombat(Next) then return end
        waiting = false
        SafeSlice()
    end
    function J.Start()
        if job then job.again = true return end
        job = Roots()
        Slice()
    end

    local parts, pn, pwait, NextPart = {}, 0, false, nil
    -- The part nearest its end first: a new one (one frame to visit; the newest of those), a card or a cooltip left,
    -- before a big page's rest (review, 2026-12-11: first in, first out held them behind a 4000-frame page).
    local function Pick()
        local best, bn = 1, math.huge
        for i = 1, pn do
            local n = parts[i].nn + parts[i].hn
            if n <= bn then best, bn = i, n end
        end
        return parts[best]
    end
    local function Unqueue(j)
        for i = 1, pn do if parts[i] == j then table.remove(parts, i) pn = pn - 1 return end end
    end
    local function PartSlice()
        if not o.On() then parts, pn = {}, 0 return end
        busy = true
        while pn > 0 do
            local room = Room()
            room = Least(room, pu)
            if room <= 0 then break end
            local j = Pick()
            local done, spent = J.Work(j, room)
            used, pu = used + spent, pu + spent
            if not done then break end
            Unqueue(j)
            if j.again then                           -- asked again mid-walk: walked once more, as a new part
                local k = J.New()
                k.root = j.root
                J.Push(k, j.root, 0, false)
                pn = pn + 1
                parts[pn] = k
            end
        end
        busy = false
        if pn > 0 and not pwait then pwait = true Later(NextPart) end
    end
    local SafePart = (o.PartSlice or o.Slice)(PartSlice)
    NextPart = function()
        if U.AfterCombat(NextPart) then return end
        pwait = false
        SafePart()
    end
    function J.Part(f)
        for i = 1, pn do                              -- queued already: again only once its walk began
            local j = parts[i]
            if j.root == f then if j.began then j.again = true end return end
        end
        local j = J.New()
        j.root = f
        J.Push(j, f, 0, false)
        pn = pn + 1
        parts[pn] = j
        if busy or (type(InCombatLockdown) == "function" and InCombatLockdown()) then
            if not pwait then pwait = true Later(NextPart) end
            return
        end
        SafePart()
    end
    function J.Drop() job, parts, pn = nil, {}, 0 end
    return J
end
