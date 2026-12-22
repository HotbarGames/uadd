-- UADD - Baganator: the words its tooltip lines are asked with (Chat.lua hands them to U.TipLines as `words`).
--   * Many of its lines are one of its texts in one colour code (LINK_FONT_COLOR, GREEN, LIGHTGRAY: the bank tabs,
--     the currency panel, the category editor, the guild bank tabs). Such a line is ours when the text inside is: the
--     code stays as it is. The gate stays a hash (lesson 12): the whole line's, or the inside's.
--   * A category header that does not fit is shown again as the tooltip's title (CategoryViews/Components.lua,
--     GameTooltip:SetText of the header's own text): that is our Ukrainian already. A Cyrillic line that W.Screen gave
--     its windows (W.Made) counts as ours, so U.TipLines puts our Cyrillic font on it (no boxes in the tooltip's own
--     font); its text stays as it came. Any other Cyrillic line is left alone.
--   * The player's own names (a guild tab, a category) stay as typed (lesson 13, W.Player).
-- Any error: nil, the line as it came.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local W = ns.Words
local TW = {}
-- Handed out by a getter, not kept in ns: like FitCraft's and Liminal Passage's local TW, a tooltip line costs one
-- Translate (W's, cached), not a second one through a wrapper table the chaos test counts too.
ns.TipWords = function() return TW end

local CYR, MAXLEN = "[\208-\210]", 400

-- "|cAARRGGBB" text "|r" with no other code inside: the code and the text; else nil.
local function Unwrap(s)
    if #s < 13 or sub(s, 1, 2) ~= "|c" or sub(s, -2) ~= "|r" then return nil end
    local code, inner = sub(s, 1, 10), sub(s, 11, -3)
    if not find(code, "^|c%x%x%x%x%x%x%x%x$") or inner == "" or find(inner, "|", 1, true) then return nil end
    return code, inner
end

-- The cheap gate: may this line be ours?
function TW.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN then return false end
    if find(s, CYR) then return W.Made(s, true) end
    if W.Maybe(s) then return true end
    if ns.Shown and ns.Shown.Maybe(s) then return true end      -- a gold line with its value left out
    local _, inner = Unwrap(s)
    return inner ~= nil and W.Maybe(inner)
end

-- Our line, or nil (as it came).
function TW.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN then return nil end
    if find(s, CYR) then return W.Made(s, true) and s or nil end
    if W.Player(s) then return nil end
    local uk = W.Translate(s)
    if uk then return uk end
    local code, inner = Unwrap(s)
    if not inner or W.Player(inner) then return nil end
    uk = W.Translate(inner)
    return uk and (code .. uk .. "|r") or nil
end

-- The cheap first test (lesson 12, lesson 84): every GameTooltip:SetOwner in its files is one of its frames or a child of
-- one (a window, a dialog, a button, a currency text), so a tooltip over any other frame (a unit, a spell, the game's
-- bags: every hover of the game) leaves at the owner, before a word is asked. The owner is read once a fill, by a
-- post-hook on GameTooltip:SetOwner (each line then reads one flag), and kept per owner (weak).
local HOST, MAXUP = "Baganator", 12
local IsSecret = U.IsSecret
local mineOf = setmetatable({}, { __mode = "k" })
local over, hooked = false, false
local function Ours(owner)
    local x = owner
    for _ = 1, MAXUP do
        if type(x) ~= "table" then return false end
        local ok, name = pcall(x.GetName, x)
        if ok and not IsSecret(name) and type(name) == "string" and sub(name, 1, #HOST) == HOST then return true end
        local okP, p = pcall(x.GetParent, x)
        if not okP or IsSecret(p) then return false end
        x = p
    end
    return false
end
local function Owner(_, o)
    over = false
    if IsSecret(o) or type(o) ~= "table" then return end
    local v = mineOf[o]
    if v == nil then v = Ours(o) mineOf[o] = v end
    over = v
end
-- Once (a post-hook stays): at Install, before U.TipLines' own. An error: the flag stays false (English).
function ns.TipOwnerHook()
    local tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or type(tip.SetOwner) ~= "function" then return end
    hooked = true
    hooksecurefunc(tip, "SetOwner", function(...) over = false U.SafeCall(Owner, ...) end)
end
-- U.TipLines' wanted: over its frames, and our words now.
ns.TipWanted = function() return over and ns.WordsWanted() end
