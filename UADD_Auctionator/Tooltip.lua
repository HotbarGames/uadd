-- Auctionator's lines in tooltips, in Ukrainian. Two kinds:
--   * Price lines it adds to item tooltips anywhere (bags, mail, merchant, auction house):
--       "Vendor |cff.. x5|r"   |cffffffff12g 30s|r      (AddDoubleLine: label, count, price)
--       "Auction Age"          |cffffffff3 days|r  or  unknown
--       "Total |cFFAAAAFF 7 items|r"   (several items at once)
--     GameTooltip's and ItemRefTooltip's own AddDoubleLine is hooked (hooksecurefunc on those two
--     frames): right after a line is added, its label is looked up in a small table (LABEL, the
--     English of seven locale keys), so another addon's line is never changed. Only the label, the
--     word "unknown" and "%s days" change; the count, prices and item names stay. Cheap (one
--     pattern and one lookup), so it also runs in combat. This also catches lines Auctionator adds
--     later, when item data arrives.
--   * Tooltips over Auctionator's own frames (buttons, settings, the info tab): while the owner is
--     inside one of them (Screen.Inside) and the tooltip shows no item, every line Words.lua knows
--     changes when the tooltip shows. Not in combat.
-- A changed line gets UADD's Cyrillic font (UADD/AceFont.lua, that one line only); the tooltip is
-- laid out again one frame later, unless it was shown again since. The fonts go back exactly when the tooltip
-- is cleared or hides.
-- The hold key puts the English back on a shown tooltip.

local _, ns = ...
local T = {}
ns.Tooltip = T

local CYR = "[\208-\210]"
local LABELS = { "VENDOR", "AUCTION", "AUCTION_MEAN", "AUCTION_AGE", "DISENCHANT", "PROSPECT", "MILL" }
local LABEL = {}           -- English label -> its locale key
local hooked, guard = {}, false
local tips = {}            -- tooltip -> { app = AceFont name, lines = { fs -> { en, uk } }, layout = pending }

local function Each(tip, fn)
    local name = tip:GetName()
    for i = 1, (tip.NumLines and tip:NumLines()) or 0 do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            if type(fs) == "table" and fs.GetText then fn(fs) end
        end
    end
end

-- Only when no Show came after our change (t.dirty: the Show hook clears it). On Classic Auctionator shows the
-- tooltip itself right after its price lines, so a second Show here only ran every addon's Show hooks and laid
-- the tooltip out again on each item hovered (docs/LESSONS12.md, lesson 84 again).
local function Layout(tip)
    local t = tips[tip]
    t.dirty = true
    if t.layout then return end
    t.layout = true
    C_Timer.After(0, function()
        t.layout = false
        if not t.dirty or not tip:IsVisible() then return end
        t.dirty = false
        guard = true
        pcall(tip.Show, tip)
        guard = false
    end)
end

local function Put(tip, fs, en, uk)
    local t = tips[tip]
    guard = true
    pcall(fs.SetText, fs, uk)
    guard = false
    t.lines[fs] = { en = en, uk = uk }
    t.fonts = true                        -- Clear gives fonts back only after this
    UADD.AceFont.Set(fs, t.app)
end

-- "unknown  " or "|cffffffffunknown  |r" or "|cffffffff3 days|r" in Ukrainian, or nil.
local function Right(r)
    local code, inner = r:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    local body = inner or r
    local word, pad = body:match("^(.-)(%s*)$")
    local uk = ns.Words.Key("UNKNOWN", word) or ns.Words.Key("X_DAYS", word)
    if not uk then return nil end
    return code and (code .. uk .. pad .. "|r") or (uk .. pad)
end

-- One double line's Ukrainian (left, right; nil where it stays), or nothing when it is not Auctionator's.
local function Answer(l, r)
    local label, rest = l:match("^(.-)(|[cA].*)$")
    if not label then label, rest = l, "" end
    local key = LABEL[label]
    if not key then return ns.Words.Key("TOTAL_ITEMS_COLORED", l) end
    local ukLabel = ns.Words.Key(key, label)
    local ukRight = Right(r)
    if not ukLabel and not ukRight then return end
    if not (r:sub(1, 2) == "|c" or ukRight) then return end   -- not a price, "unknown" or days
    return ukLabel and ukLabel .. rest, ukRight
end

-- Answers by the line's two texts (lesson 53): every item hovered adds the same price lines again, and every other
-- addon's double line comes here too. Emptied when the words are built again (T.Install).
local seen, NONE = UADD.TextMemo(), {}
-- The cheap first test (lesson 12): the left text as AddDoubleLine got it -> could it be one of Auctionator's labels
-- (true / false), kept in `seen` too, by the left text alone (a line's key always has its "\0"). Every other addon's
-- double line of every tooltip leaves here, with no line read back and no key built.
local function Maybe(l)
    if l:find("\0", 1, true) then return true end   -- never a key of its own: read back below as before
    local v = seen.Get(l)
    if v == nil then
        local label = l:match("^(.-)|[cA]") or l
        v = seen.Put(l, LABEL[label] ~= nil or ns.Words.Key("TOTAL_ITEMS_COLORED", l) ~= nil)
    end
    return v
end

-- The line just added, if it is one of Auctionator's price lines.
local function OnDouble(tip, a)
    if not tips[tip] or not ns.WordsWanted() then return end
    a = UADD.Plain(a)
    if a and not Maybe(a) then return end     -- no string (a number, a secret): read back below as before
    local n = tip:NumLines() or 0
    local name = tip:GetName()
    local left, right = rawget(_G, name .. "TextLeft" .. n), rawget(_G, name .. "TextRight" .. n)
    if type(left) ~= "table" or type(right) ~= "table" then return end
    local l, r = UADD.Plain(left:GetText()), UADD.Plain(right:GetText())
    if not l or not r then return end            -- no text, or a secret one (combat): leave it
    local k = l .. "\0" .. r
    local a = seen.Get(k)
    if not a then
        local ul, ur = Answer(l, r)
        a = seen.Put(k, (ul or ur) and { ul or false, ur or false } or NONE)
    end
    if a == NONE then return end
    if a[1] then Put(tip, left, l, a[1]) end
    if a[2] then Put(tip, right, r, a[2]) end
    Layout(tip)
end

-- Every line we know (the tooltip is over Auctionator's frame and shows no item).
local function Translate(tip)
    local t, any = tips[tip], false
    -- over a seller cell (its whole list, when it does not fit): names, never noted as missed (People.lua)
    local quiet = tip.GetOwner and ns.People(tip:GetOwner())
    Each(tip, function(fs)
        local s = UADD.Plain(fs:GetText())
        local had = t.lines[fs]
        if not s then t.lines[fs] = nil return end
        if had and s == had.uk then return end
        local en = (had and s == had.en) and had.en or s
        local uk = type(en) == "string" and not en:find(CYR) and ns.Words.Text(en)
        if uk then Put(tip, fs, en, uk) any = true
        else t.lines[fs] = nil if not quiet then UADD.Missed("auctionator", en, fs) end end
    end)
    return any
end

-- Screen.Inside keeps its answer per owner: every Show of the game's tooltip comes here (lesson 12).
local function Ours(tip)
    if tip.GetItem and tip:GetItem() then return false end
    return tip.GetOwner and ns.Screen.Inside(tip:GetOwner()) or false
end

local function OnShow(tip)
    if guard or not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return end
    if Ours(tip) and Translate(tip) then Layout(tip) end
end

local function Clear(tip)
    if guard then return end
    local t = tips[tip]
    if not t or not t.fonts then return end   -- nothing of ours since the last clear: every other tooltip leaves here
    t.fonts = false
    wipe(t.lines)
    UADD.AceFont.Stop(t.app)
end

-- Every tooltip line back to its own font; what we put in is forgotten (the lines are reused).
function T.Stop()
    for tip in pairs(tips) do Clear(tip) end
end

-- The hold key on a shown tooltip: English back (show) or our words again.
function T.Sync(show)
    for tip, t in pairs(tips) do
        if tip:IsVisible() then
            if show then
                guard = true
                for fs, l in pairs(t.lines) do
                    if UADD.Plain(fs:GetText()) == l.uk then pcall(fs.SetText, fs, l.en) end
                end
                guard = false
                UADD.AceFont.Stop(t.app)
                Layout(tip)
            elseif ns.WordsWanted() then
                local any = false
                for fs, l in pairs(t.lines) do
                    if UADD.Plain(fs:GetText()) == l.en then Put(tip, fs, l.en, l.uk) any = true end
                end
                if Ours(tip) and Translate(tip) then any = true end
                if any then Layout(tip) end
            end
        end
    end
end

function T.Install()
    wipe(LABEL)
    seen.Wipe() -- also the left texts' answers (Maybe)
    for _, key in ipairs(LABELS) do
        local en = ns.Words.English(key)
        if en then LABEL[en] = key end
    end
    for i, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
        local tip = rawget(_G, name)
        if type(tip) == "table" and tip.HookScript and not hooked[tip] then
            hooked[tip] = true
            tips[tip] = { app = "AUCTip" .. i, lines = {}, layout = false }
            hooksecurefunc(tip, "AddDoubleLine", function(self, a) UADD.SafeCall(OnDouble, self, a) end)
            hooksecurefunc(tip, "Show", function(self)
                local t = tips[self]
                if t and not guard then t.dirty = false end     -- laid out with what we put in
                UADD.SafeCall(OnShow, self)
            end)
            pcall(tip.HookScript, tip, "OnTooltipCleared", function(self) UADD.SafeCall(Clear, self) end)
            tip:HookScript("OnHide", function(self) UADD.SafeCall(Clear, self) end)
        end
    end
end

-- For the checks: tooltip lines in our words, and in our font, now.
function T.Count()
    local n, f = 0, 0
    for _, t in pairs(tips) do
        for fs, l in pairs(t.lines) do if UADD.Plain(fs:GetText()) == l.uk then n = n + 1 end end
        f = f + UADD.AceFont.Count(t.app)
    end
    return n, f
end
