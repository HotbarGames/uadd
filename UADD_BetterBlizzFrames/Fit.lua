-- UADD - BetterBlizzFrames: places the addon measured from its English while it built its pages (decision 8), measured
-- again from what shows now:
--   * a checkbox centred in one of its small windows (a window with a list of widgets: `widgets`): centred again;
--   * a setting put to the right of another setting by the width of that one's label: moved right when our label is
--     longer, never closer than the addon had it; where a second one stands under each, by the longer of the two labels,
--     and the row starts a little further left, so its end does not go as far right; two on one line of Castbars too;
--   * a small button after a setting's words (the filtered aura's icon): wider when our word needs it;
--   * the two small menus under the level text (`levelOptions`): each stands after its label's width, so it moves
--     right by what our label is longer.
--   * the titles of one window and of two tooltips: the fuller words their setting's label has no room for (FULL).
-- Also after the hold key, off and on. Plain frames only (its own settings), never in a fight.
-- Left as it is: the red "blocked" cover over one checkbox (only its mouse area is the English width).

local _, ns = ...
local U = UADD

local F = {}
ns.Fit = F

local windows = setmetatable({}, { __mode = "k" })
local pairsOf = setmetatable({}, { __mode = "k" }) -- widget -> { left neighbour, the addon's own gap }
local under = setmetatable({}, { __mode = "kv" })  -- checkbox -> the one right under it, at the same left edge
local starts = setmetatable({}, { __mode = "k" })  -- first checkbox of a row of columns -> the addon's own x
local wide = setmetatable({}, { __mode = "k" })    -- button after a setting's words -> the addon's own width
local pending = false

-- Two settings' labels are short for lack of room; the tooltip's title and the title of the small window one opens have
-- room for the fuller words. en: a line of its tooltips, or (F.Title) a text of its windows.
local FULL = { Tweak_Happiness = "Значок настрою", Classic_Castbar = "Класична смуга вимови" }
function F.Full(en)
    en = U.Plain(en)
    if not en then return nil end
    for key, uk in pairs(FULL) do if en == ns.Words.Value(key) then return uk end end
end
function F.Title(en, fs)
    local f = rawget(_G, "BBFPetHappinessOptionsFrame")
    if type(f) ~= "table" or type(fs) ~= "table" or not fs.GetParent then return nil end
    local p = fs:GetParent()
    return p and (p == f or p == rawget(f, "TitleContainer")) and F.Full(en) or nil
end

local function Num(v) return U.Yes(type(v) == "number") and v or nil end
local function Width(box)
    local fs = type(box) == "table" and rawget(box, "Text")
    if type(fs) ~= "table" or not fs.GetStringWidth then return nil end
    local w = Num(fs:GetStringWidth())
    return w and w > 0 and w or nil
end

local function Centre(f)
    for _, box in ipairs(f.widgets) do
        if type(box) == "table" and box.GetObjectType and box:GetObjectType() == "CheckButton" then
            local p, rel, rp, x, y = box:GetPoint(1)
            local w = Width(box)
            if p == "TOPLEFT" and rel == f and rp == "TOP" and w and Num(box:GetWidth()) then
                local want = 2 - (box:GetWidth() + w) / 2
                if math.abs(want - (Num(x) or want)) > 0.5 then
                    box:ClearAllPoints()
                    box:SetPoint("TOPLEFT", f, "TOP", want, y)
                end
            end
        end
    end
end

local RIM = 3                                      -- a checkbox's picture is empty for 3 px at its edge: words may end there
-- grown: the first setting of a row of columns -> how much longer than the addon's the row is now.
local function Beside(box, r, grown)
    local p, rel, rp, x, y = box:GetPoint(1)
    if p ~= "LEFT" or rel ~= r[1] or rp ~= "RIGHT" then return end
    local two = under[r[1]] and under[box]         -- columns of two: the longer label of the column before counts
    local want = math.max(r[2], (Width(r[1]) or 0) - (two and RIM or 0), two and (Width(under[r[1]]) or 0) - RIM or 0)
    if two then
        local first = r[1]
        for _ = 1, 9 do first = pairsOf[first] and pairsOf[first][1] or first end
        grown[first] = (grown[first] or 0) + want - r[2]
    end
    if math.abs(want - (Num(x) or want)) > 0.5 then
        box:ClearAllPoints()
        box:SetPoint("LEFT", rel, "RIGHT", want, y)
    end
end
-- Such a row grows to both sides: its start goes left by half of it, never over its frame's edge (10 px of room).
local function Start(box, by)
    local p, rel, rp, x, y = box:GetPoint(1)
    x = Num(x)
    if p ~= "TOPLEFT" or not x then return end
    starts[box] = starts[box] or x
    local want = starts[box] - math.min(10, by / 2)
    if x ~= want then
        box:ClearAllPoints()
        box:SetPoint(p, rel, rp, want, y)
    end
end

-- Two settings on one line, the second right after the first one's words (Castbars: hide the bar, hide its icon). The line
-- fills its frame in English: the first starts further left by what our two are longer. box -> { the second, English width }.
local LINES = { hideTargetCastbar = "hideTargetCastbarIcon", hideFocusCastbar = "hideFocusCastbarIcon",
    hidePlayerCastbar = "hidePlayerCastbarIcon" }
local lines, firsts = setmetatable({}, { __mode = "k" }), {}
local function Longer(a, r)                        -- 0 while its English shows
    local x, y, t = Width(a), Width(r[1]), U.Plain(a.Text:GetText())
    return x and y and t and t:find("[\208-\210]") and math.max(0, x + y - r[2]) or 0
end
local function NoteLine(f)
    local key = rawget(f, "dbKey")
    local second = type(key) == "string" and LINES[key]
    local r = second and {} or type(key) == "string" and firsts[key]
    if not r then return end
    local t, w = U.Plain(f.Text:GetText()), Width(f)
    if not t or not w or t:find("[\208-\210]") then firsts[second or key] = nil return end   -- ours already: no English width
    if second then                                 -- the walk turns this one's words before it meets the second
        firsts[second] = { f, w }
    else
        firsts[key], lines[r[1]] = nil, { f, r[2] + w }
        F.Later()
    end
end

-- A button after a setting's words: as wide as our word needs, its own width when that is enough.
local function Wide(b, own)
    local fs = b:GetFontString()
    local w = fs and Num(fs:GetStringWidth())
    local want = math.max(own, (w or 0) + 8)
    if Num(b:GetWidth()) ~= want then b:SetWidth(want) end
end

-- The level text's menus: container -> { its label, the addon's own x, the label's width then }.
local levels = setmetatable({}, { __mode = "k" })
local function Level(box, r)
    local p, rel, rp, x, y = box:GetPoint(1)
    local w = Num(r[1]:GetStringWidth())
    if p ~= "TOPLEFT" or not w then return end
    local want = r[2] + math.max(0, w - r[3])
    if math.abs(want - (Num(x) or want)) > 0.5 then
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", rel, rp, want, y)
    end
end
local function NoteLevels(f)
    for _, d in ipairs(U.Children(f)) do           -- a menu hangs on its container, a frame beside it
        local fs = rawget(d, "LabelText")
        local _, box = d:GetPoint(1)
        if type(fs) == "table" and fs.GetStringWidth and type(box) == "table" and box.GetPoint and not levels[box] then
            local p, _, _, x = box:GetPoint(1)
            local w, t = Num(fs:GetStringWidth()), U.Plain(fs:GetText())
            x = Num(x)
            if p == "TOPLEFT" and x and w and t and not t:find("[\208-\210]") then
                levels[box] = { fs, x, w }
                hooksecurefunc(fs, "SetText", ns.Guard(function() F.Later() end))   -- hidden at first: ours comes later
            end
        end
    end
end

local function Run()
    if U.AfterCombat(Run) then return end
    pending = false
    for box, r in pairs(levels) do U.SafeCall(Level, box, r) end
    for f in pairs(windows) do U.SafeCall(Centre, f) end
    local grown = {}
    for box, r in pairs(pairsOf) do U.SafeCall(Beside, box, r, grown) end
    for box, by in pairs(grown) do U.SafeCall(Start, box, by) end
    for box, r in pairs(lines) do U.SafeCall(Start, box, 2 * Longer(box, r)) end
    for b, own in pairs(wide) do U.SafeCall(Wide, b, own) end
end
F.Run = Run
function F.Later()
    if pending or (next(windows) == nil and next(pairsOf) == nil and next(levels) == nil and next(wide) == nil
        and next(lines) == nil) then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(0.3, Run) else Run() end
end

-- Asked once for each frame of its pages (Screen.lua): the English still shows, or ours; the gap is the addon's.
function F.Seen(f)
    if type(rawget(f, "levelOptions")) == "table" then U.SafeCall(NoteLevels, f.levelOptions) F.Later() end
    if type(rawget(f, "widgets")) == "table" and rawget(f, "Add") then
        if not windows[f] then                     -- once: a walk after off and on asks again
            windows[f] = true
            U.HookScript(f, "OnShow", function() F.Later() end)
        end
        F.Later()
    elseif not pairsOf[f] and f.GetObjectType and f:GetObjectType() == "CheckButton" and rawget(f, "Text") then
        U.SafeCall(NoteLine, f)
        local p, rel, rp, x = f:GetPoint(1)
        x = Num(x)
        if p == "LEFT" and rp == "RIGHT" and x and x >= 10 and type(rel) == "table" and Width(rel)
            and rel.GetObjectType and rel:GetObjectType() == "CheckButton" then
            pairsOf[f] = { rel, x }
            F.Later()
        elseif p == "TOPLEFT" and rp == "BOTTOMLEFT" and x == 0 and type(rel) == "table" then
            under[rel] = f
            if pairsOf[rel] then F.Later() end
        end
    elseif not wide[f] and f.GetObjectType and f:GetObjectType() == "Button" and f.GetFontString and f:GetFontString() then
        local p, rel, rp = f:GetPoint(1)
        local own = Num(f:GetWidth())
        if p == "LEFT" and rp == "RIGHT" and own and own > 0 and type(rel) == "table" and rel.GetStringWidth then
            wide[f] = own
            F.Later()
        end
    end
end
