-- Glyph table: which characters each font file UADD draws with really has, and how wide each is, measured by the
-- real client. The files live in the game's archive, not on disk, so nothing offline can read them, and our checks
-- guessed (tools/font_chars.py, a hand list; the harness, 6 per byte). tools/glyph_table.py copies what this saves
-- into tools/data/client_glyphs.json; tools/font_chars.py and the harness's widths (wow_widgets.lua) use it.
-- Once per UADD version, client build and set of measured characters: the owner only logs in and out as usual.
-- Safe by design, as Probe.lua: only a FontString of our own hidden frame; never a game frame, an EditBox or a
-- shared font object. Starts a while after login, never in combat (it waits, then goes on after the fight), and
-- spreads the work over frames (BUDGET_MS of real time per frame, SetFont switches included, and at most MAX_STEPS
-- calls), so there is no hitch. The work runs in a coroutine into a new record (UADD_DB.health.glyphsNext); only a
-- complete one replaces the last complete record (UADD_DB.health.glyphs). An error is kept in the new record's
-- `err`; after TRIES tries with the same key it waits for the next version, build or character set.
-- Box or letter: a character a file lacks is drawn as that file's one box, so every missing character has the
-- same width. That width is read from two private-use characters (no font has them); they must agree, else the
-- file gets no verdicts (all "unsure"). A character is a box only when it is box-wide at SIZE and again at SIZE2:
-- a letter that is box-wide at one size seldom is at the other. When an ASCII letter or digit (every file has
-- those) is still box-wide at both, the box width collides with real letters in that file, so its box verdicts
-- become "unsure". Width 0 (drawn as nothing) is "unsure" too. The importer never lets a "box" verdict take a
-- Ukrainian letter out of the rule (tools/glyph_table.py PROTECTED: it says "verify in game" instead).
-- The run test: the client's box is one fixed shape for every file (13.87 wide at 20 in all three), and widths come
-- back rounded to the screen's pixel step, so a letter about as wide as the box (# Ç Ч ы in FRIZQT___CYR) rounds to
-- the box's width at both sizes. Each character box-wide at both sizes is measured once more as a run of RUN copies
-- against a run of RUN boxes: a letter's small difference adds up past the rounding, a box's does not
-- (tools/glyph_record.py run_glyphs). The loose copies of the files (tools/glyph_table.py COPIES) settle it where
-- they exist; this settles it where they do not.
-- Saved: UADD_DB.health.glyphs = { version, build, client, points, at, size, size2, count, done, fonts = { [path] =
-- { ok, box, box2, w = "cp:width ...", boxes = "cp ...", unsure = "cp ...", tie = "cp ...", wide = "cp ..." (box-wide
-- at both sizes), runbox, run = "cp:width ..." } } }; widths at SIZE.

local U = UADD
local SIZE, SIZE2, EPS, START, RUN = 20, 31, 0.01, 8, 12
local BUDGET_MS, MAX_STEPS, TRIES = 2, 150, 3
local PUA = { 0xE000, 0xF8FF }
-- UADD/Font.lua CANDIDATES in order, then the box guard's file without Cyrillic (BoxGuard.lua FRIZ), then
-- ClassicUA's own file (its font override draws the game's texts in it; not opened when ClassicUA is not there).
-- tools/test_client_glyphs.py keeps this list the same as glyph_table.py CANDIDATES, FRIZ and CLASSICUA.
local FILES = { "Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF", "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf",
    "Fonts\\FRIZQT__.TTF",
    "Interface\\AddOns\\ClassicUA\\assets\\FRIZQT_UA.ttf" }
local MARKS = { 0xD7, 0xF7, 0x2116, 0x2039, 0x203A, 0x2022, 0xB7 }   -- × ÷ № ‹ › • ·
U.GLYPH_MARKS = MARKS                                                -- /uadd test fonts shows them (TestSymbols.lua)
local holder, fs, set, run, busy = nil, nil, nil, nil, false

local function Utf8(cp)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
    if cp < 0x10000 then
        return string.char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
    end
    return string.char(0xF0 + math.floor(cp / 262144), 0x80 + math.floor(cp / 4096) % 64,
        0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
end

-- The code points to measure, each once: the ranges, the marks, every character of our shipped data (GlyphChars.lua).
-- Any code point but controls and surrogates (tools/glyph_table.py extra_chars keeps the same bounds).
local function Points()
    local seen, out = {}, {}
    local function Add(a, b)
        for cp = a, b or a do
            if not seen[cp] and cp >= 0x20 and not (cp >= 0x7F and cp <= 0x9F) and not (cp >= 0xD800 and cp <= 0xDFFF)
                and cp <= 0x10FFFF then
                seen[cp] = true out[#out + 1] = cp
            end
        end
    end
    Add(0x20, 0x7E) Add(0xA0, 0xFF) Add(0x400, 0x45F) Add(0x490, 0x491) Add(0x2010, 0x205E) Add(0x2190, 0x2193)
    for _, cp in ipairs(MARKS) do Add(cp) end
    for _, cp in ipairs(U.GLYPH_CHARS or {}) do if type(cp) == "number" then Add(math.floor(cp)) end end
    return out
end

-- "count:hash" of the points, so a new character set measures again.
local function Sig(points)
    local h = 0
    for _, cp in ipairs(points) do h = (h * 31 + cp) % 2147483647 end
    return #points .. ":" .. h
end

-- The frame's budget: real time (debugprofilestop) and a ceiling on calls. Each SetFont and each width counts.
local clock = type(debugprofilestop) == "function" and debugprofilestop or nil
local t0, steps = 0, 0
local function Now()
    if not clock then return nil end
    local ok, v = pcall(clock)
    return ok and type(v) == "number" and v or nil
end
local function Fresh() steps = 0 t0 = Now() or 0 end
local function Step()
    steps = steps + 1
    local now = Now()
    if steps >= MAX_STEPS or (now and now - t0 >= BUDGET_MS) then
        set = nil
        coroutine.yield()                                 -- next frame: set the font again
        Fresh()
    end
end

-- `path` at `size` on our own FontString; true when the client opened it (read back, lesson 2).
local function Open(path, size)
    if not fs then
        holder = CreateFrame("Frame")
        holder:Hide()
        fs = holder:CreateFontString(nil, "BACKGROUND")
    end
    local key = path .. "|" .. size
    if set ~= key then
        fs:SetFont(path, size, "")
        Step()
        local got = fs:GetFont()
        if type(got) ~= "string" or got:gsub("/", "\\"):lower() ~= path:gsub("/", "\\"):lower() then return false end
        set = key
    end
    return true
end

-- The width of one character in `path` at `size`, or nil. A missing or failing width method is an error (kept in
-- the record's `err`), not a quiet "unsure" for every character.
local function Char(cp) return cp == 0x7C and "||" or Utf8(cp) end   -- "|" alone starts an escape

local function WidthText(path, size, text)
    if not Open(path, size) then return nil end
    fs:SetText(text)
    local w = fs:GetUnboundedStringWidth()
    fs:SetText("")
    Step()
    return type(w) == "number" and w or nil
end

local function Width(path, size, cp) return WidthText(path, size, Char(cp)) end

local function R(w) return ("%.2f"):format(w) end
local function Near(a, b) return math.abs(a - b) <= EPS end
local function Alnum(cp) return (cp >= 0x30 and cp <= 0x39) or (cp >= 0x41 and cp <= 0x5A) or (cp >= 0x61 and cp <= 0x7A) end

local function Font(path, points)
    if not Open(path, SIZE) then return { ok = false } end
    local b1, b2 = Width(path, SIZE, PUA[1]), Width(path, SIZE, PUA[2])
    local c1, c2 = Width(path, SIZE2, PUA[1]), Width(path, SIZE2, PUA[2])
    local box = b1 and b2 and c1 and c2 and b1 > 0 and Near(b1, b2) and Near(c1, c2)
    local rec = { ok = true, box = box and R(b1) or nil, box2 = box and R(c1) or nil }
    local w, boxes, unsure, tie, wide = {}, {}, {}, {}, {}
    for _, cp in ipairs(points) do
        local a = Width(path, SIZE, cp)
        if not a then
            unsure[#unsure + 1] = cp
        else
            w[#w + 1] = cp .. ":" .. R(a)
            if a <= 0 or not box then
                unsure[#unsure + 1] = cp
            elseif Near(a, b1) then
                local b = Width(path, SIZE2, cp)
                if b and Near(b, c1) then
                    wide[#wide + 1] = cp
                    if Alnum(cp) then tie[#tie + 1] = cp else boxes[#boxes + 1] = cp end
                end
            end
        end
    end
    if #tie > 0 then                                  -- the box width is a letter's too here: no box is proven
        for _, cp in ipairs(boxes) do unsure[#unsure + 1] = cp end
        boxes = {}
    end
    rec.w, rec.boxes, rec.unsure, rec.tie, rec.wide = table.concat(w, " "), table.concat(boxes, " "),
        table.concat(unsure, " "), table.concat(tie, " "), table.concat(wide, " ")
    -- The run test (see the top): RUN boxes, then RUN copies of each character box-wide at both sizes.
    if box and #wide > 0 then
        local rb = WidthText(path, SIZE, Utf8(PUA[1]):rep(RUN))
        if rb and rb > 0 then
            local run = {}
            for _, cp in ipairs(wide) do
                local a = WidthText(path, SIZE, Char(cp):rep(RUN))
                if a then run[#run + 1] = cp .. ":" .. R(a) end
            end
            rec.runbox, rec.run = R(rb), table.concat(run, " ")
        end
    end
    return rec
end

-- (interface number, build string) of the client; each nil when the client does not say.
local function Build()
    local ok, _, build, _, iface = pcall(GetBuildInfo)
    if not ok then return nil, nil end
    return iface, build ~= nil and tostring(build) or nil
end

local function Measure(rec, points)
    for _, path in ipairs(FILES) do
        set = nil
        rec.fonts[path] = Font(path, points)
    end
    rec.count = #points
    rec.done = true
end

local function InCombat() return InCombatLockdown and InCombatLockdown() end

local ev = CreateFrame("Frame")

-- The new record is complete: it becomes the record; the try record goes.
local function Swap(db, rec)
    rec.tries = nil
    db.health.glyphs = rec
    db.health.glyphsNext = nil
end

local function Tick()
    if not run then busy = false return end
    if InCombat() then                                 -- wait for the fight to end, then go on
        busy = false
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
        return
    end
    set = nil
    Fresh()
    local ok, err = coroutine.resume(run.co)
    if not ok then
        run.rec.err = tostring(err):sub(1, 300)
        run, busy = nil, false
        return
    end
    if coroutine.status(run.co) == "dead" then
        if run.rec.done then Swap(run.db, run.rec) end
        run, busy = nil, false
        return
    end
    busy = true
    if not pcall(C_Timer.After, 0, function()
        local okT, errT = pcall(Tick)
        if not okT and run then run.rec.err = tostring(errT):sub(1, 300) run, busy = nil, false end
    end) then
        run.rec.err = "C_Timer.After failed"
        run, busy = nil, false
    end
end

-- Measures when this version, build and character set have no complete table yet, and fewer than TRIES tries
-- with that key ended in an error or a logout.
local function Start()
    if run then if not busy then Tick() end return end
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local iface, client = Build()
    local points = Points()
    local sig = Sig(points)
    local g = db.health.glyphs
    if type(g) == "table" and g.done and g.version == U.version and g.build == iface and g.client == client
        and g.points == sig then
        db.health.glyphsNext = nil
        return
    end
    local last = db.health.glyphsNext
    local tries = 1
    if type(last) == "table" and last.version == U.version and last.build == iface and last.client == client
        and last.points == sig then
        tries = (tonumber(last.tries) or 1) + 1
        if tries > TRIES then return end               -- gave up for this key: wait for a new version or build
    end
    if InCombat() then pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED") return end
    local rec = { version = U.version, build = iface, client = client, points = sig, at = time(), size = SIZE,
                  size2 = SIZE2, done = false, tries = tries, fonts = {} }
    db.health.glyphsNext = rec
    run = { db = db, rec = rec, co = coroutine.create(function() Measure(rec, points) end) }
    Tick()
end

ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_ENABLED" then
        pcall(self.UnregisterEvent, self, event)
        pcall(C_Timer.After, 1, function() pcall(Start) end)
        return
    end
    pcall(C_Timer.After, START, function() pcall(Start) end)
end)
