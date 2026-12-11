-- UADD per-character box detector (docs/LESSONS9.md lesson 75). BoxGuard.lua judges a whole text by its width: one
-- boxed "·" in a long line changes it too little (0 cases noted while the owner found 4). This judges each character.
--   * Font: the text's named font object when its file is the object's own (on our hidden probe by U.SetFontObject:
--     the family picks its member per alphabet as on the text); else its file, size, flags (menu row: GetFont only).
--   * Box: a character a file lacks draws one fixed-width box, read from two private-use characters (Glyphs.lua).
--   * Ties (a letter about box-wide: Ч ы Ç in FRIZQT___CYR, ф щ њ in ARIALN): box-wide also as a run (Wide); Cyrillic
--     counts only when the font lacks it all (ж and д box-wide too) or for є і ї ґ (a Russian-only font); a Latin-1
--     letter only when é and ü are box-wide too; a mark when box-wide at a 2nd size too (a file), not real in the record.
--     Our own file (UADD Sans): its cmap (GlyphHave.lua) settles it, since its box is its U+FFFD, 1 em: — № ← → tie.
-- Found: health.boxchars["<font>|U+XXXX"] = { n, ch, font, size, mod, where, at, all } (MAX_KEYS keys, then
-- boxcharsMore counts); looked: health.boxlook = { texts, mods, since, last, version } (lesson 63). tools/missed.py
-- prints both. Read only (our own hidden probes only), never throws, only Cyrillic texts, cached per font+character.
local U = UADD
local EPS, MAX_KEYS, KEEP, MAX_NEW, PLUS, MAX_SOON, MAX_BYTES, RUN = 0.01, 50, 2000, 24, 7, 60, 4000, 12
local CYR, PUA = "[\208\209\210][\128-\191]", { 0xE000, 0xF8FF }
local UKR = { [0x404] = true, [0x406] = true, [0x407] = true, [0x454] = true, [0x456] = true, [0x457] = true,
    [0x490] = true, [0x491] = true }               -- Є І Ї є і ї Ґ ґ
local CYR_ALL, LAT_ALL = { 0x436, 0x434 }, { 0xE9, 0xFC }   -- ж д; é ü: box-wide both = the font lacks the script
local verdict, boxes, kept = {}, {}, 0         -- "source|cp" -> true / false / "?"; "source@size" -> width / false
local real = {}                                -- file (lower) -> { [cp] = true }: real glyphs per the glyph record
local objProbe, pathProbe, objOn, pathOn = nil, nil, nil, nil
local spent, keys = 0, nil

local function Utf8(cp)                       -- below 0x10000 only (Decode gives no more)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
    return string.char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
end

-- The code point of one UTF-8 character, or nil when it is not well made.
local function Decode(ch)
    local a, n = ch:byte(1), #ch
    local need = (a >= 0xF0 and 0) or (a >= 0xE0 and 3) or (a >= 0xC2 and 2) or 0
    if need ~= n then return nil end
    local cp = a % (need == 2 and 32 or 16)
    for i = 2, n do cp = cp * 64 + ch:byte(i) % 64 end
    return cp
end

local function Same(a, b)
    return type(a) == "string" and type(b) == "string" and (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

local function Health()
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    return db.health
end

-- The font `fs` draws with, or nil when it cannot be told.
local function Source(fs)
    local path, size, flags = fs:GetFont()
    size = tonumber(size)
    if type(path) ~= "string" or not size or size <= 0 then return nil end
    flags = type(flags) == "string" and flags or ""
    local file = path:match("([^\\/]+)$") or path
    local src = { key = ("%s|%.2f|%s"):format(path:lower(), size, flags), path = path, size = size, flags = flags,
        name = file, own = (path:gsub("/", "\\")):lower():find("\\addons\\uadd\\fonts\\", 1, true) ~= nil }
    if U.Locked(fs) or not U.SafeFontObject then return src end
    local o = U.SafeFontObject(fs)
    if type(o) ~= "table" then return src end
    local op, osize, oflags = o:GetFont()
    local name = o.GetName and o:GetName()
    if type(name) == "string" and Same(op, path) and math.abs((tonumber(osize) or 0) - size) < 0.01
        and (oflags or "") == flags then
        src.obj, src.name, src.key = o, name, name .. "|" .. src.key
    end
    return src
end

local function NewProbe()
    local holder = CreateFrame("Frame")
    holder:Hide()
    return holder:CreateFontString(nil, "BACKGROUND")
end

-- A probe that draws as `src` at `size` (an object: its own size), or nil. One probe only ever gets objects and one
-- only files: a file set by hand would stay over any later object (lesson 44).
local function Ready(src, size)
    if src.obj then
        objProbe = objProbe or NewProbe()
        if objOn ~= src.obj then
            objOn = nil
            if not U.SetFontObject(objProbe, src.obj) then return nil end
            objOn = src.obj
        end
        return Same((objProbe:GetFont()), src.path) and objProbe or nil
    end
    pathProbe = pathProbe or NewProbe()
    local k = src.key .. "@" .. size
    if pathOn ~= k then
        pathOn = nil
        pathProbe:SetFont(src.path, size, src.flags)
        if not Same((pathProbe:GetFont()), src.path) then return nil end
        pathOn = k
    end
    return pathProbe
end

local function Width(p, cp, run)               -- run: that many copies in a row
    if not p then return nil end
    spent = spent + 1
    p:SetText((cp == 0x7C and "||" or Utf8(cp)):rep(run or 1))
    local w = p:GetUnboundedStringWidth()
    p:SetText("")
    return type(w) == "number" and w > 0 and w or nil
end

local function Keep(t, k, v)
    if kept >= KEEP then verdict, boxes, kept = {}, {}, 0 end
    if t == "v" then verdict[k] = v else boxes[k] = v end
    kept = kept + 1
    return v
end

-- The box's width for `src` at `size` (`run` boxes in a row), or false (the two private-use characters disagree).
local function Box(src, size, run)
    local k = src.key .. "@" .. size .. "x" .. (run or 1)
    if boxes[k] ~= nil then return boxes[k] end
    local p = Ready(src, size)
    local a, b = Width(p, PUA[1], run), Width(p, PUA[2], run)
    return Keep("b", k, a ~= nil and b ~= nil and math.abs(a - b) <= EPS and a or false)
end

-- true: `cp` is box-wide in `src` (also as a run of RUN, and a file at a second size too); false: it is not; nil:
-- cannot be told. Widths come back rounded to the pixel step, so a letter about box-wide (# Ç Ч ы) rounds to the
-- box's width; RUN copies add its small difference up past the rounding (Glyphs.lua's run test).
local function Wide(src, cp)
    local b, rb = Box(src, src.size), Box(src, src.size, RUN)
    local w = b and rb and Width(Ready(src, src.size), cp)
    if not w then return nil end
    if math.abs(w - b) > EPS then return false end
    local rw = Width(Ready(src, src.size), cp, RUN)
    if not rw then return nil end
    if math.abs(rw - rb) > EPS then return false end
    if src.obj then return true end
    local size2 = src.size + PLUS
    local b2 = Box(src, size2)
    local w2 = b2 and Width(Ready(src, size2), cp)
    if not w2 then return nil end
    return math.abs(w2 - b2) <= EPS
end

-- Real glyphs of a file per the glyph record: measured there (one, and a run: rec.run), and not box-wide.
local function Real(path, cp)
    local k = path:lower()
    if real[k] == nil then
        real[k] = {}
        local g = Health().glyphs
        for p, rec in pairs(type(g) == "table" and type(g.fonts) == "table" and g.fonts or {}) do
            local mine = Same(p, path) and type(rec) == "table"
            for _, pair in ipairs(mine and { { rec.w, rec.box }, { rec.run, rec.runbox } } or {}) do
                local list, box = pair[1], tonumber(pair[2])
                for c, w in (box and type(list) == "string" and list or ""):gmatch("(%d+):([%d%.]+)") do
                    if math.abs((tonumber(w) or box) - box) > EPS then real[k][tonumber(c)] = true end
                end
            end
        end
    end
    return real[k][cp] == true
end

local function Cached(src, cp, judge)
    local k = src.key .. "|" .. cp
    local v = verdict[k]
    if v == nil then
        if spent >= MAX_NEW then return nil end           -- no budget left in this look: next time
        v = judge(src, cp)
        if v == nil then v = "?" end
        Keep("v", k, v)
    end
    if v == "?" then return nil end
    return v
end

local function All(src, list)
    local a, b = Cached(src, list[1], Wide), Cached(src, list[2], Wide)
    if a == nil or b == nil then return nil end
    return a and b
end

-- true: a box; "all": the font lacks the character's whole script; false or nil: no box, or no verdict.
local function Judge(src, cp)
    if src.own and U.GlyphHas and U.GlyphHas(src.path, cp) == true then return false end   -- the cmap: no tie
    if cp >= 0x400 and cp <= 0x4FF then
        local lacks = All(src, CYR_ALL)
        if lacks then return "all" end
        if lacks == nil or not UKR[cp] then return lacks end
    elseif cp >= 0xC0 and cp <= 0xFF and cp ~= 0xD7 and cp ~= 0xF7 then
        local lacks = All(src, LAT_ALL)
        if lacks then return "all" end
        return lacks
    elseif cp >= 0xE000 and cp <= 0xF8FF then
        return false
    end
    if Real(src.path, cp) then return false end
    return Cached(src, cp, Wide)
end

local function Note(src, cp, ch, all, fs, mod)
    local h = Health()
    local list = type(h.boxchars) == "table" and h.boxchars or {}
    h.boxchars = list
    local key = ("%s|U+%04X"):format(src.name, cp)
    local e = list[key]
    if type(e) ~= "table" then
        if not keys then
            keys = 0
            for _ in pairs(list) do keys = keys + 1 end
        end
        if keys >= MAX_KEYS then
            h.boxcharsMore = (tonumber(h.boxcharsMore) or 0) + 1
            return
        end
        e, keys = {}, keys + 1
        list[key] = e
    end
    e.n = (tonumber(e.n) or 0) + 1
    e.ch, e.font, e.size, e.all = ch, src.name, src.size, all or nil
    e.mod = mod or e.mod or "?"
    e.where = U.BoxSample and U.BoxSample(fs) or "?"   -- nearest frame name and the text's start (BoxGuard.lua)
    e.at = type(time) == "function" and time() or nil
end

local function Looked(mod)
    local h = Health()
    local l = type(h.boxlook) == "table" and h.boxlook or {}
    h.boxlook = l
    l.texts = (tonumber(l.texts) or 0) + 1
    l.last = type(time) == "function" and time() or nil
    l.since = l.since or l.last
    l.version = U.version
    if mod then
        l.mods = type(l.mods) == "table" and l.mods or {}
        l.mods[mod] = (tonumber(l.mods[mod]) or 0) + 1
    end
end

local function Look(fs, text, mod)
    if type(fs) ~= "table" then return 0 end
    text = U.Plain(text) or U.Plain(fs:GetText())
    if not text or not text:find(CYR) then return 0 end
    mod = type(mod) == "string" and mod or nil
    Looked(mod)
    if #text > MAX_BYTES then text = text:sub(1, MAX_BYTES) end
    local src = Source(fs)
    if not src then return 0 end
    spent = 0
    local seen, allDone, found = {}, {}, 0
    for ch in text:gmatch("[\194-\244][\128-\191]*") do
        local cp = not seen[ch] and Decode(ch)
        seen[ch] = true
        local v = cp and Judge(src, cp)
        local script = v == "all" and (cp < 0x400 and "lat" or "cyr")
        if v and not (script and allDone[script]) then
            if script then allDone[script] = true end
            found = found + 1
            Note(src, cp, ch, script and true, fs, mod)
        end
    end
    return found
end

-- The characters of `text` (nil: fs's own) that `fs` draws as boxes, recorded; returns how many. Read only, never
-- throws. `mod`: the module's key, for the record.
function U.BoxChars(fs, text, mod)
    local ok, n = pcall(Look, fs, text, mod)
    if not ok then return 0 end
    return n
end

-- A text BoxGuard does not watch (a menu row, a tooltip line): looked at once, one frame later (its text is set
-- after its font), at most MAX_SOON a frame, never in combat.
local pending, queued = setmetatable({}, { __mode = "k" }), false

local function Flush()
    local list, n = {}, 0
    for fs, mod in pairs(pending) do
        n = n + 1
        list[n], list[-n], pending[fs] = fs, mod, nil
        if n >= MAX_SOON then break end
    end
    if next(pending) then queued = true C_Timer.After(0, function() queued = false pcall(Flush) end) end -- the rest
    if InCombatLockdown and InCombatLockdown() then return end
    for i = 1, n do U.BoxChars(list[i], nil, list[-i] ~= true and list[-i] or nil) end
end

function U.BoxCharsSoon(fs, mod)
    pcall(function()
        if type(fs) ~= "table" then return end
        pending[fs] = mod or true
        if queued or not (C_Timer and C_Timer.After) then return end
        queued = true
        C_Timer.After(0, function() queued = false pcall(Flush) end)
    end)
end

-- For the checks: forget what was measured (a new font world, a new saved table).
function U.BoxCharsForget() verdict, boxes, kept, real, objOn, pathOn, keys = {}, {}, 0, {}, nil, nil, nil end
