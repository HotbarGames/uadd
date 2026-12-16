-- Lua helpers for flow_wfit_lang.py: «Українська» in WoW Fitness's language list (UADD_WoWFitness/Language.lua), on
-- the stand-in's Settings dropdown (tools/harness/wfit/WoWFitness/Lang.lua). Reached from Python as HARNESS.wfl.
-- Run before the game starts, after menu_compositor.lua and flow_wfit.lua (its inject() puts made-up Ukrainian on the
-- stand-in's main window).
--
-- The game's dropdown (WowStyle1DropdownTemplate), as Blizzard_Menu builds it: SetupMenu keeps the generator and
-- builds at once; every build (its shown text, each open) makes a fresh root through Menu.PopulateDescription (the
-- generator, then post-hooks); a radio is an element description with GetData, SetIsSelected/IsSelected,
-- SetResponder (fields isSelected, responder) and AddInitializer; the shown text is the first selected radio's text.
-- An open draws each element on a fresh row lent out locked (menu_compositor: SetFont forbidden), the radio's own
-- text and tick first, then its initializers. A pick runs the responder, closes the menu and builds the text again.
local H = HARNESS
local C = H.compositor
local M = {}
H.wfl = M

local CYR = "[\208\209]"
local function S() return WoWFitnessStandIn end
local function NS() return H.ns.UADD_WoWFitness end
local function Wait(n) for _ = 1, n do H.step(0.05) end end

if type(Menu.PopulateDescription) ~= "function" then
    function Menu.PopulateDescription(generator, owner, root, ...) generator(owner, root, ...) end
end

local Desc = {}
Desc.__index = Desc
local function NewDesc(text, data) return setmetatable({ text = text, data = data, items = {}, inits = {} }, Desc) end
function Desc:GetData() return self.data end
function Desc:SetIsSelected(fn) self.isSelected = fn end
function Desc:IsSelected() return self.isSelected ~= nil and self.isSelected(self.data) and true or false end
function Desc:SetResponder(fn) self.responder = fn end
function Desc:AddInitializer(fn) self.inits[#self.inits + 1] = fn end
function Desc:EnumerateElementDescriptions() return ipairs(self.items) end
function Desc:CreateRadio(text, isSelected, setSelected, data)
    local d = NewDesc(text, data)
    d:SetIsSelected(isSelected)
    d:SetResponder(setSelected)
    self.items[#self.items + 1] = d
    return d
end
function Desc:Pick() if self.responder then return self.responder(self.data, {}, nil) end end

local menu = CreateFrame("Frame", nil, UIParent)
menu:Hide()
M.menu, M.rows = menu, {}

function H.menuDropdown(d)
    d.Text = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    function d:SetupMenu(gen) self.menuGenerator = gen self:GenerateMenu() end
    function d:GenerateMenu()
        local root = NewDesc()
        if self.menuGenerator then Menu.PopulateDescription(self.menuGenerator, self, root) end
        local sel
        for _, e in ipairs(root.items) do if not sel and e:IsSelected() then sel = e end end
        self.Text:SetText(sel and sel.text or "")
        return root
    end
    function d:OpenMenu()
        local root = self:GenerateMenu()
        for _, r in ipairs(M.rows) do r.b:Hide() end
        M.rows = {}
        for i, e in ipairs(root.items) do
            local b = CreateFrame("Button", nil, menu)
            b:SetPoint("TOPLEFT", menu, "TOPLEFT", 0, -16 * i)
            b.fontString = b:CreateFontString(nil, "OVERLAY")
            b.fontString:SetFontObject(C.default)
            C.wrap(b)
            C.wrap(b.fontString)
            b.fontString:SetText(e.text)                     -- the radio's own initializer: its text and tick
            b.ticked = e:IsSelected()
            for _, init in ipairs(e.inits) do init(b, e, menu) end
            b:Show()
            M.rows[i] = { b = b, d = e }
        end
        menu:Show()
        self.open = true
    end
    function d:CloseMenu() menu:Hide() self.open = false end
    function d:GetText() return self.Text:GetText() end
end

function M.start()
    H.wfit.inject()
    S().Settings()
    Wait(6)
end

local function DD() return S().Settings() end
function M.open() DD():OpenMenu() Wait(1) end
function M.close() DD():CloseMenu() end

-- A row picked as the player does it: the dropdown opened, the row's responder, the menu shut, its text built again.
function M.pick(value)
    M.open()
    for _, r in ipairs(M.rows) do
        if r.d.data == value then r.d:Pick() break end
    end
    M.close()
    DD():GenerateMenu()
    Wait(4)
end

local function Row(value) for _, r in ipairs(M.rows) do if r.d.data == value then return r end end end

-- With the menu open: (rows, our row's tick, the tick of row `value`, the ticked rows).
function M.ticks(value)
    M.open()
    local n, ours, other = #M.rows, Row("uadd"), value and Row(value)
    local count = 0
    for _, r in ipairs(M.rows) do if r.b.ticked then count = count + 1 end end
    M.close()
    return n, ours ~= nil and ours.b.ticked or false, other ~= nil and other.b.ticked or false, count
end

-- Our row as drawn: (its text, drawn in a Cyrillic font, rows).
function M.rowName()
    M.open()
    local r = Row("uadd")
    local t, cyr = "", false
    if r then
        t = r.b.fontString:GetText() or ""
        cyr = UADD.IsCyrFont((r.b.fontString:GetFont())) and true or false
    end
    local n = #M.rows
    M.close()
    return t, cyr, n
end

function M.shown() return DD():GetText() or "" end
function M.on() return NS().On() == true end
function M.choice() return tostring(NS().db.choice) end
function M.saved()
    local s = WoWFitnessDB and WoWFitnessDB.settings
    return tostring(s and s.language)
end
function M.lang() return tostring(WoWFitness.lang) end
function M.writes() return table.concat(S().writes, ",") end
function M.confirms() return S().confirms end
function M.title() return S().title:GetText() or "" end

-- Cyrillic on the stand-in's own texts.
function M.cyr()
    local n = 0
    for _, fs in ipairs({ S().title, S().hof, S().foot }) do if (fs:GetText() or ""):find(CYR) then n = n + 1 end end
    return n
end

function M.noCyrFont() UADD.CyrOnLocked = function() return false end end

-- Another of its dropdowns (made-up values), on the same page: (its rows when open).
function M.otherDD()
    local dd = CreateFrame("DropdownButton", nil, S().main, "WowStyle1DropdownTemplate")
    dd.options = { { value = "a", text = "Alpha" }, { value = "b", text = "Beta" } }
    dd:SetupMenu(function(_, root)
        for _, o in ipairs(dd.options) do root:CreateRadio(o.text, function(v) return v == "a" end, function() end, o.value) end
    end)
    dd:OpenMenu()
    local n = #M.rows
    dd:CloseMenu()
    return n
end

-- WoW Fitness with a Ukrainian of its own in its list (a later version): its list left as it is.
function M.ownUk() table.insert(WoWFitness.LANGUAGE_OPTIONS, { value = "ukUA", text = "Ukr" }) end
function M.bad() return #C.bad end

function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end

function M.uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
