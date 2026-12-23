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
    tip:Show()
    return true
end

function HelpTip:Hide(parent, text)
    local tip = Find(self, parent, text)
    if tip then self.framePool:Release(tip) end
end

HISTORY = HISTORY or "History"      -- the game's word, on the Journey's second tab

-- PanelResizeButtonTemplate (Questie's QuestieOptionsWindow.lua _AddResizeGrip).
local apply = H.applyTemplate
function H.applyTemplate(w, template)
    apply(w, template)
    if template == "PanelResizeButtonTemplate" then
        w.Init, w.OnMouseUp, w.SetOnResizeStoppedCallback = function() end, function() end, function() end
        w.IsActive = function() return false end
    end
end
