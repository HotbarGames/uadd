-- ── An addon's SetFont that reads our file back (docs/LESSONS5.md lesson 48) ──────────────────────
-- An addon that sets a size by SetFont(fs:GetFont()) while ours is on passes our Cyrillic file, and SetFont pins it
-- (OneForAll's tab bar takes its names 13 to 10 so). A U.SaveFont record (Font.lua) whose file goes back by path
-- anyway, set by hand before us (`own`) or by U.CyrOnOwn (`byhand`), takes the new size and flags, so U.FontBack
-- gives back its own file at its latest size, as the addon would have set it without us. Never any other record: a
-- line that follows its font object (a game tooltip line) gets its object back and keeps the file the addon pinned
-- (English in our font, never boxes), never a Latin file by path (lessons 18, 45). Never UADD's own call: the core's
-- (U.SetFontSelf) and a module's (the stack) leave the record as it was.

local U = UADD

local KEEP = 4                                        -- the newest records of one FontString (Lines.lua: one a fill)
local FAULTS = 5                                      -- errors in the hook; then it does nothing (records stay)
local records = setmetatable({}, { __mode = "k" })   -- FontString -> its newest U.SaveFont records, oldest first
local watched = setmetatable({}, { __mode = "k" })   -- FontString -> true once its SetFont is hooked
local oursOn = setmetatable({}, { __mode = "k" })    -- FontString -> true while the font the core put on is on
local uaddAt = setmetatable({}, { __mode = "k" })    -- FontString -> "size|flags" UADD's own call last set
-- FontString -> the last file set by hand has our letters: "path|size|flags" as it read back (set by the core: ours) or
-- true (set by the addon: ours read back, or a Cyrillic file it chose itself, ARIALN; U.FontOurs tells them apart)
local hand = setmetatable({}, { __mode = "k" })
local selfSet, faults = 0, 0                          -- selfSet: up while the core sets a font itself
local objHooked = setmetatable({}, { __mode = "k" }) -- FontString -> true once a mark of `hand` hooked its SetFontObject
local waiting = setmetatable({}, { __mode = "k" })   -- FontString -> true: marked inside a take, U.Hooks decides

-- `hand` goes with any object put on since (the addon's, a give-back's): a hand-set file kept over it shows that
-- object (GetFontObject), so the mark is not needed; one the client dropped left the label on a game family whose
-- member draws Ukrainian in our file with no object, and the stale mark took that for ours (the self-test of
-- 2026-12-16: "held, English not in UADD's font" on WoW Forever Fitness's, GTFO's, DCI's labels; lesson 45 again).
-- One SetFontObject hook a label: U.Hooks' (Hooks.lua HookFont calls U.FontHandOff), which every text our font took
-- on gets a frame later; our own only on a label it never gets (the 2nd hook cost ALF's off/on x100 110 KB, step 11).
function U.FontHandOff(fs, o) if o ~= nil then hand[fs] = nil end end
local function Own(fs)
    if objHooked[fs] then return end
    objHooked[fs] = true
    pcall(hooksecurefunc, fs, "SetFontObject", U.FontHandOff)
end
local function Hand(fs, yes)
    hand[fs] = yes or nil
    if not yes or objHooked[fs] or U.Locked(fs) then return end
    local h = U.Hooks
    if h and h.Hooked(fs) then return end                         -- its hook clears the mark
    if h and h.Taking() then waiting[fs] = true return end       -- a take (U.CyrOnOwn): U.FontHandTaken below
    Own(fs)
end
-- The take is over (Hooks.lua Took): U.Hooks hooks the label a frame later (adopted), else our own hook goes on.
function U.FontHandTaken(fs, adopted)
    if not waiting[fs] then return end
    waiting[fs] = nil
    if not adopted then Own(fs) end
end

local function SamePath(a, b)
    if a == b then return type(a) == "string" end
    return type(a) == "string" and type(b) == "string" and (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- U.SaveFont's record of fs: an addon's SetFont of our file later may give it its new size.
function U.FontRemember(fs, was)
    local list = records[fs]
    if not list then
        list = {}
        records[fs] = list
    end
    for i = 1, #list do if list[i] == was then return end end
    list[#list + 1] = was
    if #list > KEEP then table.remove(list, 1) end
    uaddAt[fs] = nil
end

local function Key(path, size, flags)
    return tostring(path) .. "|" .. tostring(size) .. "|" .. (type(flags) == "string" and flags or "")
end
-- The file drawn on fs is the one the core set by hand, as it set it (whatever hook ran first).
local function BySelf(fs)
    local key = hand[fs]
    return type(key) == "string" and key == Key(fs:GetFont())
end

-- The core's own SetFont on a FontString (never taken for the addon's). The addon's own Cyrillic file put back: true.
function U.SetFontSelf(fs, path, size, flags)
    selfSet = selfSet + 1
    local ok, err = pcall(fs.SetFont, fs, path, size, flags)
    selfSet = selfSet - 1
    if not ok then error(err, 0) end
    Hand(fs, U.IsCyrFont(path) and (not SamePath(path, U.CyrFontPath()) or Key(fs:GetFont())))
end

-- Did UADD's own code make this call? The first addon file on the stack past this one decides (as Guard.lua's).
-- Unknown (no stack, no addon file on it): the addon's; the record keeps its own file either way. OwnFont.lua asks too.
local function ByUADD()
    local ok, st = pcall(debugstack, 2, 14, 0)
    if not ok or type(st) ~= "string" then return false end
    for line in st:gmatch("[^\n]+") do
        if not line:find("AddOns[/\\]UADD[/\\]FontReadBack%.lua") and not line:find("AddOns[/\\]UADD[/\\]OwnFont%a*%.lua") then
            local folder = line:match("AddOns[/\\]([^/\\]+)[/\\]")
            if folder then return folder:find("^UADD") ~= nil end
        end
    end
    return false
end
U.ByUADD = ByUADD

-- Only a record whose file goes back by path anyway (Font.lua Back).
local function ByPath(was) return (was.own or was.byhand) and not U.IsCyrFont(was.path) end

-- After their SetFont: cheapest tests first (lesson 12); the stack only when a record would change, once per size.
local function OnTheirFont(fs, path)
    if selfSet > 0 then return end
    if not oursOn[fs] or BySelf(fs) then return end      -- by self: the core's hook ran first and answered this call
    Hand(fs, U.IsCyrFont(path))                          -- ours read back and pinned by hand (U.FontWatched)
    local list = records[fs]
    if not list then return end
    local cyr = U.CyrFontPath()
    if not SamePath(path, cyr) then oursOn[fs] = nil return end   -- a file of theirs: ours is off now
    local p, size, flags = fs:GetFont()                          -- read back: what their call put on
    if not SamePath(p, cyr) or type(size) ~= "number" then return end
    flags = type(flags) == "string" and flags or ""
    local take
    for i = 1, #list do
        local was = list[i]
        if ByPath(was) and (was.size ~= size or (was.flags or "") ~= flags) then
            take = take or {}
            take[#take + 1] = was
        end
    end
    if not take then return end
    local key = size .. "|" .. flags
    if uaddAt[fs] == key then return end
    if ByUADD() then uaddAt[fs] = key return end
    uaddAt[fs] = nil
    for _, was in ipairs(take) do was.size, was.flags = size, flags end
end

-- Our font took on fs (U.CyrOnLocked, U.CyrOnOwn): its SetFont is watched from now on. Never a menu region (reading
-- SetFont on one throws, lesson 38) nor a forbidden one.
function U.FontWatch(fs)
    if U.Locked(fs) or (fs.IsForbidden and fs:IsForbidden()) then return end
    oursOn[fs] = true
    if watched[fs] then return end
    watched[fs] = true
    pcall(hooksecurefunc, fs, "SetFont", function(self, path)
        if faults >= FAULTS then return end
        local ok, err = pcall(OnTheirFont, self, path)
        if not ok then
            faults = faults + 1                         -- each error once in the chat (U.ReportError), then quiet
            if U.ReportError then pcall(U.ReportError, tostring(err)) end
        end
    end)
end

-- True while the font the core put on fs is on, for the self-test (SelfTestKey.lua): our file set by hand (by the
-- core, or by the addon's SetFont of ours read back, lesson 48: the client may report no object then) and still
-- drawn, or ours watched (U.FontWatch) with our object or a button copy of ours on it. `oursOn` alone goes stale: an
-- object the addon (or a give-back) put on while the text stays Cyrillic is drawn in the game family's member, whose
-- file is ours and whose object the client does not report (lesson 45 again; the self-test of 2026-12-14 failed the
-- hold on about 300 such labels of DCI, OneForAll, Auto Potion, GTFO and LayerSwap that ours was no longer on).
function U.FontWatched(fs)
    if hand[fs] and U.IsCyrFont((fs:GetFont())) then return true end
    if oursOn[fs] ~= true then return false end
    local o = fs.GetFontObject and fs:GetFontObject() or nil
    return o ~= nil and (U.OurObject(o) or U.FontBase(o) ~= o)
end

-- U.FontBack put its own font back: once ours is off (on(fs) false), their SetFont is theirs again.
function U.FontUnwatch(fs, on)
    if oursOn[fs] and not on(fs) then oursOn[fs] = nil end
end

-- True while fs draws our file set by hand, by the core or by the addon that read it back (OwnFont.lua).
function U.FontHand(fs) return hand[fs] ~= nil and SamePath((fs:GetFont()), U.CyrFontPath()) end

-- The object fs draws in. An edit box gives a nameless record of the client's own that follows the one put on it
-- (lesson 47): then the one it follows, else ours on BugSack's text area was taken for the addon's own.
local function Object(fs)
    local o = fs.GetFontObject and fs:GetFontObject() or nil
    if type(o) ~= "table" or U.OurObject(o) or not o.GetName or o:GetName() then return o end
    local up = o.GetFontObject and o:GetFontObject() or nil
    return type(up) == "table" and up or o
end

-- True when the font fs draws in is one UADD put on it, by hand or by an object of ours. A module's own font hook asks
-- this before it takes a Cyrillic font for the addon's choice and forgets its record: the core's hook may have gone
-- first (Hooks.lua, a text noted by U.OwnCyr), and the text then stayed in our font at off. By hand: our own
-- file only (the addon's SetFont of it is a read-back, lesson 48); ARIALN set by hand over ours is its newest font.
function U.FontOurs(fs)
    if U.Locked(fs) then return false end
    local p = fs:GetFont()
    if not U.IsCyrFont(p) then return false end
    if U.FontHand(fs) then return true end
    local o = Object(fs)
    return (U.OurObject(o) or U.FontBase(o) ~= o) and SamePath(p, (o:GetFont()))
end

-- True when a record of fs's old font is stale: the font it draws in has our letters but is the addon's own, not ours
-- (lesson 114: a record kept on made the walker take that font for ours, and the addon's next Latin font drew boxes).
-- The record goes then (Walk.lua, U.CyrFix, U.CyrUnfix, AceFont.lua). A label with our copies on some state of its
-- button keeps it, for off; its own font is noted here (U.OwnCyr). A menu row is never stale: its object is not even
-- read (lesson 38), so U.Locked comes before any read of it. Not FontOurs alone is no proof: our file by hand stays over an object the addon puts on later, with its mark gone
-- (FontHandOff), and a game family's member reads as our file. So our file is its own only when its object has it too.
function U.FontStale(fs)
    local p, mine = fs:GetFont(), U.fontPath or U.CyrFontPath()
    if not mine then return false end                         -- our file not known: ours by hand could not be told
    local same = p == mine
    if not same and not U.IsCyrFont(p) or U.Locked(fs) then return false end
    if same or SamePath(p, mine) then
        local o = Object(fs)
        if o == nil or U.OurObject(o) then return false end  -- ours still on: nearly every ask of the walker ends here
        if type(o) ~= "table" or not o.GetFont or not SamePath(p, (o:GetFont())) then return false end
    end
    if U.FontOurs(fs) then return false end
    local btn = U.LabelButton(fs)
    local ours = btn and U.ButtonFonts(btn)
    if not (ours and next(ours)) then return true end
    U.OwnCyr(fs)
    return false
end
