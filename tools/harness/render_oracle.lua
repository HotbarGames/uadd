-- The render oracle (tools/harness/render_oracle.py says what and why). At each HARNESS.step: every shown text,
-- for each render setup ("cua": ClassicUA's override_system_fonts on; "plain": UALL Forever only, or neither),
-- the file the client draws it in, and each character against that file's glyphs. A miss or bad UTF-8 is a hit.
--   File for a text: a hand-set file (SetFont; the client keeps it over SetFontObject, lesson 44) draws all of it.
--   Else its font object, followed up while a copy kept its parent's file: "cua" and an object ClassicUA re-fonts
--   (or a game object inheriting one): ClassicUA's file, all alphabets. A FAMILY (a game object, the harness's
--   families, CreateFontFamily) whose file is a known Latin game file: the member of the line's alphabet (a line
--   with Cyrillic: the Cyrillic member, lesson 54). Else the object's own file. A button's own label with state
--   objects draws the Latin member (lesson 46). The object's file is read live (the client's text follows it).
--   Texts: FontStrings and buttons' labels, EditBox text, menu rows (read through the compositor's side table),
--   tooltip lines added by AddLine / AddDoubleLine, MessageFrame and chat lines (AddMessage).
-- Only texts with a byte over 0x7F are looked at: ASCII draws in every file. Loaded at the end of boxes.lua when
-- UADD_ORACLE is set (render_oracle.py enabled()).
local H = HARNESS
local W = H.Widget
local mod = python.eval("__import__('render_oracle')")
local O = { unjudged = {}, hits = {}, quiet = false }
H.oracle = O

-- ── Facts (client_facts.py, ClassicUA's fonts.lua) ──────────────────────────────────────────────────
local BASE, GAME, MEMBER, CUA, DEFAULT = {}, {}, {}, {}, {}
local function norm(p) return type(p) == "string" and (p:lower():gsub("/", "\\")) or nil end
for line in tostring(mod.lua_facts()):gmatch("[^\n]+") do
    local k, a, b, c = line:match("^(%w+)|([^|]*)|?([^|]*)|?([^|]*)$")
    if k == "base" then BASE[a] = b
    elseif k == "game" then GAME[a] = true
    elseif k == "member" then MEMBER[a] = MEMBER[a] or {} MEMBER[a][b] = c
    elseif k == "cua" then CUA[a] = norm(b)
    elseif k == "default" then DEFAULT[a] = b end
end
O.cuaKnown = next(CUA) ~= nil
local HFAM = { GameTooltipText = true, GameTooltipHeaderText = true, GameTooltipTextSmall = true,
    GameFontHighlightSmall = true }             -- boxes.lua FAMILY

-- ── Glyphs per file ─────────────────────────────────────────────────────────────────────────────────
local files = {}                                -- file -> false (unknown) or { ranges, memo }
local function Has(file, cp)
    local f = files[file]
    if f == nil then
        f = false
        local s = tostring(mod.ranges(file))
        if s ~= "" then
            f = { r = {}, m = {} }
            for a, b in s:gmatch("(%d+)-(%d+)") do f.r[#f.r + 1] = { tonumber(a), tonumber(b) } end
        end
        files[file] = f
    end
    if not f then return nil end
    local v = f.m[cp]
    if v == nil then
        v = false
        for _, p in ipairs(f.r) do if cp >= p[1] and cp <= p[2] then v = true break end end
        f.m[cp] = v
    end
    return v
end
O.has = Has

-- ── Text to code points ─────────────────────────────────────────────────────────────────────────────
local CODES = { { "||", "\1" }, { "|c%x%x%x%x%x%x%x%x", "" }, { "|cn[^:|]*:", "" }, { "|r", "" }, { "|T.-|t", "" },
    { "|A.-|a", "" }, { "|H[^|]*|h", "" }, { "|h", "" }, { "|n", "\n" }, { "|K.-|k", "" }, { "\1", "|" } }
local decoded, ndecoded = {}, 0
local function Decode(t)
    local d = decoded[t]
    if d then return d end
    local s = t
    for _, c in ipairs(CODES) do s = s:gsub(c[1], c[2]) end
    d = { cps = {} }
    local i, n = 1, #s
    while i <= n do
        local c, len, cp = s:byte(i), 1, nil
        if c < 0x80 then cp = c
        elseif c >= 0xC2 and c <= 0xF4 then
            len = c >= 0xF0 and 4 or c >= 0xE0 and 3 or 2
            cp = c % (len == 2 and 32 or len == 3 and 16 or 8)
            for k = 1, len - 1 do
                local b = s:byte(i + k)
                if not b or b < 0x80 or b > 0xBF then d.bad = string.format("bad UTF-8 0x%02X at %d", c, i) break end
                cp = cp * 64 + b - 0x80
            end
        else d.bad = string.format("bad UTF-8 0x%02X at %d", c, i) end
        if d.bad then break end
        if cp >= 0x400 and cp <= 0x52F then d.cyr = true
        elseif (cp >= 0xAC00 and cp <= 0xD7A3) or (cp >= 0x1100 and cp <= 0x11FF) or (cp >= 0x3130 and cp <= 0x318F) then
            d.korean = true
        elseif cp >= 0x4E00 and cp <= 0x9FFF then d.chinese = true end
        if cp >= 0x20 then d.cps[#d.cps + 1] = cp end
        i = i + len
    end
    d.alphabet = d.korean and "korean" or d.chinese and "chinese" or d.cyr and "russian" or "roman"
    if ndecoded > 3000 then decoded, ndecoded = {}, 0 end
    decoded[t], ndecoded = d, ndecoded + 1
    return d
end

-- ── Which file draws a text ─────────────────────────────────────────────────────────────────────────
local function F(t, k) return t[k] end                       -- through the compositor's side table too
local function Get(t, k) local ok, v = pcall(F, t, k) if ok then return v end end
local function FileOf(o) local f = type(o) == "table" and Get(o, "__font") return type(f) == "table" and norm(f[1]) or nil end

-- An object: (file, family?, its own Cyrillic member file or nil), for one setup.
local function Object(o, setup)
    local file = FileOf(o)
    local cur = o
    for _ = 1, 8 do
        if type(cur) ~= "table" then break end
        local nm = rawget(cur, "__name")
        local cf = FileOf(cur)
        local native = cf == nil or MEMBER[cf] ~= nil         -- the object still has a game file (nobody re-fonted it)
        if setup == "cua" and nm and native then
            local ua = CUA[nm] or (BASE[nm] and CUA[BASE[nm]])
            if ua then return ua, false, nil end
        end
        if rawget(cur, "__cyrFile") then return file, true, norm(rawget(cur, "__cyrFile")) end
        if nm and (GAME[nm] or HFAM[nm]) then return file, native and MEMBER[file or ""] ~= nil, nil end
        local up = rawget(cur, "__fontObject")
        if type(up) ~= "table" or FileOf(up) ~= cf then break end
        cur = up
    end
    return file, false, nil
end

local function StateObjects(p)
    return type(p) == "table" and (rawget(p, "__fontNormal") or rawget(p, "__fontHighlight")
        or rawget(p, "__fontDisabled")) ~= nil
end

-- The file `fs` (a FontString, EditBox or a stand-in { __font, __fontObject }) draws a line of `alphabet` in.
local function Drawn(fs, setup, alphabet)
    local f = Get(fs, "__font")
    local o = Get(fs, "__fontObject")
    if type(f) ~= "table" and o == nil then return nil, "no font" end
    if Get(fs, "__hand") and type(f) == "table" then return norm(f[1]) end
    if type(o) == "string" then o = rawget(_G, o) end
    local p = Get(fs, "__parent")
    local own = type(p) == "table" and rawget(p, "__fs") == fs and StateObjects(p)
    if type(o) ~= "table" and own then                       -- a button's own label: its state object's file
        o = rawget(p, "__fontNormal") or rawget(p, "__fontHighlight") or rawget(p, "__fontDisabled")
        if type(o) == "string" then o = rawget(_G, o) end
    end
    -- No object and no hand-set file: the harness's default file, not one anybody named (in the real client such a
    -- text has a template's object the stand-in lacks, or the client refuses it: "Font not set").
    if type(o) ~= "table" then return nil, "no font named" end
    local file, family, cyrm = Object(o, setup)
    file = file or (type(f) == "table" and norm(f[1])) or nil
    if family and own then family = false end
    if not family or alphabet == "roman" then return file end
    if alphabet == "russian" and cyrm then return cyrm end
    local m = MEMBER[file or ""]
    return m and m[alphabet] or file
end
O.drawn = Drawn

local SETUPS = { "cua", "plain" }
-- { {setup, file, char, why} } for text t on fs; {} when it draws whole.
local function Judge(fs, t)
    local d = Decode(t)
    if d.bad then return { { setup = "all", file = "-", char = "-", why = d.bad } } end
    local out, by = {}, {}
    -- The client facts (families draw their Latin member's file for GetFont, a button's label its Latin member) are
    -- the enUS client's; another client's (ruRU: the family's own alphabet first) are not modelled.
    local loc = rawget(H, "locale") or "enUS"
    if loc ~= "enUS" and loc ~= "enGB" then
        O.unjudged["client " .. loc] = (O.unjudged["client " .. loc] or 0) + 1
        return out
    end
    for _, setup in ipairs(SETUPS) do
        local file, why = Drawn(fs, setup, d.alphabet)
        if not file and why then O.unjudged[why] = (O.unjudged[why] or 0) + 1 end
        if file then
            for _, cp in ipairs(d.cps) do
                local v = Has(file, cp)
                if v == nil then O.unjudged[file] = (O.unjudged[file] or 0) + 1 break end
                if not v then
                    local k = file .. cp
                    if by[k] then by[k].setup = "all" else
                        by[k] = { setup = setup, file = file, char = string.format("U+%04X", cp),
                            why = d.alphabet .. " line" }
                        out[#out + 1] = by[k]
                    end
                    break
                end
            end
        end
    end
    return out
end
O.judge = Judge
O.get, O.default, O.mod = Get, DEFAULT, mod
-- Tracking, blame and the look at each step: render_oracle_look.lua (lua_source() appends it here).
