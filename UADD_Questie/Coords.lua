-- Questie's map coordinates on the World Map title (its option "map coordinates"):
-- "Cursor: 58.9 X, 34.7 Y  |  Player: 32.2 X , 27.9 Y" becomes «Курсор: 58.9 X, 34.7 Y  |  Гравець: 32.2 X , 27.9 Y».
--
-- Questie builds the line in code, not from l10n (QuestieCoordinates.lua:97-101, WriteCoords), and writes it every
-- 0.5 s while the map is open (its ticker, QuestieCoordinates.lua:132) onto the map's title: BorderFrame:SetTitle,
-- else the first region of BorderFrame with SetText, and the same line onto MiniBorderFrame's first one (:26-49).
-- We post-hook WriteCoords, so ours goes on in the same Lua run as Questie's English, before a frame is drawn.
-- The numbers, X, Y and every mark stay exactly as Questie made them, at any precision; any other shape (nan, an odd
-- text) stays whole English. The last English and its Ukrainian are kept (lesson 12): an unchanged line costs a compare.
-- Font (lessons 32, 45): ours goes on through U.CyrFix before the Ukrainian, and the title's own font comes back through
-- U.CyrUnfix once the line is not ours (the zone name ResetMiniWorldMapText writes, WORLD_MAP), English first.
-- Held: Questie's English, our font kept (core). Off, also for errors: the exact English back while the line is ours
-- (lesson 23), then the font. The hooks run under pcall + U.ReportError + U.Fault and check `active` (lesson 19).

local _, ns = ...
local U = UADD
local C = {}
ns.Coords = C

local HEAD, MAXLEN = "Cursor: ", 120
local SHAPE = "^Cursor: ([%-%d%.]+) X, ([%-%d%.]+) Y  |  Player: ([%-%d%.]+) X , ([%-%d%.]+) Y$"
local NUM = "^%-?%d+%.?%d*$"

local kept = setmetatable({}, { __mode = "k" })    -- FontString -> its own font record (U.CyrFix)
local ours = setmetatable({}, { __mode = "k" })    -- FontString -> { en = Questie's English, uk = ours } while ours shows
local setters = setmetatable({}, { __mode = "k" }) -- FontString -> fn(text): the call Questie writes it with
local active, hooked = false, false
local lastEn, lastUk
C.looks = 0                                         -- how often a line was read anew (the harness counts them)

local function Guard(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        U.ReportError(err)
        U.Fault("questie", err)
    end
end

local function Text(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end

-- Our Ukrainian for one coordinates line, or nil (the line stays English).
function C.Translate(s)
    s = U.Plain(s)
    if not s or #s > MAXLEN or s:sub(1, #HEAD) ~= HEAD then return nil end
    if s == lastEn then return lastUk end
    C.looks = C.looks + 1
    local a, b, c, d = s:match(SHAPE)
    local uk
    if a and a:find(NUM) and b:find(NUM) and c:find(NUM) and d:find(NUM) then
        uk = "Курсор: " .. a .. " X, " .. b .. " Y  |  Гравець: " .. c .. " X , " .. d .. " Y"
    end
    lastEn, lastUk = s, uk
    return uk
end

-- The texts Questie writes the line on (GetMapTitleText, GetMiniWorldMapTitleText) and their setters.
local function Setter(fs, frame, method)
    local set = setters[fs]
    if not set then
        set = function(text) frame[method](frame, text) end
        setters[fs] = set
    end
    return set
end

local function FirstText(frame)
    if type(frame) ~= "table" or type(frame.GetRegions) ~= "function" then return nil end
    if frame.IsForbidden and frame:IsForbidden() then return nil end    -- a forbidden frame throws
    local regions = { frame:GetRegions() }
    for i = 1, #regions do
        if regions[i].SetText then return regions[i] end
    end
end

local function Targets()
    local map = rawget(_G, "WorldMapFrame")
    if type(map) ~= "table" then return end
    local border = map.BorderFrame
    local title, set
    if type(border) == "table" and border.SetTitle then
        local fs = type(border.GetTitleText) == "function" and border:GetTitleText()
        if type(fs) == "table" and fs.GetText then title, set = fs, Setter(fs, border, "SetTitle") end
    else
        local fs = FirstText(border)
        if fs then title, set = fs, Setter(fs, fs, "SetText") end
    end
    local mini = FirstText(rawget(map, "MiniBorderFrame"))   -- only some clients have it (a read of a missing key)
    return title, set, mini, mini and Setter(mini, mini, "SetText")
end

local function Apply(fs, set)
    local en = Text(fs)
    local rec = ours[fs]
    if rec and en == rec.uk then return end            -- nothing written since ours
    ours[fs] = nil
    local uk = en and C.Translate(en)
    if uk and not U.originalShown and not ns.Locale.IsActive() then uk = nil end   -- Questie shows another language
    if not uk then
        if kept[fs] then U.CyrUnfix(fs, kept) end       -- not ours (a zone name, WORLD_MAP): its own font back
        return
    end
    if U.originalShown then return end                 -- held: Questie's English stays, in our font if it was on
    if not U.CyrFix(fs, kept) then return end           -- no Cyrillic font took: the English stays, its own font back
    local ok, err = pcall(set, uk)
    if not ok then
        U.ReportError(err)
        U.Fault("questie", err)
    end
    local now = Text(fs)
    if now == uk then
        ours[fs] = { en = en, uk = uk }
        return
    end
    if now ~= en then pcall(fs.SetText, fs, en) end    -- lesson 26: what shows counts; English to the text itself
    U.CyrUnfix(fs, kept)
end

local function Written()
    if not active then return end
    local title, set, mini, setMini = Targets()
    if title then Apply(title, set) end
    if mini then Apply(mini, setMini) end
end

-- Questie's English back on each line that still shows ours (held, off).
local function English()
    for fs, rec in pairs(ours) do
        if Text(fs) == rec.uk then
            local ok, err = pcall(setters[fs], rec.en)
            if not ok then U.ReportError(err) end
            if Text(fs) ~= rec.en then pcall(fs.SetText, fs, rec.en) end
        end
        ours[fs] = nil
    end
end

local function OnHold(show)
    if not active then return end
    if show then return English() end
    for fs, set in pairs(setters) do Apply(fs, set) end
end

local function Back()
    English()
    for fs in pairs(setters) do U.CyrUnfix(fs, kept) end
end

-- Called once, from Module.lua's start while the module is on (lesson 37: never installed while off).
function C.Start()
    active = true
    if hooked then return end
    local ok, mod = pcall(function() return QuestieLoader:ImportModule("QuestieCoords") end)
    if not ok or type(mod) ~= "table" or type(mod.WriteCoords) ~= "function" then return end
    hooked = true
    local function Hook() Guard(Written) end
    hooksecurefunc(mod, "WriteCoords", Hook)
    if type(mod.ResetMapText) == "function" then hooksecurefunc(mod, "ResetMapText", Hook) end
    if type(mod.ResetMiniWorldMapText) == "function" then hooksecurefunc(mod, "ResetMiniWorldMapText", Hook) end
    U.OnOriginal(function(show) Guard(OnHold, show) end, "Questie coords")
end

-- From Command("off") (also off for errors): Questie's exact English, then each title's own font.
function C.Stop()
    active = false
    U.FontsForced(Back)
end
