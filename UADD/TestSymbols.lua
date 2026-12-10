-- /uadd test fonts, section «Символи»: every character UADD's core swaps or fixes, in every font a text may meet.
-- Rows: the characters of the core's own tables, read at open (no list here to drift): U.CharFix.LOOK's keys (a),
-- U.CharFix.SYMBOLS (b), the glue swaps' characters (U.Glue.SWAPS), the glyph probe's marks (U.GLYPH_MARKS) and
-- U.GLYPH_CHARS. Columns: the game's font objects (those the client has) and UADD Sans, our own file.
-- A cell is «Готово <char> 60» set as a module sets its text: the column's object, U.CyrFix (our Cyrillic font),
-- U.Hooks.Watch (the core's SetText hook: U.Glue then U.CharFix), then SetText. Then it is judged from what it shows:
-- a font with Cyrillic, no character its file lacks (UADD.GlyphHas), no box measured (U.BoxChars), the word kept, and
-- the char shown or swapped for a look-alike (a mark dropped is «знак зник»: the player loses it).

local U = UADD
local T = U.TestWindow
if not T then return end

local WORD = "Готово"
local OBJECTS = { "GameFontNormal", "GameFontHighlightSmall", "GameTooltipText", "ChatFontNormal",
    "GameFontNormalLarge", "NumberFontNormal" }
local kept = setmetatable({}, { __mode = "k" })

local function Utf8(cp)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
    return string.char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
end

local function Norm(p) return type(p) == "string" and (p:gsub("/", "\\")):lower() or nil end

local function Sans()
    for _, f in ipairs(U.CYR_FONTS or {}) do
        if Norm(f):find("uaddsans", 1, true) then return f end
    end
end

local function Columns()
    local cols = {}
    for _, n in ipairs(OBJECTS) do
        if type(rawget(_G, n)) == "table" then cols[#cols + 1] = { label = n, obj = n } end
    end
    local sans = Sans()
    if sans and rawget(_G, "GameFontNormal") then
        cols[#cols + 1] = { label = "UADD Sans", obj = "GameFontNormal", sans = sans }
    end
    return cols
end

local function Rows()
    local seen, list, CF = {}, {}, U.CharFix
    local function Add(cp)
        cp = tonumber(cp)
        if cp and cp >= 0x80 and cp < 0x10000 and not seen[cp] then seen[cp] = true list[#list + 1] = cp end
    end
    for cp in pairs(CF.LOOK or {}) do Add(cp) end
    for _, cp in ipairs(CF.SYMBOLS or {}) do Add(cp) end
    for _, s in ipairs(U.Glue and U.Glue.SWAPS or {}) do
        for ch in s[1]:gmatch("[\194-\244][\128-\191]*") do Add(CF.Decode(ch)) end
    end
    for _, cp in ipairs(U.GLYPH_MARKS or {}) do Add(cp) end
    for _, cp in ipairs(U.GLYPH_CHARS or {}) do Add(cp) end
    table.sort(list)
    local rows = {}
    for i, cp in ipairs(list) do
        local ch = Utf8(cp)
        rows[i] = { label = ("U+%04X"):format(cp), cp = cp, ch = ch, sample = WORD .. " " .. ch .. " 60" }
    end
    return rows
end

local function Make(parent, col)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if not U.SetFontObject(fs, rawget(_G, col.obj)) then error("no font object " .. col.obj, 0) end
    if col.sans and not U.CharFix.Alt(fs, col.sans) then error("UADD Sans did not take", 0) end
    return fs
end

-- Did the core keep the char, or show it as the core's own tables say it may (a glue swap, a look-alike)?
local function Shown(row, text)
    if text:find(row.ch, 1, true) then return true end
    if U.Glue.Swap(row.sample) ~= row.sample then return true end
    for _, r in ipairs(U.CharFix.LOOK[row.cp] or {}) do
        if text:find(r, 1, true) then return true end
    end
    return false
end

local function Judge(fs, row)
    local text, path = U.Plain(fs:GetText()), fs:GetFont()
    if type(text) ~= "string" then return false, "тексту немає" end
    if not (U.IsCyrFont(path) or U.Glue.FamilyCyr(fs, text)) then return false, "шрифт без кирилиці" end
    local drawn = U.IsCyrFont(path) and path or U.CharFix.CYR
    for ch in text:gmatch("[\194-\244][\128-\191]*") do
        local cp = U.CharFix.Decode(ch)
        if UADD.GlyphHas(drawn, cp) == false then
            return false, ("квадратик U+%04X у %s"):format(cp, (Norm(drawn):match("([^\\]+)$")))
        end
    end
    if U.BoxChars(fs) > 0 then return false, "квадратик (замір)" end
    if not text:find(WORD, 1, true) then return false, "слово зникло" end
    if not Shown(row, text) then return false, "знак зник" end
    return true
end

local function Fill(fs, row, col)
    if not col.sans and not U.CyrFix(fs, kept) then return false, "шрифт без кирилиці" end
    U.Hooks.Watch(fs)
    fs:SetText(row.sample)
    return Judge(fs, row)
end

T.Section({ key = "symbols", title = "Символи", Columns = Columns, Rows = Rows, Make = Make, Fill = Fill })
