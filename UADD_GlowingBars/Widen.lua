-- UADD - Glowing Bars: buttons and checkbox rows (their click area) sized once from the English's width (tabs, link
-- buttons, 30 + a label): widened by what ours adds, back to their own width when the English is back (lessons 48, 5,
-- 106). Never in combat (its windows close in combat). Screen.lua's walker notes each text it makes ours (Note,
-- NoteRow) and asks for a pass (Queue) on each change. Split out of Screen.lua for the size budget.

local _, ns = ...
local U = UADD

local Z = {}
ns.Widen = Z

local find = string.find

-- ── Buttons sized once from the English ─────────────────────────────────────────────────────────
-- base[button] = { w = its width, en = its English's width }, read once, while the English still shows (Lookup runs
-- before ours goes on). Only a button the addon fitted to its text: width = text + 20..42, or its tabs' 64 minimum.
local base = setmetatable({}, { __mode = "k" })
local queued = false

local function Num(v)
    if U.Secret and U.Secret(v) then return nil end     -- lesson 98 again: a secret number is no width
    return type(v) == "number" and v or nil
end

local function Note(fs)
    local okP, b = pcall(fs.GetParent, fs)
    if not okP or type(b) ~= "table" or base[b] ~= nil or type(b.GetFontString) ~= "function" then return end
    local okL, label = pcall(b.GetFontString, b)
    if not okL or label ~= fs then return end
    local okW, w = pcall(b.GetWidth, b)
    local okE, en = pcall(fs.GetStringWidth, fs)
    w, en = okW and Num(w), okE and Num(en)
    if not w or not en or en <= 0 then base[b] = false return end
    local pad = w - en
    base[b] = ((pad >= 20 and pad <= 42) or w == 64) and { w = w, en = en } or false
end

-- ── Checkbox rows sized once from the English ───────────────────────────────────────────────────
-- Its checkbox row (the label's parent, holding the check) is as wide as HIT + the label, measured once: the click
-- area. rows[frame] = { fs = label, w = its own width, en = the English's width }. A label seen before the addon
-- measured ours (hooked at birth) waits in wait[fs] for a frame as wide as HIT + ours: its own width is HIT + English.
local HIT = 30
local CYR = "[\208\209][\128-\191]"
local rows = setmetatable({}, { __mode = "k" })
local wait = setmetatable({}, { __mode = "k" })
local looked = setmetatable({}, { __mode = "k" })

-- The frames a label's hit width may be set on: the checks beside it and its parent when that holds a check.
local function HitFrames(fs)
    local okP, p = pcall(fs.GetParent, fs)
    if not okP or type(p) ~= "table" then return nil end
    local list = {}
    for _, c in ipairs(U.Children(p)) do
        local ok, kind = pcall(c.GetObjectType, c)
        if ok and kind == "CheckButton" then list[#list + 1] = c end
    end
    if #list == 0 then return nil end
    list[#list + 1] = p
    return list
end

local function Match(list, width)
    for _, f in ipairs(list) do
        local ok, w = pcall(f.GetWidth, f)
        w = ok and Num(w)
        if w and rows[f] == nil and math.abs(w - width) < 0.5 then return f, w end
    end
end

-- Read once, while the English shows (a label already ours is tried at its next English).
local function NoteRow(fs)
    if looked[fs] then return end
    local t = U.Plain(fs:GetText())
    if not t or find(t, CYR) then return end
    looked[fs] = true
    local list = HitFrames(fs)
    local en = list and Num(fs:GetStringWidth())
    if not en or en <= 0 then return end
    local f, w = Match(list, HIT + en)
    if f then rows[f] = { fs = fs, w = w, en = en } else wait[fs] = { list = list, en = en } end
end

-- The width a frame wants now: its own, plus what ours adds while ours shows.
local function Want(fs, r)
    local t = U.Plain(fs:GetText())
    if t and find(t, CYR) then
        local uk = Num(fs:GetStringWidth())
        if uk and uk > r.en then return r.w + (uk - r.en) end
    end
    return r.w
end

local function Near(a, b) return b ~= nil and math.abs(a - b) <= 0.5 end

local function WidenRows()
    for fs, q in pairs(wait) do
        pcall(function()
            local t = U.Plain(fs:GetText())
            local uk = t and find(t, CYR) and Num(fs:GetStringWidth())
            local f = uk and Match(q.list, HIT + uk)
            if f then rows[f] = { fs = fs, w = HIT + q.en, en = q.en } wait[fs] = nil end
        end)
    end
    for f, r in pairs(rows) do
        pcall(function()
            local want, now = Want(r.fs, r), Num(f:GetWidth())
            if not now or Near(now, want) then return end
            if not Near(now, r.w) and not Near(now, r.set) then     -- the addon laid it out again: read it anew
                rows[f], looked[r.fs] = nil, nil
                return
            end
            f:SetWidth(want)
            r.set = want
        end)
    end
end

local function Widen()
    queued = false
    if U.AfterCombat(Widen) then return end
    for b, r in pairs(base) do
        if r then
            pcall(function()
                local want, now = Want(b:GetFontString(), r), Num(b:GetWidth())
                if now and math.abs(now - want) > 0.5 then b:SetWidth(want) end
            end)
        end
    end
    WidenRows()
end
local function Queue()
    if queued then return end
    queued = true
    if C_Timer and C_Timer.After then C_Timer.After(0, Widen) else Widen() end
end

Z.Note, Z.NoteRow, Z.Widen, Z.Queue = Note, NoteRow, Widen, Queue
