-- Who put UADD's Cyrillic file on a FontString, for the glyph rule of boxes.lua ("glyph U+XXXX", docs/LESSONS6.md
-- lesson 51). That file lacks some characters (tools/font_chars.py); a text UADD drew in it with one of them is a
-- box of ours. Another addon may use the same game file on its own texts (UALL Forever's Welcome window, through
-- its own font object UALLF_GameFontHighlight): a box there is that addon's, not UADD's, so it does not count.
--   * Ours: the file put on by UADD's code (the nearest addon file on the stack is UADD's), or by a UADD font
--     object, or on a text already in that file (OneForAll's tab bar reads ours back and sets it again by SetFont;
--     the client puts a button state's object on), or by no addon code at all (unknown: ours, strict).
--   * Theirs: put on by another addon's code (its SetFont, SetFontObject, or CreateFontString with its template)
--     on a text not in that file before. Ours again once UADD's code sets a font on it.
-- Loaded right before boxes.lua (wow_fontfam.lua), which calls H.boxFileBy after each SetFont and SetFontObject.
-- Also here, for boxes.lua: the CreateFontFamily stand-in and H.boxAddonFileCyr (at the end).
local H = HARNESS
local W = H.Widget
local theirs = setmetatable({}, { __mode = "k" })    -- fs -> the source of the addon file that put the file on

-- After a font change on fs (p0: its file before): who put the file on now. The stack up to the caller is the
-- harness's and pcall's (no addon file), so it is read from just above this function.
local function FileBy(fs, p0)
    local isCyr = rawget(_G, "UADD") and UADD.IsCyrFont
    if not isCyr then return end
    local f, o = rawget(fs, "__font"), rawget(fs, "__fontObject")
    if not (type(f) == "table" and isCyr(f[1])) then theirs[fs] = nil return end
    if type(o) == "table" and tostring(rawget(o, "__name") or ""):find("^UADD") then theirs[fs] = nil return end
    for level = 2, 40 do
        local info = debug.getinfo(level, "S")
        if not info then return end
        local s = info.source or ""
        if s:find("^@AddOns/UADD") then theirs[fs] = nil return end
        if s:find("^@AddOns/") then
            if not (type(p0) == "string" and isCyr(p0)) then theirs[fs] = s end
            return
        end
    end
end
H.boxFileBy = FileBy                 -- boxes.lua's Mark, after each SetFont and SetFontObject
function H.boxTheirFile(fs) return theirs[fs] ~= nil end

-- A template's font object (H.applyTemplate) never goes through SetFontObject: looked at when made.
local create = W.CreateFontString
W.CreateFontString = function(self, ...)
    local fs = create(self, ...)
    if type(fs) == "table" then pcall(FileBy, fs, nil) end
    return fs
end

-- For boxes.lua (moved here to keep it under the size budget; same code, same load order):
-- The client's CreateFontFamily (client_facts.py "hasFontFamily"): GetFont shows the first (Latin) member's
-- file, as on GameTooltipText; a family with a Cyrillic member (ForeverDungeonJournal's ForeverDJ_*) draws
-- Cyrillic, so it counts as one of boxes.lua's FAMILY. Without it such an addon falls back to CreateFont and a
-- Latin file.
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
                if not cyr and CyrFile(m.file) then cyr = m.file end
            end
        end
        if first then f:SetFont(first.file, first.height, first.flags) end
        rawset(f, "__cyrMember", cyr and true or nil)
        rawset(f, "__cyrFile", cyr or nil)              -- the member's file, for the render oracle
        rawset(f, "GetFontObjectForAlphabet", function(self) return self end)
        return f
    end
end

-- A file an addon ships in its own folder ("Interface\AddOns\<addon>\...ttf"): boxes.py reads the installed
-- file's own letters (WhatTheWhisper's Manrope and Inter have Cyrillic). Unknown: no Cyrillic (strict).
local fileCyr = {}
function H.boxAddonFileCyr(p)
    if type(p) ~= "string" or not p:lower():find("^interface[\\/]addons[\\/]") then return false end
    if fileCyr[p] == nil then
        local py = rawget(_G, "python")
        local ok, v = pcall(function() return py.eval("__import__('boxes').file_cyr")(p) end)
        fileCyr[p] = ok and v == true
    end
    return fileCyr[p]
end
