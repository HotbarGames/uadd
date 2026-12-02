-- UADD_WaypointUI tooltip: the map pin's tooltip. Waypoint UI fills GameTooltip itself when the mouse is over one
-- of its pins (its name, coordinates, the hint to remove it). The route is one post-hook on GameTooltip:Show whose
-- first test is the tooltip's owner: a frame of Waypoint UI's pins, known by its name, kept per frame (lesson 12).
-- Any other tooltip costs one table look. Line 1's left side is the pin's name: only a map's or the tracked quest's
-- name is asked (ns.Info, lesson 13); every other line only as a whole text of ours (ns.Text), kept by text
-- (lesson 53). A line of ours gets UADD's font object (U.CyrOnLocked; a game tooltip line, never a file by hand:
-- lessons 18, 45); no font took: the line stays English in its own font. Each line keeps its English and Ukrainian, so the shown
-- tooltip follows the hold key and "off" (lesson 32 again, Mastercraft): held, the English in our font; let go,
-- ours again; off, the English first, then the line's own font.
local _, ns = ...
local U = UADD
local T = {}
ns.Tooltip = T

local PINS = { "^WUIMapPinFrame", "^WUIMinimapPinFrame", "^WUIPathStepWaypoint" }
local isPin = setmetatable({}, { __mode = "k" })   -- frame -> true/false: asked once per frame
local memo = U.TextMemo(200)                        -- whole-text answers by English (false: none)
local tipFonts = {}                                  -- line -> its own font (U.SaveFont), while ours may be on it
local recs = {}                                      -- this tooltip's lines of ours: { fs, en, uk }
local shownOwner = nil                               -- the pin these records belong to
local busy, hooked = false, false

local function Pin(owner)
    if type(owner) ~= "table" then return false end
    local v = isPin[owner]
    if v ~= nil then return v end
    local ok, n = pcall(function() return owner.GetName and owner:GetName() end)
    v = false
    if ok and type(n) == "string" and type(owner.ShowTooltip) == "function" then
        for _, p in ipairs(PINS) do if n:find(p) then v = true break end end
    end
    isPin[owner] = v
    return v
end
T.Pin = Pin

local function Whole(en)
    local v = memo.Get(en)
    if v == nil then v = memo.Put(en, ns.Text(en) or false) end
    return v or nil
end

-- Our font on fs (its own saved first), then our text. false: no font took, the English stays in its own font.
local function Put(r)
    local fs = r.fs
    if not (tipFonts[fs] and U.IsCyrFont((fs:GetFont()))) then
        local was = U.SaveFont(fs)                   -- saved before ours goes on (lesson 32)
        tipFonts[fs] = was
        if not U.CyrOnLocked(fs) then                 -- a game tooltip line: the object only, never a file (lesson 18)
            pcall(U.FontsForced, U.FontBack, fs, was)
            tipFonts[fs] = nil
            return false
        end
    end
    fs:SetText(r.uk)
    return true
end

local function Relayout(tip)
    busy = true
    pcall(tip.Show, tip)                             -- laid out again for the new text
    busy = false
end

local function Line(name, side, i)
    local fs = rawget(_G, name .. "Text" .. side .. i)
    if type(fs) ~= "table" or not fs.GetText or not fs:IsShown() then return nil end
    return fs, U.Plain(fs:GetText())
end

local function OnShow(tip)
    if busy or not ns.On() then return end
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or not Pin(owner) then return end
    local name = tip:GetName()
    if type(name) ~= "string" then return end
    wipe(recs)
    shownOwner = owner
    local held, changed = U.originalShown, false
    for i = 1, math.min(tip:NumLines() or 0, 10) do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs, en = Line(name, side, i)
            if fs and en and en ~= "" and U.HasLatin(en) then
                local uk
                if i == 1 and side == "Left" then uk = ns.Info(en) else uk = Whole(en) end
                if uk and uk ~= en then
                    local r = { fs = fs, en = en, uk = uk }
                    recs[#recs + 1] = r
                    if not held and Put(r) then changed = true end
                elseif not (i == 1 and side == "Left") and en:find("%a%a%a") and U.MissedOn() then
                    U.Missed("waypointui", en, fs)
                end
            end
        end
    end
    if changed then Relayout(tip) end
end

-- A cleared or hidden tooltip's lines are the game's again (U.FontsKept is false there, also while held). A line
-- that keeps ours keeps its record until ours is off the line. A line still showing our Ukrainian is emptied first
-- (the tooltip is not drawn now; as Lines.lua "clear"), or FontBack keeps ours on it (lesson 45).
local function TipBack()
    if next(recs) ~= nil then
        for _, r in ipairs(recs) do
            local ok, t = pcall(r.fs.GetText, r.fs)
            if ok and t ~= nil and U.Plain(t) == r.uk then pcall(r.fs.SetText, r.fs, "") end
        end
        wipe(recs) shownOwner = nil
    end
    if next(tipFonts) == nil then return end
    local list = {}
    for fs in pairs(tipFonts) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do
        local was = tipFonts[fs]
        pcall(U.FontBack, fs, was)
        local ok, p = pcall(fs.GetFont, fs)
        if not (ok and U.IsCyrFont(p) and not U.IsCyrFont(was.path)) then tipFonts[fs] = nil end
    end
end

local function Shown()
    local tip = GameTooltip
    if not tip or not tip:IsShown() or next(recs) == nil then return nil end
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or owner ~= shownOwner then return nil end
    return tip
end

-- The hold key: the shown pin tooltip's lines follow it (text and the tooltip's Show only).
function T.Sync()
    local tip = Shown()
    if not tip or not ns.On() then return end
    local held = U.originalShown
    for _, r in ipairs(recs) do
        local t = U.Plain(r.fs:GetText())
        if held and t == r.uk then
            r.fs:SetText(r.en)                       -- our font stays on the line (lesson 32)
        elseif not held and t == r.en then
            if U.IsCyrFont((r.fs:GetFont())) and tipFonts[r.fs] then r.fs:SetText(r.uk) else Put(r) end
        end
    end
    Relayout(tip)
end

-- Off: the English first, then each line's own font, also while held.
function T.Restore()
    local tip = Shown()
    for _, r in ipairs(recs) do
        if U.Plain(r.fs:GetText()) == r.uk then r.fs:SetText(r.en) end
    end
    U.FontsForced(TipBack)
    if tip then Relayout(tip) end
end

function T.Install()
    if hooked or not GameTooltip then return end
    hooked = true
    hooksecurefunc(GameTooltip, "Show", ns.Guard(OnShow))
    GameTooltip:HookScript("OnTooltipCleared", ns.Guard(TipBack))
    GameTooltip:HookScript("OnHide", ns.Guard(TipBack))
end

-- For the checks: the lines with ours now, and whether fs keeps a record of its own font.
function T.Count() return #recs end
function T.Has(fs) return tipFonts[fs] ~= nil end
