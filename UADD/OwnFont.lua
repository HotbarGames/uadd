-- ── A text of ours on a font that had our letters and lost them (docs/LESSONS18.md lesson 114) ──────────────────
-- A text whose own font draws Cyrillic gets none of ours. An addon that then puts a Latin file on every font object
-- turns it into boxes, and the redraw of all modules (FontObject.lua Redraw) waits for the fight's end, or up to 10
-- minutes after many changes. So the core and the modules ask U.OwnCyr(fs) where they leave such a text as it is: true
-- when it draws Cyrillic, and the text is noted under its font object. U.OwnFonts, from U.FontTick once a second (a
-- fight too) and in the frame after a sweep, reads one file per object noted; only where that file lost its Cyrillic
-- are the object's texts looked at, and a Ukrainian one gets our font. EACH: texts whose object tells nothing (a game
-- family's member, a menu row, another file or size set by hand over it): SLICE of them a second, all of them (`all`)
-- while a redraw waits. Half of SLICE goes to the other noted texts, in turn (Turn). A font the addon sets on such a
-- text itself is seen at once: the text has the font hook (Hooks.lua; not a menu row, nor a tooltip's line).
--   * The work goes a little a frame (Step): LOOKS texts looked at, FIXES fonts set at most. The shown texts first, then
--     the hidden ones, so a closed window opens with no box.
--   * `lent` keeps the text's own font: it goes back within a second once the text shows no Cyrillic (off), or once its
--     own object draws it again; never while held (U.FontsKept). A module that saves the font meanwhile (U.SaveFont)
--     gets that record, and it is the module's.

local U = UADD

local SLICE, LOOKS, FIXES, EACH = 100, 400, 60, {}
local CYR = "[\208\209\210][\128-\191]"
local weak = { __mode = "k" }
local byObj, noted, lent = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
local rounds = { [true] = { at = 0 }, [false] = { at = 0 } }     -- the texts of EACH, the others; how far the looks came
local late = setmetatable({}, weak)                   -- a secure frame's text given a file by hand in a fight: after it
local draws = {}                                      -- object -> it has Cyrillic, read once a frame
local shown, hidden = { at = 0, n = 0 }, { at = 0, n = 0 }     -- the texts to look at now
local queued, running = {}, false                     -- text -> the list it is in; Step goes on next frame

local function Low(path) return type(path) == "string" and (path:gsub("/", "\\"):lower()) or nil end

local function Note(fs, key)
    local old = noted[fs]
    if old == key then return end
    if old and byObj[old] then byObj[old][fs] = nil end
    noted[fs] = key
    if not key then late[fs] = nil return end
    byObj[key] = byObj[key] or setmetatable({}, weak)
    byObj[key][fs] = true
    if U.Hooks then U.Hooks.Font(fs) end
end

function U.OwnCyr(fs)
    local file, size = fs:GetFont()
    if not U.IsCyrFont(file) then return false end
    if U.FontHand(fs) then return true end            -- our file by hand: no object's change reaches it
    local o
    if not U.Locked(fs) then                          -- a menu row (lesson 38): no read of its object
        o = fs.GetFontObject and fs:GetFontObject() or nil
        if type(o) == "string" then o = rawget(_G, o) end
        if U.OurObject(o) or U.FontBase(o) ~= o then return true end
        if type(o) == "table" and o.GetFont then      -- its own file or size by hand: the object tells nothing of it
            local p, at = o:GetFont()
            if Low(p) ~= Low(file) or math.abs((tonumber(at) or 0) - (tonumber(size) or 0)) >= 0.5 then o = nil end
        else
            o = nil
        end
    end
    Note(fs, o or EACH)
    return true
end

-- The record of a text the core lent our font to, for the module that saves its font now (Font.lua U.SaveFont).
function U.FontLent(fs)
    local was = lent[fs]
    if not was then return nil end
    lent[fs] = nil
    return U.FontOursOn(fs) and was or nil
end

-- A forbidden or secure frame's text waits for the fight's end (lesson 57). Never asked of a menu row (lesson 38).
local function Waits(fs)
    if U.Locked(fs) or not (InCombatLockdown and InCombatLockdown()) then return false end
    local p, F = fs:GetParent(), U.WalkFrames
    return F.Forbidden(p) or F.Protected(p)
end

local function Draws(o)
    if draws[o] == nil then draws[o] = U.IsCyrFont((o:GetFont())) end
    return draws[o]
end

-- Reads only: true when fs has Ukrainian in a file without Cyrillic, and may be changed now.
local function Boxed(fs, key)
    if U.IsCyrFont((fs:GetFont())) then
        if key ~= EACH and not Draws(key) then        -- its module's font, another object, or a file by hand
            Note(fs, nil)
            U.OwnCyr(fs)                              -- noted anew, where its font is not ours
        end
        late[fs] = nil
        return false
    end
    local t = U.Plain(fs:GetText())
    if not t or not t:find(CYR) or key == EACH and not late[fs] and U.Glue.FamilyCyr(fs, t) then return false end
    return not Waits(fs)
end

-- Our font on fs, its own kept in `lent`. An addon's own hook on that text may put its file back inside our call: then
-- by hand (U.Hooks.ByHand; only a text the font hook may go on, never a tooltip's line).
local function Lend(fs)
    Note(fs, nil)
    if U.CyrFix(fs, lent) then return true end
    local H = U.Hooks
    if not (H and H.Hooked(fs)) or U.BoxBad(fs) then return false end
    local was = U.SaveFont(fs)
    was.byhand = true
    if not H.ByHand(fs) then return false end
    lent[fs] = was
    return true
end

local function Fix(fs)
    if not Lend(fs) then U.BoxGiveUp(fs) end          -- no font of ours took: its English (lesson 45)
end

-- The font hook (Hooks.lua Again): the addon set a font without Cyrillic on fs (`hand`: a file by hand). A text of this
-- file gets ours in the same call, with its record. Returns: one of this file's; it waits for the fight's end.
function U.OwnHand(fs, hand)
    local was = lent[fs]
    if not (noted[fs] or was) then return false, false end
    if Waits(fs) then late[fs] = hand and true or nil return true, true end
    if not (hand and was and U.Hooks.Same(fs, was) and U.Hooks.ByHand(fs)) then Lend(fs) end
    return true, false
end

-- The box guard (BoxGuard.lua Repair) found boxes on fs: a text of this file gets our font with its record, so its own
-- comes back later. True: it was one of this file's, whatever came of it.
function U.OwnRepair(fs)
    if not (noted[fs] or lent[fs]) then return false end
    Note(fs, nil)
    U.CyrFix(fs, lent)
    return true
end

-- A text ours was lent to: its own font back once it shows no Cyrillic, or once the object it followed draws it again
-- (then at the size that object has now). True: given back.
local function GiveBack(fs, was)
    if U.FontsKept(fs) or Waits(fs) then return false end
    local o, t = was.object, fs:GetText()
    if type(o) == "table" and o.GetFont and not (was.own or was.byhand) and Draws(o) then
        was.path, was.size, was.flags = o:GetFont()
    elseif U.Secret(t) or type(t) == "string" and t:find(CYR) then
        return false
    end
    U.CyrUnfix(fs, lent)
    if not lent[fs] then U.OwnCyr(fs) end             -- noted again while it draws
    return true
end

local function Try(fn, ...)
    local ok, yes = pcall(fn, ...)
    if not ok then pcall(U.ReportError, tostring(yes)) end
    return ok and yes
end

local function Put(q, fs)
    if queued[fs] == shown or queued[fs] == q then return end
    queued[fs], q.n = q, q.n + 1
    q[q.n] = fs
end
local function Take(q)
    if q.at >= q.n then q.at, q.n = 0, 0 return nil end
    q.at = q.at + 1
    local fs = q[q.at]
    q[q.at] = nil
    if queued[fs] == q then queued[fs] = nil end
    return fs
end

-- One text of the lists; `late`: a hidden one too. True: its font was set.
local function One(fs, late)
    if lent[fs] then
        if U.FontOursOn(fs) then return GiveBack(fs, lent[fs]) end
        lent[fs] = nil                                -- another font since: that one is its own
        Note(fs, EACH)
    end
    if not noted[fs] or not Boxed(fs, noted[fs]) then return false end
    local v = fs:IsVisible()
    if not late and not U.Secret(v) and not v then Put(hidden, fs) return false end
    Fix(fs)
    return true
end

local function Step()
    draws = {}                                        -- the font may have changed since the last frame
    local looks, fixes, after = 0, 0, C_Timer and C_Timer.After
    while not after or looks < LOOKS and fixes < FIXES do
        local fs = Take(shown)
        local late = not fs
        fs = fs or Take(hidden)
        if not fs then running = false return end
        looks = looks + 1
        if Try(One, fs, late) then fixes = fixes + 1 end
    end
    running = true
    after(0, Step)
end

-- The next `n` noted texts of EACH (`each`) or of the others: one of those may have its object's own file set by hand,
-- which nothing tells, and then a Latin one. Returns how many of `n` were not needed.
local function Turn(each, n)
    local r = rounds[each]
    if r.at >= #r then
        r = { at = 0 }
        for fs, key in pairs(noted) do if (key == EACH) == each then r[#r + 1] = fs end end
        rounds[each] = r
    end
    local from, to = r.at, math.min(r.at + n, #r)
    for i = from + 1, to do Put(shown, r[i]) end
    r.at = to
    return n - (to - from)
end

function U.OwnFonts(all)
    draws = {}
    for o, set in pairs(byObj) do
        if o ~= EACH and not Draws(o) or o == EACH and all then
            for fs in pairs(set) do Put(shown, fs) end
        end
    end
    local left = Turn(false, SLICE / 2)
    if not all then Turn(true, SLICE / 2 + left) end
    for fs in pairs(lent) do Put(shown, fs) end
    for fs in pairs(late) do Put(shown, fs) end
    if not running then Step() end
end
