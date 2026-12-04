-- UADD - OneForAll: does a text of ours fit where its English sits (lesson 5)? Never a font made smaller: a text of
-- ours that would run over its neighbour, or be cut, stays English.
--   * F.Wider(ours, theirs): a width of ours more than a little over the English one (5% and 2 pixels: rounding and
--     hinting, as the box limits of other modules allow a little). Caps.lua measures a small-caps twin so.
--   * F.Label(fs, s, uk): false when uk would not fit the one-line label fs of a fixed width. Only its pet zone labels
--     (Hunter Pets > Rare Tames: 120 wide, no wrap, UI/HunterPets.lua), measured in UADD's Cyrillic font, as ours
--     draws, on a hidden probe of our own (U.CyrFix), at the label's own size. Not measurable: as before (ours).
--     And its rare tame rows (a name box 300 wide that wraps): ours on one line, else no wider than its English.
--   * F.Room(fs, s, uk, room): ours within room pixels, else no wider than its English (below).

local _, ns = ...
local U = UADD
local W = ns.Words
local F = {}
ns.Fit = F

local TOL, PX = 1.05, 2

local function Width(fs)
    local ok, w = pcall(fs.GetStringWidth, fs)
    return ok and tonumber(w) or 0
end

function F.Sum(list)                               -- the widths of its pieces, as drawn now
    local n = 0
    for _, fs in ipairs(list) do n = n + Width(fs) end
    return n
end

function F.Wider(ours, theirs)
    return type(ours) == "number" and type(theirs) == "number" and ours > theirs * TOL + PX
end

local probe, kept = nil, {}
local function Probe()                             -- one hidden text of our own, in UADD's Cyrillic font
    if probe == nil then
        probe = false
        local holder = CreateFrame("Frame")
        holder:Hide()
        local p = holder:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
        if U.CyrFix(p, kept) then probe = p end
    end
    return probe or nil
end

local function Measure(fs, t)                      -- t's width in UADD's font at fs's size; nil: not measurable
    local p = Probe()
    if not p then return nil end
    local _, size = fs:GetFont()
    local _, psize = p:GetFont()
    p:SetText(t)
    local w = p.GetUnboundedStringWidth and p:GetUnboundedStringWidth() or p:GetStringWidth()
    p:SetText("")
    if type(w) ~= "number" or type(size) ~= "number" or type(psize) ~= "number" or psize <= 0 then return nil end
    return w * size / psize
end

local function Bare(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- F.Room(fs, s, uk, room): false when uk (one line) would run past `room` pixels (a label with no width of its own,
-- or its fixed width that cuts with "...") and is also wider than its English s. Its buff cards, loot feed and
-- flight bar (Cards.lua). Not measurable: true (as Label).
function F.Room(fs, s, uk, room)
    if type(uk) ~= "string" or type(s) ~= "string" or type(fs) ~= "table" or type(fs.GetFont) ~= "function" then
        return true
    end
    local w = Measure(fs, Bare(uk))
    if not w then return true end
    if type(room) == "number" and room > 0 and w <= room + PX then return true end
    local en = Measure(fs, Bare(s))
    return en ~= nil and not F.Wider(w, en)
end

function F.Label(fs, s, uk)
    if type(uk) ~= "string" or type(fs) ~= "table" or type(fs.GetWidth) ~= "function" then return true end
    -- a rare tame's row (its name box, 300 wide, wraps: owner's shot 2026-11-29): ours on one line, or no longer than
    -- its English (that wraps as well)
    if W.IsTameRow and W.IsTameRow(s) then
        local box = tonumber(fs:GetWidth())
        if not box or box <= 0 then return true end
        local w, en = Measure(fs, Bare(uk)), Measure(fs, Bare(s))
        if not (w and en) then return true end
        return w <= box + PX or not F.Wider(w, en)
    end
    if not (W.IsPetZone and W.IsPetZone(s)) then return true end
    if type(fs.CanWordWrap) ~= "function" or fs:CanWordWrap() ~= false then return true end
    local box = tonumber(fs:GetWidth())
    if not box or box <= 0 then return true end
    local w = Measure(fs, uk)
    return w == nil or w <= box + PX
end
