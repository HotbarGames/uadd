-- UADD - OneForAll: its "small caps" titles (UI.SmallCaps, UI/Widgets.lua: the box titles of Hunter Pets "Modifiers",
-- "Family abilities", "Where to tame", and others). It cuts a title into one font string per letter group (a big first
-- letter, the rest in small capitals), so no walk ever sees the whole text (lesson 44). While on, its UI.SmallCaps is
-- wrapped: its English title is built as always; when the text is ours, a twin title of ours in Ukrainian capitals
-- (U.UpperUk) is built once by its own code inside the same holder, each piece in a Cyrillic font (U.CyrFix; one that
-- did not take: the English stays, lesson 45). Held or off: its English letters shown, the twin hidden; its English
-- letters keep their own font all along, so nothing is given back. Off puts its own function back (lesson 37).
-- Titles built before "on" stay English. Its What's New window stays English (lesson 43).
-- Install and undo in any order (2026-11-28: a UI table swapped while on kept our wrap, and the next install took it
-- as its own: a loop, a stack overflow). Each UI table we wrapped keeps its own record; each wrap of ours knows the
-- function right under it, so off gives back exactly that where ours is on top, also after another addon's wrapper
-- let go of ours while on; a wrapper set after ours stays (lesson 23). A call that comes back to us through such a
-- wrapper goes straight to its own function, so no chain of ours ever loops.

local _, ns = ...
local U = UADD
local W = ns.Words
local Fit = ns.Fit                                  -- Fit.lua, loaded before: its one rule of room (lesson 5)
local C = {}
ns.Caps = C

local KEY = "oneforall"
-- UI table -> { base = its own SmallCaps (never one that leads back into ours), by = { [under] = our wrap over it },
-- inside = a wrap of ours may be in its chain }; mine: our wrap -> { t = its record, under = the function it calls }.
-- Plain tables: frames live for the session anyway, its few UI tables and our few wraps with them.
local T, mine = {}, {}
local depth = 0
-- holder -> { letters = {fs...}, args = {...}, uk =, en =, twin =, bad =, enW =, ukW =, fit = true/false/nil (room
-- not read yet), center = its point while centred, tries, timer, hooked }
local rec = {}
local kept = {}                                     -- U.CyrFix records of the twins' pieces
local NEWS = { "WhatsNew", "NewsShot" }            -- its news window (Screen.lua SKIP_PREFIX): never ours

local function UI() local F = rawget(_G, "OneForAll") return type(F) == "table" and rawget(F, "UI") or nil end

local function Fail(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
end

local function News(f)
    if not U.CanRead(f) then return type(f) == "table" end   -- one we may not read: maybe its news, so English
    for _ = 1, 8 do
        if not f or type(f.GetName) ~= "function" then return false end
        local name = f:GetName()
        if type(name) == "string" then
            for i = 1, #NEWS do if name:find(NEWS[i], 1, true) then return true end end
        end
        f = U.ParentOf(f)
    end
    return false
end

local function Pieces(f)
    local out = {}
    for _, r in ipairs(U.Regions(f)) do              -- a forbidden frame throws: the core walk (lesson 19)
        if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then out[#out + 1] = r end
    end
    return out
end

-- Its room (lesson 5 again, 2026-12-20): Fit.lua's one rule on the room where its caller placed the title (CapsRoom.lua;
-- its caller places it right after the call, so the room is read on the next frame): ours within it, else no wider
-- than an English that would not fit there either, else the English (recorded with its numbers, lesson 108).
-- Not placed yet (no point, no width): asked again a few times, then when it shows; never a final no. While its
-- caller lays it out (the call itself) the holder keeps the English's width, so its long-name step (a smaller title
-- when one runs past its column) never makes ours smaller (lesson 5).
local RETRY, TRIES = 1, 5
local Num, Point, Room = ns.CapsRoom.Num, ns.CapsRoom.Point, ns.CapsRoom.Room

-- Its pieces were placed one after another by their widths in its own font; in ours each keeps its gap after the
-- one before (so no letters run into each other), and the twin is as wide as its pieces now.
local function Relay(twin, pieces, pre)
    local list = {}
    for i, fs in ipairs(pieces) do
        local p, rel, rp, x, y = Point(fs)
        if not p then return end
        list[#list + 1] = { fs = fs, p = p, rel = rel or twin, rp = rp, x = x, y = y, w0 = pre[i] }
    end
    table.sort(list, function(a, b) return a.x < b.x end)
    local x, last, total = nil, nil, 0
    for _, e in ipairs(list) do
        x = last and (x + Num(last.fs, "GetStringWidth") + (e.x - last.x - last.w0)) or e.x
        e.fs:ClearAllPoints()                       -- each piece has its one point (UI.SmallCaps)
        e.fs:SetPoint(e.p, e.rel, e.rp, x, e.y)
        last, total = e, x + Num(e.fs, "GetStringWidth")
    end
    twin:SetWidth(math.max(1, total))
end

-- The twin of ours, built once, every piece in a Cyrillic font; nil (and the English for good) when one did not take.
local function Twin(holder, r)
    if r.twin or r.bad then return r.twin end
    local a = r.args
    local ok, twin = pcall(r.t.base, holder, U.UpperUk(r.uk), a[1], a[2], a[3], a[4])
    if not ok or type(twin) ~= "table" then r.bad = true if not ok then Fail(twin) end return nil end
    twin:ClearAllPoints()
    twin:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
    twin:Hide()
    local pieces = Pieces(twin)
    local pre = {}
    for i, fs in ipairs(pieces) do pre[i] = Num(fs, "GetStringWidth") end
    for _, fs in ipairs(pieces) do
        if not U.CyrFix(fs, kept) then r.bad = true return nil end
    end
    Relay(twin, pieces, pre)
    r.ukW = Num(twin, "GetWidth")
    r.twin = twin
    return twin
end

-- Ours may show: it fit its room (r.fit), or its room is not read yet and ours is no wider than its English.
local function Fits(r)
    return r.fit == true or (r.fit == nil and not Fit.Wider(r.ukW, r.enW))
end

-- The holder as wide as the title shown (its sort arrow sits after it); a centred one centred again.
local function Place(holder, r, ours)
    local w = ours and r.ukW or r.enW
    if Num(holder, "GetWidth") ~= w then holder:SetWidth(w) end
    local c = r.center
    if c then                                       -- its one point (Room read it so), moved by half the difference
        holder:ClearAllPoints()
        holder:SetPoint(c[1], c[2], c[3], c[4] - (ours and math.floor((r.ukW - r.enW) / 2 + 0.5) or 0), c[5])
    end
end

-- One title: ours (the twin shown, its English letters hidden) or its English (letters shown, the twin hidden).
local function Show(holder, r, ours)
    local twin = ours and Twin(holder, r) or nil
    ours = twin ~= nil and Fits(r)
    for _, fs in ipairs(r.letters) do fs:SetShown(not ours) end
    if r.twin then r.twin:SetShown(ours) end
    if r.fit ~= nil or not ours then Place(holder, r, ours) end   -- while its caller lays it out: as it made it
end

-- Its room read once it is placed (the next frame), never in combat; not placed yet: again, TRIES times, then when it
-- shows.
local Later
local function Settle(holder)
    local r = rec[holder]
    if not r or r.fit ~= nil or r.bad or not ns.On() then return end
    if U.AfterCombat(function() Settle(holder) end) then return end
    if not ns.WordsWanted() then return end        -- held: asked again at the release (C.Sync)
    if not Twin(holder, r) then return end
    local room, centred = Room(holder)
    local v = Fit.Verdict(r.ukW, room, r.enW)
    if v == nil then Later(holder, r) return end
    if centred then
        local p, rel, rp, x, y = Point(holder)
        if p then r.center = { p, rel or holder:GetParent(), rp, x, y } end
    end
    r.fit = v
    if not v then Fit.Lost(holder, r.en, r.ukW, room, r.enW) end   -- why, with its numbers (lesson 108)
    Show(holder, r, true)
end
local function OnShow(holder)
    local r = rec[holder]
    if r and r.fit == nil then r.tries = 0 Later(holder, r) end
end
Later = function(holder, r)
    if r.timer or not (C_Timer and C_Timer.After) then return end
    if r.tries >= TRIES then
        if not r.hooked and type(holder.HookScript) == "function" then
            r.hooked = pcall(holder.HookScript, holder, "OnShow", function(f) U.SafeCall(OnShow, f) end)
        end
        return
    end
    r.tries, r.timer = r.tries + 1, true
    C_Timer.After(r.tries == 1 and 0 or RETRY, function() r.timer = false U.SafeCall(Settle, holder) end)
end

local function Mark(t, holder, parent, text, big, small, color, template)
    if not U.CanRead(holder) or type(text) ~= "string" or News(parent) then return end
    local uk = W.Translate(text)
    if type(uk) ~= "string" or uk == "" then return end
    local r = { letters = Pieces(holder), args = { big, small, color, template }, uk = uk, t = t, en = text,
        enW = Num(holder, "GetWidth"), tries = 0 }
    rec[holder] = r
    Show(holder, r, ns.WordsWanted())
    Later(holder, r)
end

local function Finish(t, parent, text, big, small, color, template, ok, ...)
    depth = depth - 1
    if not ok then error((...), 0) end              -- its own error, on to its caller
    local done, err = pcall(Mark, t, (...), parent, text, big, small, color, template)
    if not done then Fail(err) end
    return ...
end

-- Our wrap over `under` (a function not of ours) on the table of record t.
local function Make(t, under)
    local m = { t = t, under = under }
    local function Wrap(parent, text, big, small, color, template, ...)
        -- off, or back in us through a wrapper set after ours: its own function, once (never a loop)
        if depth > 0 or not ns.On() then
            return t.base(parent, text, big, small, color, template, ...)
        end
        depth = depth + 1                           -- its English title, always; its own errors are its own
        return Finish(t, parent, text, big, small, color, template, pcall(m.under, parent, text, big, small, color, template, ...))
    end
    mine[Wrap], t.by[under] = m, Wrap
    return Wrap
end

-- On, held, off: every title we know shows ours only while words are wanted.
function C.Sync()
    local ours = ns.WordsWanted()
    for holder, r in pairs(rec) do
        local ok, err = pcall(Show, holder, r, ours)
        if not ok then Fail(err) end
        if ours and r.fit == nil and not r.bad then r.tries = 0 Later(holder, r) end   -- its room not read yet
    end
end

function C.Install()
    local ui = UI()
    if not ns.On() or type(ui) ~= "table" then return end
    local cur, t = ui.SmallCaps, T[ui]
    local m = mine[cur]
    if m then                                       -- ours on top (let go of by a wrapper, or a copy of a table we wrapped)
        if not t then T[ui] = m.t end
    elseif type(cur) == "function" then             -- never a function of ours as its own (a loop: stack overflow)
        if not t then t = { by = {} } T[ui] = t end
        if not t.base or not t.inside then t.base = cur end
        t.inside = true
        ui.SmallCaps = t.by[cur] or Make(t, cur)
    else
        return
    end
    C.Sync()
end

-- Every table we wrapped: what was right under ours back where ours is on top; a wrapper set after ours stays
-- (lesson 23). Its chain is free of ours again only when its own function is back on top.
function C.Remove()
    for _, t in pairs(T) do t.inside = false end
    for tbl, t in pairs(T) do                       -- a copy of a table shares its record: any one still holding ours
        local m = mine[tbl.SmallCaps]
        if m then
            tbl.SmallCaps = m.under
        end
        if tbl.SmallCaps ~= t.base then t.inside = true end
    end
    for holder, r in pairs(rec) do pcall(Show, holder, r, false) end
end

C.Ours = function(fn) return mine[fn] ~= nil end    -- for the checks (tools/harness/flow_ofa_pets.lua)
