-- The client's font family on a Cyrillic text, for flow_dj_pvp_member.py (docs/LESSONS6.md lesson 51, the owner's shot
-- of 2026-11-29). ForeverDungeonJournal's ForeverDJ_* fonts are families (CreateFontFamily) with a Cyrillic member,
-- FRIZQT___CYR.TTF, the same file as UADD's. The level lines still showed «Рівень 28▯38▯48▯58» after the first fix,
-- which watched only texts our own font went on: so the client draws a Cyrillic text on such a family in that member
-- and GetFont names it (UADD.IsCyrFont: "the journal chose a Cyrillic font", Fonts.Fix put nothing of ours on and
-- watched nothing), and that file has no middle dot. The rest of the harness keeps the old model (GetFont always the
-- Latin member, boxes.lua). Only in this flow's game: a FontString on a family with a Cyrillic member and no hand-set
-- file gets, after each SetText and SetFontObject, the member its text needs (Cyrillic: FRIZQT___CYR.TTF, else the
-- family's Latin file); a text so drawn with a glyph that file lacks is a box check suspect (H.boxGlyph).
local H = HARNESS
local W = H.Widget
local M = { drawn = 0 }
H.djmember = M
local CYR = "Fonts\\FRIZQT___CYR.TTF"

local function Family(o)
    for _ = 1, 6 do
        if type(o) ~= "table" then return nil end
        if rawget(o, "__cyrMember") and type(rawget(o, "__font")) == "table" then return o end
        o = rawget(o, "__fontObject")
    end
    return nil
end

local function Member(fs)
    if type(fs) ~= "table" or rawget(fs, "__type") ~= "FontString" or rawget(fs, "__hand") then return end
    local fam, f = Family(rawget(fs, "__fontObject")), rawget(fs, "__font")
    if not fam or type(f) ~= "table" then return end
    local t = rawget(fs, "__text")
    local cyr = type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil
    fs.__font = { cyr and CYR or fam.__font[1], f[2], f[3] }
    if not cyr then return end
    M.drawn = M.drawn + 1
    if H.boxGlyph(fs) then H.boxSuspects[fs] = "the family's Cyrillic member" end
end

for _, m in ipairs({ "SetText", "SetFontObject" }) do
    local was = W[m]
    W[m] = function(self, ...)
        local r = { was(self, ...) }
        if type(self) == "table" then
            pcall(Member, rawget(self, "__type") == "FontString" and self or rawget(self, "__fs"))
        end
        return unpack(r)
    end
end

-- How many Cyrillic texts the model drew in the family's Cyrillic member so far (it is live: above 0).
function M.count() return M.drawn end
