-- UADD core, for U.TipLines (UADD/Lines.lua): one post-hook per tooltip method, shared by every module's line handler
-- (lesson 84: about 19 modules hook GameTooltip's lines, and on most lines none of them has work). Kept apart from
-- Lines.lua only to keep each file small.
--
-- U.TipFan(tip, add, clear): add(self, a, b, s) runs on each AddLine, AddDoubleLine and SetText of tip, clear(self) on
-- each OnTooltipCleared, in the order the modules joined. The fan puts on its hooks once a tooltip, right after
-- U.TipStack's numbering hooks, so one st.Turn per call serves every handler (lesson 93).
--   * a and b go through U.Plain once, here: a secret text, or a value that is no string, reaches no handler (nil).
--   * Each handler runs in its own pcall: one module's error never stops the next one. The error goes where U.SafeCall
--     sends it (reported once per place, U.OnFault: 5 of one module turn that module off, lesson 19).
--   * s: the call's shared stack read while /uadd missed is on, else U (each asks the stack itself). A call made inside
--     a handler (a nested tooltip call) gets U, so the outer call's shared read is never taken for the inner one.

local U = UADD
local METHODS = { "AddLine", "AddDoubleLine", "SetText" }
local fans = setmetatable({}, { __mode = "k" })       -- tip -> { add = {...}, clear = {...}, n, nc }

local function Fail(err)                                -- as U.SafeCall's (UADD/Core.lua)
    err = tostring(err)
    U.ReportError(err)
    if U.OnFault then pcall(U.OnFault, err) end
end

local function Make(tip)
    local f = { add = {}, clear = {}, n = 0, nc = 0, depth = 0 }
    local st, S = U.TipStack(tip)                       -- its numbering hooks go on before the fan's
    local Plain = U.Plain
    -- With /uadd missed on (S.on) the whole line is timed once (Perf.lua fanMs): the shared work (Plain, Turn, the loop)
    -- and a throwing handler's time, which no module's tipMs holds. Missed off: no clock, one local test.
    local function Fan(m)
        return function(self, a, b)
            a, b = Plain(a), Plain(b)
            local s, t0 = U, nil
            if S.on and f.depth == 0 then t0 = U.PerfStart and U.PerfStart() s = st.Turn(m) end
            f.depth = f.depth + 1
            local list = f.add
            for i = 1, f.n do
                local ok, err = pcall(list[i], self, a, b, s)
                if not ok then pcall(Fail, err) end
            end
            f.depth = f.depth - 1
            if t0 then U.PerfStop("fanMs", t0, "tooltip line, all modules") end
        end
    end
    -- A method the tooltip lacks is skipped (no throw part-way: the fan is kept, a later module joins it, never a new one).
    for _, m in ipairs(METHODS) do pcall(hooksecurefunc, tip, m, Fan(m)) end
    if tip.HookScript then
        tip:HookScript("OnTooltipCleared", function(self)
            local list = f.clear
            for i = 1, f.nc do
                local ok, err = pcall(list[i], self)
                if not ok then pcall(Fail, err) end
            end
        end)
    end
    return f
end

function U.TipFan(tip, add, clear)
    local f = fans[tip]
    if not f then f = Make(tip) fans[tip] = f end
    if add then f.n = f.n + 1 f.add[f.n] = add end
    if clear then f.nc = f.nc + 1 f.clear[f.nc] = clear end
end
