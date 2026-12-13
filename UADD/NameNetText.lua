-- UADD.NameNet, reading a text (NameNet.lua holds the net, its walk and its public calls): a shown text's
-- colour codes out, its parts split at the marks that glue two texts, each part asked of the name routes,
-- and a short frame path for the note; then the memo of texts asked and names noted (N.Look, N.Check). Loads
-- right after NameNet.lua; NameNet.lua calls these at run time.

local U = UADD
local F = U.WalkFrames
local N = U.NameNet
local stats = N.stats

local find, sub, gsub, lower = string.find, string.sub, string.gsub, string.lower
local CYR = "[\208-\211]"
-- Marks that glue two texts into one line: split there (plain find, lesson 22).
local JOIN = { "\n", " - ", " \226\128\148 ", " \226\128\147 ", " \194\183 ", " \226\128\162 ", " / ", " | ",
    ", ", ": ", "; ", "  ", "(", ")", "[", "]", " x " }

-- ── Reading a text ────────────────────────────────────────────────────────────────────────────

local function Trim(s) return (gsub(s, "^%s+", ""):gsub("%s+$", "")) end

-- Colour codes and pictures out; a link becomes its shown text ("[Linen Cloth]").
local function Strip(t)
    if not find(t, "|", 1, true) then return t end
    t = gsub(t, "|c%x%x%x%x%x%x%x%x", "")
    t = gsub(t, "|cn[%w_]*:", "")
    t = gsub(t, "|r", "")
    t = gsub(t, "|[TA][^|]*|[ta]", "")
    t = gsub(t, "|H[^|]*|h([^|]*)|h", "%1")
    return t
end
N.Strip = Strip

-- A count, a number or a "0/6" at either end goes; so does an end mark ("Linen Cloth x20" -> "Linen Cloth").
local function Clean(p)
    p = Trim(p)
    p = gsub(p, "^[%d/,.]+[xX]?%s+", "")
    p = gsub(p, "^[xX]%d+%s+", "")
    p = gsub(p, "%s+[xX]?%d[%d/,.]*$", "")
    p = gsub(p, "[%.!?:;,]+$", "")
    return Trim(p)
end

-- Worth asking: 2 to MAX_PART bytes, a capital first, 2 letters, no Ukrainian, nothing a route must not get
-- (lesson 25: no [ ( | line break or edge spaces).
local function Askable(p)
    return #p >= 2 and #p <= N.MAX_PART and find(p, "^%u") and find(p, "%a%a") and not find(p, CYR)
        and not find(p, "[%[%(|\n]") and true or false
end

-- The texts to ask for one line: the whole line, then its parts (at most MAX_PARTS), each once.
local function Parts(t)
    local list = { t }
    for j = 1, #JOIN do
        local mark, out = JOIN[j], {}
        for i = 1, #list do
            local x, from = list[i], 1
            while true do
                local a, b = find(x, mark, from, true)
                if not a then out[#out + 1] = sub(x, from) break end
                out[#out + 1] = sub(x, from, a - 1)
                from = b + 1
            end
        end
        list = out
    end
    local seen, parts = {}, {}
    local whole = Clean(t)
    if Askable(whole) then seen[whole] = true parts[1] = whole end
    for i = 1, #list do
        local p = Clean(list[i])
        if not seen[p] and Askable(p) then
            seen[p] = true
            parts[#parts + 1] = p
            if #parts > N.MAX_PARTS then break end
        end
    end
    return parts
end
N.Parts = Parts

-- The kind of game name `p` is ("item", "npc", ...), when a route gives Ukrainian; else nil and "wait".
-- The Text route also knows the game's own UI words ("Level", "Close"): there only two capitalised words
-- or more count (a quest title), so one UI word is no hit.
local function Ask(p)
    local L = U.UALL
    if type(L) ~= "table" then return nil end
    local waited, title = false, find(p, "^%u%S*%s+%u") ~= nil
    for i = 1, #N.KINDS do
        local fn = L[N.KINDS[i]]
        if type(fn) == "function" and (title or N.KINDS[i] ~= "Text") then
            stats.asks = stats.asks + 1
            local ok, ua, wait = pcall(fn, p)
            if ok and type(ua) == "string" and ua ~= p and find(ua, CYR) then return lower(N.KINDS[i]) end
            if ok and wait then waited = true end
        end
    end
    return nil, waited
end
N.Ask = Ask

local function Parent(o)
    local ok, p = pcall(function() return o.GetParent and o:GetParent() end)
    return ok and type(p) == "table" and p or nil
end
N.Parent = Parent

-- The field of `parent` that holds `o` (its parentKey), looking at 100 fields at most.
local function KeyIn(parent, o)
    local n = 0
    for k, v in pairs(parent) do
        if v == o and type(k) == "string" then return k end
        n = n + 1
        if n >= 100 then return nil end
    end
end

-- A short path to a FontString: the nearest named frame, then the parentKeys down to it ("WTWFrame.list.Text").
function N.Path(o)
    local out, n = {}, 0
    while type(o) == "table" and n < 6 do
        local name = F.Name(o)
        if name then out[#out + 1] = name break end
        local parent = Parent(o)
        out[#out + 1] = parent and KeyIn(parent, o) or F.Kind(o) or "?"
        o, n = parent, n + 1
    end
    local s, t = {}, #out
    for i = t, 1, -1 do s[#s + 1] = out[i] end
    s = table.concat(s, ".")
    return #s > 120 and sub(s, -120) or s
end

-- ── Asking a text and noting its names (the walk in NameNet.lua calls N.Look) ───────────────────

local checked, checkedN = {}, 0                     -- text -> true: asked, nothing more to note
local last = setmetatable({}, { __mode = "k" })     -- FontString -> its last text looked at
local noted, notedN = {}, 0                         -- key .. name -> true: noted this session
-- A text the step's budget stopped half asked: its FontString, text, pass and parts asked (cutI); cutNow: that
-- FontString until NameNet.lua's Visit takes it (N.Cut) and reads it there again next step. N.stopAt: the step's
-- budget ends then (NameNet.lua Work; huge: no cut, as out of a step and on tooltip lines).
local cutFs, cutT, cutPass, cutI, cutNow, cutW = nil, nil, nil, 0, nil, false   -- cutW: a part before the cut waited
N.stopAt = math.huge

-- True when the text on region `r` was just cut (asked: the cut is taken).
function N.Cut(r)
    local c = cutNow
    cutNow = nil
    return c ~= nil and c == r
end

-- A frame Visit left with its budget spent goes on next step from a region, by its index. The frame's list is read
-- again then, and may have changed (a row added or gone before it): N.Mark keeps the region at that index, and
-- N.Resume finds it again in the new list (one compare when nothing moved), else keeps the index.
local markR
function N.Mark(regions, i) markR = regions[i] return i end
function N.Resume(regions, at)
    local r = markR
    markR = nil
    if r == nil or regions[at] == r then return at end
    for i = 1, #regions do if regions[i] == r then return i end end
    return at
end

local function Memo(t)
    if checkedN >= N.MEMO then wipe(checked) checkedN = 0 end
    checked[t], checkedN = true, checkedN + 1
    return true
end

-- A name noted for a module this session: not noted again (its frame path is worked out once).
local function PathOf(o)
    local ok, p = pcall(N.Path, o)
    return ok and type(p) == "string" and p or "?"
end
local function Note(key, name, kind, plain, fs, tip)
    local k = key .. "\1" .. name
    if noted[k] then return end
    if notedN >= N.MEMO then wipe(noted) notedN = 0 end
    noted[k], notedN = true, notedN + 1
    stats.hits = stats.hits + 1
    if not U.MissedName then return end
    local path = PathOf(fs)
    U.MissedName(key, name, { k = kind, w = name ~= plain and plain or nil,
        p = tip and (path .. " < " .. PathOf(tip)) or path })
end

-- Asks each part of text `t` (module `key`, shown on `fs`); true when done, false when a route said "wait".
-- Past the step's budget it stops after a part (false, cutNow = fs): the next step goes on with part `floor` + 1 (the
-- parts before it are not asked again: a "wait" answer is never cached), so it moves on; a wait before the cut holds.
local function Check(key, t, fs, tip, floor)
    if checked[t] then return true end
    floor = floor or 0
    if floor == 0 then stats.texts = stats.texts + 1 end
    if #t > N.MAX_TEXT or not find(t, "%a%a") then return Memo(t) end
    local plain = Strip(t)
    local parts, waited = Parts(plain), floor > 0 and cutW or false
    local n = #parts
    for i = floor + 1, n do
        local kind, wait = Ask(parts[i])
        if kind then Note(key, parts[i], kind, plain, fs, tip)
        elseif wait then waited = true end
        if i < n and N.stopAt ~= math.huge and debugprofilestop() >= N.stopAt then
            cutFs, cutT, cutPass, cutI, cutNow, cutW = fs, t, stats.passes, i, fs, waited
            return false
        end
    end
    if waited then return false end
    return Memo(t)
end
N.Check = Check

-- One shown text (a region or a tooltip line; NameNet.lua calls it under pcall). A text asked on after a cut
-- (the same FontString and text) was handed to the watch already this pass.
function N.Look(key, fs, tip)
    local t = U.Plain(fs:GetText())
    if not t or t == "" then return end
    local floor = 0
    if cutFs == fs then
        if t == cutT and cutPass == stats.passes then floor = cutI end
        cutFs = nil
    end
    if floor == 0 then
        if N.Watch then N.Watch(key, fs, t) end       -- the passive watch (Watch.lua): boxes, English, cut, halves
    end
    if last[fs] == t then return end
    if floor == 0 then stats.strings = stats.strings + 1 end
    if Check(key, t, fs, tip, floor) then last[fs] = t end
end

-- N.Reset (NameNet.lua): every text is read and asked again. N.Kept: texts in the memo.
function N.Forget()
    wipe(checked) checkedN = 0
    wipe(noted) notedN = 0
    for fs in pairs(last) do last[fs] = nil end
    cutFs, cutNow = nil, nil
end
function N.Kept() return checkedN end
