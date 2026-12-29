-- The game as PriceHead needs it, for flow_ph.py: the real pinned PriceHead (MIT) runs on it. Run before the game
-- starts. Every item, price and recipe here is made up. No module code here.
--   HARNESS.phg: item(id|link [, count]) hovers an item (returns the tooltip's left and right texts), tip() reads it,
--   recipe(id) hovers a recipe, form(id) opens the profession window on a recipe (again: the addon updates it),
--   data(kind) swaps PriceHeadAppData ("main", "last"), now() the server time.
local H = HARNESS
local G = {}
H.phg = G

-- id -> name, quality, what a vendor pays for one, item class
local ITEMS = {
    [1001] = { "Plonk Ore", 1, 0, 7 }, [1002] = { "Plonk Cloth", 1, 0, 7 }, [1003] = { "Plonk Junk", 1, 500, 15 },
    [2001] = { "Plonk Whistle", 1, 0, 15 },
    [3001] = { "Plonk Widget", 2, 0, 4 }, [3002] = { "Plonk Helm", 2, 0, 4 }, [3003] = { "Plonk Ring", 2, 5000, 4 },
    [3009] = { "Plonk Hat", 2, 0, 4 },
    [4001] = { "Plonk Dust", 1, 0, 7 }, [4002] = { "Plonk Shard", 3, 0, 7 }, [4003] = { "Plonk Thread", 1, 0, 7 },
    [4004] = { "Plonk Dye", 1, 0, 7 }, [4005] = { "Zorp Gizmo", 1, 0, 7 },
    [5001] = { "Plonk Band", 2, 0, 4 }, [5002] = { "Plonk Cape", 2, 0, 4 },
}
G.ITEMS = ITEMS
ITEM_SOULBOUND = "Soulbound"

local function IdOf(x)
    if type(x) == "number" then return x end
    return type(x) == "string" and tonumber(x:match("item:(%d+)")) or nil
end
function G.link(id, name, extra)
    return ("|cffffffff|Hitem:%d%s|h[%s]|h|r"):format(id, extra or ":0:0:0:0:0:0:0:60", name or ITEMS[id][1])
end
local function Info(x)
    local id = IdOf(x)
    local i = id and ITEMS[id]
    if not i then return nil end
    local name = type(x) == "string" and x:match("|h%[(.-)%]|h") or i[1]
    return name, G.link(id, name), i[2], 30, 1, "Kind", "Sub", 20, "", 134400, i[3], i[4], 0, 0
end
local function Instant(x)
    local id = IdOf(x)
    local i = id and ITEMS[id]
    if not i then return nil end
    return id, "Kind", "Sub", "", 134400, i[4], 0
end
GetItemInfo, GetItemInfoInstant = Info, Instant
C_Item.GetItemInfo, C_Item.GetItemInfoInstant = Info, Instant
C_Item.GetItemNameByID = function(id) return ITEMS[IdOf(id) or 0] and ITEMS[IdOf(id)][1] or nil end
C_Item.GetItemIconByID = function(id) return ITEMS[id] and 134400 or nil end
C_Item.GetItemQualityByID = function(id) return ITEMS[id] and ITEMS[id][2] or nil end

-- ── the app's data ──────────────────────────────────────────────────────────────────────────

local function now() return GetServerTime() end
G.now = now
function G.data(kind)
    local t = now()
    local base = { at = t - 600, written = t - 600, house = "Alliance #110", region = "eu", items = {}, vn = {} }
    if kind == "last" then
        base.suffixes, base.gone, base.bonus = "\n", "\n5002,17:2500:360\n", { [700] = 17 }
    else
        base.items = {
            [1001] = { 12345, 11000, 214, 1, nil, 10, 42 }, [1002] = { 200, 180, 8, 1, nil, 0, 0.5 },
            [1003] = { 100, 90, 5, 1, nil, 0, 0 }, [3001] = { 9000, 8000, 3, 1, nil, 0, 0 },
            [3002] = { 4000, 3900, 2, 1, nil, 0, 0 }, [3003] = { 1000, 900, 2, 1, nil, 0, 0 },
            [4001] = { 100, 90, 50, 1, nil, 0, 0 }, [4002] = { 300, 250, 9, 1, nil, 0, 0 },
        }
        base.vn = { ["Plonk Band of Zap"] = { 700, 650, 3 }, ["Plonk Band of Zot"] = { 900, 800, 1 },
            ["Plonk Band of Zing"] = { 1200, 1100, 2 } }
        base.sold = { [1001] = { 500, t - 3700 } }
        base.bought = { [1002] = { 150, t - 3 * 86400 - 60 } }
        base.crafts = { [3001] = { { 1, 1001, 2, 1002, 1 } } }
        base.de = { [3002] = { 5000, 1, 1 }, [3003] = { 300, 0 } }
        base.deo = { [1] = { 4001, 0.75, 1, 2, 4002, 0.25, 2, 2 } }
    end
    PriceHeadAppData = base
end
G.data("main")

-- ── the game's tooltip ──────────────────────────────────────────────────────────────────────

Enum.TooltipDataType = Enum.TooltipDataType or {}
Enum.TooltipDataType.Item = Enum.TooltipDataType.Item or 0
local posts = {}
TooltipDataProcessor = {
    AddTooltipPostCall = function(kind, fn) posts[#posts + 1] = { kind, fn } end,
    AddTooltipPreCall = function() end, AddLinePostCall = function() end, AddLinePreCall = function() end,
}

local LINES = 30
local tip, name, n = GameTooltip, "GameTooltip", 0
for i = 1, LINES do
    for _, side in ipairs({ "Left", "Right" }) do
        _G[name .. "Text" .. side .. i] = tip:CreateFontString(name .. "Text" .. side .. i, nil, "GameTooltipText")
    end
end
local function Clear(self)
    for i = 1, LINES do
        _G[name .. "TextLeft" .. i]:SetText(nil)
        _G[name .. "TextRight" .. i]:SetText(nil)
    end
    n = 0
    self.__item = nil
    local f = self:GetScript("OnTooltipCleared")
    if f then f(self) end
end
tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
tip.GetOwner = function(self) return self.__owner end
tip.ClearLines = Clear
tip.NumLines = function() return n end
tip.AddLine = function(_, t)
    if n < LINES then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end
end
tip.AddDoubleLine = function(_, a, b)
    if n < LINES then
        n = n + 1
        _G[name .. "TextLeft" .. n]:SetText(a)
        _G[name .. "TextRight" .. n]:SetText(b)
    end
end
tip.GetItem = function(self)
    local l = self.__item
    if l then return l:match("|h%[(.-)%]|h"), l end
end
tip.SetHyperlink = function(self, link)
    Clear(self)
    local id = IdOf(link)
    if not id then return end
    local title = link:match("|h%[(.-)%]|h") or (ITEMS[id] and ITEMS[id][1]) or "?"
    self.__item = link:find("|H", 1, true) and link or G.link(id)
    self:AddLine(title)
    local lines = { { leftText = title } }
    if G.bound then self:AddLine(ITEM_SOULBOUND) lines[2] = { leftText = ITEM_SOULBOUND } end
    for _, p in ipairs(posts) do
        if p[1] == Enum.TooltipDataType.Item then p[2](self, { type = p[1], id = id, lines = lines }) end
    end
    self:Show()
end
tip.SetRecipeResultItem = function(self, recipeId)
    Clear(self)
    self:AddLine("Plonk recipe " .. tostring(recipeId))
    self:Show()
end

function G.tip()
    local out = {}
    for i = 1, n do
        out[i] = { _G[name .. "TextLeft" .. i]:GetText(), _G[name .. "TextRight" .. i]:GetText() }
    end
    return out
end

-- The button an item is hovered on: its count is the stack, and Shift builds its tooltip again.
local button = CreateFrame("Button", "PlonkItemButton", UIParent)
rawset(button, "IsMouseOver", function() return true end)
button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(self.link)
end)
function G.item(x, count, bound)
    button.link = type(x) == "number" and G.link(x) or x
    button.count, G.bound = count, bound
    button:GetScript("OnEnter")(button)
    return G.tip()
end
function G.hide() GameTooltip:Hide() Clear(GameTooltip) G.bound = nil end

-- ── recipes and the profession window ───────────────────────────────────────────────────────

local RECIPES = {                                   -- id -> { result, { reagent, count }, ... }
    [8001] = { 3009, { 1001, 2 }, { 4003, 1 }, { 4004, 1 } },     -- two reagents without a price, both names known
    [8002] = { 3009, { 4003, 1 }, { 4005, 1 } },                  -- one of them with no Ukrainian
    [8003] = { 3001, { 1001, 1 }, { 1002, 2 } },                  -- all priced
}
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.GetRecipeSchematic = function(id)
    local r = RECIPES[id]
    if not r then return nil end
    local slots = {}
    for i = 2, #r do
        slots[#slots + 1] = { reagents = { { itemID = r[i][1] } }, reagentType = 1, quantityRequired = r[i][2] }
    end
    return { outputItemID = r[1], quantityMin = 1, reagentSlotSchematics = slots }
end

function G.recipe(id)
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:SetRecipeResultItem(id)
    return G.tip()
end

-- ProfessionsFrame as far as the addon's window line reads it. Made at the first call (the game loads it late).
local form, current
local function Form()
    if form then return form end
    local window = CreateFrame("Frame", "ProfessionsFrame", UIParent)
    window.CraftingPage = CreateFrame("Frame", nil, window)
    form = CreateFrame("Frame", nil, window.CraftingPage)
    window.CraftingPage.SchematicForm = form
    form.Reagents = CreateFrame("Frame", nil, form)
    rawset(form.Reagents, "GetBottom", function() return 100 end)
    rawset(form.Reagents, "GetLeft", function() return 10 end)
    local row = form:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    local slot = { Name = row }
    form.reagentSlotPool = { EnumerateActive = function()
        local done
        return function() if not done then done = true return slot end end
    end }
    form.Init = function() end
    form.GetRecipeInfo = function() return current and { recipeID = current } or nil end
    return form
end
function G.form(id)
    local fresh = not form
    current = id
    local f = Form()
    if fresh then H.fire("TRADE_SKILL_SHOW") end
    f:Init()
    return f
end

function G.mail()
    MailFrame = MailFrame or CreateFrame("Frame", "MailFrame", UIParent)
    MailFrame:Show()
    return MailFrame
end

-- ── the auction house ───────────────────────────────────────────────────────────────────────

local lots = 0
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.ReplicateItems = function() end
C_AuctionHouse.PostCommodity, C_AuctionHouse.PostItem = C_AuctionHouse.ReplicateItems, C_AuctionHouse.ReplicateItems
C_Trainer = C_Trainer or {}
C_Trainer.BuyProvidedService = C_Trainer.BuyProvidedService or C_AuctionHouse.ReplicateItems
C_AuctionHouse.GetNumReplicateItems = function() return lots end
C_AuctionHouse.GetReplicateItemInfo = function()
    return "Plonk Ore", 0, 1, 1, true, 1, "", 100, 0, 12000, 0, nil, nil, nil, nil, 0, 1001
end
function G.lots(k) lots = k end

-- the bags, for the audit recipe (UADD_PriceHead/SelfTest.lua)
local BAG = { 1001, 1002, 2001, 3001, 3009 }
C_Container = C_Container or {}
C_Container.UseContainerItem = C_Container.UseContainerItem or function() end
C_Container.PickupContainerItem = C_Container.PickupContainerItem or function() end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and #BAG or 0 end
C_Container.GetContainerItemLink = function(bag, slot) return bag == 0 and BAG[slot] and G.link(BAG[slot]) or nil end
