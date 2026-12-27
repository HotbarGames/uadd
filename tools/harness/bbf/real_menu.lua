-- The game's menus and tooltip for the real BetterBlizzFrames (flow_bbf_real.py: after menu_compositor.lua, before
-- real_game.lua). As the client: every menu is built through Menu.PopulateDescription, also when a dropdown is only
-- set up; each row is lent out locked by the compositor (C.wrap, lesson 38), its own initializer sets its text first.
-- HARNESS.bbfMenus: list = every dropdown; Open(dropdown) draws its rows and gives { {fs, desc}... }; Close().
local H, C = HARNESS, HARNESS.compositor
local K = { list = {} }
H.bbfMenus = K

-- ── Descriptions ─────────────────────────────────────────────────────────────────────────────

local Desc = {}
local Mt = { __index = function(_, k)
    if Desc[k] then return Desc[k] end
    if type(k) == "string" and k:find("^%u%l") then return function() end end   -- SetScrollMode, SetResponse ...
end }
local function New(kind, text) return setmetatable({ kind = kind, text = text, items = {}, inits = {} }, Mt) end
local function Adder(kind, hasText)
    return function(self, text, a, b, c)
        local d = New(kind, hasText and text or nil)
        if kind == "radio" or kind == "check" then d.selected, d.data = a, c elseif kind == "button" then d.click, d.data = a, b end
        if kind == "template" then d.template = text end
        self.items[#self.items + 1] = d
        return d
    end
end
Desc.CreateButton, Desc.CreateRadio, Desc.CreateCheckbox = Adder("button", true), Adder("radio", true), Adder("check", true)
Desc.CreateTitle, Desc.CreateDivider, Desc.CreateSpacer = Adder("title", true), Adder("divider"), Adder("spacer")
Desc.CreateFrame, Desc.CreateTemplate = Adder("frame"), Adder("template")
function Desc:AddInitializer(fn) self.inits[#self.inits + 1] = fn end
function Desc:AddResetter(fn) self.resets = self.resets or {} self.resets[#self.resets + 1] = fn end
function Desc:SetTooltip(fn) self.tooltip = fn end              -- the step "menus" shows it; its owner is the drawn row
function Desc:EnumerateElementDescriptions() return ipairs(self.items) end

Menu, MenuUtil = Menu or {}, MenuUtil or {}
Menu.ModifyMenu = Menu.ModifyMenu or function() end
function Menu.PopulateDescription(generator, owner, root, ...) generator(owner, root, ...) end
function MenuUtil.GetElementText(d) return d.text end
function MenuUtil.SetElementText(d, t) d.text = t end
MenuConstants = MenuConstants or { VerticalGridDirection = 1, HorizontalGridDirection = 2 }
MenuVariants = MenuVariants or {}
function MenuVariants.CreateFontString(frame) return frame.lentLabel end
function MenuVariants.CreateDivider(frame) return frame.lentLine end

-- ── Rows ─────────────────────────────────────────────────────────────────────────────────────

local open = {}
function K.Close()
    for _, r in ipairs(open) do
        for _, fn in ipairs(rawget(r[2], "resets") or {}) do fn(r[4], r[2]) end
        setmetatable(r[1], r[3]) setmetatable(r[4], r[5])
        r[1]:SetText(nil)
        for _, k in ipairs({ "TopText", "LeftText", "RightText" }) do if rawget(r[4], k) then r[4][k]:SetText(nil) end end
        r[4]:Hide()
    end
    open = {}
    if K.owner and K.owner.OnMenuClosed then K.owner:OnMenuClosed() end
    K.owner = nil
end
local function Row(d, host, out)
    local b = CreateFrame(d.kind == "template" and "Frame" or "Button", nil, host, d.template)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs.SetTextToFit = function(self, t) self:SetText(t) end
    b.lentLabel, b.lentLine = fs, b:CreateTexture()
    b.AttachTexture = function(self) return self.lentLine end
    b:SetFontString(fs)
    local fsMt, bMt = getmetatable(fs), getmetatable(b)
    if d.text ~= nil then b.fontString = fs fs:SetText(d.text) end          -- the row's own initializer
    if d.kind ~= "template" then C.wrap(b) C.wrap(fs) end
    open[#open + 1] = { fs, d, fsMt, b, bMt }
    for _, fn in ipairs(d.inits) do fn(b, d, host) end
    local top = d.kind == "template" and rawget(b, "TopText") or fs
    out[#out + 1] = { top, d, b }
    for _, kid in ipairs(d.items) do Row(kid, host, out) end                -- its submenu
end
local function Root(owner, gen)
    local root = New("root")
    Menu.PopulateDescription(gen, owner, root)
    return root
end
function K.Open(owner, gen)
    K.Close()
    gen = gen or rawget(owner, "bbfGen")
    if not gen then return {} end
    local host, out = CreateFrame("Frame", nil, UIParent), {}
    host:Show()
    K.owner = owner
    for _, d in ipairs(Root(owner, gen).items) do Row(d, host, out) end
    return out
end
function MenuUtil.CreateContextMenu(owner, gen) return K.Open(owner, gen) end

-- ── A dropdown button: its text is its picked rows, or its default text ──────────────────────

function H.bbfDropdown(d)
    K.list[#K.list + 1] = d
    local function Fresh(self)
        local picked = {}
        if self.bbfGen then
            local function Go(x)
                for _, r in ipairs(x.items) do
                    if r.selected and r.selected(r.data) then picked[#picked + 1] = r.text end
                    Go(r)
                end
            end
            Go(Root(self, self.bbfGen))
        end
        local text = #picked > 0 and table.concat(picked, ", ") or self.defaultText
        if self.bbfPick then text = self.bbfPick(picked) or text end
        self.Text:SetText(text or "")
    end
    d.SetDefaultText = function(self, t) self.defaultText = t Fresh(self) end
    d.SetSelectionText = function(self, fn) self.bbfPick = fn Fresh(self) end
    d.SetupMenu = function(self, gen) self.bbfGen = gen Fresh(self) end
    d.GenerateMenu, d.SignalUpdate = Fresh, Fresh
    d.OverrideText = function(self, t) self.Text:SetText(t) end
    d.GetText = function(self) return self.Text:GetText() end
    d.OpenMenu = function(self) K.Open(self) end
    d.CloseMenu = function() K.Close() end
    d.IsMenuOpen = function(self) return K.owner == self end
    d.OnMenuClosed = function() end
    d.SetMenuAnchor = function() end
end

-- ── GameTooltip: 30 lines, both sides, its font strings by name (U.TipLines) ─────────────────

local tip, NAME, n = GameTooltip, "GameTooltip", 0
for i = 1, 30 do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
        _G[NAME .. side .. i] = tip:CreateFontString(NAME .. side .. i, nil, i == 1 and "GameTooltipHeaderText" or "GameTooltipText")
    end
end
local function Clear(self)
    for i = 1, 30 do _G[NAME .. "TextLeft" .. i]:SetText(nil) _G[NAME .. "TextRight" .. i]:SetText(nil) end
    n = 0
    local f = self:GetScript("OnTooltipCleared")
    if f then f(self) end
end
local function Put(l, r)
    if n >= 30 then return end
    n = n + 1
    _G[NAME .. "TextLeft" .. n]:SetText(l)
    _G[NAME .. "TextRight" .. n]:SetText(r)
end
tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
tip.GetOwner = function(self) return self.__owner end
tip.IsOwned = function(self, o) return self.__owner == o end
tip.ClearLines = Clear
tip.NumLines = function() return n end
tip.AddLine = function(_, t) Put(t) end
tip.AddDoubleLine = function(_, l, r) Put(l, r) end
tip.SetText = function(self, t) Clear(self) Put(t) end
tip.SetSpellByID = function(self) Clear(self) Put("Wobbly spell") end
function GameTooltip_SetTitle(t, s) t:SetText(s) end
function GameTooltip_AddHighlightLine(t, s) t:AddLine(s) end
GameTooltip_AddNormalLine, GameTooltip_AddInstructionLine, GameTooltip_AddErrorLine, GameTooltip_AddDisabledLine =
    GameTooltip_AddHighlightLine, GameTooltip_AddHighlightLine, GameTooltip_AddHighlightLine, GameTooltip_AddHighlightLine
function GameTooltip_AddBlankLineToTooltip(t) t:AddLine(" ") end
function H.bbfTip()                              -- the lines that show now, both sides, as FontStrings
    local out = {}
    for i = 1, n do
        for _, side in ipairs({ "TextLeft", "TextRight" }) do
            local fs = _G[NAME .. side .. i]
            if (fs:GetText() or "") ~= "" then out[#out + 1] = fs end
        end
    end
    return out
end
