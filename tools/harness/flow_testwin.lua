-- /uadd test fonts' window (UADD/TestWindow.lua, TestSymbols.lua) in the offline client, for flow_testwin.py.
-- Loaded before UADD: the cut (H.twcut) must be in before UADD's files run; the game's font objects the harness
-- lacks are made here as the client has them (file, size, flags), so each column of the window is there.
local H = HARNESS
local M = {}
H.testwin = M

local cut = { wasCut = false }       -- a mutant: cut.old taken out of UADD's cut.file before it runs
H.twcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if cut.file and addon == "UADD" and path == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

for name, f in pairs({ ChatFontNormal = { "Fonts\\ARIALN.TTF", 14, "" },
                       GameFontNormalLarge = { "Fonts\\FRIZQT__.TTF", 16, "" },
                       NumberFontNormal = { "Fonts\\ARIALN.TTF", 14, "OUTLINE" } }) do
    if not rawget(_G, name) then CreateFont(name):SetFont(f[1], f[2], f[3]) end
end
UIParent:SetSize(1365, 768)          -- 1080p at the default UI scale: the smallest height a player has

local WORD = "Готово"
local SANS = "interface\\addons\\uadd\\fonts\\uaddsans.ttf"
local function Norm(p) return type(p) == "string" and (p:gsub("/", "\\")):lower() or "" end
local function T() return UADD.TestWindow end
local function Win() return T() and T().Frame() end
local function Shown() local w = Win() return w and w:IsShown() and true or false end
local function Out(t) return table.concat(t, "; ") end

function M.slash(s) SlashCmdList.UADD(s) end

-- The harness's widths (wow_glyphs.lua) know only the characters UADD's probe measured; any other one measures as
-- the file's box, so U.BoxChars calls Σ in ARIALN.TTF a box although the client's table (UADD/GlyphHave.lua, the
-- files' own cmaps) says the file draws it. Here, as in the client: a character the table says a file of ours draws
-- gets a width of its own (not the box's). Returns how many were added.
function M.clientWidths()
    local tbl, n = H.GlyphTable and H.GlyphTable(), 0
    if type(tbl) ~= "table" then return 0 end
    for _, path in ipairs({ "fonts\\frizqt___cyr.ttf", "fonts\\arialn.ttf", SANS }) do
        local f = tbl[path]
        if f then
            local w = (f.box or f.size * 0.5) * 0.7
            for cp = 0x80, 0x2FFF do
                if f.w[cp] == nil and not f.boxes[cp] and UADD.GlyphHas(path, cp) == true then f.w[cp], n = w, n + 1 end
            end
        end
    end
    return n
end

-- boxes.lua judges a text in any of our Cyrillic files by FRIZQT___CYR.TTF's list (font_chars.RANGES): a char only
-- UADD Sans or ARIALN.TTF draws (CharFix's route b) is a hit there. Here a text in another of our files whose every
-- char the client's table says that file draws is left out of that rule (its H.boxTheirFile hook); any other text
-- is judged as before. Returns how many texts it left out so far (M.leftOut).
M.leftOut = 0
function M.clientFiles()
    local by = H.boxTheirFile
    H.boxTheirFile = function(fs)
        if by and by(fs) then return true end
        local f, t = rawget(fs, "__font"), rawget(fs, "__text")
        local p = type(f) == "table" and Norm(f[1]) or ""
        if type(t) ~= "string" or p == "fonts\\frizqt___cyr.ttf" or not UADD.IsCyrFont(p) then return false end
        for ch in t:gmatch("[\194-\244][\128-\191]*") do
            if UADD.GlyphHas(p, UADD.CharFix.Decode(ch)) ~= true then return false end
        end
        M.leftOut = M.leftOut + 1
        return true
    end
end

-- UADD Sans as the client draws it (the owner's /uadd test, 2026-12-11; LESSONS12.md, lesson 75 again): a char the
-- file lacks draws as its own U+FFFD (1 em; the client's files have none, so theirs is the client's 0.69 em box), and
-- each glyph's advance snaps to whole pixels (1 per unit here). So — № ← → (1000-1020 units) measure box-wide alone
-- and as a run; only the file's cmap tells them real. Off for other files and for texts with codes or lines.
function M.clientSans()
    local tbl = H.GlyphTable and H.GlyphTable()
    local f = type(tbl) == "table" and tbl[SANS]
    if not f then return false end
    local old, box = H.Widget.GetUnboundedStringWidth, f.w[0xFFFD] or f.box
    H.Widget.GetUnboundedStringWidth = function(self)
        local fs = rawget(self, "__fs") or self
        local font, t = rawget(fs, "__font"), rawget(fs, "__text")
        if type(font) ~= "table" or Norm(font[1]) ~= SANS or type(t) ~= "string" or t:find("[|\n]") then return old(self) end
        local size, w = (tonumber(font[2]) or 12) * (fs.__scale or 1), 0
        for ch in t:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
            local cp = UADD.CharFix.Decode(ch)
            local g = not f.boxes[cp] and f.w[cp] or box
            w = w + math.floor(g * size / f.size + 0.5)
        end
        return w
    end
    return true
end

-- Cell of a row (by code point) and a column (by label).
local function Cell(g, cp, label)
    for r, row in ipairs(g.rows) do
        if row.cp == cp then
            for c, col in ipairs(g.cols) do
                if col.label == label then return g.cells[r][c], g.res[r][c] end
            end
        end
    end
end

function M.healthKeys()
    local h = (UADD_DB or {}).health or {}
    local out = {}
    for _, k in ipairs({ "charfix", "boxchars" }) do
        for key in pairs(type(h[k]) == "table" and h[k] or {}) do out[#out + 1] = k .. ":" .. key end
    end
    table.sort(out)
    return table.concat(out, ",") .. "|" .. tostring(h.charfixMore) .. "|" .. tostring(h.boxcharsMore)
end

-- 1: rows render, the summary counts every cell, it fits the screen, Esc closes it.
function M.step1()
    M.slash("test fonts")
    local g, bad = T() and T().Grid(), {}
    if not Shown() or not g then return false, "window not shown" end
    if #g.rows < 30 or #g.cols < 7 then bad[#bad + 1] = ("only %d rows, %d columns"):format(#g.rows, #g.cols) end
    local shownCells = 0
    for r = 1, #g.rows do
        for c = 1, #g.cols do
            local fs, res = g.cells[r][c], g.res[r][c]
            local t = fs:GetText()
            if type(t) ~= "string" or not t:find(WORD, 1, true) then bad[#bad + 1] = "empty " .. g.rows[r].label end
            if not UADD.IsCyrFont((fs:GetFont())) then bad[#bad + 1] = "not Cyrillic " .. g.rows[r].label .. " " .. g.cols[c].label end
            if not (res and res.ok) then bad[#bad + 1] = ("red %s %s: %s"):format(g.rows[r].label, g.cols[c].label, tostring(res and res.why)) end
            if fs:IsShown() then shownCells = shownCells + 1 end
        end
    end
    local sum = Win().summary:GetText() or ""
    local n = #g.rows * #g.cols
    if g.n ~= n or not sum:find("Усе гаразд: " .. n, 1, true) then bad[#bad + 1] = ("summary %q, n %s of %d"):format(sum, tostring(g.n), n) end
    if shownCells == 0 or shownCells > n then bad[#bad + 1] = "shown cells " .. shownCells end
    if Win():GetHeight() > UIParent:GetHeight() or Win():GetWidth() > UIParent:GetWidth() then
        bad[#bad + 1] = ("window %dx%d past the screen"):format(Win():GetWidth(), Win():GetHeight())
    end
    local esc = false
    for _, name in ipairs(UISpecialFrames or {}) do esc = esc or name == "UADD_TestWindow" end
    if not esc then bad[#bad + 1] = "not in UISpecialFrames (Esc)" end
    return #bad == 0, Out(bad) .. (#bad == 0 and (" %d rows x %d cols"):format(#g.rows, #g.cols) or "")
end

-- 2: a char the font lacks is fixed: ☠ in GameFontNormal drawn by UADD Sans, kept; " · " a glue swap;
-- each CharFix.SYMBOLS lacked by our main file and drawn by UADD Sans.
function M.step2()
    local g, bad = T().Grid(), {}
    local fs = Cell(g, 0x2620, "GameFontNormal")
    if not fs then return false, "no skull cell" end
    if Norm((fs:GetFont())) ~= SANS then bad[#bad + 1] = "skull drawn in " .. Norm((fs:GetFont())) end
    if not (fs:GetText() or ""):find("\226\152\160", 1, true) then bad[#bad + 1] = "skull lost: " .. tostring(fs:GetText()) end
    local dot = Cell(g, 0xB7, "GameFontNormal")
    if not dot or dot:GetText() ~= WORD .. ", 60" then bad[#bad + 1] = "dot: " .. tostring(dot and dot:GetText()) end
    for _, cp in ipairs(UADD.CharFix.SYMBOLS) do
        if UADD.GlyphHas(UADD.CharFix.CYR, cp) ~= false then bad[#bad + 1] = ("U+%04X: CYR has it"):format(cp) end
        if UADD.GlyphHas(SANS, cp) ~= true then bad[#bad + 1] = ("U+%04X: UADD Sans lacks it"):format(cp) end
        local row = false
        for _, r in ipairs(g.rows) do row = row or r.cp == cp end
        if not row then bad[#bad + 1] = ("U+%04X: no row"):format(cp) end
    end
    return #bad == 0, Out(bad)
end

-- 3: opened again: shown, the same grid, the same count, no new text made.
function M.step3()
    local g = T().Grid()
    local n, cell = g.n, g.cells[1][1]
    M.slash("test fonts")
    M.slash("test fonts")
    local g2 = T().Grid()
    local ok = Shown() and g2 == g and g2.n == n and g2.cells[1][1] == cell and g2.bad == 0
    return ok, ("shown %s same %s n %s/%s bad %s"):format(tostring(Shown()), tostring(g2 == g), tostring(g2 and g2.n), n, tostring(g2 and g2.bad))
end

-- 4: in combat not shown (a line says when); shown once the fight ends.
function M.step4()
    Win():Hide()
    H.combat = true
    M.slash("test fonts")
    local during = Shown()
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    local after = Shown()
    return not during and after, ("in combat shown %s, after %s"):format(tostring(during), tostring(after))
end

-- 5: UADD off with it open, then /uadd test fonts, then on: no error, shown.
function M.step5()
    M.slash("all off")
    M.slash("test fonts")
    local off = Shown()
    M.slash("all on")
    M.slash("test fonts")
    return off and Shown(), ("shown while off %s, after on %s"):format(tostring(off), tostring(Shown()))
end

-- 7: an error inside (the core hook throws): the window closes, UADD reports it; then it opens again.
function M.step7()
    local watch = UADD.Hooks.Watch
    UADD.Hooks.Watch = function() error("testwin boom") end
    M.slash("test fonts")
    UADD.Hooks.Watch = watch
    local closed = not Shown()
    M.slash("test fonts")
    local g = T().Grid()
    return closed and Shown() and g and g.bad == 0, ("closed %s, again shown %s bad %s"):format(tostring(closed), tostring(Shown()), tostring(g and g.bad))
end

-- 9: the window finds a real fault: CharFix cut (identity), ☠ in GameFontNormal red, the summary says problems.
function M.step9()
    H.boxQuiet = true
    local fix = UADD.CharFix.Fix
    UADD.CharFix.Fix = function(t) return t end
    local g = T().Grid()
    for r = 1, #g.rows do for c = 1, #g.cols do g.cells[r][c]:SetText("") end end   -- the core hook fixes anew
    M.slash("test fonts")
    UADD.CharFix.Fix = fix
    local _, res = Cell(g, 0x2620, "GameFontNormal")
    local sum = Win().summary:GetText() or ""
    local red = 0
    for r = 1, #g.rows do for c = 1, #g.cols do red = red + (g.res[r][c].ok and 0 or 1) end end
    local fs = Cell(g, 0x2620, "GameFontNormal")
    local cr, cg = fs:GetTextColor()
    local ok = res and not res.ok and red > 0 and g.bad == red and sum:find("Проблем: " .. red, 1, true) ~= nil
        and cr == 1 and cg < 0.5 and Win().why[1]:GetText() ~= nil and Win().why[1]:GetText() ~= ""
    return ok, ("skull %s (%s), red %d, bad %s, summary %q, colour %s,%s"):format(tostring(res and res.ok),
        tostring(res and res.why), red, tostring(g.bad), sum, tostring(cr), tostring(cg))
end
