-- The client's font family, as UADD's self-test of 2026-12-11 saw it (UADD.lua's records, build 94eb24d): a
-- FontString on a game family object (GameFont*, no file set by hand) that shows Cyrillic draws it in the family's
-- Cyrillic member, and the client then reports that member's file (Fonts\FRIZQT___CYR.TTF: the file UADD's own
-- Cyrillic font uses) and no font object; with English again, the Latin file and the object. Only while
-- HARNESS.memberDraw is up (the steps that want it: flow_member.py), so every other check sees the plain model.
local H = HARNESS
if H.memberModel then return end
H.memberModel = true
local W = H.Widget
local getFont, getObject = W.GetFont, W.GetFontObject
local MEMBER = "Fonts\\FRIZQT___CYR.TTF"

local function Member(self)
    if not H.memberDraw or rawget(self, "__type") ~= "FontString" or rawget(self, "__hand") then return false end
    local o = getObject(self)
    local n = type(o) == "table" and o.GetName and o:GetName()
    if type(n) ~= "string" or not n:find("^GameFont") then return false end
    local p = getFont(self)
    if type(p) ~= "string" or (p:lower():gsub("/", "\\")) ~= "fonts\\frizqt__.ttf" then return false end
    local t = self:GetText()
    return type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil
end
H.FamilyMember = Member

W.GetFont = function(self, ...)
    if Member(self) then
        local _, size, flags = getFont(self)
        return MEMBER, size, flags
    end
    return getFont(self, ...)
end
-- H.memberKeepsObject: the member reported with its object (unknown in the client; flow_button step 20 covers both).
W.GetFontObject = function(self, ...)
    if Member(self) and not H.memberKeepsObject then return nil end
    return getObject(self, ...)
end

-- The model on and off. While on, the member draws the letters (wow_glyphs.lua: their width, so no box is seen).
-- boxes.lua's check knows the same: each GameFont* object is a family with a Cyrillic member while the model is on.
local draws, marked = nil, {}
function H.MemberOn()
    if H.memberDraw then return end
    H.memberDraw, draws = true, H.drawsCyr
    for k, o in pairs(_G) do
        if type(k) == "string" and k:find("^GameFont") and type(o) == "table" and type(rawget(o, "__font")) == "table"
            and not rawget(o, "__cyrMember") then
            rawset(o, "__cyrMember", true)
            marked[#marked + 1] = o
        end
    end
    H.drawsCyr = function(fs)
        if Member(fs) then return true end
        if draws then return draws(fs) end
        if rawget(fs, "__hand") then return false end
        local p = rawget(fs, "__parent")
        if type(p) == "table" and rawget(p, "__fs") == fs then return false end
        return H.boxFamily ~= nil and H.boxFamily(rawget(fs, "__fontObject")) or false
    end
end
function H.MemberOff()
    if not H.memberDraw then return end
    H.memberDraw, H.drawsCyr = false, draws
    for _, o in ipairs(marked) do rawset(o, "__cyrMember", nil) end
    marked = {}
end

local function Wait(s) for _ = 1, math.ceil(s / 0.05) do H.step(0.05) end end
local function Cyr(fs) local t = fs:GetText() return type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil end

-- The step (lessons 18, 32, 45): the module off, its shown labels on game family objects listed; on with the
-- member drawn (Ukrainian on some); off again: each in English is back on its own object, none in UADD's file.
-- Returns how many showed Ukrainian and what is wrong (a list of lines).
function H.MemberStep(key)
    SlashCmdList.UADD(key .. " off") Wait(0.5)
    local list = {}
    for _, w in ipairs(H.widgets()) do
        if rawget(w, "__type") == "FontString" and not rawget(w, "__hand") and w:IsVisible() then
            local o = getObject(w)
            local n = type(o) == "table" and o.GetName and o:GetName()
            local t = w:GetText()
            if type(n) == "string" and n:find("^GameFont") and type(t) == "string" and t ~= "" then list[#list + 1] = w end
        end
    end
    H.MemberOn()
    SlashCmdList.UADD(key .. " on") Wait(1)
    local uk, at = 0, {}
    for _, fs in ipairs(list) do
        if Cyr(fs) then uk = uk + 1 end
        at[fs] = (Cyr(fs) and "uk " or "en ") .. tostring(fs:GetFont())
    end
    SlashCmdList.UADD(key .. " off") Wait(0.5)
    local bad = {}
    for _, fs in ipairs(list) do
        if not Cyr(fs) and (UADD.FontOursOn(fs) or fs:GetFontObject() == nil) then
            local o = fs:GetFontObject()
            bad[#bad + 1] = ("%s: %s/%s (on: %s)"):format(tostring(fs:GetText()):sub(1, 30), tostring(fs:GetFont()),
                tostring(o and o.GetName and o:GetName() or "-"), at[fs])
        end
    end
    H.MemberOff()
    SlashCmdList.UADD(key .. " on") Wait(1)
    return uk, bad
end

-- The review of 2026-12-11: a label the member drew from the start (the game run with the model on before login, so
-- no font of ours ever took and no hook of the core's is on it), then its addon sets a Latin-only font (a file by
-- hand, or an object of its own). Ours must come back at once (the module's font hooks, put on before its skip), no
-- boxes. Returns how many labels were tried and what is wrong.
function H.MemberRedo(key)
    local latin = rawget(_G, "UADDTestLatinOnly") or CreateFont("UADDTestLatinOnly")
    latin:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    local n, bad = 0, {}
    for _, fs in ipairs(H.widgets()) do
        if rawget(fs, "__type") == "FontString" and fs:IsVisible() and Cyr(fs) and Member(fs) then
            n = n + 1
            local _, size, flags = getFont(fs)
            if n % 2 == 1 then fs:SetFont("Fonts\\FRIZQT__.TTF", size or 12, flags or "") else fs:SetFontObject(latin) end
            if not (UADD.IsCyrFont((fs:GetFont())) and H.drawsCyr(fs)) then
                bad[#bad + 1] = ("%s: %s (%s)"):format(tostring(fs:GetText()):sub(1, 30), tostring(fs:GetFont()),
                    n % 2 == 1 and "by hand" or "object")
            end
        end
    end
    SlashCmdList.UADD(key .. " off") Wait(0.5)
    H.MemberOff()
    SlashCmdList.UADD(key .. " on") Wait(1)
    return n, bad
end
