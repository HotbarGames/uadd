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

-- A failed text: the sample (SAMPLE bytes), then `extra` (the fonts before and after) in brackets.
local function Line(r, why, fs, extra)
    r.bad = r.bad + 1
    if #r.lines < LINES then
        local s = Cut(why .. ": " .. U.BoxSample(fs), SAMPLE)
        if extra then s = s .. " [" .. extra .. "]" end
        r.lines[#r.lines + 1] = s
    end
end

-- Reads each text of `list` now: state[fs] = Uk(fs); want(fs) -> why, extra, for a text that shows (Uk not nil).
local function Read(r, list, state, want)
    for _, fs in ipairs(list) do
        local v = Uk(fs)
        if state then state[fs] = v end
        if v ~= nil and want then
            local ok, why, extra = pcall(want, fs, v)
            if not ok then why, extra = "error: " .. Cut(why, 60), nil end
            if why then Line(r, why, fs, extra) end
        end
        Step()
    end
end

-- UADD's font on fs: its Cyrillic file, with a font object or put on by the core (U.FontWatched). A game family
-- that draws Cyrillic in its own member reports that same file and no object (the self-test of 2026-12-11: the
-- DCI and OneForAll labels UADD never fonted): that one is the game's, not ours. With English shown no member
-- reports it: that file is a kept one (AutoPotion's "off, UADD's font stays" of that day).
local function Ours(fs)
    local ok, yes = pcall(function()
        if not U.FontOursOn(fs) then return false end
        local t = U.Plain(fs:GetText())
        if type(t) ~= "string" or not t:find("[\208\209][\128-\191]") or U.Locked(fs) then return true end  -- (38)
        return fs:GetFontObject() ~= nil or (U.FontWatched and U.FontWatched(fs)) or false
    end)
    return ok and yes and true or false
end

-- The file and the font object a text is drawn with, short: "FRIZQT___CYR.TTF/UADD_CyrFont12" ("-": none). A menu
-- row's object is never read (lesson 38).
local function Face(fs)
    local ok, s = pcall(function()
        local p = fs:GetFont()
        local n
        if not (U.Locked and U.Locked(fs)) and fs.GetFontObject then
            local o = fs:GetFontObject()
            n = type(o) == "table" and o.GetName and o:GetName() or nil
        end
        return (type(p) == "string" and (p:match("([^\\/]+)$") or p) or "-") .. "/" .. (type(n) == "string" and n or "-")
    end)
    return ok and s or "?"
end
T.Face = Face

local function Width(fs)
    local ok, w = pcall(function() return fs:GetUnboundedStringWidth() end)
    return ok and type(w) == "number" and w or nil
end

-- Each text of `list` before a change: was[fs] = UADD's font on it, face[fs] = Face(fs); a cut candidate (T.cuts)
-- also keeps its sample and width, for the English after it.
local function Before(list)
    local b = { was = {}, face = {}, wide = {}, sample = {} }
    for _, fs in ipairs(list) do
        b.was[fs], b.face[fs] = Ours(fs), Face(fs)
        if T.cuts[fs] then b.wide[fs], b.sample[fs] = Width(fs), U.BoxSample(fs) end
        Step()
    end
    return b
end

local WIDER = 4                -- px: ours clearly wider than the English in the same place

-- Held, its English shown in the same place: a cut Ukrainian text is ours to fix only when the English is not cut,
-- or ours is clearly wider (a cell the addon made too small cuts its English too: not ours).
local function CutJudge(fs, b)
    local m = T.cuts[fs]
    if not m then return end
    T.cuts[fs] = nil
    local okT, enCut = pcall(function() return fs:IsTruncated() end)
    local ours, en = b.wide[fs], Width(fs)
    local wider = ours and en and ours > en + WIDER
    if (okT and not enCut) or wider then
        T.Note(m, "cut", fs, ("%s px, English %s px%s"):format(ours and ("%.0f"):format(ours) or "?",
            en and ("%.0f"):format(en) or "?", enCut and " cut too" or ""), b.sample[fs])
    end
end

-- The English each text showed while held (fs -> text): a module with no recipe judges "off, still ours" by it.
T.heldEn = setmetatable({}, { __mode = "k" })

-- Cut candidates the hold could not settle (not on the page held, or not turned English): counted, never failed.
local function CutsOpen()
    for fs, m in pairs(T.cuts) do
        T.cuts[fs] = nil
        if type(m) == "table" and type(m.counts) == "table" then m.counts.cutOpen = (m.counts.cutOpen or 0) + 1 end
    end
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

-- Held: each text that turned English and had UADD's font before the key keeps it (FontsKept); one UADD never fonted
-- (a game family's Cyrillic member drew it) has nothing to keep: counted in `never`, no failure. Let go: Ukrainian
-- again. Cut candidates are settled against the English while held (CutJudge). Returns the result and each text's
-- state while held (frames: kept out of the saved record).
function T.Hold(st, list)
    local r, held = { texts = #list, bad = 0, lines = {}, never = 0 }, {}
    if #list == 0 then r.result = "none" CutsOpen() return r, held end
    local b = Before(list)
    st.held = true
    U.OriginalSet(true)
    Settle(list, false)
    Read(r, list, held, function(fs, uk)
        if uk then return end
        T.heldEn[fs] = U.Plain(fs:GetText())
        CutJudge(fs, b)
        if Ours(fs) then return end
        if not b.was[fs] then r.never = r.never + 1 return end
        return "held, English not in UADD's font", "before " .. b.face[fs] .. ", held " .. Face(fs)
    end)
    CutsOpen()
    U.OriginalSet(false)
    st.held = false
    Settle(list, true)
    Read(r, list, nil, function(fs, uk)
        if held[fs] == false and not uk then return "let go, English stays", "before " .. b.face[fs] .. ", now " .. Face(fs) end
    end)
    return r, held
end

-- Off: each text that turned English is in the addon's own font; on: Ukrainian again. While the module is off the
-- record names it (rec.restore): a /reload or a crash now, and Recover turns it on at the next login.
function T.OffOn(st, key, recipe, list)
    local r, off = { texts = #list, bad = 0, lines = {} }, {}
    if #list == 0 then r.result = "none" return r, off end
    local b = Before(list)
    st.off = key
    if type(st.rec) == "table" then st.rec.restore = key end
    local ok, err = Command(key, "off")
    if not ok then r.bad = r.bad + 1 r.lines[#r.lines + 1] = Cut("off: " .. tostring(err), SAMPLE) end
    Settle(list, false)
    Read(r, list, off, function(fs, uk)
        if not uk and Ours(fs) then return "off, UADD's font stays", "before " .. b.face[fs] .. ", off " .. Face(fs) end
    end)
    ok, err = Command(key, "on")
    if ok then st.off = nil end                                   -- else kept: Restore tries again
    if not ok then r.bad = r.bad + 1 r.lines[#r.lines + 1] = Cut("on: " .. tostring(err), SAMPLE)
    elseif type(st.rec) == "table" then st.rec.restore = nil end
    Settle(list, true)
    if not T.On(key, recipe) then r.bad = r.bad + 1 r.lines[#r.lines + 1] = "on: the module is not on again" end
    Read(r, list, nil, function(fs, uk)
        if off[fs] == false and not uk then return "on, English stays", "before " .. b.face[fs] .. ", now " .. Face(fs) end
    end)
    return r, off
end

-- Each check against the other: Ukrainian while held but English while off (or the other way) is ours and failed.
-- `mine(fs)` (a module with no recipe, SelfTestSweep.lua): English held but Ukrainian off fails only when it says the
-- text is the module's; else it is another's (a sibling's window, another module's text), counted in offon.other.
function T.Judge(hold, held, offon, off, list, mine)
    local kept = 0
    for _, fs in ipairs(list) do
        local h, o = held[fs], off[fs]
        if h == true and o == false then Line(hold, "held, still ours", fs)
        elseif o == true and h == false then
            local okM, yes = true, true
            if mine then okM, yes = pcall(mine, fs) end
            if okM and yes then Line(offon, "off, still ours", fs) else offon.other = (offon.other or 0) + 1 end
        elseif h == true and o == true then kept = kept + 1 end
    end
    for _, r in ipairs({ hold, offon }) do
        if r.result ~= "none" then r.result = r.bad == 0 and "ok" or "fail" end
    end
    hold.kept = kept
end
