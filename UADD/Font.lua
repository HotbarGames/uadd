-- A font with Cyrillic letters, shared through LibSharedMedia as "UADD Cyrillic".
-- The English client's default font has no Cyrillic, so Ukrainian text shows as boxes.
-- We only register the font. We never change Blizzard's shared font objects.

local U = UADD

U.FONT_NAME = "UADD Cyrillic"

-- The client's two (in its archive), then ours, UADD Sans (Cyrillic + ✓ ☠ ■ ≥; tools/build_font.py): only for CharFix (b).
local CANDIDATES = { "Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF", "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf" }
U.CYR_FONTS = CANDIDATES      -- CharFix.lua (b): another of our files for a text ours lacks a character of
local probe

local function FontExists(path)
    if not probe then
        local holder = CreateFrame("Frame")
        holder:Hide()
        probe = holder:CreateFontString(nil, "BACKGROUND")
    end
    local ok = pcall(probe.SetFont, probe, path, 12, "")
    local okGet, applied = pcall(probe.GetFont, probe)
    return ok and okGet and type(applied) == "string" and applied ~= ""
end

-- The first candidate the client can open, or nil. Found once per session.
function U.CyrFontPath()
    if U.fontPath then return U.fontPath end
    for _, candidate in ipairs(CANDIDATES) do
        local ok, yes = pcall(FontExists, candidate)
        if ok and yes then
            U.fontPath = candidate
            return candidate
        end
    end
    return nil
end

-- true when `path` is one of the fonts above (any case, / or \): a font with Ukrainian letters.
-- Asked on every font look (thousands a second on a busy path, lesson 84): each path's answer kept, at most 256 paths.
local cyrPath, cyrPathN = {}, 0
function U.IsCyrFont(path)
    if type(path) ~= "string" then return false end
    local yes = cyrPath[path]
    if yes ~= nil then return yes end
    local p = path:gsub("/", "\\"):lower()
    yes = false
    for _, candidate in ipairs(CANDIDATES) do
        if p == candidate:lower() then yes = true break end
    end
    if cyrPathN < 256 then cyrPath[path], cyrPathN = yes, cyrPathN + 1 end
    return yes
end

-- ── A FontString's own font, kept and put back (docs/LESSONS2.md lesson 18) ──────────────────────
-- The client's font objects (GameTooltipText, GameFontNormal, ...) are font FAMILIES: one file per
-- alphabet, a Cyrillic one too, while GetFont shows only the Latin file. fs:SetFont(path) pins the
-- FontString to that one file until a /reload, and UALL Forever's Ukrainian on it shows boxes. So a
-- FontString that followed its font object gets the object back (SetFontObject), never SetFont.

local function SamePath(a, b)
    return type(a) == "string" and type(b) == "string" and (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- What U.FontBack needs later: { object, path, size, flags, own }. `own`: the font differed from its object's (set by
-- hand before us), so the file, size and flags go back too (with `byhand`: the size and flags of the addon's SetFont of
-- our file read back since, FontReadBack.lua). Never on a button's label: its client changes the object with the state,
-- so the two differing proves nothing there, and a Latin file put back on it would stay (lesson 46). Only U.CyrOnOwn
-- can prove a label's font was set by hand (`byhand`). `unsafe`: no object of its chain may go back (lesson 47): the
-- font stays. Never ours as its own (U.OurObject): no object, and U.FontBack takes ours off (U.FontOursOff).
function U.SaveFont(fs)
    local own = U.FontLent(fs)                       -- ours lent by the core (OwnFont.lua U.OwnFonts): its own font
    if own then return own end
    local p, s, f = fs:GetFont()
    local o, unsafe = U.SafeFontObject(fs)
    o = U.FontBase(o)
    if U.OurObject(o) then o, unsafe = nil, nil end
    if not unsafe and U.IsCyrFont(p) then o, p, s, f = U.LabelStateFont(fs, o, p, s, f) end   -- a button's label
    local was = { object = o, path = p, size = s, flags = f, unsafe = unsafe or nil }
    if type(o) == "table" and o.GetFont and not U.LabelButton(fs) then
        local op, osize, oflags = o:GetFont()
        was.own = not (SamePath(op, p) and type(osize) == "number" and type(s) == "number"
            and math.abs(osize - s) < 0.5 and (oflags or "") == (f or ""))
    end
    U.FontRemember(fs, was)                          -- an addon's SetFont of our file later: its new size here
    return was
end

-- SetFontObject also sets the object's colour, justify, shadow and spacing: the FontString's own stay.
local LOOKS = { { "GetTextColor", "SetTextColor" }, { "GetJustifyH", "SetJustifyH" },
    { "GetJustifyV", "SetJustifyV" }, { "GetShadowColor", "SetShadowColor" },
    { "GetShadowOffset", "SetShadowOffset" }, { "GetSpacing", "SetSpacing" } }

U.FontLooks = LOOKS                              -- ButtonFont.lua: the same looks on our copies

local function ObjectOn(fs, o)
    if not U.FontObjectOK(fs, o) then return false end   -- lesson 47 (FontObject.lua): nothing set
    local keep = {}
    for i, m in ipairs(LOOKS) do
        if fs[m[1]] and fs[m[2]] then keep[i] = { fs[m[1]](fs) } end
    end
    local set = U.SetFontObject(fs, o, true)    -- checked above; the looks read between set nothing
    for i, m in ipairs(LOOKS) do
        if keep[i] and keep[i][1] ~= nil then fs[m[2]](fs, unpack(keep[i])) end
    end
    return set
end
U.ObjectOn = ObjectOn                            -- the guard's repair (Guard.lua): an object as is (U.FontObjectOK)

-- Menu regions (lesson 38): U.Locked, FontLocked.lua.

-- Our own font objects (UADD_CyrFontN): the Cyrillic file alone, one per size and flags. Never a shared font
-- object of the game's, nor a copy of one: a copied family keeps its members (lesson 46).
local cyrObjects, cyrMade, cyrKeys, cyrKeysPath = {}, 0, {}, nil
local why                                         -- why no Cyrillic font took, last (U.Lost, Lost.lua): cap, font, ...

function U.FontWhy() local w = why why = nil return w or "font" end
function U.FontWhyIs(w) why = w end
function U.FontMade() return cyrMade end           -- our objects made so far (of the 64)

local function CyrObject(fs)
    local path = U.CyrFontPath()
    if not path or type(CreateFont) ~= "function" then return nil end
    local _, size, flags = fs:GetFont()
    size, flags = tonumber(size) or 12, flags or ""
    -- One object per file, size and flags (lesson 44; ObjectOn keeps the FontString's own looks). Keyed by the
    -- base too, one module's many sizes and templates used up the 64 and every later label stayed English.
    if path ~= cyrKeysPath then cyrKeys, cyrKeysPath = {}, path end
    local byFlags = cyrKeys[flags]                 -- the key's string made once per size and flags (lesson 84)
    if not byFlags then byFlags = {} cyrKeys[flags] = byFlags end
    local key = size == size and byFlags[size]     -- NaN is no table key
    if not key then
        key = ("%s|%.1f|%s"):format(path, size, flags)
        if size == size then byFlags[size] = key end
    end
    local o = cyrObjects[key]
    if o then                                      -- read back: an addon may have set its file on it (lesson 114)
        if U.KeptFont(o) then return o end
        why = "font"
        return nil
    end
    if cyrMade >= 64 then why = "cap" return nil end      -- never a heap of font objects
    cyrMade = cyrMade + 1
    o = CreateFont("UADD_CyrFont" .. cyrMade)
    if not U.KeepFont(o, path, size, flags) then why = "font" return nil end   -- read back (lesson 2): no change
    cyrObjects[key] = o
    U.MarkOurObject(o)
    return o
end
local Undo = U.FontUndo                           -- FontObject.lua: ours did not take, the object before goes back

-- Our font on fs through font objects only (also a menu region, U.Locked); true when it really took. A button's
-- label: its states' own objects first (ButtonFont.lua), so no state puts another font on; a label that keeps a file
-- set by hand gets ours like any other text. A text the width check found boxes on twice (BoxGuard.lua) gets none.
function U.CyrOnLocked(fs)
    why = nil
    if U.BoxBad and U.BoxBad(fs) then why = "box" return false end
    local btn = U.LabelButton(fs)
    local yes = btn and U.LabelCyr(btn, fs)
    if btn and yes == nil then why = why or "button" return false end   -- a button we may not change: English
    if not yes then
        local o = CyrObject(fs)
        if not o then return false end
        local before = not U.Locked(fs) and fs.GetFontObject and fs:GetFontObject() or nil   -- menu row: no read
        ObjectOn(fs, o)
        yes = U.IsCyrFont((fs:GetFont()))
        if not yes then why = "font" Undo(fs, before, btn) return false, true end   -- 2nd: tried, undone (U.CyrOnOwn)
    end
    if yes then U.FontWatch(fs) end
    if yes and U.BoxWatch then U.BoxWatch(fs) end
    return yes
end

-- fs draws Cyrillic now (our font, or one of its own), and so do all the states of its button (a label only).
function U.CyrHolds(fs)
    if not U.IsCyrFont((fs:GetFont())) or (U.BoxBad and U.BoxBad(fs)) then return false end
    local btn = U.LabelButton(fs)
    return not btn or U.ButtonCyr(btn, true)
end

-- A label whose font was set by hand (SetFont, as OneForAll's buttons do) can keep that file over any font object
-- (lesson 44); GetFont cannot tell it when the hand-set size is the object's own. Then the Cyrillic file goes on by
-- hand, at its own size and flags; U.FontBack puts the addon's file back. Never on a menu region. True: it took.
function U.CyrOnOwn(fs, was, tried)
    if type(was) ~= "table" or U.Locked(fs) then return false end
    if U.BoxBad and U.BoxBad(fs) then why = "box" return false end
    local path = U.CyrFontPath()
    if not path then return false end
    local btn = U.LabelButton(fs)
    if btn and not U.ButtonCyr(btn) then why = why or "button" return false end
    -- A hand-set file only with proof: `own`, or our object did not take (`tried`: U.CyrOnLocked's just now; not on a
    -- button, ButtonCyr above may change it). No object (64 cap): English, never a file U.FontBack would pin back.
    if not was.own and (tried ~= true or btn) then
        local o = CyrObject(fs)
        if not o then return false end
        local before = fs.GetFontObject and fs:GetFontObject() or nil
        ObjectOn(fs, o)
        if U.IsCyrFont((fs:GetFont())) then U.FontWatch(fs) return true end
        Undo(fs, before, btn)
    end
    was.byhand = true                             -- only such a label gets its file back by path (FontBack)
    U.SetFontSelf(fs, path, tonumber(was.size) or 12, was.flags or "")
    local yes = U.IsCyrFont((fs:GetFont()))
    if not yes then why = "font" end
    if yes then U.FontWatch(fs) end
    if yes and U.BoxWatch then U.BoxWatch(fs) end
    return yes
end

-- The font `was` (U.SaveFont) back on fs: its font object again, so the family's Cyrillic member is
-- back too; SetFont only with no object, or when the font was set by hand before us (`own`). A menu
-- region (U.Locked) gets its object only: SetFont is never even looked up on one.
-- The font follows the text: while the line still shows Cyrillic in our font, no font without Cyrillic goes on
-- (English in our font is safe; Ukrainian in a Latin file is boxes). The caller puts the English back first.
local function ShowsCyr(fs)
    local okV, vis = pcall(fs.IsVisible, fs)
    if not okV or (not U.Secret(vis) and not vis) then return false end   -- hidden (secret: maybe shown, lesson 98)
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    return t ~= nil and t:find("[\208\209\210][\128-\191]") ~= nil
end
local OursOn, OursOff = U.FontOursOn, U.FontOursOff   -- FontObject.lua: by the file drawn; our object off

local function Back(fs, was)
    if type(was) ~= "table" then return end
    if U.FontsKept(fs) then return end            -- held: ours stays, the record too (FontObject.lua)
    if not U.IsCyrFont(was.path) and ShowsCyr(fs) and OursOn(fs) then return end
    if U.Locked(fs) then
        if was.object then ObjectOn(fs, was.object) end
        return
    end
    local btn = U.LabelButton(fs)
    if btn then
        U.ButtonBack(btn)                         -- its states' own objects: the label follows them again
        local o = fs:GetFontObject()
        local own = U.FontBase(o)
        if own ~= o then U.LabelOn(fs, own) end   -- our copy still on: the object it stands for
        if not OursOn(fs) then return end
    end
    if was.object then
        ObjectOn(fs, was.object)
        -- the object took (or our file is not on): done. A label that keeps a hand-set file over its object
        -- (U.CyrOnOwn, lesson 44) gets its own file back below. Only such a label: a line that followed its
        -- object (a game tooltip line) never gets a file by path, which pins the Latin file (lesson 18 again).
        if not was.own and not (was.byhand and U.IsCyrFont((fs:GetFont())) and not U.IsCyrFont(was.path)) then
            return
        end
    end
    if was.unsafe and not was.own and not was.byhand then return end   -- lesson 47: no object may go back
    if not was.object then OursOff(fs) end
    if was.path and was.size then U.SetFontSelf(fs, was.path, was.size, was.flags or "") end
end

function U.FontBack(fs, was)
    Back(fs, was)
    U.FontUnwatch(fs, OursOn)                     -- ours off: their SetFont is theirs again (FontReadBack.lua)
end

-- Our font on a line that is to show Ukrainian, its own saved first in `kept` (weak: fs -> U.SaveFont): our object,
-- by hand only with proof (U.CyrOnOwn), read back (lesson 2). No take: its own font back, false (the English stays).
-- Ours gone from the line since (the addon set its font again): that font is its own now, ours goes on over it.
function U.CyrFix(fs, kept)
    if kept[fs] and U.FontStale(fs) then kept[fs] = nil end   -- its own font has our letters now (lesson 114)
    if kept[fs] and U.CyrHolds(fs) then return true end
    if kept[fs] and U.IsCyrFont((fs:GetFont())) then    -- ours on the label, not in every state of its button
        return U.CyrOnLocked(fs) == true
    end
    kept[fs] = nil
    local was = U.SaveFont(fs)
    local ok, took, tried = pcall(U.CyrOnLocked, fs)
    if ok and not took then ok, took = pcall(U.CyrOnOwn, fs, was, tried) end
    if ok and took and U.IsCyrFont((fs:GetFont())) then kept[fs] = was return true end
    if U.LostFont then U.LostFont(fs) end          -- why, while /uadd missed on (Lost.lua)
    pcall(U.FontsForced, U.FontBack, fs, was)     -- no font took: its own back, also while held
    return false
end

-- Its own font back on a line U.CyrFix fixed; the caller puts the English back first.
-- FontBack keeps ours while the line still shows Cyrillic (no box); then the record stays, so the next Unfix (once
-- English is on) still has the line's own font. Forget it only once ours is off the line.
function U.CyrUnfix(fs, kept)
    local was = kept[fs]
    if not was then return end
    local ok, old = pcall(U.FontStale, fs)
    if ok and old then kept[fs] = nil return end      -- its newest font is on: nothing to give back
    pcall(U.FontBack, fs, was)
    local still
    ok, still = pcall(OursOn, fs)
    -- held: ours stays, so the record too, also of a font with our letters (Arial Narrow)
    if not (ok and still and (U.FontsKept(fs) or not U.IsCyrFont(was.path))) then kept[fs] = nil end
end

-- The font follows the text on a line whose text we leave as it is (lesson 45): shown Cyrillic gets a font with it,
-- anything else (English, hidden) its own font back. fix(fs) / back(fs): a module's own font calls, when given.
function U.CyrFollow(fs, kept, fix, back)
    if type(fs) ~= "table" then return end
    if ShowsCyr(fs) then
        if fix then pcall(fix, fs) else U.CyrFix(fs, kept) end
    elseif back then pcall(back, fs) else U.CyrUnfix(fs, kept) end
end
-- Its LibSharedMedia entry ("UADD Cyrillic"): FontLSM.lua.
