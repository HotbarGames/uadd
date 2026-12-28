-- ── Glue characters UADD's Cyrillic file lacks (docs/LESSONS6.md lesson 51) ─────────────────────────
-- Addons join parts of a line with a middle dot ("Level 14 · Done", "28 · 38 · 48"), a bullet or a times sign
-- ("x2"). UADD's Cyrillic file has none of them (tools/font_chars.py), and since the hold key keeps our font
-- (lesson 32 again) an addon's English is drawn in that file too: «Рівень 28▯38▯48». So while a text is drawn in
-- our file, each such character is swapped where it is drawn, for one the file has:
--   * " · " between parts: ", "; a wide or bare dot, a bullet: an em dash; a times sign: "x"; ‹ ›: « ».
--   * On every text a module's font code met (U.Glue.Watch(fs, key) after its own hooks), while the file it draws
--     is UADD's Cyrillic file (by the file drawn, as U.FontOursOn), whatever the module's state: no boxes first
--     (lesson 39). Hooked once per text (SetText, SetFormattedText); SetFont and SetFontObject only once the text
--     holds such a byte (most never do: no extra hook on their font calls, lesson 12). The text read back is
--     checked, never the call's argument: another hook of ours may have set a newer one.
--   * The file no longer ours (off, the addon's font back): the addon's exact text goes back, only while it still
--     shows what we swapped (lesson 23); a newer text of the addon is its own.
--   * A module's own SetText hook leaves our swap alone (U.Glue.Busy()) and reads the text through U.Glue.Real, so
--     what it keeps as the addon's English is the addon's, not ours.
--   * A plain pcall guard that reports and counts for the module (lesson 19), so it works again after "on". A
--     secret text is left (lesson 35). The cheap test first: a text with no byte \194, \195 or \226 leaves at once.
--   * Never on a game menu's row (U.Locked, lesson 38).
--   * Then any other character the drawn file lacks (UADD/CharFix.lua): a look-alike, another of our files for that
--     text only (its own object back with the next text), or only that character dropped; never whole English.
--   * "Our file" is also a game font family's Cyrillic member on a Cyrillic text (FamilyCyr below, lesson 70).

local U = UADD
local G = {}
U.Glue = G

-- Wider first (lesson 7): "  ·  " before " · " before a bare dot.
local SWAPS = {
    { "  \194\183  ", "  \226\128\148  " },      -- "rank  ·  cost"
    { " \194\183 ", ", " },                       -- "28 · 38 · 48", "Level 14 · Done"
    { "\194\183", "\226\128\148" },
    { "  \226\128\162  ", "  \226\128\148  " },  -- bullets
    { " \226\128\162 ", " \226\128\148 " },
    { "\226\128\162", "\226\128\148" },
    { "\195\151", "x" },                          -- "Name ×2"
    { "\226\128\185", "\194\171" },               -- single angle quotes: our file's double ones
    { "\226\128\186", "\194\187" },
}
G.SWAPS = SWAPS

local glued = setmetatable({}, { __mode = "k" })   -- fs -> { en = the addon's text, shown = ours }
local hooked = setmetatable({}, { __mode = "k" })
local keys = setmetatable({}, { __mode = "k" })    -- fs -> the module key its errors count for
local busy = false

-- The text with every glue character swapped (the same text when it has none).
function G.Swap(t)
    if type(t) ~= "string" or not t:find("[\194\195\226]") then return t end
    for _, s in ipairs(SWAPS) do
        if t:find(s[1], 1, true) then t = t:gsub(s[1], s[2]) end
    end
    return t
end

-- A game font family (GameFontHighlightSmall and the like: a font object whose GetFont names its Latin file,
-- client_facts.py objectReportsLatin) draws a line with Cyrillic in its Cyrillic member, FRIZQT___CYR.TTF: our file,
-- with no middle dot either (docs/LESSONS8.md lesson 70: Shortest Path Forever's «Асоран▯ Зазубрена Стріла»). So a
-- Cyrillic text whose file is that family's Latin one, with a font object on it, is drawn in our file too. Its
-- Latin text is drawn in the Latin member, which has the dot: no swap, and the exact text back (lesson 23).
-- Only the game's own objects are families, or an object that inherits one with the same file (flow_font_sweep.py step 28
-- checks the names against the client's): an addon's own object with that file (a font list's "Friz Quadrata") has no
-- Cyrillic member, so its text gets our font. An object seen with Cyrillic of its own before (U.OwnLost) is none.
local FAMILY_LATIN = { ["fonts\\frizqt__.ttf"] = true }
local GAME = { "^GameFont", "^GameTooltip", "^Game%d+Font", "^SystemFont_", "^Tooltip_", "^QuestFont", "^QuestTitleFont",
    "^ChatFont", "^NumberFont", "^CombatTextFont", "^MailFont_", "^MovieSubtitleFont", "^ObjectiveTracker%a+Font",
    "^PVPInfoTextFont", "^SubZoneTextFont", "^WorldMapTextFont", "^ZoneTextFont" }
local made = setmetatable({}, { __mode = "k" })                 -- font object -> the game's, by its name
local function Norm(p) return type(p) == "string" and p:lower():gsub("/", "\\") or nil end

local function GameObject(o)
    if made[o] == nil then
        local name = o.GetName and o:GetName()
        made[o] = false
        for _, p in ipairs(type(name) == "string" and GAME or {}) do
            if name:find(p) then made[o] = true break end
        end
    end
    return made[o]
end

-- `sure`: an addon's object that inherits a game font but reads back another size or flags may have had this file set on
-- it, with no Cyrillic member then: no family where our font is the question, still one where only its dot is.
local function Family(o, path, sure)
    local size, how
    for i = 1, 6 do                                             -- what it inherits, a few deep
        if type(o) ~= "table" or type(o.GetFont) ~= "function" then return false end
        local p, s, f = o:GetFont()
        if Norm(p) ~= path or U.OwnLost and U.OwnLost(o) then return false end
        if sure and i > 1 and (s ~= size or (f or "") ~= how) then return false end
        if GameObject(o) then return true end
        size, how = s, f or ""
        o = o.GetFontObject and o:GetFontObject()
        if type(o) == "string" then o = rawget(_G, o) end
    end
    return false
end

local function FamilyCyr(fs, t, sure)
    if type(t) ~= "string" or not t:find("[\208\209\210][\128-\191]") then return false end
    local path = Norm((fs:GetFont()))
    if not (path and FAMILY_LATIN[path]) then return false end
    local o = fs.GetFontObject and fs:GetFontObject()
    return Family(o, path, sure)
end

local function Ours(fs, t)
    return U.IsCyrFont((fs:GetFont())) and true or FamilyCyr(fs, t) and true or false
end
G.FamilyCyr = FamilyCyr

local function Set(fs, text)
    busy = true
    local ok, err = pcall(fs.SetText, fs, text)
    busy = false
    if not ok then error(err, 0) end
end

local Guard
local fonts = setmetatable({}, { __mode = "k" })   -- fs -> true once its font setters are hooked
local function HookFonts(fs)
    if fonts[fs] then return end
    fonts[fs] = true
    hooksecurefunc(fs, "SetFont", Guard)
    hooksecurefunc(fs, "SetFontObject", Guard)
end

-- Glue swapped, then each character the drawn file lacks fixed (CharFix.lua): a look-alike, another of our files
-- (a record for Unalt), or dropped. Before CharFix.lua loads: the glue swap alone.
local function Need(t) return t:find("[\194\195\226]") or U.CharFix and U.CharFix.Need(t) end
local function Drawn(fs) local p = fs:GetFont() return U.IsCyrFont(p) and p or U.CharFix.CYR end

local function Fixed(fs, t, noAlt)
    local s, CF = G.Swap(t), U.CharFix
    if not CF then return s end
    local path = Drawn(fs)
    local f, alt, uses = CF.Fix(s, path, noAlt)
    local rec
    if alt then
        busy = true
        rec = CF.Alt(fs, alt)
        busy = false
        if not rec then f, alt, uses = CF.Fix(s, path, true) end
    end
    CF.Note(uses, keys[fs], alt or path)
    return f, rec
end

local function Unalt(fs, rec)
    if not rec then return end
    busy = true
    U.CharFix.Unalt(fs, rec)
    busy = false
end

local function Check(fs)
    if busy then return end
    local t = U.Plain(fs:GetText())
    local g = glued[fs]
    if g and t ~= g.shown then glued[fs] = nil Unalt(fs, g.alt) g = nil end    -- a newer text: the addon's or another hook's
    if type(t) ~= "string" or not (g or Need(t)) then return end
    HookFonts(fs)
    if not Ours(fs, t) then
        if g then                                               -- the addon's own text back, exactly
            glued[fs] = nil
            Set(fs, g.en)
            Unalt(fs, g.alt)                                    -- then its own object (lesson 45)
        end
        return
    end
    if g then return end
    local s, alt = Fixed(fs, t)
    if s == t and not alt then return end
    if s ~= t then Set(fs, s) end
    if U.Plain(fs:GetText()) == s then glued[fs] = { en = t, shown = s, alt = alt } else Unalt(fs, alt) end
end
G.Check = Check

function Guard(fs)
    local ok, err = pcall(Check, fs)
    if ok then return end
    busy = false
    err = tostring(err)
    pcall(U.ReportError, err)
    pcall(U.Fault, keys[fs], err)
end
G.Guard = Guard

local function Hook(fs)
    hooksecurefunc(fs, "SetText", Guard)
    if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", Guard) end
end

-- A module's font code: ours is on this text now (`key`: the module its errors count for).
function G.Watch(fs, key)
    if type(fs) ~= "table" or U.Locked(fs) then return end
    if key then keys[fs] = key end
    if not hooked[fs] then
        hooked[fs] = true
        local ok, err = pcall(Hook, fs)
        if not ok then
            pcall(U.ReportError, tostring(err))
            pcall(U.Fault, key, tostring(err))
        end
    end
    Guard(fs)
end

-- A line filled where no SetText hook sees it (a game tooltip's AddLine, done inside the client): its glue swapped
-- once, now, while it is drawn in our file. No hook, no record, no English back on off (lesson 23 is for texts that
-- stay): such a line is cleared and filled again on each show, so the swap goes with it. True when it swapped.
function G.Once(fs)
    if type(fs) ~= "table" or U.Locked(fs) then return false end
    local t = U.Plain(fs:GetText())
    if type(t) ~= "string" or not Need(t) or not Ours(fs, t) then return false end
    local s = Fixed(fs, t, true)                                -- a game tooltip's line: no font switch
    if s == t then return false end
    Set(fs, s)
    return true
end

-- True while the swap sets a text (a module's SetText hook then leaves it).
function G.Busy() return busy end

-- The addon's text for `t`, read from `fs`: its English when `t` is the swap of ours, else `t` itself.
function G.Real(fs, t)
    local g = glued[fs]
    if g and t == g.shown then return g.en end
    return t
end

-- A module's off: each text whose font went back gets its own text back (key nil: every module's).
function G.Restore(key)
    local list = {}
    for fs in pairs(glued) do
        if not key or keys[fs] == key then list[#list + 1] = fs end
    end
    for _, fs in ipairs(list) do Guard(fs) end
end

-- Can our file show this text, its glue swapped, with no box and no letter lost (UADD.GlyphHas, the client's own
-- table: a look-alike, another of our files, or only a mark dropped; CharFix.Drawable)? flow_dj_pvp_dots.py checks
-- it agrees with tools/font_chars.py. A secret text or none: true (nothing to say). Before CharFix.lua: false.
function G.Drawable(t)
    t = U.Plain(t)
    if type(t) ~= "string" or not t:find("[\128-\255]") then return true end
    return U.CharFix ~= nil and U.CharFix.Drawable(G.Swap(t), U.CharFix.CYR)
end

-- For the checks and a module's reader: the addon's text we swapped on this one, or nil.
function G.Swapped(fs)
    local g = glued[fs]
    return g and g.en or nil
end
