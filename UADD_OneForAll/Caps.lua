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
local Fit = ns.Fit                                  -- Fit.lua, loaded before: a twin wider than its English stays English
local C = {}
ns.Caps = C

local KEY = "oneforall"
-- UI table -> { base = its own SmallCaps (never one that leads back into ours), by = { [under] = our wrap over it },
-- inside = a wrap of ours may be in its chain }; mine: our wrap -> { t = its record, under = the function it calls }.
-- Plain tables: frames live for the session anyway, its few UI tables and our few wraps with them.
local T, mine = {}, {}
local depth = 0
local rec = {}                                      -- holder -> { letters = {fs...}, args = {...}, uk =, twin =, bad = }
local kept = {}                                     -- U.CyrFix records of the twins' pieces
local NEWS = { "WhatsNew", "NewsShot" }            -- its news window (Screen.lua SKIP_PREFIX): never ours

local function UI() local F = rawget(_G, "OneForAll") return type(F) == "table" and rawget(F, "UI") or nil end

local function Fail(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
end

local function News(f)
    for _ = 1, 8 do
        if type(f) ~= "table" or type(f.GetName) ~= "function" then return false end
        local name = f:GetName()
        if type(name) == "string" then
            for i = 1, #NEWS do if name:find(NEWS[i], 1, true) then return true end end
        end
        f = f:GetParent()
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

-- Its list's column heads (UI/Dungeons.lua headerCol, 6.13.0: a Button as wide as its column, one title in it, a sort
-- arrow of 16 beside some; the owner's shot of 2026-12-11: "Dungeon", "Key", "Quests", "Prepare" stayed English, each
-- wider in ours than its English). Ours fits within the column with room for an arrow, so its long-name step (a
-- smaller title when one runs past its column) never makes ours smaller (lesson 5).
local ARROW, PAD = 16, 4
local function Head(holder, w)
    local ok, p = pcall(holder.GetParent, holder)
    if not ok or type(p) ~= "table" or type(p.GetObjectType) ~= "function" or p:GetObjectType() ~= "Button" then
        return false
    end
    local pw = tonumber(p:GetWidth())
    return pw ~= nil and pw > 0 and w + ARROW <= pw - PAD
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
    local pre = Fit.Sum(pieces)
    for _, fs in ipairs(pieces) do
        if not U.CyrFix(fs, kept) then r.bad = true return nil end
    end
    -- lesson 5: its gaps and its pieces as our font draws them, against the English it replaces; wider: the English,
    -- unless it is a column head with room for ours (Head)
    local w = twin:GetWidth() - pre + Fit.Sum(pieces)
    if Fit.Wider(w, holder:GetWidth()) then
        if not Head(holder, w) then r.bad = true return nil end
        r.enW, r.ukW = holder:GetWidth(), w
    end
    r.twin = twin
    return twin
end

-- One title: ours (the twin shown, its English letters hidden) or its English (letters shown, the twin hidden). A
-- column head wider in ours: its holder as wide as the title shown (its layout reads it right after the call).
local function Show(holder, r, ours)
    local twin = ours and Twin(holder, r) or r.twin
    ours = ours and twin ~= nil
    for _, fs in ipairs(r.letters) do fs:SetShown(not ours) end
    if twin then twin:SetShown(ours) end
    if r.ukW then holder:SetWidth(ours and r.ukW or r.enW) end
end

local function Mark(t, holder, parent, text, big, small, color, template)
    if type(holder) ~= "table" or type(text) ~= "string" or News(parent) then return end
    local uk = W.Translate(text)
    if type(uk) ~= "string" or uk == "" then return end
    local r = { letters = Pieces(holder), args = { big, small, color, template }, uk = uk, t = t }
    rec[holder] = r
    Show(holder, r, ns.WordsWanted())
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
