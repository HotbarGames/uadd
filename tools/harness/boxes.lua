-- The symptom check for boxes (docs/LESSONS2.md lesson 18, LESSONS3.md lesson 32, LESSONS4.md lesson 44).
-- Whatever the cause (a pinned Latin file, a font object without Cyrillic, a hand-set file kept over
-- SetFontObject), a box on screen is a FontString that shows Cyrillic in a font that has none. So:
--   * a SUSPECT is marked at SetText, SetFont and SetFontObject time: a FontString with Cyrillic text whose
--     font is not UADD.IsCyrFont. Not one: a line with no hand-set file (__hand) whose font object is a
--     font FAMILY (the game's GameTooltipText and friends have a Cyrillic member while GetFont shows only
--     FRIZQT__.TTF; wow_fontfam.lua; an addon's CreateFontFamily with a Cyrillic member), nor a FontString
--     whose font nobody named (no object, no SetFont), nor an addon's own font file with Cyrillic (boxes.py
--     file_cyr), nor a text that is not UADD's (Theirs below: by the code that set it).
--   * a Button's own label (lesson 46): each object of the button's states must have a Cyrillic file of its own (the
--     client puts them on natively, and there a family draws its Latin member), and so must the label's own.
--   * a text in UADD's Cyrillic file with a character that file lacks ("glyph U+00B7", Glyph below), unless another
--     addon put that file on (boxes_by.lua). The in-game box guard's repairs (UADD/BoxGuard.lua) are hits too.
--   * at each HARNESS.step a suspect that is still one, shown and placed is a HIT: kept in H.boxHits and
--     sent to H.boxReport (boxes.py, one check per run.py segment) with its name or parent chain, its font
--     file and a 40-byte sample. UALL Forever's text counts too ("UALLF <name>").
--   * H.boxQuiet (a client loaded with a cut, a mutant) keeps the hits in H.boxHits only. UADD_BOXTRACE=1 names each
--     hit's whole call chain. Loaded at the end of wow_fontfam.lua.
local H = HARNESS
local W = H.Widget
local FAMILY = { GameTooltipText = true, GameTooltipHeaderText = true, GameTooltipTextSmall = true,
    GameFontHighlightSmall = true }
local suspects = setmetatable({}, { __mode = "k" })
local said = setmetatable({}, { __mode = "k" })       -- fs -> the "font|text" last reported
H.boxHits = {}
do  -- UADD_BOXTRACE=1: each hit names the whole call chain that made it a suspect (to look at one flow)
    local py = rawget(_G, "python")
    local ok, v = pcall(function() return py.eval("__import__('os').environ.get('UADD_BOXTRACE', '')") end)
    H.boxTrace = ok and v ~= nil and v ~= "" or nil
end

-- The client's CreateFontFamily (client_facts.py "hasFontFamily"): GetFont shows the first (Latin) member's
-- file, as on GameTooltipText; a family with a Cyrillic member (ForeverDungeonJournal's ForeverDJ_*) draws
-- Cyrillic, so it counts as one of FAMILY. Without it such an addon falls back to CreateFont and a Latin file.
local function CyrFile(p)
    p = type(p) == "string" and p:lower():gsub("/", "\\") or ""
    return p:find("_cyr%.ttf$") ~= nil or p:find("\\arialn%.ttf$") ~= nil
end
if rawget(_G, "CreateFontFamily") == nil and type(rawget(_G, "CreateFont")) == "function" then
    function CreateFontFamily(name, members)
        local f = CreateFont(name)
        local first, cyr = nil, false
        for _, m in ipairs(type(members) == "table" and members or {}) do
            if type(m) == "table" then
                first = first or m
                cyr = cyr or CyrFile(m.file)
            end
        end
        if first then f:SetFont(first.file, first.height, first.flags) end
        rawset(f, "__cyrMember", cyr or nil)
        rawset(f, "GetFontObjectForAlphabet", function(self) return self end)
        return f
    end
end

-- A file an addon ships in its own folder ("Interface\AddOns\<addon>\...ttf"): boxes.py reads the installed
-- file's own letters (WhatTheWhisper's Manrope and Inter have Cyrillic). Unknown: no Cyrillic (strict).
local fileCyr = {}
local function AddonFileCyr(p)
    if type(p) ~= "string" or not p:lower():find("^interface[\\/]addons[\\/]") then return false end
    if fileCyr[p] == nil then
        local py = rawget(_G, "python")
        local ok, v = pcall(function() return py.eval("__import__('boxes').file_cyr")(p) end)
        fileCyr[p] = ok and v == true
    end
    return fileCyr[p]
end

-- Whose text, by source: UADD's when the nearest addon file on the stack at SetText is UADD's. When it is the
-- addon's own code, the text is ours only with a letter only Ukrainian has (і ї є ґ: an L word of ours the
-- addon draws itself); else it is the addon's own (gq's «Русский», ForeverDungeonJournal's own Russian) and
-- not ours to check. Gap: an L word of ours with none of those letters, drawn by the addon, is skipped.
local UA_ONLY = { "\209[\148\150\151]", "\208[\132\134\135]", "\210[\144\145]" }
local theirs = setmetatable({}, { __mode = "k" })     -- fs -> true while its text is not UADD's
local function Theirs(t)
    for level = 4, 40 do
        local info = debug.getinfo(level, "S")
        if not info then break end
        local s = info.source or ""
        if s:find("^@AddOns/UADD") then return nil end
        if s:find("^@AddOns/") then break end
    end
    for _, pat in ipairs(UA_ONLY) do if t:find(pat) then return nil end end
    return true
end

-- A family, or a copy of one whose file nobody changed since (CopyFontObject keeps the family).
local function Family(o)
    for _ = 1, 6 do
        if type(o) ~= "table" then return false end
        if FAMILY[rawget(o, "__name") or ""] or rawget(o, "__cyrMember") then return true end
        local up, f = rawget(o, "__fontObject"), rawget(o, "__font")
        local uf = type(up) == "table" and rawget(up, "__font")
        if not (f and uf and f[1] == uf[1]) then return false end
        o = up
    end
    return false
end

H.boxFamily = Family

-- A Button's own label with no hand-set file (lesson 46): the client puts each state's object on it by itself
-- (wow_button.lua), and there a family draws its Latin member (BugSack's tab under the mouse). So each object of
-- its states, and the label's own, must have a Cyrillic file of its own; else a hit ("state Highlight").
local STATES = { "Normal", "Highlight", "Disabled" }
local function OwnCyr(o, isCyr)
    local f = type(o) == "table" and rawget(o, "__font")
    return type(f) == "table" and (isCyr(f[1]) or AddonFileCyr(f[1]))
end
local function Label(fs, f, isCyr)
    for _, s in ipairs(STATES) do
        local so = rawget(rawget(fs, "__parent"), "__font" .. s)
        if so ~= nil and not OwnCyr(so, isCyr) then return "state " .. s end
    end
    if isCyr(f[1]) or AddonFileCyr(f[1]) or rawget(fs, "__fontObject") == nil then return false end
    return "label"
end

local function Suspect(fs)
    local t, f = rawget(fs, "__text"), rawget(fs, "__font")
    if type(t) ~= "string" or not t:find("[\208\209][\128-\191]") or type(f) ~= "table" then return false end
    local isCyr = rawget(_G, "UADD") and UADD.IsCyrFont
    if not isCyr or theirs[fs] then return false end
    local hand, o, p = rawget(fs, "__hand"), rawget(fs, "__fontObject"), rawget(fs, "__parent")
    if not hand and type(p) == "table" and rawget(p, "__fs") == fs then return Label(fs, f, isCyr) end
    if isCyr(f[1]) or AddonFileCyr(f[1]) then return false end
    if not hand and (o == nil or Family(o)) then return false end
    return true
end

-- A text drawn in UADD's own Cyrillic file (UADD.IsCyrFont), whoever wrote it (held English too): each character
-- shown, its codes taken out, must be one that file draws (tools/font_chars.py through boxes.py `drawable`, the one
-- list); else a hit "glyph U+00B7" (docs/LESSONS6.md lesson 51: «Рівень 28·38» drew a box for each dot).
local ranges, glyphs, nglyphs = nil, {}, 0
local function Ranges()
    if ranges == nil then
        ranges = false
        local py = rawget(_G, "python")
        local ok, v = pcall(function() return py.eval("__import__('boxes').drawable")() end)
        if ok and type(v) == "string" then
            ranges = {}
            for a, b in v:gmatch("(%d+)-(%d+)") do ranges[#ranges + 1] = { tonumber(a), tonumber(b) } end
        end
    end
    return ranges
end
local CODES = { { "||", "|" }, { "|c%x%x%x%x%x%x%x%x", "" }, { "|cn[^:|]*:", "" }, { "|r", "" }, { "|T.-|t", "" },
    { "|A.-|a", "" }, { "|H[^|]*|h", "" }, { "|h", "" }, { "|n", "\n" } }
local function Outside(t, r)
    for _, c in ipairs(CODES) do t = t:gsub(c[1], c[2]) end
    local i, n = 1, #t
    while i <= n do
        local c, len, cp = t:byte(i), 1, nil
        if c < 0x80 then cp = c
        elseif c >= 0xC2 and c <= 0xF4 then
            len = c >= 0xF0 and 4 or c >= 0xE0 and 3 or 2
            cp = c % (len == 2 and 32 or len == 3 and 16 or 8)
            for k = 1, len - 1 do
                local b = t:byte(i + k)
                if not b or b < 0x80 or b > 0xBF then return "glyph bad byte " .. c end
                cp = cp * 64 + b - 0x80
            end
        else return "glyph bad byte " .. c end
        local fits = false
        for _, p in ipairs(r) do if cp >= p[1] and cp <= p[2] then fits = true break end end
        if not fits then return string.format("glyph U+%04X", cp) end
        i = i + len
    end
    return false
end
local function Glyph(fs)    -- not when another addon put that file on (H.boxTheirFile, boxes_by.lua)
    local t, f, by = rawget(fs, "__text"), rawget(fs, "__font"), H.boxTheirFile
    if type(t) ~= "string" or not t:find("[\128-\255]") or type(f) ~= "table" or (by and by(fs)) then return false end
    local isCyr, r = rawget(_G, "UADD") and UADD.IsCyrFont, Ranges()
    if not (isCyr and r and isCyr(f[1])) then return false end
    if glyphs[t] == nil then
        if nglyphs > 2000 then glyphs, nglyphs = {}, 0 end
        glyphs[t], nglyphs = Outside(t, r), nglyphs + 1
    end
    return glyphs[t]
end
H.boxGlyph = Glyph

local function Mark(self, method, p0)
    local fs = self
    if rawget(fs, "__type") ~= "FontString" then fs = rawget(self, "__fs") end
    if type(fs) ~= "table" or rawget(fs, "__type") ~= "FontString" then return end
    if fs == self and method ~= "SetText" and H.boxFileBy then H.boxFileBy(fs, p0) end
    if method == "SetText" then
        local t = rawget(fs, "__text")
        theirs[fs] = type(t) == "string" and t:find("[\208\209][\128-\191]") and Theirs(t) or nil
    end
    if not (Suspect(fs) or Glyph(fs)) then suspects[fs] = nil return end
    local at = true                       -- the addon file and line that made it a suspect, for the report
    for level = 3, 14 do
        local info = debug.getinfo(level, "Sl")
        if not info then break end
        if (info.source or ""):find("^@AddOns/") then
            at = info.source:sub(9) .. ":" .. tostring(info.currentline)
            break
        end
    end
    if H.boxTrace then
        local chain = {}
        for level = 3, 30 do
            local info = debug.getinfo(level, "Sl")
            if not info then break end
            local s = (info.source or ""):gsub("^@", ""):gsub("^.*/", "")
            if s ~= "boxes.lua" and s ~= "wow_fontfam.lua" and s ~= "wow_widgets.lua" then
                chain[#chain + 1] = s .. ":" .. tostring(info.currentline)
            end
        end
        at = table.concat(chain, " < ")
    end
    suspects[fs] = at
end

-- A button's state object changed (wow_button.lua): its label is looked at again.
function H.boxMark(b) pcall(Mark, b, "SetFontObject") end

for _, m in ipairs({ "SetText", "SetFont", "SetFontObject" }) do
    local was = W[m]
    W[m] = function(self, ...)
        local f0 = type(self) == "table" and rawget(self, "__font")
        local r = { was(self, ...) }
        pcall(Mark, self, m, type(f0) == "table" and f0[1] or nil)
        return unpack(r)
    end
end

-- As H.cyrBoxes (wow_widgets2.lua): a top frame nothing ever placed or showed draws nothing.
local function Placed(w)
    local top = w
    while top.__parent and top.__parent ~= UIParent do top = top.__parent end
    return top == UIParent or #top.__points > 0 or top.__showed
end

local function Name(fs)
    local p, name = fs, nil
    while p and not name do name = rawget(p, "__name") p = rawget(p, "__parent") end
    local uall = H.ns and H.ns.UALLF and H.ns.UALLF.replacements
    if type(uall) == "table" and uall[fs] then name = "UALLF " .. tostring(name) end
    return tostring(name or "?")
end

-- The in-game box guard (UADD/BoxGuard.lua) found boxes and repaired them: a box was on screen, so a hit too.
local repairs = 0
local function Guarded()
    local n = rawget(_G, "UADD") and UADD.BoxRepairs and UADD.BoxRepairs() or 0
    if n <= repairs then return end
    repairs = n
    local last = UADD.DB and UADD.DB().health
    last = type(last) == "table" and type(last.guardLast) == "table" and last.guardLast or {}
    local s = last.boxfail or last.box
    local hit = { name = "UADD box guard", path = "repairs " .. n, sample = tostring(s and s.sample) }
    if #H.boxHits < 50 then H.boxHits[#H.boxHits + 1] = hit end
    if not H.boxQuiet and (type(H.boxReport) == "function" or type(H.boxReport) == "userdata") then
        H.boxReport(hit.name, hit.path, hit.sample)
    end
end

local function Look()
    pcall(Guarded)
    for fs in pairs(suspects) do
        local why = Suspect(fs) or Glyph(fs)
        if not why then
            suspects[fs] = nil
        elseif fs:IsVisible() and (fs.__alpha or 1) > 0 and Placed(fs) then
            local path, t = fs.__font[1], fs.__text
            local key = tostring(path) .. "|" .. t
            if said[fs] ~= key then
                said[fs] = key
                local o, on = rawget(fs, "__fontObject"), nil
                for _ = 1, 6 do
                    if type(o) ~= "table" or on then break end
                    on = rawget(o, "__name") o = rawget(o, "__fontObject")
                end
                local how = (rawget(fs, "__hand") and "hand," or "") .. tostring(on or "-")
                if type(why) == "string" then how = how .. "," .. why end
                if type(suspects[fs]) == "string" then how = how .. "," .. suspects[fs] end
                local hit = { name = Name(fs), path = tostring(path) .. "<" .. how .. ">", sample = t:sub(1, 40) }
                if #H.boxHits < 50 then H.boxHits[#H.boxHits + 1] = hit end
                local rep = H.boxReport
                if not H.boxQuiet and (type(rep) == "function" or type(rep) == "userdata") then
                    rep(hit.name, hit.path, hit.sample)
                end
            end
        end
    end
end

H.boxSuspect, H.boxLook, H.boxSuspects = Suspect, Look, suspects     -- for proofs and tests

local step = H.step
function H.step(...)
    local r = { step(...) }
    local ok, err = pcall(Look)
    if not ok and not H.boxQuiet and H.boxReport then H.boxReport("boxes.lua", "error", tostring(err)) end
    return unpack(r)
end
