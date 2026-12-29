-- Tooltips over ForeverXP Bar's frames (the bar, minimap button, options, race windows): their lines
-- come from AddLine / AddDoubleLine / SetText with the addon's English. While GameTooltip is owned by
-- one of its frames (Screen.RootSet, up the parent chain; or Loose below), each line we know is set
-- to our words when the tooltip shows, gets UADD's Cyrillic font object (that one line only), and
-- the tooltip is laid out again. The hold key puts the English back on a shown tooltip; the font
-- goes back exactly when the tooltip is cleared or hidden. Other tooltips, and ForeverXPBarScanTip (its own
-- scanning tooltip that reads lines back), are never touched. Nothing is changed in combat.

local _, ns = ...
local T = {}
ns.Tooltip = T

local CYR = "[\208-\210]"
local hooked, guard = false, false
local lines = {}          -- line FontString -> { en = English, uk = ours } on the shown tooltip
local fonts = {}          -- line FontString -> its own font (UADD.SaveFont), saved before ours went on
local tip                 -- GameTooltip

-- A game tooltip line is never given a file by hand (lesson 18 again, lesson 44): UADD's Cyrillic font
-- object goes on with SetFontObject, read back. When it does not take, the line gets its object back and
-- its English again: whole English, never boxes. A line that keeps a file set by hand before us (lesson 44)
-- has no family left to lose: our file goes on by hand (U.CyrOnOwn, read back), and U.FontBack puts that
-- same file back. Never a test of our object's name after U.CyrOnLocked: it gives the line's own object
-- back at once when ours did not take (U.FontUndo; tools/harness/tiphand.py).
local function FontOn(fs, l)
    if not fonts[fs] then
        if UADD.OwnCyr(fs) then return end
        fonts[fs] = UADD.SaveFont(fs)
    end
    if UADD.CyrOnLocked(fs) or UADD.CyrOnOwn(fs, fonts[fs]) then return end
    UADD.FontBack(fs, fonts[fs])
    fonts[fs] = nil
    if l then pcall(fs.SetText, fs, l.en) end
    lines[fs] = nil
end

-- A record goes only once ours is off the line: held, U.FontBack leaves ours (U.FontsKept), and the line's
-- clear or hide after the release must still find its own font (docs/LESSONS5.md, the hold key keeps our font).
local function FontsBack()
    for fs, was in pairs(fonts) do
        pcall(UADD.FontBack, fs, was)
        local ok, on = pcall(UADD.FontOursOn, fs)
        if not (ok and on) then fonts[fs] = nil end
    end
end

-- The owner, or one of its parents, is one of ForeverXP Bar's frames.
local function Ours(owner)
    local set, f, CanRead = ns.Screen.RootSet(), owner, UADD.CanRead
    for _ = 1, 30 do
        if not CanRead(f) then return false end
        if set[f] then return true end
        f = f.GetParent and f:GetParent() or nil
    end
    return false
end

-- Since 0.9.1 its reputation strip is a nameless movable frame right on UIParent (not under the
-- bar), and its drag tooltip is owned by it. Such an owner counts only while the tooltip's first line
-- is one of the addon's long texts (Words.Distinct), so other addons' nameless frames stay untouched.
local function Loose(owner)
    if not UADD.CanRead(owner) or not owner.GetParent or owner:GetParent() ~= rawget(_G, "UIParent") then
        return false
    end
    if owner.GetName and owner:GetName() then return false end
    if not (owner.IsMovable and owner:IsMovable()) then return false end
    local fs = rawget(_G, tip:GetName() .. "TextLeft1")
    return type(fs) == "table" and fs.GetText and ns.Words.Distinct(fs:GetText()) or false
end

local function Layout()
    guard = true
    pcall(tip.Show, tip)
    guard = false
end

local function Each(fn)
    local name = tip:GetName()
    for i = 1, (tip.NumLines and tip:NumLines()) or 0 do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            if type(fs) == "table" and fs.GetText then fn(fs) end
        end
    end
end

-- Our words on every line we know (the tooltip is ForeverXP Bar's and shown).
local function Translate()
    local any = false
    Each(function(fs)
        local t = UADD.Plain(fs:GetText())
        local had = lines[fs]
        if had and t == had.uk then return end
        local en = (had and t == had.en) and had.en or t
        local uk = ns.Words.Text(en)
        if uk then
            fs:SetText(uk)
            lines[fs], any = { en = en, uk = uk }, true
        else
            lines[fs] = nil
            UADD.Missed("fxpb", en, fs)
        end
        local now = UADD.Plain(fs:GetText())
        if now and now:find(CYR) then FontOn(fs, lines[fs]) end
    end)
    return any
end

local function OnShow(self)
    if guard or not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return end
    local owner = self.GetOwner and self:GetOwner()
    if not (Ours(owner) or Loose(owner)) then return end
    if Translate() then Layout() end
end

-- Every tooltip line back to its own font; what we put in is forgotten (the lines are reused).
function T.Stop()
    if guard then return end
    wipe(lines)
    FontsBack()
end

-- The hold key on a shown tooltip: English back (show) or our words again.
function T.Sync(show)
    if not tip or not tip:IsVisible() or next(lines) == nil and show then return end
    if show then
        guard = true
        for fs, l in pairs(lines) do
            if UADD.Plain(fs:GetText()) == l.uk then pcall(fs.SetText, fs, l.en) end
        end
        guard = false
        FontsBack()
        Layout()
    elseif ns.WordsWanted() and (Ours(tip:GetOwner()) or Loose(tip:GetOwner())) then
        if Translate() then Layout() end
    end
end

function T.Install()
    tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or not tip.HookScript then return end
    hooked = true
    hooksecurefunc(tip, "Show", function(self) UADD.SafeCall(OnShow, self) end)
    pcall(tip.HookScript, tip, "OnTooltipCleared", function(...) UADD.SafeCall(T.Stop, ...) end)
    tip:HookScript("OnHide", function(...) UADD.SafeCall(T.Stop, ...) end)
end

-- For the checks: tooltip lines in our words, and in our font, now.
function T.Count()
    local n = 0
    for fs, l in pairs(lines) do if UADD.Plain(fs:GetText()) == l.uk then n = n + 1 end end
    local f = 0
    for fs in pairs(fonts) do if UADD.IsCyrFont((fs:GetFont())) then f = f + 1 end end
    return n, f
end
