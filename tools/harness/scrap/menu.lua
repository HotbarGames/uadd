-- The game's menus for the real Scrap2: MenuUtil.CreateContextMenu, Menu.PopulateDescription (every menu's generator runs
-- through it: lesson 72), rows with submenus, sliders and swatches. The rows are lent out locked by menu_compositor.lua
-- (lesson 38: C.wrap; what broke is in C.bad), which must run first. Every submenu is drawn too, right after its row.
-- Run after ui.lua, before the game starts. SC.rows() gives the open menu's rows: { fs, desc, depth, width, row }.
local H, SC = HARNESS, HARNESS.sc
local C = H.compositor
local def = SC.def
local function none() end

local frame = CreateFrame("Frame", nil, UIParent)
frame:Hide()
local open = {}
SC.menu = frame

local Desc = {}
local Mt = { __index = Desc }
local function New(kind, text, a, b, c) return setmetatable({ kind = kind, text = text, a = a, b = b, c = c, items = {}, inits = {} }, Mt) end
local function Add(kind)
    return function(self, text, a, b, c)
        local d = New(kind, text, a, b, c)
        self.items[#self.items + 1] = d
        return d
    end
end
Desc.CreateButton, Desc.CreateTitle, Desc.CreateCheckbox, Desc.CreateRadio = Add("button"), Add("title"), Add("check"), Add("radio")
Desc.CreateDivider, Desc.CreateSpacer = Add("divider"), Add("spacer")
Desc.CreateTemplate = function(self, template) return Add("template")(self, nil, template) end
Desc.CreateColorSwatch = function(self, text, f, info) return Add("button")(self, text, f, info) end
Desc.QueueDivider, Desc.SetScrollMode, Desc.SetEnabled, Desc.SetSelectionIgnored = none, none, none, none
function Desc:SetTag(t) self.tag = t end
function Desc:GetTag() return self.tag end
function Desc:SetTooltip(f) self.tooltip = f end
function Desc:SetResponse(r) self.response = r end
function Desc:AddInitializer(f) self.inits[#self.inits + 1] = f end
function Desc:AddResetter(f) self.reset = f end
function Desc:HasElements() return #self.items > 0 end
function Desc:EnumerateElementDescriptions() return ipairs(self.items) end

-- A row, new for each menu, locked as the client lends it (lesson 38).
local function Row()
    local b = CreateFrame("Button", nil, frame)
    b.fontString = b:CreateFontString(nil, "OVERLAY")
    b.fontString:SetFontObject(C.default)
    b:SetFontString(b.fontString)
    b.AttachTexture = function() return UIParent:CreateTexture() end
    b.AttachFrame = function(self, kind) return CreateFrame(kind or "Frame", nil, self) end
    C.wrap(b.fontString)
    return C.wrap(b)
end

function SC.close()
    for _, r in ipairs(open) do
        if r.desc.reset then pcall(r.desc.reset, r.part) end
        for _, k in ipairs({ r.row:GetChildren() }) do k:Hide() k:SetParent(nil) end
        r.fs:SetFontObject(C.default)
        r.fs:SetText(nil)
        r.row:Hide()
        r.row:SetScript("OnEnter", nil)
    end
    C.close()
    open = {}
    frame:Hide()
end
frame.Close = SC.close

local function Draw(root, depth)
    for _, d in ipairs(root.items) do
        if d.text or d.kind == "template" then
            local b = Row()
            local r = { row = b, fs = b.fontString, desc = d, depth = depth, part = b }
            open[#open + 1] = r
            b:Show()
            b.fontString:SetText(d.text or "")
            if d.kind == "template" then r.part = CreateFrame(SC.kind(d.a), nil, b, d.a) end
            r.part:SetScript("OnEnter", function(self)     -- a template's frame is the row the client asks for its tooltip
                if not d.tooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                d.tooltip(GameTooltip, d)
                GameTooltip:Show()
            end)
            for _, f in ipairs(d.inits) do
                local w, h = f(r.part, d, frame)
                if w then r.width, r.height = w, h end
            end
            Draw(d, depth + 1)
        end
    end
end

function SC.rows() return open end
function SC.pick(r)                      -- a check or a radio: (is it on, on click); a button: (on click)
    local d = r.desc
    local f = d.kind == "check" and d.b or d.kind == "radio" and d.b or d.a
    if f then f() end
    SC.close()
end

Menu = { PopulateDescription = function(generator, owner, root, ...) generator(owner, root, ...) end,
    ModifyMenu = none, GetManager = function() return { GetOpenMenu = function() return open[1] and frame or nil end, CloseMenus = SC.close } end }
MenuUtil = {
    CreateContextMenu = function(owner, generator)
        SC.close()
        local root = New("root")
        Menu.PopulateDescription(generator, owner, root)
        frame:Show()
        Draw(root, 1)
        return frame
    end,
    GetElementText = function(d) return d.text end,
    HideTooltip = function() GameTooltip:Hide() end,
    HookTooltipScripts = function(b, f)
        b:SetScript("OnEnter", function() GameTooltip:SetOwner(b, "ANCHOR_RIGHT") f(GameTooltip) GameTooltip:Show() end)
    end,
}
MenuTemplates = {
    AttachBasicButton = function(row, w, h) local b = CreateFrame("Button", nil, row) b:SetSize(w, h) return b end,
    AttachAutoHideCancelButton = function(row) return CreateFrame("Button", nil, row) end,
    SetUtilityButtonTooltipText = function(b, text)
        b:SetScript("OnEnter", function() GameTooltip:SetOwner(b, "ANCHOR_RIGHT") GameTooltip_SetTitle(GameTooltip, text) GameTooltip:Show() end)
    end,
}
-- The filter button of Scrap2's window opens the same way.
function SC.drop(b) return MenuUtil.CreateContextMenu(b, b.__gen) end
def(_G, "ColorPickerFrame", CreateFrame("Frame", nil, UIParent))
