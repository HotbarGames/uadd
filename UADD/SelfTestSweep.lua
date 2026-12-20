-- /uadd selftest (SelfTest.lua), part 3: a module with no recipe (all but OneForAll). It opens nothing: it looks over
-- what the module shows now, as the name net finds it (NameNet.lua: the roots its spec gave U.MissedModule or U.Walk,
-- else its addon's top frames by name; NameNetLent.lua: the popups, lists and the game menu its windows opened), shown
-- roots only (lesson 84: a hidden window costs nothing). Then, when Ukrainian is shown, the hold key and the module
-- off and on (SelfTestKey.lua). A module with no shown root is noted "not shown" and never turned off.
-- False alarms kept out: a root found by name may be a sibling addon's window (lesson 66), and a module window may
-- show another module's or UALL Forever's text. So a text the key turns English but this module's off leaves is
-- this module's fault only when the module's own test knows the English it showed held (T.heldEn); else `other`.
-- The shared look (boxes by U.BoxChars, cut against the English, English the module has words for) is T.Look's.

local U = UADD
local T = U.SelfTestKit
local NOREC = {}                                      -- T.On and T.OffOn with no recipe: the module's saved flag

-- What a module's texts are judged by: its recipe's test and keep, else its U.MissedModule spec's.
function T.Ctx(key, recipe)
    local ms = U.MissedSpec and (U.MissedSpec(key) or U.MissedSpec(key:lower()))
    recipe = recipe or NOREC
    return { seen = setmetatable({}, { __mode = "k" }),
             test = recipe.test or (type(ms) == "table" and ms.test) or nil,
             keep = recipe.keep or (type(ms) == "table" and ms.keep) or nil,
             title = type(ms) == "table" and type(ms.title) == "string" and ms.title or nil }
end

-- Every shown text under `roots` looked at once (T.Look); returns how many read Ukrainian.
function T.Over(m, ctx, roots)
    local n = 0
    T.Walk(roots, function(fs)
        if not pcall(T.Look, m, fs, ctx) then m.counts.errors = (m.counts.errors or 0) + 1 end
        if T.Uk(fs) then n = n + 1 end
    end)
    return n
end

local function Shown(f)
    local ok, yes = pcall(function() return f:IsVisible() end)
    return ok and U.Yes(yes)                      -- a secret answer: not shown (lesson 98)
end

-- Once a run (SelfTest.lua, at its start): the top frames by name, as the net's own pass finds them.
function T.SweepStart()
    local I = U.NameNet and U.NameNet.lentIn
    if type(I) == "table" and type(I.ByName) == "function" and U.MissedSpecs then pcall(I.ByName, U.MissedSpecs()) end
end

-- The module's roots shown now: the net's roots of the module, then the lent frames its windows opened.
function T.SweepRoots(key)
    local out, seen = {}, {}
    local N = U.NameNet
    local I = N and N.lentIn
    if type(I) ~= "table" or type(I.RootsOf) ~= "function" then return out end
    local function Add(f)
        if type(f) == "table" and not seen[f] and not U.WalkFrames.Forbidden(f) and Shown(f) then
            seen[f] = true
            out[#out + 1] = f
        end
    end
    local ok, list = pcall(I.RootsOf, key, U.MissedSpec and U.MissedSpec(key))
    for _, f in ipairs(ok and type(list) == "table" and list or {}) do Add(f) end
    if type(N.Lent) == "function" and pcall(N.Lent) and type(I.lent) == "table" then
        for f, k in pairs(I.lent) do
            if k == key then Add(f) end
        end
    end
    return out
end

-- True when the module's own test knows the English `fs` showed while the key was held (its keep texts left out).
local function Mine(ctx)
    if type(ctx.test) ~= "function" then return function() return false end end
    return function(fs)
        local en = T.heldEn[fs]
        if type(en) ~= "string" or en == "" then return false end
        if ctx.keep and ctx.keep(en, T.Bare(en)) then return false end
        return ctx.test(en) and true or false
    end
end

-- One module with no recipe, in its own coroutine (SelfTest.lua).
function T.Sweep(st, key, m)
    m.how = "sweep"
    local roots = T.SweepRoots(key)
    if #roots == 0 then m.skip = "not shown" return end
    m.roots = #roots
    local ctx = T.Ctx(key, nil)
    T.Over(m, ctx, roots)
    if T.audit then T.AuditPage(m, "shown") T.AuditEnglish(st, nil, roots) T.AuditTips(m, ctx, roots) end
    local list = T.Snap(roots)
    local hold, held = T.Hold(st, list)
    local offon, off = T.OffOn(st, key, NOREC, list)
    T.Judge(hold, held, offon, off, list, Mine(ctx))
    m.hold, m.offon = hold, offon
end

-- Opt-in (owner, 2026-12-10): a run's record is saved only while /uadd missed on.
function T.Saving() return U.MissedOn and U.MissedOn() and true or false end

-- Not opted in: the record leaves the saved file (what waits to be put back was already put back).
function T.Drop(rec)
    local db = rawget(_G, "UADD_DB")
    local h = type(db) == "table" and type(db.health) == "table" and db.health
    if h and h.selftest == rec then h.selftest = nil end
end
