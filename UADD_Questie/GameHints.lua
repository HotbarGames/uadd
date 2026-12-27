-- UADD - Questie: two texts of the game's that Questie draws once and keeps: the "Show Map" label on a page, and the
-- button of its yellow hints.
--
--   * "Show Map": Questie makes the button as wide as the English word and sets the label once. The label is met at its
--     birth (JourneyFont.lua, which also gives it our font) and gets our word when Questie sets it, if it is no wider
--     than the English; else it stays English and /uadd audit says so (lesson 5).
--   * A hint is the game's own HelpTip frame, lent by a pool that every addon and the game use. Only the button of
--     the tip that shows Questie's hint, and only while it shows it: our word and our font on each of its states
--     (U.ButtonCyr). As soon as the tip is let go or shows another text, the button gets its English and its own fonts
--     back, before anybody sees it. What stays on the button: U.ButtonCyr's own hooks (UADD/ButtonFont.lua), which
--     leave at once while nothing of ours is on it (lesson 49).

local _, ns = ...
local U = UADD
local W = ns.GameWords
local H = {}
ns.GameHints = H

-- ── "Show Map" ────────────────────────────────────────────────────────────────────────────────

local SLACK = 1                                     -- pixels: GetStringWidth rounds

-- Every label of a Journey window comes here once, at its birth (JourneyFont.lua).
function H.Born(fs)
    local ok, parent = pcall(fs.GetParent, fs)
    if not ok or type(parent) ~= "table" or type(parent.GetObjectType) ~= "function"
        or parent:GetObjectType() ~= "Button" or not W.Pair("SHOW_MAP") then return end
    -- Once: Questie sets the label once, in its own font. Our own English (key held, off) comes here later in our font,
    -- whose width is not the button's room.
    local met = false
    hooksecurefunc(fs, "SetText", function(self, text)
        if met or U.Plain(text) ~= W.Pair("SHOW_MAP") then return end
        met = true
        U.SafeCall(function() W.Fix(self, "SHOW_MAP", self:GetStringWidth() + SLACK) end)
    end)
end

-- ── A hint's button ───────────────────────────────────────────────────────────────────────────

local EDGE = 12                                     -- pixels: the button's own ends
local tip, said                                     -- the lent tip with our word, and Questie's hint on it

local function TextOf(t) return type(t) == "table" and type(t.info) == "table" and U.Plain(t.info.text) or nil end

local function Active(tips, wanted)
    for t in tips.framePool:EnumerateActive() do
        if wanted(t) then return t end
    end
end

-- After each HelpTip.Show and Hide of the whole game: is the tip we changed still Questie's hint? Else it goes back.
function H.Look(tips)
    if not tip then return end
    if TextOf(tip) == said and Active(tips, function(t) return t == tip end) then return end
    local button = tip.OkayButton
    tip, said = nil, nil
    W.Free(button)
end

-- Questie showed `text` just now (OriginalJourney.lua HintShown).
function H.Shown(tips, text)
    H.Look(tips)
    local t = Active(tips, function(x) return TextOf(x) == text end)
    local button = t and t.OkayButton
    if type(button) ~= "table" or not U.Yes(button:IsShown()) then return end
    if W.Fix(button, "HELP_TIP_BUTTON_GOT_IT", button:GetWidth() - EDGE, true) then tip, said = t, text end
end

function H.Install()
    local tips = rawget(_G, "HelpTip")
    if type(tips) ~= "table" or type(tips.Hide) ~= "function" or type(tips.framePool) ~= "table" then return end
    -- Not U.Safe: a tip must go back also when the module is off (lesson 19).
    local function Back(self)
        local ok, err = pcall(H.Look, self)
        if not ok then U.ReportError(err) end
    end
    hooksecurefunc(tips, "Hide", Back)
    if type(tips.Show) == "function" then hooksecurefunc(tips, "Show", Back) end
end
