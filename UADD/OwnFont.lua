-- ── A text of ours on a font that had our letters and lost them (docs/LESSONS18.md lesson 114) ──────────────────
-- A text whose own font draws Cyrillic gets none of ours. An addon that then puts a Latin file on every font object
-- turns it into boxes, and the redraw of all modules (FontObject.lua Redraw) waits for the fight's end, or up to 10
-- minutes after many changes. So the core and the modules ask U.OwnCyr(fs) where they leave such a text as it is: true
-- when it draws Cyrillic, and the text is noted under its font object. U.OwnFonts, from U.FontTick once a second (a
-- fight too) and in the frame after a sweep, reads one file per object noted; only where that file lost its Cyrillic
-- are the object's texts looked at, and a Ukrainian one gets our font. EACH: texts whose object tells nothing (a game
-- family's member, a menu row, another file or size set by hand over it): SLICE of them a second, all of them (`all`)
-- while a redraw waits. Half of SLICE goes to the other noted texts, in turn (Turn). A font the addon sets on such a
-- text itself is seen at once: the text has the font hook (Hooks.lua; not a menu row, nor a tooltip's line). So is one
-- set on an object noted here (OnObj, a hook on that object): its shown texts are ours in the same call.
--   * The work goes a little a frame (Step): LOOKS texts looked at, FIXES fonts set at most. The shown texts first, then
--     the hidden ones, so a closed window opens with no box; one opened meanwhile comes first (Opened). On screen a
--     box is worse than a slow frame: there and in the hook's call BURST fonts, all looked at (a real click: 273).
--     HID hidden ones too in that call (that click: 87), beside BURST: the addon may show their window later in it.
--   * `lent` keeps the text's own font: it goes back within a second once the text shows no Cyrillic (off), or once its
--     own object draws it again; never while held (U.FontsKept). A module that saves the font meanwhile (U.SaveFont)
--     gets that record, and it is the module's. A new font of the addon's makes it old (U.OwnNew, OwnFontNew.lua).
--   * A text with no Ukrainian yet when its font is Latin, or whose Latin font went back (`gave`): its next text (OnText).

local U = UADD
local Low, Try, Waits = U.OwnTools.Low, U.OwnTools.Try, U.OwnTools.Waits

local SLICE, LOOKS, FIXES, BURST, EACH = 100, 400, 60, 500, {}
local HID = 300
local CYR = "[\208\209\210][\128-\191]"
local weak = { __mode = "k" }
local byObj, noted, lent = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
local quiet, gave = setmetatable({}, weak), setmetatable({}, weak)     -- quiet: OnText hears its next text, no look till then
local rounds = { [true] = { at = 0 }, [false] = { at = 0 } }     -- the texts of EACH, the others; how far the looks came
local late = setmetatable({}, weak)                   -- a secure frame's text given a file by hand in a fight: after it
local draws = {}                                      -- object -> it has Cyrillic, read once a frame
local shown, hidden, queued, Put, Take = U.OwnTools.Queues()     -- the texts to look at now; text -> the list it is in
local running = false                                 -- Step goes on next frame
local had, OnObj, OnText = setmetatable({}, weak), nil, nil     -- object -> seen with Cyrillic of its own, and has our hook

-- An object with Cyrillic of its own now: seen, and hooked (once).
local function Seen(o)
    if had[o] then return end
    had[o] = true
    for _, m in ipairs({ "SetFont", "SetFontObject", "CopyFontObject" }) do
        if type(o[m]) == "function" then pcall(hooksecurefunc, o, m, function(x) OnObj(x) end) end
    end
end
-- Glue.lua FamilyCyr: such an object in a Latin file is no game family with a Cyrillic member.
function U.OwnLost(o) return had[o] == true end

local function Note(fs, key)
    local old = noted[fs]
    if old == key then return end
    if old and byObj[old] then byObj[old][fs] = nil end
    noted[fs] = key
    if not key then return end
    if key ~= EACH then Seen(key) end
    gave[fs], quiet[fs] = nil, nil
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

-- fs is on a Latin font of its own, with no font of ours: answered at its next Ukrainian text.
local function Gave(fs)
    Note(fs, nil)
    gave[fs] = U.OwnEar(fs, OnText) or nil
end

-- The font hook (Hooks.lua OnFont): the addon set a font on fs that needs none of ours. The record is old then, and that
-- font goes back at off. Our own file read back is no new font (lesson 48).
function U.OwnNew(fs)
    if not (lent[fs] or noted[fs]) or Low((fs:GetFont())) == Low(U.CyrFontPath()) or U.FontOurs(fs) then return end
    lent[fs] = nil
    if not U.OwnCyr(fs) then Gave(fs) end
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
    if not t or not t:find(CYR) then
        quiet[fs] = U.OwnEar(fs, OnText) or nil
        return false
    end
    if key == EACH and not late[fs] and U.Glue.FamilyCyr(fs, t, true) then return false end
    return not Waits(fs)
end

-- Our font on fs, its own kept in `lent`. An addon's own hook on that text may put its file back inside our call: then
-- by hand (U.Hooks.ByHand; only a text the font hook may go on, never a tooltip's line). `byhand`: its own file was set
-- so, and stays over any object of ours.
local function Lend(fs, byhand)
    Note(fs, nil)
    gave[fs] = nil
    if not byhand and U.CyrFix(fs, lent) then U.OwnFollow(fs, lent[fs]) return true end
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
    if not (noted[fs] or was or gave[fs]) then return false, false end
    if Waits(fs) then late[fs] = hand and true or nil return true, true end
    if hand and was and U.Hooks.Same(fs, was) and U.Hooks.ByHand(fs) then
        was.byhand = true                             -- ours went on by its object before: by path from now on
    else
        Lend(fs, type(hand) == "string")
    end
    return true, false
end

-- The box guard (BoxGuard.lua Repair) found boxes on fs: a text of this file gets our font with its record, so its own
-- comes back later. True: it was one of this file's, whatever came of it.
function U.OwnRepair(fs)
    if not (noted[fs] or lent[fs] or gave[fs]) then return false end
    Note(fs, nil)
    if U.CyrFix(fs, lent) then U.OwnFollow(fs, lent[fs]) end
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
    if not lent[fs] and not U.OwnCyr(fs) then Gave(fs) end     -- noted again while it draws
    return true
end

-- One text of the lists; `late`: a hidden one too. True: its font was set.
local function One(fs, late)
    if lent[fs] then
        if U.FontOursOn(fs) then return GiveBack(fs, lent[fs]) end
        lent[fs] = nil                                -- another font since: that one is its own
        Note(fs, EACH)
    end
    local key = noted[fs] or gave[fs] and EACH
    if not key or not Boxed(fs, key) then return false end
    local v = fs:IsVisible()
    if not late and not U.Secret(v) and not v then Put(hidden, fs) return false end
    Fix(fs)
    return true
end

local at, looks, fixes, hid, inside = -1, 0, 0, 0, false       -- the limits are for one frame, the hook and Step together
local Step
-- A window may open while its texts still wait among the hidden ones: what shows now gets ours before it is drawn.
local function Opened()
    for i = hidden.at + 1, hidden.n do
        local fs = hidden[i]
        if fixes >= BURST then return end
        if queued[fs] == hidden then
            local ok, v = pcall(fs.IsVisible, fs)
            if ok and not U.Secret(v) and v then
                queued[fs] = nil
                if Try(One, fs, true) then fixes = fixes + 1 end
            end
        end
    end
end
local function Soon() if not running and C_Timer and C_Timer.After then running = true C_Timer.After(0, Step) end end
local function Work(now)                            -- `now`: inside another addon's call
    draws = {}                                        -- the font may have changed since the last frame
    local after, t = C_Timer and C_Timer.After, GetTime()
    if t ~= at then at, looks, fixes, hid = t, 0, 0, 0 end
    if not now then Opened() end
    while not after or now and fixes < BURST or looks < LOOKS and fixes < FIXES do
        local fs = Take(shown)
        local late = not fs
        if late and now and after and hid >= HID then break end     -- the other hidden ones from the next frame on
        fs = fs or Take(hidden)
        if not fs then return end
        looks = looks + 1
        if Try(One, fs, late) then if late and now then hid = hid + 1 else fixes = fixes + 1 end end
    end
    Soon()
end
function Step()
    running, inside = false, true
    Try(Work, false)
    inside = false
end

-- A font was set on an object noted texts follow: when it has no Cyrillic now, the shown ones get ours in the same call,
-- before a frame is drawn (BURST of them; the rest from the next frame on). Those that have ours take its new size.
local function Changed(o)
    draws[o] = nil
    if Draws(o) then return end
    U.OwnRenew(lent, o)
    if not byObj[o] then return end
    for fs in pairs(byObj[o]) do Put(shown, fs) end
    Work(true)
end
function OnObj(o)
    if inside then return end
    inside = true
    Try(Changed, o)
    inside = false
end
-- A later text of one of ours whose own font is Latin: ours in the same call when it is Ukrainian
-- (set by UADD itself: a frame later, if its module did nothing).
function OnText(fs)
    if not (noted[fs] or gave[fs]) then return end
    quiet[fs] = nil
    if inside then return end
    if U.IsCyrFont((fs:GetFont())) then
        if gave[fs] then gave[fs] = nil Try(U.OwnCyr, fs) end
        return
    end
    -- its module's text: that one saves the font and puts ours on
    if (U.Plain(fs:GetText()) or ""):find(CYR) and U.ByUADD() then Put(shown, fs) Soon() return end
    inside = true
    Try(One, fs, true)
    inside = false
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
            for fs in pairs(set) do if not quiet[fs] then Put(shown, fs) end end
        end
    end
    U.OwnRenew(lent)
    local left = Turn(false, SLICE / 2)
    if not all then Turn(true, SLICE / 2 + left) end
    for fs in pairs(lent) do Put(shown, fs) end
    for fs in pairs(late) do Put(shown, fs) end
    if not running then Step() end
end
