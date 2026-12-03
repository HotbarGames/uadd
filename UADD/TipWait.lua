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
function U.CalledFrom(pattern, direct)
    local ok, st = pcall(debugstack, 3, 80, 0)
    if not ok or type(st) ~= "string" then return false end
    for line in st:gmatch("[^\n]+") do
        local any = false
        for name in line:gmatch("AddOns[/\\]([^/\\\n]+)[/\\]") do
            if ("AddOns/" .. name .. "/"):find(pattern) then return true end
            if not Passed(name) then return false end
            any = true
        end
        if direct and not any and Game(line) then return false end
    end
    return false
end

-- Did the addon's own file add this line itself? The first frame up the stack that is not UADD's (nor a C frame)
-- decides: a file of the addon (pattern) says yes; the game's own code (Blizzard_, Interface/, a [string] chunk), a
-- library or another addon says no. For the missed note (TipMissed.lua): a line the game's code adds may be the game's
-- own fill of a spell or an item (Lesson 13 again, the missed list).
function U.MadeBy(pattern)
    local ok, st = pcall(debugstack, 3, 80, 0)
    if not ok or type(st) ~= "string" then return false end
    for line in st:gmatch("[^\n]+") do
        local any = false
        for name in line:gmatch("AddOns[/\\]([^/\\\n]+)[/\\]") do
            if ("AddOns/" .. name .. "/"):find(pattern) then return true end
            if name:sub(1, 4) ~= "UADD" then return false end
            any = true
        end
        if not any and Game(line) then return false end
    end
    return false
end

-- U.DirectSource(pattern) -> function(text): U.CalledFrom in direct mode, kept by text (a memo of its own, U.SourceMemo).
function U.DirectSource(pattern)
    local memo = U.SourceMemo()
    return function(text)
        local v = memo.Get(text)
        if v == nil then v = U.CalledFrom(pattern, true) memo.Put(text, v) end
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
            if ok and shown then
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
