-- UADD - Mastercraft: an item's name Mastercraft puts on its own tooltip as a line of its own, in its gold
-- (1, 0.82, 0.25): the title of a material's source tooltip (the magnifier on a recipe's reagent
-- row), of a fish's spot tooltip, and the next material under its goals' search button. Owner's shot,
-- 2026-12-16: the reagent row read Ukrainian (the game's names), its tooltip's title English, the lines under
-- it ours. The name goes through the Item route (lesson 20: ClassicUA first, then UALL Forever, lesson 25); a
-- name no source has, or one asked "not now", stays English (lesson 9). The line is kept like any line of
-- ours (Tooltip.lua Put): its English back on the hold key, at off, and when the tooltip is cleared.
-- Every line of the game's tooltip passes the hook: the colour test (three numbers) comes first, then the name
-- (kept below), then the stack (lesson 12). Installed only by T.Install, which runs only while on (lesson 37).

local _, ns = ...
local U = UADD
local T = ns.Tooltip
local W = ns.Words

local ITEM = { "Item" }
local hooked = {}

-- The tooltip is filled again while hovered (lesson 53): a name's Ukrainian kept by its text (U.TextMemo, bounded;
-- W.Forget empties it). Only an answer of ours is kept: W.Name's "no" may be a source's "not now" (lesson 22).
local memo = U.TextMemo()
T.TitleMemo = memo                                      -- for the checks
do
    local forget = W.Forget
    W.Forget = function(...) memo.Wipe() return forget(...) end
end

local function Gold(r, g, b)
    return type(r) == "number" and type(g) == "number" and type(b) == "number"
        and math.abs(r - 1) < 0.005 and math.abs(g - 0.82) < 0.005 and math.abs(b - 0.25) < 0.005
end

local function Title(tip, text, r, g, b)
    if not Gold(r, g, b) or not ns.On() then return end
    text = U.Plain(text)
    -- a name alone: no link, bracket, line break or edge spaces asked (lesson 25)
    if type(text) ~= "string" or text == "" or #text > 80 or text:find("[|%[%(\n]") or text:find("^%s")
        or text:find("%s$") then return end
    local ua = memo.Get(text)
    if not ua then
        ua = W.Name(text, ITEM, true)
        if type(ua) ~= "string" or ua == text or not ua:find(T.inner.CYR) then return end
        memo.Put(text, ua)
    end
    if not T.inner.From() then return end
    local name = tip.GetName and tip:GetName()
    local fs = name and _G[name .. "TextLeft" .. tip:NumLines()]
    if not fs then return end
    local now = fs:GetText()
    if now and now ~= "" and now ~= text then return end   -- a line someone changed already: left as it is
    T.inner.Put(tip, fs, ua, text)
end

local install = T.Install
function T.Install(...)
    install(...)
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or hooked[tip] or not tip.AddLine then return end
    hooked[tip] = true
    hooksecurefunc(tip, "AddLine", function(self, text, r, g, b) U.SafeCall(Title, self, text, r, g, b) end)
end
