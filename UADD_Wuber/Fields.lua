-- UADD - Wuber: the module's state, its error guard, and the one way it wraps a function field of Wuber.
--
-- ns.Field(owner, name, body): owner[name] becomes ours, only while the module is on. body(orig, ...) answers
-- "handled, value"; not handled, or an error in it: Wuber's own function answers, with the very same arguments. That
-- function runs once in all, also when it or the body throws.
-- Off: Wuber's function is put back while ours is still on top. With another addon's wrap over ours it stays there
-- and only passes on, and the next "on" uses it again and never wraps twice (lesson 85).

local _, ns = ...
local U = UADD
local KEY = "wub"

local type, pcall, tostring, select, unpack = type, pcall, tostring, select, unpack

-- on: our words are in (set by Module.lua). held: the hold key asks for the English. deep: inside InEnglish.
local state = { on = false, held = false, deep = 0 }
ns.state = state

-- Ours is wanted for a text made now.
function ns.Wanted() return state.on and not state.held and state.deep == 0 end

-- An error of ours: reported and counted (5 turn the module off, U.Fault); it never reaches Wuber.
function ns.Fail(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
end

-- fn that never throws (not U.Safe, lesson 19: what puts the English back must run after an off for errors too).
function ns.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then ns.Fail(err) end
        return ok
    end
end

local function closed(ok, ...)
    state.deep = state.deep - 1
    if not ok then error((...), 0) end
    return ...
end

-- fn(...) with every text of Wuber made in English: what goes to another player, or is copied out.
function ns.InEnglish(fn, ...)
    state.deep = state.deep + 1
    return closed(pcall(fn, ...))
end

-- ── Wrapped fields ────────────────────────────────────────────────────────────────────────────

local fields = {}

-- The body did not answer. Wuber's function runs once in all: an error of its own goes to its caller as if we were not
-- there, an answer it already gave is the answer. True, answer: nothing is left to run.
local function settled(ok, err, ran, got)
    if ran == "threw" then error(got, 0) end
    if not ok then ns.Fail(err) end
    return ran ~= nil, got
end

local function wrap(f)
    local body, many = f.body, f.how == "many"

    -- What the body gets as Wuber's function: it notes what came of it.
    local function noted(ok, ...)
        f.ran = ok and "ok" or "threw"
        if ok and many then f.got = { n = select("#", ...), ... } else f.got = (...) end
        if not ok then error((...), 0) end
        return ...
    end
    local function orig(...) return noted(pcall(f.orig, ...)) end

    -- A guard whose body failed before Wuber's function ran: at least its own words come in English.
    local function plain(ok, ...)
        if not ok and f.stays == "guard" then return ns.InEnglish(f.orig, ...) end
        return f.orig(...)
    end

    -- For a body that gives several values: "true, a, b, c" exactly as many as Wuber's function gives.
    -- outRan, outGot: the notes of a call of the same function around this one.
    local function several(outRan, outGot, args, ok, handled, ...)
        local ran, got = f.ran, f.got
        f.ran, f.got = outRan, outGot
        if ok and handled then return ... end
        local done, was = settled(ok, handled, ran, got)
        if done then return unpack(was, 1, was.n) end
        return plain(ok, unpack(args, 1, args.n))
    end

    f.ours = function(...)
        if not f.live then return f.orig(...) end
        local outRan, outGot = f.ran, f.got
        f.ran, f.got = nil, nil
        if many then
            return several(outRan, outGot, { n = select("#", ...), ... }, pcall(body, orig, ...))
        end
        local ok, handled, value = pcall(body, orig, ...)
        local ran, got = f.ran, f.got
        f.ran, f.got = outRan, outGot
        if ok and handled then return value end
        local done, was = settled(ok, handled, ran, got)
        if done then return was end
        return plain(ok, ...)
    end
end

-- Wrap it now (or make the wrap live again). false: there is no such function in this version of Wuber.
-- how: "many": body gives several values. stays: it lives while the module is on, also with Wuber shown in English;
-- "guard": it lives until the /reload, also after off (Sends.lua: Wuber may still keep a word of ours).
function ns.Field(owner, name, body, how, stays)
    if type(owner) ~= "table" then return false end
    local f
    for i = 1, #fields do
        if fields[i].owner == owner and fields[i].name == name then f = fields[i] end
    end
    if f and f.live then return true end
    local now = owner[name]
    if type(now) ~= "function" then return false end
    if not f then
        f = { owner = owner, name = name, body = body, how = how, stays = stays }
        wrap(f)
        fields[#fields + 1] = f
    end
    if f.buried then                     -- another wrap still holds ours: only wake it
        f.buried = nil
    elseif now ~= f.ours then
        f.orig = now
        owner[name] = f.ours
    end
    f.live = true
    return true
end

-- One of Wuber's own modules (its table of functions), or nil. W.Mod gives an empty one for a name it does not have.
function ns.Mod(name)
    local W = ns.W
    if type(W.modules) ~= "table" or not W.modules[name] or type(W.Mod) ~= "function" then return nil end
    local ok, m = pcall(W.Mod, name)
    return ok and type(m) == "table" and m or nil
end

-- The function Wuber had there (for a call that must not come back to ours).
function ns.Orig(owner, name)
    for i = 1, #fields do
        local f = fields[i]
        if f.owner == owner and f.name == name and f.live then return f.orig end
    end
    return type(owner) == "table" and owner[name] or nil
end

-- Every field back (all: also those that stay while Wuber is only shown in English), but never a guard.
function ns.FieldsBack(all)
    for i = 1, #fields do
        local f = fields[i]
        if f.live and f.stays ~= "guard" and (all or not f.stays) then
            f.live = false
            if f.owner[f.name] == f.ours then
                f.owner[f.name] = f.orig
            else
                f.buried = true
            end
        end
    end
end

-- For the checks: how many are live, how many lie under another wrap, and how many live guards there are.
function ns.FieldCount()
    local live, buried, guards = 0, 0, 0
    for i = 1, #fields do
        local f = fields[i]
        if f.live and f.stays == "guard" then guards = guards + 1 elseif f.live then live = live + 1 end
        if f.buried then buried = buried + 1 end
    end
    return live, buried, guards
end
