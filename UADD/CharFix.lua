-- ── A character our font lacks: never a box, never a whole English text for it (owner, 2026-12-04) ──────────
-- "погано що через один символ весь текст буде англ". Each character the drawn file lacks (UADD.GlyphHas, the
-- client's own table in GlyphHave.lua), in this order:
--   (a) a look-alike the same file draws (LOOK below: ʼ -> ’ or ', − ─ -> -, nbsp -> space, · -> •, → -> "->",
--       Ѐ ѐ Ѝ ѝ -> Е е И и);
--   (b) else another of UADD's fonts (Font.lua U.CYR_FONTS) that draws every character of the text: that text only
--       gets our copy of its font object with that file (U.SetFontObject, read back; lesson 47), and its own object
--       goes back with the next text (Glue.lua). Σ and □ go this way (ARIALN has them);
--       The last of those is UADD Sans (UADD/fonts/UADDSans.ttf), our own file with Cyrillic and symbols (☠ ✓ → ■ ≥).
--   (c) else only that character is dropped (a mark no font of ours has).
-- Whole English only on a real error (the caller's pcall). A file the table does not know is left alone. Each use is
-- saved once per character in health.charfix["U+XXXX"] (50 keys, then health.charfixMore), printed quietly by
-- tools/health_boxes.py. The core applies it once, where our file meets a text: U.Glue (Glue.lua Check, Once and
-- Drawable). Cheap first: ASCII and plain Cyrillic letters leave at once (Need).

local U = UADD
local CF = {}
U.CharFix = CF

local CYR = "Fonts\\FRIZQT___CYR.TTF"
CF.CYR = CYR
-- (b)'s files in order when Font.lua's list is not there: the client's two, then ours (UADD Sans: Cyrillic and
-- symbols in one file, so «Готово ✓» needs no drop).
local FONTS = { CYR, "Fonts\\ARIALN.TTF", "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf" }
local EMPTY = {}
local CHAR = "[\192-\255][\128-\191]*"

-- (a) Look-alikes, best first; one is used only where the file draws all of it.
local LOOK = {
    [0x02BC] = { "\226\128\153", "'" },          -- ʼ (ClassicUA's apostrophe): ’, else '
    [0x2212] = { "-" },                          -- − minus
    [0x2500] = { "-" },                          -- ─ box line
    [0x2010] = { "-" }, [0x2011] = { "-" },      -- hyphens
    [0x2015] = { "\226\128\148", "-" },          -- ― : —
    [0x00A0] = { " " }, [0x2009] = { " " }, [0x202F] = { " " },     -- no-break and thin spaces
    [0x00B7] = { "\226\128\162", "-" },          -- · : •
    [0x2192] = { "->" }, [0x2190] = { "<-" },    -- arrows
    [0x0400] = { "\208\149" }, [0x0450] = { "\208\181" },          -- Ѐ ѐ : Е е
    [0x040D] = { "\208\152" }, [0x045D] = { "\208\184" },          -- Ѝ ѝ : И и
}
CF.LOOK = LOOK

-- (b)'s symbols: ones the sources and addons put in texts (lesson 76: Σ □ ☠ from UALL Forever) that our main file
-- (CYR) lacks, so (b) draws them in another of our files. Nothing here changes a text: /uadd test fonts (TestSymbols.lua)
-- shows each, with LOOK's keys, U.Glue.SWAPS and the glyph probe's marks; flow_testwin.py checks CYR lacks each
-- and UADD Sans draws each.
CF.SYMBOLS = { 0x3A3, 0x25A1, 0x2620, 0x2713, 0x2717, 0x2605, 0x2665, 0x25A0, 0x25CF, 0x25B2, 0x25BC,
    0x2265, 0x2264, 0x221E }

local function Decode(c)
    local a, n = c:byte(1), #c
    if n == 1 then return a end
    local cp = a % (n == 2 and 32 or n == 3 and 16 or 8)
    for i = 2, n do cp = cp * 64 + c:byte(i) % 64 end
    return cp
end
CF.Decode = Decode

local function Norm(p) return type(p) == "string" and (p:gsub("/", "\\")):lower() or nil end

-- 1: the file draws c; 0: a box; 2: not known. Cached per file and character (reset past 4000).
local known, nKnown = {}, 0
local function Glyph(path, c)
    local p = known[path]
    if not p then p = {} known[path] = p end
    local v = p[c]
    if v == nil then
        local has = type(UADD.GlyphHas) == "function" and UADD.GlyphHas(path, Decode(c))
        v = has == true and 1 or has == false and 0 or 2
        if nKnown >= 4000 then known, nKnown = { [path] = {} }, 0 p = known[path] end
        p[c], nKnown = v, nKnown + 1
    end
    return v
end

-- Every character of s drawn (`sure`: known drawn, as another font must be; else "not known" passes too).
local function AllDrawn(path, s, sure)
    for c in s:gmatch(CHAR) do
        local v = Glyph(path, c)
        if v == 0 or sure and v ~= 1 then return false end
    end
    return true
end

-- Might t hold a character our files lack? ASCII and plain Cyrillic letters (U+0401-U+045F but Ѐ Ѝ ѐ ѝ, Ґ ґ):
-- no, at once. tools/test_char_fix.py checks this agrees with the table for U+0400-U+047F.
function CF.Need(t)
    if type(t) ~= "string" or not t:find("[\128-\255]") then return false end
    return (t:find("[\194-\207\211-\244]") or t:find("\210[^\144\145]") or t:find("\208[\128\141]")
        or t:find("\209[\144\157\160-\191]")) and true or false
end

local function Plain(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end
local function Put(t, c, rep) return (t:gsub(Plain(c), (rep:gsub("%%", "%%%%")))) end

-- A mark, a symbol, an emoji: dropping one loses no word (Latin-1 signs, × ÷, modifiers and combining marks,
-- punctuation, arrows, boxes, CJK punctuation, private use, variation selectors). Anything else is a letter.
local function Mark(cp)
    return cp >= 0xA0 and cp < 0xC0 or cp == 0xD7 or cp == 0xF7 or cp >= 0x2B0 and cp < 0x370
        or cp >= 0x2000 and cp < 0x2C00 or cp >= 0x3000 and cp < 0x3040 or cp >= 0xE000 and cp < 0xF900
        or cp >= 0xFE00 and cp < 0xFE70 or cp >= 0x1F000
end
CF.Mark = Mark

-- The text to show in `path` and how: (s, altPath, uses). altPath: (b), the file that draws all of s. uses: a list of
-- { code point, "same" | "font" | "drop" | "keep", char }, or nil when nothing was done. noAlt: no (b) (the caller
-- cannot switch this text's font). (c) drops only a mark: a LETTER no font of ours can draw here (Korean, Chinese,
-- Greek with no switch) keeps the whole text as it came, and uses says "keep" (a lost letter breaks a word; the
-- detector, BoxChars.lua, still sees the box).
function CF.Fix(t, path, noAlt)
    if not CF.Need(t) or type(path) ~= "string" then return t end
    path = Norm(path)
    if not known[path] and type(UADD.GlyphHas) == "function" and UADD.GlyphHas(path, 65) == nil then return t end
    local orig = t
    local function Keep(c) return orig, nil, { { Decode(c), "keep", c } } end
    local uses, miss, done = nil, nil, {}
    for c in t:gmatch(CHAR) do
        if not done[c] and Glyph(path, c) == 0 then
            done[c] = true
            local cp, rep = Decode(c), nil
            for _, r in ipairs(LOOK[cp] or EMPTY) do
                if AllDrawn(path, r, true) then rep = r break end
            end
            uses = uses or {}
            if rep then
                t = Put(t, c, rep)
                uses[#uses + 1] = { cp, "same", c }
            else
                miss = miss or {}
                miss[#miss + 1] = c
            end
        end
    end
    if not miss then return t, nil, uses end
    local fonts, keep = U.CYR_FONTS or FONTS, {}
    for _, c in ipairs(miss) do                  -- (c) first for what no other file of ours draws (☠): no switch for it
        local some = false
        for _, f in ipairs(fonts) do some = some or Norm(f) ~= path and Glyph(Norm(f), c) == 1 end
        if some and not noAlt then
            keep[#keep + 1] = c
        elseif not Mark(Decode(c)) then
            return Keep(c)
        else
            t = Put(t, c, "")
            uses[#uses + 1] = { Decode(c), "drop", c }
        end
    end
    miss = keep
    if miss[1] then
        for _, f in ipairs(fonts) do
            if Norm(f) ~= path and AllDrawn(Norm(f), t, true) then
                for _, c in ipairs(miss) do uses[#uses + 1] = { Decode(c), "font", c } end
                return t, f, uses
            end
        end
    end
    for _, c in ipairs(miss) do
        if not Mark(Decode(c)) then return Keep(c) end
        t = Put(t, c, "")
        uses[#uses + 1] = { Decode(c), "drop", c }
    end
    return t, nil, uses
end

-- Can UADD show t in `path` with no box and no letter lost (a, b, or only marks dropped)?
function CF.Drawable(t, path)
    local _, _, uses = CF.Fix(t, path or CYR)
    for _, u in ipairs(uses or EMPTY) do
        if u[2] == "keep" or u[2] == "drop" and not Mark(u[1]) then return false end
    end
    return true
end

-- ── (b): our copy of the text's font object, with another of our files ───────────────────────────────────────────
local alts, made = {}, 0          -- "object name|file|size|flags" -> our object (64 at most, like Font.lua's)

local function AltObject(base, path, size, flags)
    local key = tostring(base:GetName()) .. "|" .. path .. "|" .. size .. "|" .. flags
    local o = alts[key]
    if o then return U.KeptFont(o) and o or nil end   -- an addon may have set its file on it (lesson 114)
    if made >= 64 or type(CreateFont) ~= "function" then return nil end
    made = made + 1
    o = CreateFont("UADD_AltFont" .. made)
    if o.CopyFontObject then o:CopyFontObject(base) end
    U.KeepFont(o, path, size, flags)
    if U.MarkOurObject then U.MarkOurObject(o) end
    alts[key] = o
    return o
end

-- Puts `path` on fs through our object; the record for CF.Unalt, or nil (nothing changed). Never on a menu row
-- (lesson 38) or a button's label (its state objects, lesson 46), nor on a text with no object that may go back.
function CF.Alt(fs, path)
    if U.Locked(fs) or U.LabelButton and U.LabelButton(fs) or not fs.GetFontObject then return nil end
    local before = fs:GetFontObject()
    if U.OurObject and U.OurObject(before) and before:GetName() and before:GetName():find("^UADD_AltFont") then
        return nil
    end
    if not U.FontObjectOK(fs, before) then return nil end
    local _, size, flags = fs:GetFont()
    if type(size) ~= "number" or size <= 0 then return nil end
    local o = AltObject(before, path, size, type(flags) == "string" and flags or "")
    if not o then return nil end
    local r, g, b, a = fs:GetTextColor()
    if not U.SetFontObject(fs, o) then return nil end
    local rec = { o = o, before = before, color = r and { r, g, b, a } or nil }
    if rec.color then fs:SetTextColor(r, g, b, a) end
    if Norm((fs:GetFont())) == Norm(path) then return rec end
    CF.Unalt(fs, rec)
    return nil
end

-- The text's own object back, only while our copy is still on it (the addon's newer object is its own).
function CF.Unalt(fs, rec)
    if type(rec) ~= "table" or fs:GetFontObject() ~= rec.o then return end
    U.SetFontObject(fs, rec.before)
    if rec.color then fs:SetTextColor(rec.color[1], rec.color[2], rec.color[3], rec.color[4]) end
end

-- ── Saved once per character: health.charfix["U+XXXX"] = { how, n, mod, ch, font, at } ───────────────────────────
local MAX = 50
function CF.Note(uses, mod, font)
    if type(uses) ~= "table" or not uses[1] then return end
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local h = db.health
    if type(h.charfix) ~= "table" then h.charfix = {} end
    for _, u in ipairs(uses) do
        local k = ("U+%04X"):format(u[1])
        local r = h.charfix[k]
        if type(r) == "table" then
            r.n, r.how = (tonumber(r.n) or 0) + 1, u[2]
        else
            local n = 0
            for _ in pairs(h.charfix) do n = n + 1 end
            if n >= MAX then
                h.charfixMore = (tonumber(h.charfixMore) or 0) + 1
            else
                h.charfix[k] = { how = u[2], n = 1, mod = mod and tostring(mod) or "core", ch = u[3],
                                 font = type(font) == "string" and font or nil, at = type(time) == "function" and time() or nil }
            end
        end
    end
end
