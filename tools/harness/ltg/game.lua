-- The game as Last Target needs it, for flow_ltg.py: the real pinned Last Target runs on it. Run before the game starts.
-- Every name here is made up. No module code.
--   HARNESS.ltw: target(kind, name, id), secret(), none() change the target and tell the addons; fight(on);
--   macros, bar: the macros and the action bar; tip() reads GameTooltip; page: its options page: open(), close(), box(),
--   menu() opens the language list, drop: its button.
local H = HARNESS
local W = H.Widget
local G = { macros = {}, bar = {}, page = {} }
H.ltw = G

-- Who hooks a text: hooked[fs] = the method a hook of the module's own call went on; guarded[fs]: the core's guard of
-- the game's shared tooltip (UADD/Guard.lua) hooked it, as it does for every module.
G.hooked, G.guarded = {}, {}
local hook = hooksecurefunc
function hooksecurefunc(a, b, f)
    if type(a) ~= "table" then return hook(a, b, f) end
    local by = debug.traceback()
    if by:find("UADD_LastTarget", 1, true) then G.hooked[a] = b elseif by:find("UADD/Guard.lua", 1, true) then G.guarded[a] = true end
    return hook(a, b, f)
end
-- A font of the game's that Last Target uses and the harness has not.
if not rawget(_G, "GameFontNormalLarge") then CreateFont("GameFontNormalLarge"):SetFont("Fonts\\FRIZQT__.TTF", 16, "") end

-- ── Widgets ─────────────────────────────────────────────────────────────────────────────────

for _, m in ipairs({ "ClearModel", "SetPortraitZoom", "SetPosition", "SetPanExtent", "SetPropagateMouseMotion",
    "SetPassThroughButtons", "SetHideIfUnscrollable", "Update", "StartMoving", "StopMovingOrSizing", "EnableMouseWheel",
    "SetBackdropColor", "SetBackdropBorderColor", "SetUserPlaced" }) do
    if W[m] == nil then W[m] = function() end end
end
local function Load(self) local f = self:GetScript("OnModelLoaded") if f then f(self) end end
W.SetUnit, W.SetCreature = Load, Load
function W:SetVerticalScroll(v)
    rawset(self, "__scroll", v)
    local f = self:GetScript("OnVerticalScroll")
    if f then f(self, v) end
end
function W:GetVerticalScroll() return rawget(self, "__scroll") or 0 end
local point = W.GetPoint
function W:GetPoint(i)                                   -- all five values, as in the client, for a short SetPoint too
    local a, b, c, d, e = point(self, i)
    if type(b) == "number" then return a, self:GetParent(), a, b, c end
    return a, b, c, d, e
end
function W:Click(button)
    if rawget(self, "__disabled") then return end
    local f = self:GetScript("OnClick")
    if f then H.call("OnClick (click)", f, self, button or "LeftButton") end
end
local make = CreateFrame
CreateFrame = function(kind, name, parent, template)
    local f = make(kind, name, parent, template)
    if template == "ScrollFrameTemplate" and rawget(f, "ScrollBar") == nil then f.ScrollBar = make("EventFrame", nil, f) end
    return f
end

-- ── Units, macros, the bar ──────────────────────────────────────────────────────────────────

UNKNOWNOBJECT = "Unknown"
H.cvars.enablePings = "1"
math.atan2 = math.atan2 or math.atan
local unit
local name, guid, exists, isPlayer = UnitName, UnitGUID, UnitExists, UnitIsPlayer
function UnitName(u) if u == "target" then return unit and unit.name, nil end return name(u) end
function UnitGUID(u) if u == "target" then return unit and unit.guid end return guid(u) end
function UnitExists(u) if u == "target" then return unit ~= nil end return exists and exists(u) or u == "player" end
function UnitIsPlayer(u) if u == "target" then return unit and unit.isPlayer or false end return not isPlayer or isPlayer(u) end
local function Told() H.fire("PLAYER_TARGET_CHANGED") end
function G.target(kind, n, id)
    local isP = kind == "player"
    unit = { name = n, isPlayer = isP, guid = isP and "Player-1-0000000A"
        or ("%s-0-1-1-1-%d-0000000A"):format(kind == "pet" and "Pet" or "Creature", id) }
    Told()
end
function G.secret()
    local s = H.SecretValue()
    unit = { name = s, isPlayer = s, guid = s }
    Told()
end
function G.none() unit = nil Told() end
function G.fight(on)
    if on then H.combat = true H.fire("PLAYER_REGEN_DISABLED") else H.combat = false H.fire("PLAYER_REGEN_ENABLED") end
end

local function Free(what) if InCombatLockdown() then error("ADDON_ACTION_BLOCKED: " .. what, 3) end end
function GetMacroIndexByName(n)
    for i, m in ipairs(G.macros) do if m.name == n then return i end end
    return 0
end
function GetMacroInfo(i) local m = G.macros[i] if m then return m.name, m.icon, m.body end end
function CreateMacro(n, icon, body)
    Free("CreateMacro")
    G.macros[#G.macros + 1] = { name = n, icon = icon, body = body }
    return #G.macros
end
function EditMacro(i, n, icon, body)
    Free("EditMacro")
    local m = G.macros[i]
    m.name, m.icon, m.body = n or m.name, icon or m.icon, body or m.body
    return i
end
local cursor
function PickupMacro(n) Free("PickupMacro") cursor = n end
function ClearCursor() cursor = nil end
function HasAction(slot) return G.bar[slot] ~= nil end
function PlaceAction(slot) Free("PlaceAction") G.bar[slot], cursor = cursor, nil end
C_ActionBar = C_ActionBar or {}
C_ActionBar.GetActionText = function(slot) return G.bar[slot] end

-- ── The game's tooltip: its own lines, by name, on the game's font families (wow_fontfam.lua) ────

local tip, n = GameTooltip, 0
local function Line(i) return _G["GameTooltipTextLeft" .. i] end
local function Clear(self)
    for i = 1, 8 do Line(i):SetText(nil) end
    n = 0
    local f = self:GetScript("OnTooltipCleared")
    if f then f(self) end
end
tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
tip.GetOwner = function(self) return self.__owner end
tip.ClearLines = Clear
tip.NumLines = function() return n end
tip.AddLine = function(_, t) assert(n < 8, "a tooltip of over 8 lines") n = n + 1 Line(n):SetText(t) end
tip.SetAction = function(self, slot) Clear(self) self:AddLine(G.bar[slot] or "?") self:Show() end
function G.tip()
    local out = {}
    for i = 1, n do out[i] = Line(i):GetText() or "" end
    return out
end
G.line = Line

-- ── The options page: one plain frame of Last Target's own, which the game only shows ───────────

local page = G.page
local onCanvas = Settings.RegisterCanvasLayoutCategory
Settings.RegisterCanvasLayoutCategory = function(frame, name, ...)
    if name == "Last Target" then page.frame = frame end
    return onCanvas(frame, name, ...)
end

-- The game's dropdown (WowStyle1DropdownTemplate): its text is the chosen radio's, on a font family of the game; built
-- again while the list is open, the list is drawn again too (menu_compositor.lua lends its rows out).
local family = CreateFont("HarnessLtgDropdownFont")
family:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
rawset(family, "__cyrMember", true)                  -- a font family of the game, as in the client
local function Dropdown(d)
    d.Text = d:CreateFontString(nil, "ARTWORK", "HarnessLtgDropdownFont")
    d.Text:SetPoint("LEFT")
    function d:SetupMenu(generator) self.generator = generator self:GenerateMenu() end
    function d:GenerateMenu()
        local text, root = "", {}
        function root:CreateRadio(name, isChosen, _, data)
            if isChosen(data) then text = name end
            return { AddInitializer = function() end }
        end
        self.generator(self, root)
        self.Text:SetText(text)
        if H.compositor.openMenu then page.menu() end
    end
    page.drop = d
end
local plain = CreateFrame
CreateFrame = function(kind, name, parent, template)
    local f = plain(kind, name, parent, template)
    if template == "WowStyle1DropdownTemplate" then Dropdown(f) end
    return f
end

function page.open()
    page.frame:SetParent(UIParent)
    page.frame:SetPoint("CENTER")
    page.frame:Show()
    page.frame.OnRefresh()
end
function page.close() page.frame:Hide() end
-- The box whose tooltip the page has (the skull's).
function page.box()
    for _, c in ipairs({ page.frame:GetChildren() }) do if c:GetScript("OnEnter") then return c end end
end
function page.menu() MenuUtil.CreateContextMenu(page.drop, page.drop.generator) return H.compositor.rows() end
