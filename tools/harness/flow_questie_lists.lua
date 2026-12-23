-- The game's scroll lists as Questie 12.22's Journey uses them (JourneyScrollBox.lua, JourneyList.lua,
-- JourneyDetails.lua): a view with an initializer, a data provider, and at most ROOM row frames that are reused.
-- For flow_questie_journey.py only; run before the Journey is first opened.
local ROOM = 25
if not rawget(_G, "GameFontNormalLarge") then        -- a quest's title: a family, as GAME_FONT_BASE (client_facts.py)
    CreateFont("GameFontNormalLarge"):SetFont("Fonts\\FRIZQT__.TTF", 16, "")
end
C_Traits =C_Traits or { GetConfigIDBySystemID = function() return nil end }      -- Questie's reputation math
local create = CreateFrame
function CreateFrame(kind, ...)
    local f = create(kind, ...)
    if kind == "PlayerModel" then        -- an NPC's face in the details: no model here, Questie shows its icon
        f.ClearModel, f.SetCreature, f.SetPortraitZoom = function() end, function() end, function() end
        f.GetModelFileID = function() return nil end
    end
    return f
end
-- A menu button whose words the addon sets itself (Blizzard_Menu's DropdownTextMixin; JourneyPicker.lua).
local dropdown = HARNESS.menuDropdown
function HARNESS.menuDropdown(d)
    dropdown(d)
    d.OverrideText = function(self, text) self.Text:SetText(text) end
end
-- An edit box nobody typed in gives "" in the client, nil in this harness.
local trim = strtrim
strtrim = function(s, ...) return trim(s == nil and "" or s, ...) end

ScrollBoxConstants = ScrollBoxConstants or { RetainScrollPosition = true, DiscardScrollPosition = false,
    AlignNearest = "nearest", AlignBegin = 0 }

local function Provider(list)
    local p = { list = list }
    function p:Insert(...) for _, v in ipairs({ ... }) do self.list[#self.list + 1] = v end end
    function p:GetSize() return #self.list end
    return p
end
function CreateDataProvider(t) return Provider({ unpack(t or {}) }) end
function CreateIndexRangeDataProvider(n)
    local list = {}
    for i = 1, n do list[i] = i end
    return Provider(list)
end
function CreateAnchor(...) return { ... } end

function CreateScrollBoxListLinearView()
    local v = {}
    function v:SetElementExtent(n) self.extent = n end
    function v:SetElementExtentCalculator(fn) self.calc = fn end
    function v:SetElementInitializer(kind, fn) self.factory = function(use) use(kind, fn) end end
    function v:SetElementFactory(fn) self.factory = function(use, data) fn(use, data) end end
    function v:SetElementResetter(fn) self.reset = fn end
    return v
end

local Box = {}
function Box:GetDataProvider() return self.provider end
function Box:SetDataProvider(p, keep)
    self.provider = p
    if not keep then self.first = 0 end
    self:ReinitializeFrames()
end
function Box:ReinitializeFrames()
    local list = self.provider and self.provider.list or {}
    self.first = math.max(0, math.min(self.first or 0, #list - 1))
    for i = 1, ROOM do
        local data = list[self.first + i]
        if data ~= nil then
            self.view.factory(function(kind, fn)
                if kind ~= "Button" then kind = "Frame" end
                local row = self.rows[kind .. i]
                if not row then
                    row = CreateFrame(kind, nil, self)
                    row.IsMouseMotionFocus = row.IsMouseMotionFocus or function() return false end
                    self.rows[kind .. i] = row
                end
                for _, k in ipairs({ "Button", "Frame" }) do
                    if k ~= kind and self.rows[k .. i] then self.rows[k .. i]:Hide() end
                end
                row.GetElementData = function() return data end
                row:Show()
                fn(row, data)
            end, data)
        else
            for _, k in ipairs({ "Button", "Frame" }) do if self.rows[k .. i] then self.rows[k .. i]:Hide() end end
        end
    end
end
function Box:ForEachFrame(fn) for _, r in pairs(self.rows) do if r:IsShown() then fn(r, r:GetElementData()) end end end
function Box:ScrollTo(first) self.first = first; self:ReinitializeFrames() end
function Box:ScrollToElementDataIndex() end
function Box:FullUpdate() end
function Box:ScrollToBegin() self:ScrollTo(0) end
function Box:GetScrollPercentage() return 0 end
function Box:SetScrollPercentage() end
function Box:RegisterCallback() end

HARNESS.lists = {}
function ScrollUtil.InitScrollBoxListWithScrollBar(box, _, view)
    for k, v in pairs(Box) do rawset(box, k, v) end
    rawset(box, "view", view)
    rawset(box, "rows", {})
    HARNESS.lists[#HARNESS.lists + 1] = box
end
ScrollUtil.RegisterScrollBoxWithScrollBar = ScrollUtil.RegisterScrollBoxWithScrollBar or function() end
