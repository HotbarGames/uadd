-- UADD name cells: a module marks a text of its own as "holds a game name", and the core does the rest (Names.lua
-- reads the name; local/names-core.md "Results"). The per-text state is Walk.lua's.
--   U.NameCell(fs, kinds, opts) -> true: fs (a FontString, or a Button: its label) holds a game name from now on
--   U.NameSync(key)             the module went on or off: each of its cells as it should be now (call it in both)
--   U.NameShown(fs)             { en, uk } while ours shows (for the checks)
-- opts: key (the module's /uadd key: U.Fault, on and off per module; required), On() (true while the module is on;
-- default: not turned off for errors), Wanted() (optional: true while ours should show), names (U.NameText's opts).
-- Give the same opts and kinds each call (a kinds string, or one table kept): then a call again only reads the text.
--   * SetText and SetFormattedText hooked once per text (lesson 12), only while on (lesson 37); a Button's own
--     SetText too (lesson 70). Each text keeps its last English and answer: the same text asks nothing again.
--   * Ours: UADD's Cyrillic font through U.CyrFix, read back from the text (lessons 2, 45, 46); its own font back
--     by U.CyrUnfix after the English (lesson 18). Box guard and glue watch on each text of ours (lessons 39, 51).
--   * Off and the hold key: the English back only while ours shows (lesson 23); held, the English stays in our font,
--     off gives the font back (U.FontsForced, lesson 32); built while held, ours on release (lesson 71).
--   * "Not now": asked again every 3 s, at most 10 times, never in combat (lessons 34, 36, 40).
--   * Any error: reported, counted for the module (U.Fault: lesson 19), the English left.

local U = UADD
local find = string.find
local CYR = "[\208-\210]"
local weak = { __mode = "k" }
local cells = setmetatable({}, weak)      -- FontString -> { key, kinds, On, Wanted, opts, spec }
local rec = setmetatable({}, weak)        -- FontString -> { en, uk } while ours shows
local last = setmetatable({}, weak)       -- FontString -> { en, uk or false }: its last answer
local kept = setmetatable({}, weak)       -- FontString -> its own font (U.CyrFix, U.CyrUnfix)
local hooked = setmetatable({}, weak)     -- FontStrings and Buttons with our hooks
local waits = setmetatable({}, weak)      -- FontString -> { en, n, timer }: a "not now" asked again
local byKey = {}                          -- module key -> its FontStrings (weak)
local busy, fixing, origHook = false, false, false
local RETRY, TRIES = 3, 10                -- a "not now" asked again every 3 s, at most 10 times (lesson 40)
local GL = U.Glue or { Real = function(_, t) return t end, Busy = function() end, Watch = function() end }

local forget = U.NameForget
function U.NameForget()                   -- every kept answer goes, the texts' too
    if forget then forget() end
    for fs in pairs(last) do last[fs] = nil end
end

local function Fault(c, err)
    pcall(U.ReportError, tostring(err))
    if c and c.key and U.Fault then pcall(U.Fault, c.key, err) end
end
local function Wanted(c)
    if U.originalShown then return false end
    local ok, on = pcall(c.Wanted or c.On)
    return ok and on and true or false
end
local function Text(fs)
    local ok, t = pcall(fs.GetText, fs)
    if not ok then return nil, false end
    return GL.Real(fs, U.Plain(t)), true
end
local function Put(fs, t, c)                              -- what shows counts, not whether it threw (lesson 26)
    busy = true
    local ok, err = pcall(fs.SetText, fs, t)
    busy = false
    if not ok then Fault(c, err) end
    return Text(fs) == t
end

local English
local function Font(fs, c)                                -- UADD's Cyrillic font, read back (lessons 2, 45)
    fixing = true
    local ok, yes = pcall(U.CyrFix, fs, kept)
    fixing = false
    if not ok then Fault(c, yes) return false end
    if yes then
        pcall(U.BoxWatch, fs, English)
        pcall(GL.Watch, fs, c.key)                        -- glue our file lacks, swapped (lesson 51)
    end
    return yes == true
end
local function Unfont(fs, c)                              -- the English first, then its own font (held: ours stays)
    if not kept[fs] then return end
    fixing = true
    local ok, err = pcall(U.CyrUnfix, fs, kept)
    fixing = false
    if not ok then Fault(c, err) end
end
English = function(fs)                                    -- the box guard found boxes: the English again
    local r, c = rec[fs], cells[fs]
    rec[fs] = nil
    if r and Text(fs) == r.uk then Put(fs, r.en, c) end
    Unfont(fs, c)
end

local Later
local function Apply(fs)
    local c = cells[fs]
    if busy or not c then return end
    local t, ok = Text(fs)
    if not ok then return end
    local r = rec[fs]
    if not Wanted(c) then
        if r and t == r.uk then Put(fs, r.en, c) end      -- only while ours still shows (lesson 23)
        rec[fs] = nil
        return Unfont(fs, c)
    end
    if r and t == r.uk then
        if Font(fs, c) then return end
        Put(fs, r.en, c)                                  -- no Cyrillic font now: the English, never boxes
        rec[fs] = nil
        return Unfont(fs, c)
    end
    rec[fs] = nil
    if not t or t == "" then return Unfont(fs, c) end
    if find(t, CYR) then return end                       -- another's Ukrainian: its font stays Cyrillic (lesson 45)
    local l, uk, wait = last[fs], nil, nil
    if l and l.en == t then uk = l.uk or nil
    else
        uk, wait = U.NameText(t, c.kinds, c.opts)
        if not wait then last[fs] = { en = t, uk = uk or false } end
    end
    if not uk then
        if wait then Later(fs, t) end
        return Unfont(fs, c)
    end
    if Put(fs, uk, c) and Font(fs, c) then rec[fs] = { en = t, uk = uk } return end
    if Text(fs) ~= t then Put(fs, t, c) end
    Unfont(fs, c)
end
local function Run(fs)                                    -- any error: reported, counted, the English left (19)
    local ok, err = pcall(Apply, fs)
    if not ok then busy, fixing = false, false Fault(cells[fs], err) end
end

local function Retry(fs, t)
    if not cells[fs] or U.AfterCombat(function() Retry(fs, t) end) then return end   -- lesson 36
    if Text(fs) == t then Run(fs) end
end
Later = function(fs, t)
    local w = waits[fs]
    if not w or w.en ~= t then w = { en = t, n = 0 } waits[fs] = w end
    if w.timer or w.n >= TRIES or not (C_Timer and C_Timer.After) then return end
    w.n, w.timer = w.n + 1, true
    C_Timer.After(RETRY, function() w.timer = false pcall(Retry, fs, t) end)
end

local function OnSet(fs)
    local c = cells[fs]
    if not c or busy or GL.Busy() or (not rec[fs] and not kept[fs] and not Wanted(c)) then return end
    Run(fs)
end
local function OnFont(fs)                                 -- the addon set its font again: ours over it (lesson 32)
    local c = cells[fs]
    if fixing or busy or not c or not rec[fs] or not Wanted(c) then return end
    local ok, yes = pcall(Font, fs, c)
    if not (ok and yes) then Run(fs) end
end
local Label = U.WalkFrames and U.WalkFrames.Label or function() end
local function OnButton(b)
    local fs = Label(b)
    local c = fs and (cells[fs] or hooked[b])
    if type(c) ~= "table" then return end
    if not cells[fs] then U.NameCell(b, c.kinds, c.spec) end   -- a new label of the same button
    OnSet(fs)
end
local function Hook(o, fn, ...)                           -- once per object (lesson 12), only while on (lesson 37)
    local function on(x, ...)                             -- nothing of ours throws into the addon's call (lesson 49)
        local ok, err = pcall(fn, x, ...)
        if not ok then busy, fixing = false, false Fault(type(hooked[x]) == "table" and hooked[x] or cells[x], err) end
    end
    for i = 1, select("#", ...) do
        local m = select(i, ...)
        if type(o[m]) == "function" then pcall(hooksecurefunc, o, m, on) end
    end
end

local function Original(show)                             -- the hold key: the English where ours shows, ours again
    for fs in pairs(cells) do if rec[fs] or (not show and hooked[fs]) then Run(fs) end end
end

function U.NameCell(fs, kinds, opts)
    opts = type(opts) == "table" and opts or {}
    local key = type(opts.key) == "string" and opts.key or nil
    if not key or type(fs) ~= "table" or not U.NameKinds(kinds) then return false end
    local okK, kind = pcall(function() return fs:GetObjectType() end)
    local btn = okK and (kind == "Button" or kind == "CheckButton") and fs or nil
    if btn then fs = Label(btn) end
    if type(fs) ~= "table" or type(fs.SetText) ~= "function" or type(fs.GetText) ~= "function" then return false end
    local okL, locked = pcall(U.Locked, fs)
    if not okL or locked then return false end            -- a menu row (lesson 38)
    local c = cells[fs]
    btn = btn or c and c.btn                              -- its button: hooked once on too (NameSync)
    if not (c and c.spec == opts and c.kinds == kinds and c.btn == btn) then   -- the same call again: no new table
        if c and byKey[c.key] then byKey[c.key][fs] = nil end
        c = { key = key, kinds = kinds, opts = opts.names, spec = opts, btn = btn, Wanted = opts.Wanted,
            On = type(opts.On) == "function" and opts.On or function() return not U.IsTurnedOff(key) end }
        cells[fs] = c
        byKey[key] = byKey[key] or setmetatable({}, weak)
        byKey[key][fs] = true
    end
    if not origHook then origHook = true U.OnOriginal(Original, "UADD names") end
    local okO, on = pcall(c.On)
    if okO and on then
        if btn and not hooked[btn] then hooked[btn] = c Hook(btn, OnButton, "SetText", "SetFormattedText") end
        if not hooked[fs] then
            hooked[fs] = true
            Hook(fs, OnSet, "SetText", "SetFormattedText")
            Hook(fs, OnFont, "SetFontObject")
        end
    end
    Run(fs)
    return true
end

local function Sync(key)
    for fs in pairs(byKey[key] or {}) do
        local c = cells[fs]
        local ok, on = pcall(c.On)
        if ok and on then U.NameCell(fs, c.kinds, c.spec) else Run(fs) end
    end
end
-- Off gives each font back also while the key is held (U.FontsForced, lesson 32); on keeps the key's rule.
function U.NameSync(key)
    if type(key) ~= "string" then return end
    local any = next(byKey[key] or {})
    local c = any and cells[any]
    local ok, on = pcall(c and c.On or function() end)
    if ok and on then pcall(Sync, key) else pcall(U.FontsForced, Sync, key) end
end
function U.NameShown(fs) return rec[fs] end
