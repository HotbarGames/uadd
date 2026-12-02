-- /uadd selftest (SelfTest.lua), part 2: the hold key and the module off and on, over the texts shown now.
-- The key only through Original.lua (U.OriginalSet); off and on only by the module's own command, as /uadd runs it.
-- Only texts UADD changed are judged: a Cyrillic text the key leaves but off turns (or the other way) is ours and
-- failed; one neither turns is not ours (the player's own, UALL Forever's, ClassicUA's: lessons 13, 28), counted
-- as `kept`, never a failure.

local U = UADD
local T = U.SelfTestKit
local CYR, LINES, SAMPLE = T.CYR, T.LINES, T.SAMPLE
local Cut, Bare, Step = T.Cut, T.Bare, T.Step
local SETTLE_MAX = 3          -- the client puts texts back in chunks over frames: wait till all turned, at most this

-- true: the text shows Ukrainian; false: not; nil: hidden or unreadable.
local function Uk(fs)
    local ok, v = pcall(function()
        if not fs:IsVisible() then return nil end
        return Bare(U.Plain(fs:GetText()) or ""):find(CYR) ~= nil
    end)
    if ok then return v end
    return nil
end
T.Uk = Uk

-- Frames go on till every shown text of `list` reads `uk`, at least one (the client draws what changed), at most
-- SETTLE_MAX s; budgeted (Step yields).
local function Settle(list, uk)
    local stop = T.Time() + SETTLE_MAX
    while true do
        coroutine.yield()
        T.Fresh()
        local all = true
        for _, fs in ipairs(list) do
            local v = Uk(fs)
            Step()
            if v ~= nil and v ~= uk then all = false break end
        end
        if all or T.Time() >= stop then return all end
    end
end
T.Settle = Settle

local function Line(r, why, fs)
    r.bad = r.bad + 1
    if #r.lines < LINES then r.lines[#r.lines + 1] = Cut(why .. ": " .. U.BoxSample(fs), SAMPLE) end
end

-- Reads each text of `list` now: state[fs] = Uk(fs); want(fs) -> why, for a text that shows (Uk not nil).
local function Read(r, list, state, want)
    for _, fs in ipairs(list) do
        local v = Uk(fs)
        if state then state[fs] = v end
        if v ~= nil and want then
            local ok, why = pcall(want, fs, v)
            if not ok then why = "error: " .. Cut(why, 60) end
            if why then Line(r, why, fs) end
        end
        Step()
    end
end

local function Ours(fs)
    local ok, yes = pcall(U.FontOursOn, fs)
    return ok and yes and true or false
end

-- The module's own command, as /uadd runs it (FontObject.lua: each font given back really goes back), quiet.
function T.Command(key, word)
    local spec = U.modules[key]
    if type(spec) ~= "table" or type(spec.Command) ~= "function" then return false, "no command" end
    local quiet = U.quiet
    U.quiet = true
    U.installing = word == "on" and key or nil
    local ok, err = pcall(U.FontsForced, spec.Command, word)
    U.installing = nil
    U.quiet = quiet
    return ok, err
end
local Command = T.Command

function T.On(key, recipe)
    if U.IsTurnedOff and U.IsTurnedOff(key) then return false end
    if type(recipe.on) == "function" then
        local ok, yes = pcall(recipe.on)
        return ok and yes and true or false
    end
    local db = rawget(_G, "UADD_DB")
    local m = type(db) == "table" and type(db.modules) == "table" and db.modules[key]
    return not (type(m) == "table" and m.enabled == false)
end

-- Held: each text that turned English is in UADD's font (FontsKept); let go: Ukrainian again. Returns the result and
-- each text's state while held (frames: kept out of the saved record).
function T.Hold(st, list)
    local r, held = { texts = #list, bad = 0, lines = {} }, {}
    if #list == 0 then r.result = "none" return r, held end
    st.held = true
    U.OriginalSet(true)
    Settle(list, false)
    Read(r, list, held, function(fs, uk) if not uk and not Ours(fs) then return "held, English not in UADD's font" end end)
    U.OriginalSet(false)
    st.held = false
    Settle(list, true)
    Read(r, list, nil, function(fs, uk) if held[fs] == false and not uk then return "let go, English stays" end end)
    return r, held
end

-- Off: each text that turned English is in the addon's own font; on: Ukrainian again. While the module is off the
-- record names it (rec.restore): a /reload or a crash now, and Recover turns it on at the next login.
function T.OffOn(st, key, recipe, list)
    local r, off = { texts = #list, bad = 0, lines = {} }, {}
    if #list == 0 then r.result = "none" return r, off end
    st.off = key
    if type(st.rec) == "table" then st.rec.restore = key end
    local ok, err = Command(key, "off")
    if not ok then r.bad = r.bad + 1 r.lines[#r.lines + 1] = Cut("off: " .. tostring(err), SAMPLE) end
    Settle(list, false)
    Read(r, list, off, function(fs, uk) if not uk and Ours(fs) then return "off, UADD's font stays" end end)
    ok, err = Command(key, "on")
    st.off = nil
    if not ok then r.bad = r.bad + 1 r.lines[#r.lines + 1] = Cut("on: " .. tostring(err), SAMPLE)
    elseif type(st.rec) == "table" then st.rec.restore = nil end
    Settle(list, true)
    if not T.On(key, recipe) then r.bad = r.bad + 1 r.lines[#r.lines + 1] = "on: the module is not on again" end
    Read(r, list, nil, function(fs, uk) if off[fs] == false and not uk then return "on, English stays" end end)
    return r, off
end

-- Each check against the other: Ukrainian while held but English while off (or the other way) is ours and failed.
function T.Judge(hold, held, offon, off, list)
    local kept = 0
    for _, fs in ipairs(list) do
        local h, o = held[fs], off[fs]
        if h == true and o == false then Line(hold, "held, still ours", fs)
        elseif o == true and h == false then Line(offon, "off, still ours", fs)
        elseif h == true and o == true then kept = kept + 1 end
    end
    for _, r in ipairs({ hold, offon }) do
        if r.result ~= "none" then r.result = r.bad == 0 and "ok" or "fail" end
    end
    hold.kept = kept
end
