-- UADD.WalkJob(o): the frame side of the core walker (Walk.lua keeps the text side): which frames a walk visits, and
-- the walk from the roots done a slice a frame. A 4000-frame walk in one frame was a 72 ms stutter in the owner's
-- game (docs/LESSONS12.md, lesson 84 again).
--   * A job keeps the frames to visit, shown ones first (nf), hidden ones after (hf), each with its depth; counts
--     kept by hand (lesson 61). A visit hooks the frame's texts (o.Text), a button's label (o.Button), a text box's
--     hints only (o.Hints, with spec.hints); never a text box, a tooltip (U.TipLines), a frame forbidden, protected
--     (lesson 57) or skipped (lesson 13), nor past spec.depth (12) or spec.maxFrames (4000) frames in one walk.
--   * J.Work(j, budget): true when done, false when `budget` units (a frame visited, a text hooked) are spent. An
--     error in a visit goes to o.Fault and ends the job, as the walk's one pcall did before.
--   * J.Start(): the roots' walk, PER_FRAME units a frame (spec.perFrame), the rest on the next frame
--     (C_Timer.After(0)), never in combat (U.AfterCombat, lesson 36). Asked while one goes on: that one ends first,
--     then o.Again(). o.On() false drops it. o.Slice(fn): fn guarded and timed (Walk.lua: U.Timed "walkMs").

local U = UADD
local F = U.WalkFrames
local Forbidden, Kind = F.Forbidden, F.Kind
-- The owner's game had a 72 ms walk (2026-12-10); in load_bench.py's 4000-frame window a unit is about 2500 VM
-- steps, so 400 units a frame is about 1/20 of that walk.
local PER_FRAME = 400

function U.WalkJob(o)
    local spec, J = o.spec, {}
    local DEPTH, MAX, STEP = spec.depth or 12, spec.maxFrames or 4000, spec.perFrame or PER_FRAME
    local capped, shown = false, {}                   -- shown: roots with our OnShow hook
    function J.New() return { seen = { n = 0 }, nf = {}, nd = {}, nn = 0, hf = {}, hd = {}, hn = 0 } end
    function J.Shows(f)
        local ok, yes = pcall(function() return f:IsShown() end)
        return not ok or yes and true or false        -- no answer: as shown (walked as before)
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

    function J.Work(j, budget)
        local units = 0
        while units < budget do
            if j.stop then return true end
            local f, d, hid
            if j.nn > 0 then
                f, d = j.nf[j.nn], j.nd[j.nn]
                j.nf[j.nn], j.nd[j.nn], j.nn = nil, nil, j.nn - 1
            elseif j.hn > 0 then
                f, d, hid = j.hf[j.hn], j.hd[j.hn], true
                j.hf[j.hn], j.hd[j.hn], j.hn = nil, nil, j.hn - 1
            else
                return true
            end
            local ok, n = pcall(Visit, j, f, d, hid)
            if not ok then o.Fault(n) return true end
            units = units + n
        end
        return j.stop or (j.nn == 0 and j.hn == 0)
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

    local job, waiting, Next = nil, false, nil
    local function Slice()
        local j = job
        if not j or not o.On() then job = nil return end
        if not J.Work(j, STEP) then
            if not waiting then
                waiting = true
                if C_Timer and C_Timer.After then C_Timer.After(0, Next) else Next() end
            end
            return
        end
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
    function J.Drop() job = nil end
    return J
end
