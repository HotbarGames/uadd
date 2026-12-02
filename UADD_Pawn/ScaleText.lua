-- UADD - Pawn: the templates of Pawn's tooltip lines of a scale, read back into their values (Scales.lua's Fix).
-- Split out of Scales.lua (it loads next).

local _, ns = ...
local T = {}
ns.ScaleText = T

local patterns = {}                               -- template -> { Lua pattern, kinds }

-- ── Templates ─────────────────────────────────────────────────────────────────────────────────

local MAGIC = "[%^%$%(%)%%%.%[%]%*%+%-%?]"
local CAPTURE = { s = "(.-)", d = "(%-?%d+)", i = "(%-?%d+)", f = "(%-?[%d%.]+)", x = "(%x+)" }

-- A pattern that reads a text `t` made (anchored), and the sort of each capture ("s", "d", ...).
local function Pattern(t)
    local p = patterns[t]
    if p then return p[1], p[2] end
    local out, kinds, i = { "^" }, {}, 1
    while i <= #t do
        local a, b, conv = t:find("^%%[-+#0]*%d*%.?%d*([sdifx%%])", i)
        if a then
            if conv == "%" then out[#out + 1] = "%%" else
                out[#out + 1] = CAPTURE[conv]
                kinds[#kinds + 1] = conv
            end
            i = b + 1
        else
            local c = t:sub(i, i)
            out[#out + 1] = c:find(MAGIC) and "%" .. c or c
            i = i + 1
        end
    end
    out[#out + 1] = "$"
    p = { table.concat(out), kinds }
    patterns[t] = p
    return p[1], p[2]
end
T.Pattern = Pattern

local function Fill(t, vals, n)
    local ok, s = pcall(format, t, unpack(vals, 1, n))
    return ok and s or nil
end
T.Fill = Fill

-- The values of `text` made from template `t` (only when the template gives the same text back), and how many.
local function Read(t, text)
    local lit = t:match("^%%s(  [^%%]+)")                             -- the words right after the name: cheap test
    if lit and not text:find(lit, 1, true) then return nil end
    local pat, kinds = Pattern(t)
    local got = { text:match(pat) }
    if #got ~= #kinds or #kinds == 0 then return nil end
    for k, conv in ipairs(kinds) do
        if conv ~= "s" then
            got[k] = tonumber(got[k], conv == "x" and 16 or 10)
            if got[k] == nil then return nil end
        end
    end
    if Fill(t, got, #kinds) ~= text then return nil end
    return got, #kinds
end
T.Read = Read
