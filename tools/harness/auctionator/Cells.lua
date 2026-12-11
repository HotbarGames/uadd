-- Not Auctionator: the stand-in's results list cells (part two of the stand-in, after Auctionator.lua), built
-- the way Components/ResultsListing/Mixins builds them. S.cells makes one cell of a column for a new row
-- (Auctionator.lua's Row): the item column, the price column, else a string cell.
local S = AuctionatorStandIn
local Text = S.Text

AuctionatorCellMixin = {}
function AuctionatorCellMixin:Populate(rowData, index)
    self.rowData = rowData
    self.index = index
end
S.origPopulate = AuctionatorCellMixin.Populate

AuctionatorStringCellTemplateMixin = CreateFromMixins(AuctionatorCellMixin)
function AuctionatorStringCellTemplateMixin:Init(columnName)
    self.columnName = columnName
    self.text:SetJustifyH("LEFT")
end
function AuctionatorStringCellTemplateMixin:Populate(rowData, index)
    AuctionatorCellMixin.Populate(self, rowData, index)
    self.text:SetText(rowData[self.columnName])
end

-- The item column (ItemKeyCell.lua): the item's name in its colour, next to its icon.
AuctionatorItemKeyCellTemplateMixin = CreateFromMixins(AuctionatorCellMixin)
function AuctionatorItemKeyCellTemplateMixin:Init() self.Text:SetJustifyH("LEFT") end
function AuctionatorItemKeyCellTemplateMixin:Populate(rowData, index)
    AuctionatorCellMixin.Populate(self, rowData, index)
    self.Text:SetText(rowData.itemName or "")
end

-- The price column (PriceCell.lua, Legacy AH): a MoneyDisplay frame whose gold, silver and copper child frames each
-- show a number in their own Text (Imports_LegacyAH/MoneyFrame.xml); nothing at all for no price. Its value is a
-- number of copper, so only the shopping list's `minPrice` column gets it: the history lists' `price` columns
-- hold a money string the flows read back from a string cell.
AuctionatorPriceCellTemplateMixin = CreateFromMixins(AuctionatorCellMixin)
function AuctionatorPriceCellTemplateMixin:Init(columnName) self.columnName = columnName end
function AuctionatorPriceCellTemplateMixin:Populate(rowData, index)
    AuctionatorCellMixin.Populate(self, rowData, index)
    local c = rowData[self.columnName]
    if c == nil then return self.MoneyDisplay:Hide() end
    local d = self.MoneyDisplay
    d.GoldDisplay.Text:SetText(tostring(math.floor(c / 10000)))
    d.SilverDisplay.Text:SetText(tostring(math.floor(c / 100) % 100))
    d.CopperDisplay.Text:SetText(tostring(c % 100))
    d:Show()
end

S.cells = {}
function S.cells.item(r)                                     -- AuctionatorItemKeyCellTemplate
    local cell = Mixin(CreateFrame("Frame", nil, r), AuctionatorItemKeyCellTemplateMixin)
    cell.Icon = cell:CreateTexture()
    cell.Text = Text(cell)
    cell:Init()
    return cell
end
function S.cells.minPrice(r, column)                         -- AuctionatorPriceCellTemplate
    local cell = Mixin(CreateFrame("Frame", nil, r), AuctionatorPriceCellTemplateMixin)
    cell.MoneyDisplay = CreateFrame("Frame", nil, cell)
    for _, k in ipairs({ "GoldDisplay", "SilverDisplay", "CopperDisplay" }) do
        cell.MoneyDisplay[k] = CreateFrame("Frame", nil, cell.MoneyDisplay)
        cell.MoneyDisplay[k].Text = Text(cell.MoneyDisplay[k])
    end
    cell:Init(column)
    return cell
end
function S.cells.string(r, column)                           -- AuctionatorStringCellTemplate
    local cell = Mixin(CreateFrame("Frame", nil, r), AuctionatorStringCellTemplateMixin)
    cell.text = Text(cell)
    cell:Init(column)
    return cell
end
