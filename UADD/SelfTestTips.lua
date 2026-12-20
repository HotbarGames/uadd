-- /uadd audit (SelfTestAudit.lua): the tooltips of a module's windows. A player sees them only on hover, so the walk
-- over shown texts never meets them (a settings button's tip stayed English unseen, the audit of 2026-12-20).
-- For each shown frame under the page's roots with an OnEnter script, the run calls that script as the client does on
-- hover; when GameTooltip then shows and is owned by that frame, each of its lines goes through T.Look with the frame
-- as its place (ctx.tipOf), then OnLeave runs and a tip still that frame's is hidden. Left out: a tip of an item, a
-- spell or a unit (the game's own lines), a protected frame (lesson 57), all of it in a fight (lesson 36). Each call
-- under pcall (lesson 73); T.Step between frames, outside every pcall. A frame hovered once a run is not hovered again;
-- pooled frames share one script: at most PER_SCRIPT of them, at most PER_PAGE frames a page.
local U = UADD
local T = U.SelfTestKit
local PER_PAGE, PER_SCRIPT, MAX_FRAMES, MAX_DEPTH = 40, 8, 4000, 40

local function InCombat()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

local function Script(f, name)
    local ok, fn = pcall(function() return f:GetScript(name) end)
    return ok and type(fn) == "function" and fn or nil
end

local function Fire(f, name, fn)                     -- the client's way when it has one: the script and its hooks
    local X = rawget(_G, "ExecuteFrameScript")
    if type(X) == "function" then return pcall(X, f, name, true) end
    return pcall(fn, f, true)
end

local function Shown(f)
    local ok, v = pcall(function() return f:IsVisible() end)
    return ok and U.Yes(v)                           -- a secret answer: not shown (lesson 98)
end

local function Protected(f)
    local ok, p = pcall(function() return f:IsProtected() end)
    return not ok or U.Yes(p) or false
end

-- The frames to hover under `roots`: shown, an OnEnter script, not protected, not hovered before this run.
local function Hoverable(roots, done)
    local out, per, seen, stack, n = {}, {}, {}, {}, 0
    for i = #roots, 1, -1 do stack[#stack + 1] = { roots[i], 0 } end
    while #stack > 0 and #out < PER_PAGE do
        local top = table.remove(stack)
        local f, depth = top[1], top[2]
        n = n + 1
        if n > MAX_FRAMES then break end
        if type(f) == "table" and not seen[f] and Shown(f) then
            seen[f] = true
            local fn = Script(f, "OnEnter")
            if fn and not done[f] and (per[fn] or 0) < PER_SCRIPT and not Protected(f) then
                per[fn] = (per[fn] or 0) + 1
                out[#out + 1] = { f, fn }
            end
            if depth < MAX_DEPTH then
                local okC, kids = pcall(U.Children, f)
                local list = okC and type(kids) == "table" and kids or {}
                for i = #list, 1, -1 do stack[#stack + 1] = { list[i], depth + 1 } end
            end
        end
        T.Step()
    end
    return out
end

-- GameTooltip, shown and owned by f, and none of the game's own (an item, a spell, a unit): its lines looked at.
local function Read(m, ctx, f, tip)
    local ok, mine = pcall(function()
        if not (U.Yes(tip:IsShown()) and tip:GetOwner() == f) then return false end
        for _, get in ipairs({ "GetItem", "GetSpell", "GetUnit" }) do
            if type(tip[get]) == "function" and tip[get](tip) then return false end
        end
        return true
    end)
    if not (ok and mine) then return end
    m.tips = (m.tips or 0) + 1
    local okR, regions = pcall(U.Regions, tip)
    ctx.tipOf = f
    for _, r in ipairs(okR and type(regions) == "table" and regions or {}) do
        local okK, kind, vis = pcall(function() return r:GetObjectType(), r:IsVisible() end)
        if okK and kind == "FontString" and U.Yes(vis) and not pcall(T.Look, m, r, ctx) then
            m.counts.errors = (m.counts.errors or 0) + 1
        end
    end
    ctx.tipOf = nil
end

-- After each page's look (SelfTest.lua, SelfTestSweep.lua). Yields (T.Step): never inside a pcall.
function T.AuditTips(m, ctx, roots)
    local tip = rawget(_G, "GameTooltip")
    if not T.audit or type(tip) ~= "table" or type(roots) ~= "table" or InCombat() then return end
    ctx.hovered = ctx.hovered or setmetatable({}, { __mode = "k" })
    for _, e in ipairs(Hoverable(roots, ctx.hovered)) do
        if InCombat() then return end
        local f = e[1]
        ctx.hovered[f] = true
        if Fire(f, "OnEnter", e[2]) then pcall(Read, m, ctx, f, tip) end
        ctx.tipOf = nil
        local leave = Script(f, "OnLeave")
        if leave then Fire(f, "OnLeave", leave) end
        pcall(function() if tip:GetOwner() == f and U.Yes(tip:IsShown()) then tip:Hide() end end)
        T.Step()
    end
end
