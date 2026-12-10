-- Lua side of tools/harness/load_bench.py's "auction" scenario (run after load_bench.lua): one busy second of
-- Auctionator as the owner plays it, 60 frames:
--   * a bag item's tooltip refilled 5 times (every 12th frame) with Auctionator's price lines, built the way its
--     Tooltips/Main.lua builds them (its label and count, a white padded money string, the age in days), between
--     the item's own lines and other addons' lines, then Show (as Auctionator calls it on Classic);
--   * the auction house open: its shopping list scrolled 10 times (every 6th frame), each step refilling 20 shown
--     rows (pooled cells: Populate, then SetText);
--   * the Selling tab's item: its total and deposit price set again on every frame (SaleItem:OnUpdate).
-- The words come from the stand-in's AUCTIONATOR_L_* globals (tools/harness/auctionator/); the names are made up.
-- The client's dear C work in that second is counted too (VM steps do not see it): the tooltip laid out (Show) and
-- a font put on a text (SetFont, SetFontObject: the string is measured and drawn again).
local H = HARNESS
local LB = H.loadbench
local W = H.Widget
local loadchunk = loadstring or load

LB.calls = { show = 0, font = 0 }
local counting = false
local show = GameTooltip.Show
GameTooltip.Show = function(self, ...) if counting then LB.calls.show = LB.calls.show + 1 end return show(self, ...) end
for _, m in ipairs({ "SetFont", "SetFontObject" }) do
    local fn = W[m]
    W[m] = function(self, ...)
        if counting and rawget(self, "__type") == "FontString" then LB.calls.font = LB.calls.font + 1 end
        return fn(self, ...)
    end
end

-- Tooltips/Main.lua: its price lines under the item (AddVendorTip, AddAuctionTip, AddAuctionAgeTip,
-- AddDisenchantTip), then Show; the money as CreatePaddedMoneyString, in white.
local PRICES = loadchunk([[
local tip, k = ...
local S, L = AuctionatorStandIn, Auctionator.Locales.Apply
local function White(t) return "|cffffffff" .. t .. "|r" end
local count = Auctionator.Utilities.CreateCountString(5)
tip:AddDoubleLine(L("VENDOR") .. count, White(S.Money(500 + k)))
tip:AddDoubleLine(L("AUCTION") .. count, White(S.Money(12345 + k)))
tip:AddDoubleLine(AUCTIONATOR_L_AUCTION_AGE, White(AUCTIONATOR_L_X_DAYS:format(tostring(3))))
tip:AddDoubleLine(L("DISENCHANT"), White(S.Money(2500)))
tip:Show()]], "@AddOns/Auctionator/BenchPrices.lua")

local FILL = loadchunk([[
local tip, B, k, prices = ...
tip:SetOwner(UIParent, "ANCHOR_NONE")
tip:SetBagItem(0, k)
for _, a in ipairs(B.adders) do a[1](tip, a.lines) end
prices(tip, k)]], "@Interface/FrameXML/BenchAucBag.lua")

-- Its results list scrolled: the shown rows refilled from a new offset (ScrollBox: pooled rows, Populate).
local SCROLL = loadchunk([[
local data, at, n = ...
local view = {}
for i = 1, n do view[i] = data[(at + i - 2) % #data + 1] end
AuctionatorStandIn.ShowResults("shop", view)]], "@AddOns/Auctionator/BenchScroll.lua")

-- SaleItem:OnUpdate: the total and the deposit set on every frame, the same money most of the time.
local SALE = loadchunk([[
local sale = ...
sale.TotalPrice:SetText(AuctionatorStandIn.Money(sale.total))
sale.DepositPrice:SetText(AuctionatorStandIn.Money(sale.deposit))]], "@AddOns/Auctionator/BenchSale.lua")

local data, sale = {}, nil
-- The auction house opens with the Selling tab's item and a shopping list of 200 results; the tooltip's other
-- addons' lines as in the tooltip scenario. Returns false when the stand-in is not loaded.
function LB.aucSetup()
    local S = rawget(_G, "AuctionatorStandIn")
    if type(S) ~= "table" or not rawget(_G, "AuctionatorSellingFrame") then return false end
    sale = CreateFrame("Frame", nil, AuctionatorSellingFrame)
    sale.TotalPrice = sale:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    sale.DepositPrice = sale:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    sale.total, sale.deposit = 123456, 2345
    SALE(sale)
    for i = 1, 200 do
        data[i] = { name = "Quixly Band " .. i, isOwned = (i % 4 == 0) and AUCTIONATOR_L_UNDERCUT_YES or "" }
    end
    H.fire("AUCTION_HOUSE_SHOW")
    H.pump(60, function() return false end, 1 / 60)      -- its looks at 0 and 0.5 s
    SCROLL(data, 1, 20)
    LB.tooltip(0)                                          -- the other addons' tooltip lines (LB.adders)
    GameTooltip:Hide()
    H.pump(2, function() return false end, 1 / 60)
    return true
end

-- One second: 60 frames; the tooltip refilled on every 12th, the list scrolled on every 6th, the sale every frame.
-- LB.calls: the tooltip's Show calls (Auctionator's own: 5) and the fonts put on texts in that second.
function LB.auction()
    local tip = GameTooltip
    tip:Hide()
    LB.calls.show, LB.calls.font, counting = 0, 0, true
    for f = 1, 60 do
        if f % 12 == 1 then FILL(tip, LB, 7, PRICES) end
        if f % 6 == 1 then SCROLL(data, 1 + f * 3, 20) end
        SALE(sale)
        H.step(1 / 60)
    end
    counting = false
end

-- The sale's part alone (its 120 texts in a second), counted on its own: a dearer same-text path shows there.
function LB.aucSale()
    for _ = 1, 60 do SALE(sale) end
end
