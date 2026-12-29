-- What the real Scrap2 (read from the pinned copy at run time) asks of the game and the shared stubs lack: functions,
-- words, items, bags. Frames and their templates: ui.lua; menus: menu.lua. Run by scrap_client.py before the game starts.
-- Each global goes in only where the shared stubs have none. The items are made up; no text of Scrap2 is here.
local H = HARNESS
local W = H.Widget
local SC = { bags = {}, items = {}, money = 0, repair = 0, played = {} }
H.sc = SC

local function def(t, name, v) if rawget(t, name) == nil then rawset(t, name, v) end end
local function defs(t, vals) for k, v in pairs(vals) do def(t, k, v) end end
local function none() end
SC.def, SC.defs = def, defs

-- Poncho (a library of Scrap2's) copies the methods of a frame's kind from getmetatable(frame).__index, as the client has
-- it: a table. The shared stubs' is a function. A frame whose metatable is a library's class keeps its own.
-- Each kind has only its own methods (a Button no SetJustifyH, a Frame no SetText): Sushi's setters depend on that.
do
    local REGION = [[SetTexture GetTexture SetAtlas GetAtlas SetColorTexture SetTexCoord SetDesaturated SetDesaturation SetVertexColor
        SetBlendMode SetGradient AddMaskTexture RemoveMaskTexture SetDrawLayer GetDrawLayer SetRotation GetStringWidth GetStringHeight
        GetUnboundedStringWidth GetWrappedWidth IsTruncated GetNumLines SetMaxLines SetWordWrap SetNonSpaceWrap SetTextToFit
        SetTextureSliceMargins SetTextureSliceMode SetFlipBookColumns SetFlipBookRows SetFlipBookFrames SetFormattedText SetFontHeight]]
    local TEXT = [[SetJustifyH GetJustifyH SetJustifyV GetJustifyV SetFont GetFont SetFontObject GetFontObject SetTextColor
        GetTextColor SetShadowColor SetShadowOffset SetSpacing]]
    local LABEL = [[SetText GetText]]
    local BUTTON = [[GetFontString SetFontString SetNormalFontObject SetHighlightFontObject SetDisabledFontObject GetNormalFontObject
        GetHighlightFontObject GetDisabledFontObject GetTextWidth GetTextHeight Click RegisterForClicks SetNormalTexture GetNormalTexture
        SetPushedTexture GetPushedTexture SetHighlightTexture GetHighlightTexture SetDisabledTexture LockHighlight UnlockHighlight
        SetButtonState GetButtonState SetPushedTextOffset SetChecked GetChecked]]
    local OFF = { Button = REGION .. " " .. TEXT .. " SetChecked GetChecked", CheckButton = REGION .. " " .. TEXT, EditBox = REGION .. " " .. BUTTON }
    local ON = " Enable Disable IsEnabled SetEnabled"
    local prev, MT, shared = getmetatable, debug.getmetatable(UIParent), {}
    local function Shared(kind)
        if not shared[kind] then
            local t = {}
            for k, v in pairs(W) do t[k] = v end
            for k in (OFF[kind] or (REGION .. " " .. TEXT .. " " .. LABEL .. " " .. BUTTON .. ON)):gmatch("%S+") do t[k] = nil end
            shared[kind] = { __index = t }
        end
        return shared[kind]
    end
    getmetatable = function(x)
        if type(x) == "table" and debug.getmetatable(x) == MT then
            local info = debug.getinfo(2, "S")
            if info and info.source:find("AddOns/Scrap", 1, true) then return Shared(rawget(x, "__type")) end
            -- UADD's core gets the one table all widgets read here (wow_widgets2.lua looks one call too high from inside this).
            if info and info.source:find("AddOns/UADD/Widgets.lua", 1, true) then return { __index = W } end
        end
        return prev(x)
    end
end

-- ── Words of the game ───────────────────────────────────────────────────────────────────────────

defs(_G, {
    EDIT = "Edit", DELETE = "Delete", OPTIONS = "Options", COLOR = "Color", PREVIOUS = "Previous",
    KEY_BINDINGS = "Key Bindings", GUILDCONTROL_DEPOSIT_ITEMS = "Deposit Items", BAG_FILTER_EQUIPMENT = "Equipment",
    BAG_FILTER_CONSUMABLES = "Consumables", ITEM_SOULBOUND = "Soulbound", OTHER = "Other",
    ITEM_ACCOUNTBOUND = "Warbound", MOUNT_JOURNAL_FILTER_UNUSABLE = "Unusable",
    FOLLOWERLIST_LABEL_UNCOLLECTED = "Uncollected", MINIMAP_TRACKING_VENDOR_REAGENT = "Reagents",
    VIDEO_OPTIONS_ENABLED = "Enabled", RETRIEVING_ITEM_INFO = "Retrieving item information",
    MACRO_POPUP_CHOOSE_ICON = "Choose an Icon:", ICON_SELECTION_TITLE_CURRENT = "Current Icon",
    ITEM_QUALITY0_DESC = "Poor", ITEM_QUALITY1_DESC = "Common", ITEM_QUALITY2_DESC = "Uncommon",
    ITEM_QUALITY3_DESC = "Rare", ITEM_QUALITY4_DESC = "Epic", ITEM_QUALITY5_DESC = "Legendary",
    ITEM_QUALITY6_DESC = "Artifact", ITEM_QUALITY7_DESC = "Heirloom", ITEM_QUALITY8_DESC = "Token",
    MERCHANT = "Merchant", ROLL_DISENCHANT = "Disenchant", AUCTIONS = "Auctions", MAIL_LABEL = "Mail",
    BANK = "Bank", GUILD = "Guild", NONE = "None", DEFAULT = "Default", ACCOUNT_QUEST_LABEL = "Warband",
    QUEST_LOGIC_AND = "And", QUEST_LOGIC_OR = "Or", ITEM_CLASSES_ALLOWED = "Classes: %s", ITEM_STARTS_QUEST = "Begins a Quest",
    EQUIPMENT_SETS = "Sets: %s", BIND_TRADE_TIME_REMAINING = "Tradeable for %s",
    TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN = "Appearance unknown", INVTYPE_WEAPONOFFHAND = "Off Hand",
    EXPANSION_NAME0 = "Classic", BINDING_HEADER_OTHER = "Other", NOT_BOUND = "Not Bound", SELL_PRICE = "Sell Price", YES = "Yes", NO = "No",
})

-- ── Small functions of the client's Lua ─────────────────────────────────────────────────────────

defs(_G, {
    LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior" }, LOCALIZED_CLASS_NAMES_FEMALE = { WARRIOR = "Warrior" },
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4, NUM_BAG_SLOTS = 4, BACKPACK_CONTAINER = 0,
    Round = function(v) return math.floor(v + 0.5) end,
    MergeTable = function(t, more) for k, v in pairs(more) do t[k] = v end return t end,
    tAppendAll = function(t, more) for _, v in ipairs(more) do t[#t + 1] = v end return t end,
    tFilter = function(t, keep, list)
        local out = {}
        for k, v in pairs(t) do if keep(v) then if list then out[#out + 1] = v else out[k] = v end end end
        return out
    end,
    tCompare = function(a, b) for k, v in pairs(a) do if b[k] ~= v then return false end end return true end,
    GetKeysArray = function(t) local out = {} for k in pairs(t) do out[#out + 1] = k end return out end,
    GetRandomArrayEntry = function(t) return t[1] end,
    GetOrCreateTableEntry = function(t, k) t[k] = t[k] or {} return t[k] end,
    GenerateClosure = function(f, a) return function(...) return f(a, ...) end end,
    CreateAtlasMarkup = function(name) return "|A:" .. name .. ":0:0|a" end,
    GetMoneyString = function(v) return v .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end,
    GetRepairAllCost = function() return SC.repair, SC.repair > 0 end, GetGuildBankWithdrawMoney = function() return 0 end,
    RepairAllItems = none, CanMerchantRepair = function() return false end, MerchantFrame_UpdateRepairButtons = none,
    CanGuildBankRepair = function() return false end, GetGuildInfoText = function() return "" end,
    CursorHasItem = function() return SC.held ~= nil end, InCinematic = function() return false end,
    GetMaxLevelForLatestExpansion = function() return 60 end, GuildBankFrame_LoadUI = none,
    GetBindingFromClick = none, GetBindingText = function(k) return k or "" end,
    UpdateUIPanelPositions = none, RegisterUIPanel = function(f) SC.panel = f end,
    MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 },
    AddOnUtil = { LoadAddOn = function(name) return C_AddOns.LoadAddOn(name) end },
    EventUtil = { ContinueOnAddOnLoaded = function(name, f) SC.waits = { name, f } end },
    AssertIsTrue = none,
})
-- These the shared stubs may have as empty ones: the ones here answer.
GetCursorInfo = function() if SC.held then return "item", SC.held, (select(2, GetItemInfo(SC.held))) end end
ClearCursor = function() SC.held = nil end
PlaySound = function(id) SC.played[#SC.played + 1] = id or 0 end
GetMoney = function() return SC.money end

-- ── Colours ─────────────────────────────────────────────────────────────────────────────────────

local Color = rawget(_G, "ColorMixin") or {}
ColorMixin = Color
defs(Color, {
    GetRGB = function(c) return c.r, c.g, c.b end,
    GetRGBA = function(c) return c.r, c.g, c.b, c.a end,
    SetRGBA = function(c, r, g, b, a) c.r, c.g, c.b, c.a = r, g, b, a end,
    GenerateHexColor = function(c) return ("ff%02x%02x%02x"):format((c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255) end,
    WrapTextInColorCode = function(c, s) return "|c" .. Color.GenerateHexColor(c) .. s .. "|r" end,
})
CreateColor = function(r, g, b, a) return Mixin({ r = r, g = g, b = b, a = a }, Color) end
for name, c in pairs({ HIGHLIGHT_FONT_COLOR = { 1, 1, 1 }, NORMAL_FONT_COLOR = { 1, 0.82, 0 }, DISABLED_FONT_COLOR = { 0.5, 0.5, 0.5 } }) do
    _G[name] = CreateColor(c[1], c[2], c[3], 1)
end
for q = 0, 8 do
    ITEM_QUALITY_COLORS[q] = ITEM_QUALITY_COLORS[q] or {}
    local c = ITEM_QUALITY_COLORS[q]
    c.color = CreateColor(0.6, 0.6, 0.6, 1)
    c.r, c.g, c.b, c.hex = 0.6, 0.6, 0.6, "|cff9d9d9d"
end
for _, k in ipairs({ "LOOT", "MONEY", "SYSTEM" }) do ChatTypeInfo[k] = ChatTypeInfo[k] or { r = 1, g = 1, b = 1, id = 1 } end

-- ── Items and bags ──────────────────────────────────────────────────────────────────────────────

-- id -> { name, quality, class, price }: made-up names (the flow gives some of them Ukrainian by UADD's item route).
function SC.item(id, name, quality, class, price) SC.items[id] = { name, quality or 0, class or 15, price or 7 } end
local function Item_(x)
    local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
    return id and SC.items[id], id
end
local function Link(id, i) return "|cnIQ" .. i[2] .. ":|Hitem:" .. id .. "|h[" .. i[1] .. "]|h|r" end
function GetItemInfo(x)
    local i, id = Item_(x)
    if not i then return nil end
    return i[1], Link(id, i), i[2], 1, 1, "Miscellaneous", "Junk", 20, "", 134400 + id, i[4], i[3], 0, 0
end
function GetItemInfoInstant(x)
    local i, id = Item_(x)
    if not i then return nil end
    return id, "Miscellaneous", "Junk", "", 134400 + id, i[3], 0
end
local function At(loc) return loc and SC.bags[loc.bagID] and SC.bags[loc.bagID][loc.slotIndex] end
C_Item = rawget(_G, "C_Item") or {}
for k, f in pairs({
    GetItemInfo = GetItemInfo, GetItemInfoInstant = GetItemInfoInstant, RequestLoadItemDataByID = none,
    GetItemClassInfo = function(n) return "Class " .. n end, GetItemSubClassInfo = function(n, m) return "Kind " .. n .. m end,
    GetItemIconByID = function(id) return 134400 + id end, GetItemNameByID = function(id) return (GetItemInfo(id)) end,
    GetItemQualityByID = function(id) return (select(3, GetItemInfo(id))) end, GetItemFamily = function() return 0 end,
    DoesItemExist = function(loc) return At(loc) ~= nil end, GetItemID = function(loc) return At(loc) end,
    GetItemLink = function(loc) return At(loc) and select(2, GetItemInfo(At(loc))) end,
    GetCurrentItemLevel = function() return 1 end, IsBound = function() return false end,
    IsDressableItemByID = function() return false end, GetItemInventoryTypeByID = function() return 0 end,
    IsItemDataCachedByID = function(id) return SC.items[id] ~= nil end, GetDetailedItemLevelInfo = function() return 1 end,
}) do C_Item[k] = f end

C_Container = rawget(_G, "C_Container") or {}
for k, f in pairs({
    GetContainerNumSlots = function(bag) return SC.bags[bag] and #SC.bags[bag] or 0 end,
    GetContainerNumFreeSlots = function() return SC.free or 5, 0 end,
    GetContainerItemInfo = function(bag, slot)
        local id = SC.bags[bag] and SC.bags[bag][slot]
        if not id then return nil end
        local name, link, q, _, _, _, _, _, _, icon = GetItemInfo(id)
        return { itemID = id, itemName = name, hyperlink = link, quality = q, stackCount = 1, iconFileID = icon, hasNoValue = false }
    end,
    GetContainerItemID = function(bag, slot) return SC.bags[bag] and SC.bags[bag][slot] end,
    GetContainerItemLink = function(bag, slot) local id = SC.bags[bag] and SC.bags[bag][slot] return id and select(2, GetItemInfo(id)) end,
    PickupContainerItem = function(bag, slot) SC.held = SC.bags[bag] and SC.bags[bag][slot] end,
    UseContainerItem = function(bag, slot) if SC.bags[bag] then SC.gone = SC.bags[bag][slot] table.remove(SC.bags[bag], slot) end end,
}) do C_Container[k] = f end
DeleteCursorItem = function() SC.held = nil end

ItemLocation = {
    CreateFromBagAndSlot = function(_, bag, slot)
        return { bagID = bag, slotIndex = slot, GetBagAndSlot = function(s) return s.bagID, s.slotIndex end,
            IsValid = function(s) return At(s) ~= nil end, IsBagAndSlot = function() return true end,
            IsEquipmentSlot = function() return false end, HasAnyLocation = function() return true end }
    end,
}
Item = { CreateFromItemID = function(_, id)
    return { ContinueOnItemLoad = function(_, f) f() end, GetItemName = function() return (GetItemInfo(id)) end,
        GetItemID = function() return id end, IsItemEmpty = function() return false end }
end }

-- ── The namespaces Scrap2 looks into ────────────────────────────────────────────────────────────

local function space(name, fns) _G[name] = rawget(_G, name) or {} for k, f in pairs(fns) do _G[name][k] = f end end
space("C_Bank", { CanUseBank = function() return true end, IsItemAllowedInBankType = function() return true end,
    FetchNextPurchasableBankTabCost = none })
space("C_GuildInfo", { IsGuildOfficer = function() return true end })
space("C_XMLUtil", { GetTemplateInfo = function(name) return SC.templates and SC.templates[name] end })
space("C_Texture", {
    GetAtlasInfo = function(name) if type(name) == "string" and name:find("^[%w_%-]+$") and (name:find("[-_]") or name == "repair") then return { width = 20, height = 20 } end end,
    GetAtlasExists = function() return true end,
})
space("C_UIFileAsset", { IsKnownFile = function(p) return type(p) == "number" or type(p) == "string" and p:find("[/\\]") ~= nil end })
space("C_EquipmentSet", { GetEquipmentSetIDs = function() return {} end, GetItemIDs = function() return {} end })
space("C_ToyBox", { GetToyInfo = none })
space("C_TransmogCollection", { PlayerHasTransmog = function() return false end })
space("C_MountJournal", { GetMountFromItem = none })
space("C_PetJournal", { GetPetInfoByItemID = none })
space("C_TooltipInfo", { GetBagItem = none, GetItemByID = none, GetHyperlink = none })
Enum.ItemQuality = rawget(Enum, "ItemQuality") or { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 }

-- The game's key bindings: Scrap2's own rows come from its Bindings.xml (scrap_client.py reads their names and category).
SC.binds = {}
function SC.bind(name, category) SC.binds[#SC.binds + 1] = { name, category } end
GetNumBindings = function() return #SC.binds end
GetBinding = function(i) local b = SC.binds[i] if b then return b[1], b[2] end end
def(_G, "GetBindingName", function(action) return rawget(_G, "BINDING_NAME_" .. tostring(action)) or action end)
GetBindingKey = function() return nil end
C_KeyBindings = rawget(_G, "C_KeyBindings") or {}
C_KeyBindings.GetBindingIndex = function(action)
    for i, b in ipairs(SC.binds) do if b[1] == action then return i end end
end

-- The game's words must not be autostubs in the pins' files: a missing global reads nil here, as in the client.
return SC
