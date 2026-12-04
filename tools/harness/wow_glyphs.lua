-- Harness text widths from the client's glyph table (UADD/Glyphs.lua measured it in the game; tools/glyph_table.py
-- imports it; boxes.py `glyph_widths` hands it here). Without the table nothing changes: 6 per byte (wow_widgets.lua).
-- With it: each character's width in the text's file, scaled from the table's size to the text's (a file the table
-- lacks: 6 per byte, as without the table). A character the file lacks or draws as a box: the Cyrillic member's
-- width only when the text draws Cyrillic now (wow_button.lua H.drawsCyr: a family, not a hand-set file, not a
-- button's own label), else the box's. So Ukrainian on a hand-set Latin file measures as boxes, as in the game.
-- Codes (|c, |T, ...) take no width; the widest line counts.
-- IsTruncated is real only with the table, on a text that does not wrap (SetWordWrap(false)) and has a width.
-- wow_button.lua's H.glyphWidths (a flow's hand model) still wraps GetUnboundedStringWidth on top of this.
-- Loaded right after wow_widgets2.lua (loader.py STUBS).
local H = HARNESS
local Widget = H.Widget
local sixPerByte = Widget.GetStringWidth               -- wow_widgets.lua's: 6 per byte

local function TextTarget(self)
    if self.__type == "FontString" or self.__type == "EditBox" then return self end
    if not self.__fs then self.__fs = self:CreateFontString() end
    return self.__fs
end

local glyphs                      -- false: no table; else { [font] = { size, box, w = { [cp] = width }, boxes = {} } }
local function GlyphTable()
    if glyphs == nil then
        glyphs = false
        local py = rawget(_G, "python")
        local ok, v = pcall(function() return py.eval("__import__('boxes').glyph_widths")() end)
        if ok and type(v) == "string" and v ~= "" then
            local t = {}
            for line in v:gmatch("[^\n]+") do
                local font, size, box, ws, bs = line:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
                if font then
                    local f = { size = tonumber(size) or 20, box = tonumber(box), w = {}, boxes = {} }
                    for cp, w in ws:gmatch("(%d+):([%d%.]+)") do f.w[tonumber(cp)] = tonumber(w) end
                    for cp in bs:gmatch("%d+") do f.boxes[tonumber(cp)] = true end
                    t[font] = f
                end
            end
            if next(t) then glyphs = t end
        end
    end
    return glyphs
end
H.GlyphTable = GlyphTable

local CYR_FILES = { "fonts\\frizqt___cyr.ttf", "fonts\\arialn.ttf",      -- UADD/Font.lua CANDIDATES, in order
    "interface\\addons\\uadd\\fonts\\uaddsans.ttf" }
local CODES = { { "|c%x%x%x%x%x%x%x%x", "" }, { "|cn[^:|]*:", "" }, { "|r", "" }, { "|T.-|t", "" },
    { "|A.-|a", "" }, { "|H[^|]*|h", "" }, { "|h", "" }, { "|n", "\n" } }

-- Does this text draw Cyrillic now? wow_button.lua's H.drawsCyr (loaded later, so looked up at each call); before
-- it loads the same rule by hand: not a hand-set file, not a button's own label, and a family (boxes.lua).
local function DrawsCyr(fs)
    if H.drawsCyr then return H.drawsCyr(fs) end
    if rawget(fs, "__hand") then return false end
    local p = rawget(fs, "__parent")
    if type(p) == "table" and rawget(p, "__fs") == fs then return false end
    return H.boxFamily ~= nil and H.boxFamily(rawget(fs, "__fontObject")) or false
end

local function LineWidth(line, file, cyr, family)
    local sum, i, n = 0, 1, #line
    while i <= n do
        local c, len = line:byte(i), 1
        local cp = c
        if c >= 0xC0 then
            len = c >= 0xF0 and 4 or c >= 0xE0 and 3 or 2
            cp = c % (len == 2 and 32 or len == 3 and 16 or 8)
            for k = 1, len - 1 do cp = cp * 64 + ((line:byte(i + k) or 0x80) - 0x80) end
        end
        local w = file.w[cp]
        if (w == nil or file.boxes[cp]) and family and cyr and cyr.w[cp] and not cyr.boxes[cp] then
            w = cyr.w[cp] * file.size / cyr.size
        end
        sum = sum + (w or file.box or file.size * 0.5)
        i = i + len
    end
    return sum
end

local function TableWidth(fs, t, tbl)
    local f = fs.__font or { "Fonts\\FRIZQT__.TTF", 12 }
    local size = (tonumber(f[2]) or 12) * (fs.__scale or 1)
    local cyr
    for _, p in ipairs(CYR_FILES) do if tbl[p] then cyr = tbl[p] break end end
    local file = tbl[(tostring(f[1]):lower():gsub("/", "\\"))]
    if not file then return sixPerByte(fs) end         -- a file the table lacks: the old guess, not another's widths
    local family = file ~= cyr and DrawsCyr(fs)
    t = t:gsub("||", "\1")
    for _, c in ipairs(CODES) do t = t:gsub(c[1], c[2]) end
    t = t:gsub("\1", "|")
    local best = 0
    for line in (t .. "\n"):gmatch("([^\n]*)\n") do
        local w = LineWidth(line, file, cyr, family) * size / file.size
        if w > best then best = w end
    end
    return best
end

function Widget:GetStringWidth()
    local tbl = GlyphTable()
    if not tbl then return sixPerByte(self) end
    local fs = TextTarget(self)
    return fs.__text and TableWidth(fs, fs.__text, tbl) or 0
end
function Widget:GetUnboundedStringWidth() return self:GetStringWidth() end
function Widget:IsTruncated()
    local fs = TextTarget(self)
    if not GlyphTable() or fs.__wrap ~= false or type(fs.__w) ~= "number" or fs.__w <= 0 then return false end
    return self:GetStringWidth() > fs.__w + 0.5
end
function Widget:SetWordWrap(v) TextTarget(self).__wrap = v and true or false end
function Widget:CanWordWrap() return TextTarget(self).__wrap ~= false end
