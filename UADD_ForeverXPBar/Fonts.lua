-- Fonts for our words on ForeverXP Bar's frames (the same way as UADD_DialogueUI/Fonts.lua).
--   * The bar texts use FRIZQT or one of ForeverXP Bar's own font files (BigNoodleToo, CervoNeueBlack,
--     Montserrat, ToxiUI, ArchivoBlack): Latin letters only. A FontString that shows our words in such
--     a font gets UADD's Cyrillic font file at the size and with the flags it has now: fs:SetFont on
--     that one FontString. Shared font objects are never changed.
--   * A font that already has Ukrainian letters is left alone (the panels' ARIALN, ours).
--   * ForeverXP Bar sets its bar font again when the player picks another font or size; the hooks
--     below catch that SetFont at once and put ours on at the new size and flags.
--   * "/uadd fxpb off" puts back exactly what ForeverXP Bar had: font object, file, size, flags.

local _, ns = ...
local F = {}
ns.Fonts = F

local changed = {}        -- FontString -> { path, size, flags, object, follows }: its font before ours
local hookedFont = {}     -- FontString -> true once its SetFont and SetFontObject are hooked
local guard = false       -- up while we set a font ourselves

-- A font file with Ukrainian letters.
local function HasCyr(p)
    if UADD.IsCyrFont(p) then return true end
    p = type(p) == "string" and p:lower() or ""
    return p:find("_cyr", 1, true) or p:find("arialn", 1, true) or false
end

local Fix

local function OnFont(fs)
    if not guard then ns.Texts.Unsettle(fs) end   -- a font set by the addon: the next tick's walk looks again
    -- Also a label that began in a Cyrillic font (no record yet): a Latin file now would draw boxes (lesson 83).
    if guard or not ns.WordsWanted() or ns.Screen.WaitCombat() then return end
    UADD.SafeCall(Fix, fs, true)
end

-- The size and flags of the FontString's font object now, or nil.
local function ObjectFont(fs)
    local o = fs.GetFontObject and fs:GetFontObject()
    if type(o) ~= "table" or not o.GetFont then return nil end
    local p, size, flags = o:GetFont()
    return p, size, flags or ""
end

local function SamePath(a, b)
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- `byAddon`: called from a hook, so the font now set is ForeverXP Bar's own latest choice.
Fix = function(fs, byAddon)
    -- Hooked first, also when its font has Cyrillic already: Texts.lua marks it settled after this, and only
    -- OnFont clears that when ForeverXP Bar sets a Latin font later (else the walk skips it: boxes).
    if not hookedFont[fs] then
        hookedFont[fs] = true
        hooksecurefunc(fs, "SetFont", OnFont)
        if fs.SetFontObject then hooksecurefunc(fs, "SetFontObject", OnFont) end
    end
    local t = UADD.Plain(fs:GetText())
    if type(t) ~= "string" or not t:find("[\208-\210]") then return end   -- only texts in Ukrainian
    local path = UADD.CyrFontPath()
    if not path then return end
    local p, size, flags = fs:GetFont()
    if not p or p == path and not byAddon then return end   -- ours already (the per-tick case)
    if HasCyr(p) then
        UADD.OwnCyr(fs)                                 -- its own Cyrillic font: noted, it may lose the letters
        if byAddon then changed[fs] = nil return end    -- ForeverXP Bar chose a Cyrillic font itself
        if not (changed[fs] and changed[fs].follows) or not UADD.IsCyrFont(p) then return end
        local op, osize, oflags = ObjectFont(fs)
        if not op or (osize == size and oflags == (flags or "")) then return end
        size, flags = osize, oflags
    else
        local op, osize, oflags = ObjectFont(fs)
        changed[fs] = { path = p, size = size, flags = flags, object = UADD.SafeFontObject(fs),
            follows = SamePath(op, p) and osize == size and oflags == (flags or "") }
    end
    guard = true
    local ok, err = pcall(fs.SetFont, fs, path, size or 12, flags or "")
    guard = false
    if not ok then error(err, 0) end
    UADD.Glue.Watch(fs, "fxpb")     -- a bullet our file lacks, held English too: swapped while ours draws (U.Glue)
end
F.Fix = Fix

-- One FontString as ForeverXP Bar left it. When it followed its font object: that object again.
-- Otherwise ForeverXP Bar had set a font on it: that file, size and flags. SetFontObject also sets
-- the object's colour, justify, shadow and line spacing, so the FontString's own are kept.
local LOOKS = { { "GetTextColor", "SetTextColor" }, { "GetJustifyH", "SetJustifyH" },
    { "GetJustifyV", "SetJustifyV" }, { "GetShadowColor", "SetShadowColor" },
    { "GetShadowOffset", "SetShadowOffset" }, { "GetSpacing", "SetSpacing" } }

local function Put(fs, old)
    if old.object and old.follows then
        local keep = {}
        for i, m in ipairs(LOOKS) do
            if fs[m[1]] and fs[m[2]] then keep[i] = { fs[m[1]](fs) } end
        end
        UADD.SetFontObject(fs, old.object)        -- lesson 47: only an object that may go back
        for i, m in ipairs(LOOKS) do
            if keep[i] and keep[i][1] ~= nil then fs[m[2]](fs, unpack(keep[i])) end
        end
        local p, size, flags = fs:GetFont()
        local op, osize, oflags = ObjectFont(fs)
        if op and (p ~= op or size ~= osize or (flags or "") ~= oflags) then fs:SetFont(op, osize, oflags) end
        return
    end
    fs:SetFont(old.path, old.size or 12, old.flags or "")
end

-- One FontString's font back (a text that is English again, or off). While the hold key is held ours stays,
-- and so does the record (U.FontsKept, docs/LESSONS5.md); every off path runs in U.FontsForced. The record goes
-- only once ours is off the line (lesson 45).
function F.Back(fs)
    local old = changed[fs]
    if not old or UADD.FontsKept(fs) then return end
    if UADD.IsCyrFont((fs:GetFont())) then
        guard = true
        pcall(Put, fs, old)
        guard = false
    end
    if not UADD.IsCyrFont((fs:GetFont())) then changed[fs] = nil end
end

-- Every font we changed back as ForeverXP Bar left it.
function F.Restore()
    for fs in pairs(changed) do F.Back(fs) end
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
