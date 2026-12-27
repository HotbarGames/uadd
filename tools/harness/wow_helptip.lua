-- The game's own HelpTip (Blizzard_HelpTip) and the resize grip, as Questie 12.22's Journey uses them.
-- HelpTip: pooled frames shared by the whole game, one per parent and text; Hide finds a shown one only by both.
-- What it does not know: the template's real font (here a game font family, as the client's texts have).
local H = HARNESS

local free = {}
local pool = { active = {} }
function pool:EnumerateActive() return pairs(self.active) end
function pool:Acquire()
    local tip = table.remove(free)
    if not tip then
        tip = CreateFrame("Frame", nil, UIParent)
        tip.Text = tip:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        -- The game's own frame: H.cyrBoxes, which knows no font families, leaves it to flow_questie_journey.py,
        -- which checks that nothing took it off its family (whose Cyrillic member draws it: lesson 54).
        rawset(tip.Text, "__family", true)
        tip.OkayButton = CreateFrame("Button", nil, tip, "UIPanelButtonTemplate")
        tip.OkayButton:SetSize(110, 22)
        tip.OkayButton:Hide()
    end
    self.active[tip] = true
    return tip
end
function pool:Release(tip)
    self.active[tip] = nil
    tip:Hide()
    tip.Text:SetText("")
    tip.parent, tip.info = nil, nil
    free[#free + 1] = tip
end

HelpTip = {
    ButtonStyle = { None = 1, Close = 2, Okay = 3, GotIt = 4, Next = 5 },
    Point = setmetatable({}, { __index = function(_, name) return name end }),
    framePool = pool,
}

local function Find(self, parent, text)
    for tip in self.framePool:EnumerateActive() do
        if tip.parent == parent and tip.info.text == text then return tip end
    end
end

function HelpTip:IsShowing(parent, text) return Find(self, parent, text) ~= nil end

function HelpTip:Show(parent, info, region)
    if type(info) ~= "table" or not info.text then error("HelpTip:Show(): no text", 2) end
    if Find(self, parent, info.text) then return true end
    local tip = self.framePool:Acquire()
    tip.parent, tip.info, tip.relativeRegion = parent, info, region
    tip.Text:SetText(info.text)
    -- As the client's Init: the style names the button's word (its text stays on the frame after a Release).
    local styles = self.ButtonStyle
    local word = ({ [styles.Okay] = OKAY, [styles.GotIt] = HELP_TIP_BUTTON_GOT_IT, [styles.Next] = NEXT })[info.buttonStyle]
    if word then tip.OkayButton:SetText(word) end
    tip.OkayButton:SetShown(word ~= nil)
    tip:Show()
    return true
end

function HelpTip:Hide(parent, text)
    local tip = Find(self, parent, text)
    if tip then self.framePool:Release(tip) end
end

-- The client's own words Questie draws (enUS GlobalStrings). A nil global here hid them from every flow until
-- 2026-12-27 (lesson 1 again): tools/harness/flow_questie_gamewords.py asks for each one UADD_Questie names.
for name, text in pairs({
    HISTORY = "History", OVERVIEW = "Overview", WORLD = "World", CHARACTER = "Character", OTHER = "Other",
    BUG_CATEGORY4 = "Cities", CLASS = "Class", REPUTATION = "Reputation", REWARDS = "Rewards", SHOW_MAP = "Show Map",
    QUEST_LOG = "Quest Log", COMBAT_XP_GAIN = "Experience", FACTION = "Faction", LFG_TYPE_DUNGEON = "Dungeon",
    BATTLEGROUND = "Battleground", ZONE = "Zone", QUEST_WATCH_QUEST_READY = "Ready for turn-in",
    QUEST_TOOLTIP_ACTIVE = "You are on this quest", ITEM_MIN_LEVEL = "Requires Level %d", TOOLTIP_UNIT_LEVEL = "Level %s",
    HELP_TIP_BUTTON_GOT_IT = "Got It", YES = "Yes", NO = "No", CLOSE = "Close", CANCEL = "Cancel", OKAY = "Okay",
    NEXT = "Next", NONE = "None", SETTINGS = "Settings", DEFAULT = "Default", SELF_HIGHLIGHT_MODE_OUTLINE = "Outline",
    MASTER_VOLUME = "Master Volume", MUSIC_VOLUME = "Music", FX_VOLUME = "Effects", AMBIENCE_VOLUME = "Ambience",
    DIALOG_VOLUME = "Dialog", DAILY = "Daily", WEEKLY = "Weekly",
    FACTION_STANDING_LABEL1 = "Hated", FACTION_STANDING_LABEL2 = "Hostile", FACTION_STANDING_LABEL3 = "Unfriendly",
    FACTION_STANDING_LABEL4 = "Neutral", FACTION_STANDING_LABEL5 = "Friendly", FACTION_STANDING_LABEL6 = "Honored",
    FACTION_STANDING_LABEL7 = "Revered", FACTION_STANDING_LABEL8 = "Exalted",
}) do
    if rawget(_G, name) == nil then rawset(_G, name, text) end
end
CALENDAR_FULLDATE_MONTH_NAMES = CALENDAR_FULLDATE_MONTH_NAMES or { "January", "February", "March", "April", "May",
    "June", "July", "August", "September", "October", "November", "December" }
CALENDAR_WEEKDAY_NAMES = CALENDAR_WEEKDAY_NAMES or { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday",
    "Saturday" }

local plainText = GetText
function GetText(token, ...)                 -- the client's: the global of that name
    local text = type(token) == "string" and token:find("^FACTION_STANDING_LABEL%d$") and rawget(_G, token)
    return text or plainText(token, ...)
end

-- PanelResizeButtonTemplate (Questie's QuestieOptionsWindow.lua _AddResizeGrip).
local apply = H.applyTemplate
function H.applyTemplate(w, template)
    apply(w, template)
    if template == "PanelResizeButtonTemplate" then
        w.Init, w.OnMouseUp, w.SetOnResizeStoppedCallback = function() end, function() end, function() end
        w.IsActive = function() return false end
    end
end
