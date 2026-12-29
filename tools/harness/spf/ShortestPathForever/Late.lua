-- Harness stand-in for Shortest Path Forever (not the addon): the surfaces of 1.62 that steps 23 to 26 of flow_spf.py read.
-- No words here: the flow gives every text.
--   pins      a map pin (a nameless frame of the world map) that keeps its data in a field of its own (.cluster, .poiInfo,
--             .portal; on the minimap in .entry) and fills GameTooltip from it: a title and coloured lines
--   guide     the arrow with its quest lines (UI/Arrow.lua): Lines set only when the goal or the text changed, the goal in
--             .linesFor; ArrivalLines looked at each frame and set when GetText() differs, the stop in .arrivalFor
--   prompt    the cast prompt: a nameless frame on UIParent, .Icon set before its first text .Action
-- With HARNESS.spfLate set before the game starts nothing of the addon's is made at its load or at login: S.Activate()
-- makes it all, as ForeverCoreRun.lua does when it runs the addon's files late.
local S = ShortestPathForeverStandIn

function S.Pin(fields)
    local pin = CreateFrame("Button", nil, WorldMapFrame)
    pin:SetSize(20, 20)
    for k, v in pairs(fields) do pin[k] = v end
    return pin
end
function S.PinTip(pin, ...)
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    for i = 1, select("#", ...) do GameTooltip:AddLine((select(i, ...))) end
    GameTooltip:Show()
end

local function Text(f, template) return f:CreateFontString(nil, "BACKGROUND", template) end

local function Guide()
    if S.guide then return S.guide end
    local a = CreateFrame("Frame", nil, UIParent)
    a:SetSize(120, 60)
    a:SetPoint("CENTER")
    a.idle = 0
    a.Mover = a:CreateTexture(nil, "BACKGROUND")
    a.Distance, a.Progress = Text(a, "GameFontNormal"), Text(a, "GameFontHighlightSmall")
    a.Lines = Text(a, "GameFontHighlightSmall")
    a.ArrivalTitle, a.ArrivalLines = Text(a, "GameFontNormalLarge"), Text(a, "GameFontHighlightSmall")
    a:SetScript("OnUpdate", function(self)
        if self.arrivalFor and self.ArrivalLines:GetText() ~= self.arrivalText then
            S.sets = (S.sets or 0) + 1
            self.ArrivalLines:SetText(self.arrivalText)
        end
    end)
    S.guide = a
    return a
end
S.Guide = Guide
function S.Go(goal, text)
    local a = Guide()
    a.linesFor = goal
    if a.Lines:GetText() ~= text then a.Lines:SetText(text) end
end
function S.Arrive(stop, text)
    local a = Guide()
    a.arrivalFor, a.arrivalText = stop, text
end

function S.Prompt(text)
    if not S.prompt then
        local p = CreateFrame("Frame", nil, UIParent)
        p:SetSize(320, 70)
        p.Icon = p:CreateTexture(nil, "ARTWORK")
        p.Action = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        S.prompt = p
    end
    S.prompt.Action:SetText(text)
    return S.prompt.Action
end

function S.Activate()
    S.Build()
    S.MakeTracker()
end
if not HARNESS.spfLate then S.MakeTracker() end
