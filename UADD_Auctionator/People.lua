-- People's names in Auctionator's frames (docs/LESSONS9.md, "Lesson 13 again": the missed list). Their English is
-- never ours, so it is never noted as missed: Screen.lua and Rows.lua hook their FontStrings quiet (Texts.Hook),
-- and Tooltip.lua notes no line of a tooltip over them (the sellers' whole list, when it does not fit its cell).
-- Known by the frame, never by the words (lesson 13):
--   * a results cell of a seller or bidder column (its StringCell Init keeps the column in `columnName`);
--   * a translators line of the info tab (AuctionatorTranslatorTemplate: its `translators` field);
--   * its author lines (the sub-headings at parentKey Author and PastAuthor).
local _, ns = ...

local PEOPLE = { otherSellers = true, bidder = true }

-- Does f show people's names? parent: f's parent when the caller has it (Screen.lua's walk).
function ns.People(f, parent)
    if type(f) ~= "table" then return false end
    local col = rawget(f, "columnName")
    if col ~= nil then return PEOPLE[col] == true end
    if rawget(f, "translators") ~= nil then return true end
    if parent == nil and f.GetParent then parent = f:GetParent() end
    return type(parent) == "table" and (rawget(parent, "Author") == f or rawget(parent, "PastAuthor") == f)
end
