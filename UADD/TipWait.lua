-- UADD core, for U.TipLines (UADD/Lines.lua): who made a line (U.CalledFrom), and the lines whose game name had
-- to wait (U.TipWait). Kept apart from Lines.lua only to keep each file small.

local U = UADD

-- A folder that is no addon's own code: UADD's, the game's own Blizzard_ code (an addon may call it to add its line),
-- a library in a folder of its own (Lib*, Ace*: an addon calls it to fill a tooltip) or a "!" folder (loaded first:
-- error catchers, fixes, shared libraries).
local function Passed(name)
    local b = name:byte(1)
    return b == 33 or name:sub(1, 4) == "UADD" or name:sub(1, 9) == "Blizzard_"
        or name:sub(1, 3) == "Lib" or name:sub(1, 3) == "Ace"
end

-- Did the addon whose files match pattern make this call? Going up the stack, a folder that matches pattern says yes
-- (also a UADD_* module asking about its own lines); else the first folder that is not Passed (above) decides. Never a
-- fixed window of frames: each tooltip hook added after ours puts frames between the addon's call and ours (lesson 22).
-- direct: also no when the game's own code (a frame of Interface/ or a [string] chunk, not under AddOns; never a C
-- frame) comes before the deciding addon frame: the game made the line, though the addon called it ("missed" noise).
local function Game(line)
    return (line:find("Interface[/\\]") or line:find("[string", 1, true)) and not line:find("=[C]", 1, true)
end
-- The stack as a chain: each addon folder up the stack in order, as name, "AddOns/<name>/" (false, false: a line of
-- the game's own code). It ends at the first folder that is not Passed: every answer below is known by then.
local function Chain(ok, st)
    local c, n = {}, 0
    if not ok or type(st) ~= "string" then return c end
    for line in st:gmatch("[^\n]+") do
        local any, last = false, false
        for name in line:gmatch("AddOns[/\\]([^/\\\n]+)[/\\]") do
            c[n + 1], c[n + 2], n, any = name, "AddOns/" .. name .. "/", n + 2, true
            last = last or Passed(name) == false
        end
        if last then return c end
        if not any and Game(line) then c[n + 1], c[n + 2], n = false, false, n + 2 end
    end
    return c
end
local function From(c, pattern, direct)
    for i = 1, #c, 2 do
        local name = c[i]
        if not name then
            if direct then return false end
        else
            if c[i + 1]:find(pattern) then return true end
            if not Passed(name) then return false end
        end
    end
    return false
end
-- pattern nil: false (no pattern, no answer; U.TipStack reads its chain by ReadChain, below).
function U.CalledFrom(pattern, direct)
    if pattern == nil then return false end
    local ok, st = pcall(debugstack, 3, 80, 0)
    return From(Chain(ok, st), pattern, direct)
end
-- The chain itself, for U.TipStack's Kept: called where U.CalledFrom was, so level 3 is the same frame.
local function ReadChain()
    local ok, st = pcall(debugstack, 3, 80, 0)
    return Chain(ok, st)
end

-- Did the addon's own file add this line itself? The first frame up the stack that is not UADD's (nor a C frame)
-- decides: a file of the addon (pattern) says yes; the game's own code (Blizzard_, Interface/, a [string] chunk), a
-- library or another addon says no. For the missed note (TipMissed.lua): a line the game's code adds may be the game's
-- own fill of a spell or an item (Lesson 13 again, the missed list).
local function Made(c, pattern)
    for i = 1, #c, 2 do
        local name = c[i]
        if not name then return false end
        if c[i + 1]:find(pattern) then return true end
        if name:sub(1, 4) ~= "UADD" then return false end
    end
    return false
end
function U.MadeBy(pattern)
    local ok, st = pcall(debugstack, 3, 80, 0)
    return Made(Chain(ok, st), pattern)
end

-- One stack read per tooltip line call, shared by every module's hook on it (lesson 84): ~19 modules hook GameTooltip.
-- U.TipStack(tip) -> st, called right before a module puts its own post-hooks on tip. It first puts on the numbering
-- hooks (once a tooltip), and hooksecurefunc runs post-hooks in the order they went on, so each AddLine, AddDoubleLine
-- and SetText call is numbered before any hook that asks. st.Turn(m) at the start of each of the module's hooks on
-- method m: was this call numbered since the module's last hook on m? Then st.CalledFrom and st.MadeBy (as U's)
-- answer from the call's one chain. If not (a numbering hook failed or was lost under another addon's wrap, a call
-- made inside a hook), they read the stack themselves: slower, never a wrong answer.
local METHODS = { "AddLine", "AddDoubleLine", "SetText" }
local count = setmetatable({}, { __mode = "k" })     -- tip -> { method = calls so far } (false: not numbered)
local cTip, cM, cN, chain                             -- the last numbered call whose chain was read, and its chain
local function Cleared(self)        -- n.on: false, or a number new at each turn on; n.snap: the counts at that turn on
    local t = count[self]
    if not t then return end
    local on = U.MissedOn and U.MissedOn()
    if on and not t.on then
        t.gen, t.snap = t.gen + 1, {}
        for _, k in ipairs(METHODS) do t.snap[k] = t[k] end
    end
    t.on = on and t.gen or false
end
local function Numbered(tip)
    if count[tip] == nil then
        count[tip] = false
        local n = {}
        for _, m in ipairs(METHODS) do
            n[m] = 0
            if not pcall(hooksecurefunc, tip, m, function(self) local t = count[self] if t then t[m] = t[m] + 1 end end) then
                return false
            end
        end
        n.gen, n.on = 0, false
        count[tip] = n
        if tip.HookScript then pcall(tip.HookScript, tip, "OnTooltipCleared", Cleared) end
    end
    return count[tip]
end
-- U.TipStack(tip) -> st, S. S.on (set once a fill, at its clear): share this fill. Only while /uadd missed is on: then
-- a refill reads the stack; with it off a module's hook costs one field look (`S.on and st.Turn(m) or U`).
-- No clear (or no HookScript): S.on stays as it was, so at worst each module reads its own.
function U.TipStack(tip)
    local n = type(tip) == "table" and Numbered(tip) or {}      -- {}: not numbered, so never fresh
    local st, seen, m, fresh, g = {}, {}, nil, false, n.on       -- a module hooked later starts from the counts now
    for _, k in ipairs(METHODS) do seen[k] = n[k] end
    function st.Turn(method)                                     -- on every line of a shared fill (S.on): cheap
        local now = n[method]
        if g ~= n.on then               -- the first line since a turn on: counts as they were then (no hook ran since)
            g = n.on
            for _, k in ipairs(METHODS) do seen[k] = n.snap[k] end
        end
        fresh, m, seen[method] = now ~= seen[method], method, now
        return st
    end
    local function Kept()
        -- keyed on the count Turn saw (seen[m]), not n[m] now: a nested call between Turn and this ask never hands
        -- its chain to the outer call
        if cTip ~= tip or cM ~= m or cN ~= seen[m] then chain, cTip, cM, cN = ReadChain(), tip, m, seen[m] end
        return chain
    end
    function st.CalledFrom(pattern, direct)
        if not fresh then return U.CalledFrom(pattern, direct) end
        return From(Kept(), pattern, direct)
    end
    function st.MadeBy(pattern)
        if not fresh then return U.MadeBy(pattern) end
        return Made(Kept(), pattern)
    end
    return st, n
end

-- U.DirectSource(pattern) -> function(text, st): U.CalledFrom in direct mode, kept by text (a memo of its own,
-- U.SourceMemo). st: the call's shared stack (U.TipStack, the same calls as U), else U's own read.
function U.DirectSource(pattern)
    local memo = U.SourceMemo()
    local core = U
    return function(text, st)
        local v = memo.Get(text)
        if v == nil then
            local U = st or core
            v = U.CalledFrom(pattern, true) memo.Put(text, v)
        end
        return v
    end
end

-- U.TipWait(o, W, Line, Put, Waited) -> { Later, Drop, Reset }. A line whose game name had to wait (combat, the
-- original key held, not logged in: UADD/uall.lua) is no miss: it is asked again once the wait is over, while the
-- tooltip is shown and still shows that English on that line (lesson 22 again). Later(tip, i, l, r): line i's
-- waiting sides; the last state of each line only (lesson 36). In combat U.AfterCombat looks again each second;
-- else a look each half second, at most TRIES times (a name source that never answers). While our words are not
-- wanted (the hold key) a look keeps the lines and counts no try. Fonts only through Put (core helpers, lesson 18).
function U.TipWait(o, W, Line, Put, Waited)
    local later, ticking, TRIES = {}, false, 20
    local Again
    local function Later(tip, i, l, r, n)
        later[tip] = later[tip] or {}
        later[tip][i] = { l = l, r = r, n = n or 0 }
        if not ticking and C_Timer and C_Timer.After then
            ticking = pcall(C_Timer.After, 0.5, Again)      -- ticking only once the timer is taken
        end
    end
    local function Shows(fs, en)
        if not fs then return false end
        local ok, t = pcall(fs.GetText, fs)
        return ok and U.Plain(t) == en
    end
    local function Retry(tip, i, w)
        local fl = w.l and Line(tip, "Left", i)
        local fr = w.r and Line(tip, "Right", i)
        if not Shows(fl, w.l) then fl = nil end
        if not Shows(fr, w.r) then fr = nil end
        if not fl and not fr then return end           -- that line shows something else now: leave it
        local l = fl and W.Translate(w.l) or nil
        local wl = fl and not l and Waited()
        local r = fr and W.Translate(w.r) or nil
        local wr = fr and not r and Waited()
        if l then Put(tip, fl, l) end
        if r then Put(tip, fr, r) end
        local again = (wl or wr) and w.n < TRIES
        if again then Later(tip, i, wl and w.l or nil, wr and w.r or nil, w.n + 1) end
        -- a real miss after all (also while the other side still waits), or a wait that never ended (no name source)
        if fl and not l and not (again and wl) and U.MissedOn() and w.l:find("%a%a%a") then U.Missed(o.missed, w.l) end
    end
    local function Tick()
        if next(later) == nil then return end
        if U.AfterCombat(Again) then ticking = true return end
        local now, kept = later, {}
        later = {}
        for tip, lines in pairs(now) do
            local ok, shown = pcall(tip.IsShown, tip)
            if ok and U.Yes(shown) then                 -- a secret answer: not shown (lesson 98)
                if o.wanted() then
                    for i, w in pairs(lines) do U.SafeCall(Retry, tip, i, w) end
                else
                    kept[tip] = lines                   -- held: Ukrainian once it is let go, no try counted
                end
            end
        end
        for tip, lines in pairs(kept) do
            for i, w in pairs(lines) do
                if not (later[tip] and later[tip][i]) then Later(tip, i, w.l, w.r, w.n) end
            end
        end
    end
    -- From C_Timer: nothing of ours may throw out of it (lesson 19).
    Again = function()
        ticking = false
        U.SafeCall(Tick)
    end
    return { Later = Later, Drop = function(tip) later[tip] = nil end, Reset = function() later = {} end }
end
