-- Fonts for our words on DialogueUI's windows (the same way as UADD_OpenMap/Fonts.lua).
--   * DialogueUI's default font file (its Fonts/frizqt__.ttf) has no Ukrainian letters. A FontString
--     that shows our words and has such a font gets UADD's Cyrillic font file at the size and with the
--     flags it has now: fs:SetFont on that one FontString. The shared DUIFont_* objects and Blizzard's
--     font objects are never changed.
--   * A font that already has Ukrainian letters is left alone: ours, DialogueUI's own Cyrillic files
--     (frizqt___cyr, ARIALN, TrajanPro3), or one UALL Forever's Dialogue UI layer (or the old
--     DialogueUI - UALL) put on DUIFont_*.
--   * DialogueUI resets its font objects when the player changes the font or its size; Texts.lua
--     calls F.Fix again on every text it shows (ours then takes the object's new size and flags),
--     and the hooks below catch a new SetFont at once (a Cyrillic one from DialogueUI: we let go).
--   * "/uadd dialogueui off" puts back exactly what DialogueUI had: font object, file, size, flags.
--   * The hold key keeps our font (the owner, 2026-11-27; docs/LESSONS5.md "Lesson 32 again, the hold
--     key keeps our font"): only the text goes English, our file draws it, and every record stays for a
--     later off. A font object DialogueUI sets while held goes into the record (ours stays on the line).
--     Inside U.FontsForced (a repair, UADD/Original.lua TellAgain) F.Back really gives the font back.

local _, ns = ...
local F = {}
ns.Fonts = F

local changed = {}        -- FontString -> { path, size, flags, object }: its font before ours
local hookedFont = {}     -- FontString -> true once its SetFont and SetFontObject are hooked
local guard = false       -- up while we set a font ourselves

-- A font file with Ukrainian letters, known from the file itself: the core's, or DialogueUI's own three. Never by "_cyr" in
-- a name: whether the client's MORPHEUS_CYR.TTF (its "Morpheus", from LibSharedMedia) has і ї є ґ nobody has measured, so
-- our words there are drawn in ours, as in every other module.
local function HasCyr(p)
    if UADD.IsCyrFont(p) then return true end
    p = type(p) == "string" and p:lower() or ""
    return p:find("frizqt___cyr", 1, true) or p:find("arialn", 1, true) or p:find("trajanpro3", 1, true) or false
end

local Fix

-- Held, ours still on the line: a font object DialogueUI set now is its own from here on (the client keeps our
-- hand-set file over it), so a later off gives that one back, never the one before it.
local function Held(fs)
    local was = changed[fs]
    if not UADD.IsCyrFont((fs:GetFont())) then return end
    local o = UADD.SafeFontObject(fs)
    if o and o ~= was.object then was.object = o end
end

local function OnFont(fs)
    if guard or not changed[fs] then return end
    if ns.On() and not ns.WordsWanted() then return UADD.SafeCall(Held, fs) end
    if not ns.WordsWanted() or ns.Screen.WaitCombat() then return end
    UADD.SafeCall(Fix, fs, true)
end

-- The size and flags of the FontString's font object now, or nil.
local function ObjectFont(fs)
    local o = fs:GetFontObject()
    if type(o) ~= "table" or not o.GetFont then return nil end
    local p, size, flags = o:GetFont()
    return p, size, flags or ""
end

local function SamePath(a, b)
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- A text left on one of DialogueUI's own Cyrillic files (TrajanPro3, a book's title): the core does not know that file, so
-- U.OwnCyr does not note the text and we watch the font object it follows. DialogueUI puts a Latin file there (another
-- font picked): ours in the same call, before a box is drawn, in a fight too (the core does so; a secure frame's text
-- waits for its end). docs/LESSONS18.md lesson 114.
local weak = { __mode = "k" }
local follow = setmetatable({}, weak)    -- font object -> the texts seen on it
local function OnObject(o)
    if guard or not follow[o] or not ns.WordsWanted() then return end
    for fs in pairs(follow[o]) do
        if not (UADD.WalkFrames.Protected(fs:GetParent()) and ns.Screen.WaitCombat()) then UADD.SafeCall(Fix, fs) end
    end
end
local function Follow(fs)
    local o = UADD.SafeFontObject(fs)
    if not o then return end
    if not follow[o] then
        follow[o] = setmetatable({}, weak)
        for _, m in ipairs({ "SetFont", "SetFontObject", "CopyFontObject" }) do
            if type(o[m]) == "function" then hooksecurefunc(o, m, OnObject) end
        end
    end
    follow[o][fs] = true
end

-- `byDUI`: called from a hook, so the font now set is DialogueUI's own latest choice.
Fix = function(fs, byDUI)
    local t = UADD.Plain(fs:GetText())
    if type(t) ~= "string" or not t:find("[\208-\210]") then return end   -- only texts in Ukrainian
    local path = UADD.CyrFontPath()
    if not path then return end
    local p, size, flags = fs:GetFont()
    if not p then return end
    if HasCyr(p) then
        if not UADD.OwnCyr(fs) then Follow(fs) end    -- its own Cyrillic font: noted, it may lose the letters
        if byDUI then changed[fs] = nil return end    -- DialogueUI chose a Cyrillic font itself
        if not (changed[fs] and changed[fs].follows) or not UADD.IsCyrFont(p) then return end
        -- Ours, on a FontString that followed its font object. DialogueUI's FontUtil changes the
        -- DUIFont_* objects' size; after our SetFont the FontString no longer follows, so it gets
        -- the object's size and flags again here.
        local op, osize, oflags = ObjectFont(fs)
        if not op or (osize == size and oflags == (flags or "")) then return end
        size, flags = osize, oflags
    else
        -- Its own font on the line now (first time, its own SetFont, or a forced F.Back): a fresh record.
        local op, osize, oflags = ObjectFont(fs)
        changed[fs] = { path = p, size = size, flags = flags, object = UADD.SafeFontObject(fs),
            follows = SamePath(op, p) and osize == size and oflags == (flags or "") }
    end
    guard = true
    local ok, err = pcall(fs.SetFont, fs, path, size or 12, flags or "")
    guard = false
    if not ok then error(err, 0) end
    if not hookedFont[fs] then
        hookedFont[fs] = true
        hooksecurefunc(fs, "SetFont", OnFont)
        hooksecurefunc(fs, "SetFontObject", OnFont)
    end
end
F.Fix = Fix

-- One FontString as DialogueUI left it. When it followed its font object: that object again, so it
-- gets the object's font now (a size changed since then included). Otherwise DialogueUI had set a
-- font on it: that file, size and flags. SetFontObject may reset the text colour, so it is kept.
local function Put(fs, old)
    if old.object then
        local r, g, b, a = fs:GetTextColor()
        UADD.SetFontObject(fs, old.object)        -- lesson 47: only an object that may go back
        if r then fs:SetTextColor(r, g, b, a) end
        if old.follows then
            local p, size, flags = fs:GetFont()
            local op, osize, oflags = ObjectFont(fs)
            if op and (p ~= op or size ~= osize or (flags or "") ~= oflags) then fs:SetFont(op, osize, oflags) end
            return
        end
    end
    fs:SetFont(old.path, old.size or 12, old.flags or "")
end

-- The hold key (Texts.lua, after its English is back). Held: ours stays, the record too (U.FontsKept).
-- Forced (a repair while not held): its own font again, English first (lesson 45); the record stays until
-- F.Fix finds its own font on the line. Never while the text shows Cyrillic (UALL Forever's Dialogue UI
-- layer's, or the old DialogueUI - UALL's): that
-- stays in our file. Never in combat (callers).
function F.Back(fs)
    local old = changed[fs]
    if not old or UADD.FontsKept(fs) then return end
    local t = UADD.Plain(fs:GetText())
    if type(t) ~= "string" or t:find("[\208-\211]") or not UADD.IsCyrFont((fs:GetFont())) then return end
    guard = true
    local ok, err = pcall(Put, fs, old)
    guard = false
    if not ok then error(err, 0) end
end

-- Every font we changed back as DialogueUI left it (off; also while held). A record is forgotten only
-- once ours is off the line (lesson 45).
function F.Restore()
    for fs, old in pairs(changed) do
        if UADD.IsCyrFont((fs:GetFont())) then
            guard = true
            pcall(Put, fs, old)
            guard = false
        end
        if not UADD.IsCyrFont((fs:GetFont())) then changed[fs] = nil end
    end
end

-- For the status line and the checks: how many FontStrings carry our font file now.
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
