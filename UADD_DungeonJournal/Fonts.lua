-- Fonts on the journal's texts. Screen.lua finds the texts; this file changes and restores them.
--   * A FontString whose font file has no Ukrainian letters gets UADD's Cyrillic font file, at the
--     size and with the flags (OUTLINE, ...) it has now: fs:SetFont on that one FontString.
--   * The journal sets fonts again on every draw (SetFont / SetFontObject), so both are hooked on
--     each FontString we changed (hooksecurefunc, once per FontString) and the Cyrillic file goes
--     back at once. The hooks cannot be removed, so with the module off or another language picked
--     they do nothing.
--   * Another language or "/uadd dj off" puts back exactly what the journal had: the font object,
--     the file, the size and the flags. While the show-original key is held our font stays, and so does
--     its record (the owner, 2026-11-27): only the text changes; every off path runs in UADD.FontsForced.
-- Blizzard's shared font objects are never changed.

local _, ns = ...
local F = {}
ns.Fonts = F

local copies = {}         -- shared font object -> our copy (only for our own menu entry)
local changed = {}        -- FontString -> its font before ours (UADD.SaveFont, lesson 18)
local hookedFont = {}     -- FontString -> true once its SetFont and SetFontObject are hooked
local count = 0
local guard = false       -- up while we set a font ourselves, so our SetFont does not come back

local function Copy(base)
    if copies[base] then return copies[base] end
    local path = UADD.CyrFontPath()
    if not path then return nil end
    local _, size, flags = base:GetFont()
    count = count + 1
    local name = "UADD_DJFont" .. count
    local f = rawget(_G, name) or CreateFont(name)
    pcall(UADD.KeepFont, f, path, size or 12, flags or "")  -- kept over another addon's font (lesson 114)
    if not UADD.IsCyrFont((f:GetFont())) then return nil end
    f:SetTextColor(base:GetTextColor())
    f:SetShadowColor(base:GetShadowColor())
    f:SetShadowOffset(base:GetShadowOffset())
    copies[base] = f
    return f
end

-- A private copy of a shared font object with our font file, for a FontString of our own.
function F.FontFor(baseName)
    local base = rawget(_G, baseName)
    return base and Copy(base) or nil
end

local Fix

local function OnFont(fs)
    if guard then return end
    -- Our language is off: the journal's own new font is on it, nothing of ours to put back.
    if not (ns.Lang and ns.Lang.Wants()) then changed[fs] = nil return end
    UADD.SafeCall(Fix, fs, true)
end

local function SamePath(a, b)
    return type(a) == "string" and type(b) == "string" and (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- ── The journal's SetFont that reads our file back (docs/LESSONS5.md lesson 48) ───────────────
-- The journal sets a size or flags by SetFont with the file its GetFont gives, so with ours on it passes our
-- Cyrillic file. That is no font of its own choice: the record keeps its own file and takes the new size and
-- flags, set by hand now (`own`), so F.Restore gives back its own file at its latest size, as it would have set
-- it without us. A button's label never (UADD.SaveFont: its states decide its font). Also with our language off,
-- until F.Restore could put its font back.
local function ReadBack(fs, was)
    local p, size, flags = fs:GetFont()
    if not UADD.IsCyrFont(p) or type(size) ~= "number" then return end
    was.size, was.flags = size, type(flags) == "string" and flags or ""
    if was.object and not UADD.LabelButton(fs) then was.own = true end
end

local function OnSetFont(fs, path)
    if guard then return end
    local was, ours = changed[fs], UADD.CyrFontPath()
    if was and ours and SamePath(path, ours) and UADD.IsCyrFont((fs:GetFont())) then
        return UADD.SafeCall(ReadBack, fs, was)
    end
    OnFont(fs)
end

-- The journal's SetFontObject on a text that keeps our file over it (the client keeps a file set by hand): ours
-- is still on, so the record stays, with the journal's newest object to give back.
local function NewObject(fs, was)
    local o, unsafe = UADD.SafeFontObject(fs)
    was.object, was.unsafe = UADD.FontBase(o), unsafe or nil
end

local function OnObject(fs)
    if guard then return end
    local was = changed[fs]
    if was and UADD.IsCyrFont((fs:GetFont())) then return UADD.SafeCall(NewObject, fs, was) end
    OnFont(fs)
end

-- Decided by the font file the FontString really uses now: the journal sets a file directly
-- (fs:SetFont) on some texts, while their font object stays the same.
-- `byJournal`: called from a hook, so the font now set is the journal's own latest choice.
local later = false       -- F.Restore kept texts that still showed Ukrainian: its next call is the last try

Fix = function(fs, byJournal)
    later = false         -- ours on again: a later F.Restore starts over
    local path = UADD.CyrFontPath()
    if not path then return end
    local p, size, flags = fs:GetFont()
    if not p then return end
    if UADD.OwnCyr(fs) then
        -- A file with Ukrainian letters, the journal's or its family's Cyrillic member: nothing to put back, glue only.
        if byJournal and not UADD.FontOurs(fs) then changed[fs] = nil end    -- ours: the core's hook went first
        if ns.Glue then ns.Glue.Watch(fs) end     -- that file lacks the dot too (flow_dj_pvp_member.py)
        return
    end
    -- A text our file cannot draw (the language menu's 한국어, Français): the journal's font, no record (Glue.lua).
    if ns.Glue and not ns.Glue.Drawable(fs:GetText()) then changed[fs] = nil return end
    -- The journal's latest choice, all of it, so F.Restore can put it back exactly.
    changed[fs] = UADD.SaveFont(fs)
    -- Ours through UADD's Cyrillic font object first (UADD.CyrOnLocked): off gives the journal's object back and
    -- ours is gone. A file set by hand would stay over that object (the client keeps it), and the journal's
    -- objects are families with a Cyrillic member, so its Latin file never goes back by path (lesson 18): a later
    -- Russian text would show boxes. By hand when the journal set its file by hand (`own`: that file stays over
    -- any object, and goes back by path on off, as the journal set it) or when no object of ours took (the cap):
    -- then the journal's object first, and off leaves our file, English in a font with Cyrillic.
    local was = changed[fs]
    guard = true
    local ok, err, took = true, nil, false
    if not was.own then
        ok, took = pcall(UADD.CyrOnLocked, fs)
        took = ok and took and UADD.IsCyrFont((fs:GetFont()))
        if not took and was.object and UADD.FontObjectOK(fs, was.object) then
            pcall(UADD.ObjectOn, fs, was.object)
        end
        -- Our object did not take: the journal had set its file by hand (it stays over any object, lesson 44), at
        -- its object's own size, so the record could not see it (`own`). UADD.CyrOnOwn puts ours on by hand with
        -- that proof (`byhand`), so off gives the journal's own file back by path. No object of ours (the cap):
        -- no proof, by hand below as before.
        if not took then
            local okO, yes = pcall(UADD.CyrOnOwn, fs, was)
            took = okO and yes and UADD.IsCyrFont((fs:GetFont()))
        end
    end
    if not took then ok, err = pcall(fs.SetFont, fs, path, size or 12, flags or "") end
    guard = false
    if not ok or not UADD.IsCyrFont((fs:GetFont())) then
        -- No font took (read back, lesson 2): its own font back, also while the key is held (UADD.FontsForced).
        changed[fs] = nil
        if UADD.IsCyrFont((fs:GetFont())) then
            guard = true
            pcall(UADD.FontsForced, UADD.FontBack, fs, was)
            guard = false
        end
        if not ok then error(err, 0) end
        return
    end
    if not hookedFont[fs] then
        hookedFont[fs] = true
        hooksecurefunc(fs, "SetFont", OnSetFont)
        hooksecurefunc(fs, "SetFontObject", OnObject)
    end
    if ns.Glue then ns.Glue.Watch(fs) end     -- no glue character our file lacks (Glue.lua)
end
F.Fix = Fix

-- Does this FontString carry our font, kept there by its hooks? Then a look can pass it by: each
-- SetFont / SetFontObject of the journal puts ours back at once, and F.Restore forgets them all.
-- (The journal never changes its font objects after it made them.)
function F.Kept(fs)
    return changed[fs] ~= nil and hookedFont[fs] == true
end

-- ── The journal's buttons (docs/LESSONS4.md lesson 46) ─────────────────────────────────────────
-- A button's label takes the font object of the button's state from the client itself (normal, under the
-- mouse, disabled), and there the journal's own objects draw no Cyrillic. Our words on its buttons showed as
-- boxes from the moment the journal set them until our next look (the mode chooser's button, the back
-- button; harness, 2026-11-26). So every button the journal makes gets the core's Cyrillic copies of its
-- state objects (UADD.ButtonCyr) at once, before any text is on it: the journal passes each one through its
-- own FDJ.OwnFonts, hooked here. A button made before the hook is met by the look (Screen.lua). A state
-- object the journal sets later gets our copy from the core's own state hooks (UADD/ButtonFont.lua). They go
-- back (UADD.ButtonBack) only once the label shows no Cyrillic: English first, then the old font (lesson 45).
local seen = setmetatable({}, { __mode = "k" })    -- a frame the journal made -> true (a button) or false
local mine = setmetatable({}, { __mode = "k" })    -- a button whose states carry our copies
local behind = false                              -- a button seen while our language was off, or given back

local function IsButton(b)
    if type(b) ~= "table" or type(b.GetObjectType) ~= "function" then return false end
    local ok, kind = pcall(b.GetObjectType, b)
    return ok and (kind == "Button" or kind == "CheckButton") and type(b.GetNormalFontObject) == "function"
end

local function PutStates(btn)
    if not (ns.Lang and ns.Lang.Wants()) then behind = true return end
    if UADD.ButtonCyr(btn) then mine[btn] = true end
end

function F.Button(f)
    local known = seen[f]
    if known == false then return end
    if known then
        if not mine[f] then PutStates(f) end
        return
    end
    seen[f] = IsButton(f)
    if not seen[f] then return end
    PutStates(f)
end

local maker = false
function F.HookMaker(fdj)
    if maker or type(fdj) ~= "table" or type(fdj.OwnFonts) ~= "function" then return end
    maker = true
    hooksecurefunc(fdj, "OwnFonts", function(object) UADD.SafeCall(F.Button, object) end)
end

-- Our language is on again: the buttons seen while it was off get our copies, before the journal redraws.
function F.Buttons()
    if not behind or not (ns.Lang and ns.Lang.Wants()) then return end
    behind = false
    for b, yes in pairs(seen) do
        if yes and not mine[b] then PutStates(b) end
    end
end

local function ShowsCyr(btn)
    local fs = btn.GetFontString and btn:GetFontString()
    local t = fs and UADD.Plain(fs:GetText())
    return t ~= nil and t:find("[\208\209\210][\128-\191]") ~= nil
end

-- Held (UADD.FontsKept, the owner, 2026-11-27): UADD.ButtonBack leaves our copies and its record, so the button
-- stays ours here too, for a later off (which runs forced).
local function ButtonsBack()
    if UADD.FontsKept() then return end
    for b in pairs(mine) do
        if not ShowsCyr(b) then
            mine[b] = nil
            behind = true
            UADD.ButtonBack(b)
        end
    end
end

-- For the checks: is this button's every state ours now?
function F.Mine(btn) return mine[btn] == true end

-- One FontString as the journal left it (UADD.FontBack): its font object, always, so the family's
-- Cyrillic letters come back; then the file, size and flags when the journal had set them by hand.
local Put = UADD.FontBack

local function LineShowsCyr(fs)
    local okV, vis = pcall(fs.IsVisible, fs)
    if not okV or not vis then return false end
    local ok, t = pcall(fs.GetText, fs)
    t = ok and UADD.Plain(t) or nil
    return t ~= nil and t:find("[\208\209\210][\128-\191]") ~= nil
end

-- The journal's fonts back, exactly as they were before we changed them (the hooks keep `changed`
-- up to date with each new choice of the journal). Off and another language call it before the journal draws
-- its English: a text that still shows our Ukrainian keeps ours (UADD.FontBack would too: no boxes) and its
-- record, for one more try after that draw (the look it asks for, Screen.lua). The next call forgets the rest.
-- The hold key keeps our font (the owner, 2026-11-27; docs/LESSONS5.md "Lesson 32 again, the hold key"): while
-- UADD.FontsKept(fs), a text keeps ours and its record. Every off path runs inside UADD.FontsForced, so this
-- leaves fonts only when nothing turns the module off. A record whose text still has ours after Put stays too
-- (lesson 45: forget a record only once ours is off the line).
function F.Restore()
    pcall(ButtonsBack)
    local last, kept = later, false
    for fs, old in pairs(changed) do
        local keep = false
        if UADD.IsCyrFont((fs:GetFont())) then
            if UADD.FontsKept(fs) then
                keep = true
            elseif not last and LineShowsCyr(fs) then
                keep, kept = true, true
            else
                guard = true
                pcall(Put, fs, old)
                guard = false
                keep = UADD.IsCyrFont((fs:GetFont())) and not UADD.IsCyrFont(old.path)
            end
        end
        if not keep then changed[fs] = nil end
    end
    later = kept
    if ns.Glue then pcall(ns.Glue.Restore) end   -- each text whose font went back: its own glue (Glue.lua)
    if kept and ns.Screen then pcall(ns.Screen.Schedule) end
end

-- For the checks: how many FontStrings carry our font file now.
function F.Count()
    local n = 0
    for fs in pairs(changed) do
        if UADD.IsCyrFont((fs:GetFont())) then n = n + 1 end
    end
    return n
end

-- For the checks: what we remember of one FontString (path, size, flags, font object), or nil.
function F.Original(fs)
    local old = changed[fs]
    if old then return old.path, old.size, old.flags, old.object end
end
