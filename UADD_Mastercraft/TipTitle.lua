-- UADD - Mastercraft: an item's name Mastercraft puts on its own tooltip as a line of its own, in its gold
-- (1, 0.82, 0.25): the title of a material's source tooltip (the magnifier on a recipe's reagent
-- row), of a fish's spot tooltip, and the next material under its goals' search button. Owner's shot,
-- 2026-12-16: the reagent row read Ukrainian (the game's names), its tooltip's title English, the lines under
-- it ours. The name goes through the Item route (lesson 20: ClassicUA first, then UALL Forever, lesson 25); a
-- name no source has, or one asked "not now", stays English (lesson 9). The line is kept like any line of
-- ours (Tooltip.lua Put): its English back on the hold key, at off, and when the tooltip is cleared.
-- Every line of the game's tooltip passes the hook: on, then the colour test (three numbers) come first, then the name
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

-- The colour the client hands the hook may be a secret number (UADD 1.6.2, 2026-12-20: "attempt to perform
-- arithmetic on local 'r' (a secret number value"; 31 errors, the module off). type() still says "number", and any
-- sum or compare on it throws: each number is asked U.Secret before its sum (lesson 98 again); a secret one is no
-- gold, so the line stays as it is. Red first: most lines are not gold there, so one question for most of them.
local function Gold(r, g, b)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return false end
    if U.Secret(r) or math.abs(r - 1) >= 0.005 then return false end
    if U.Secret(g) or U.Secret(b) then return false end
    return math.abs(g - 0.82) < 0.005 and math.abs(b - 0.25) < 0.005
end

local function Title(tip, text, r, g, b)
    if not ns.On() or not Gold(r, g, b) then return end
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
    local name = U.Plain(tip.GetName and tip:GetName())
    local n = tip:NumLines()
    if not name or type(n) ~= "number" or U.Secret(n) then return end
    local fs = _G[name .. "TextLeft" .. n]
    if not fs then return end
    local now = fs:GetText()
    if U.Secret(now) then return end                       -- a text we may not read: left as it is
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
