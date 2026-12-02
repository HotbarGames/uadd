-- The tooltip lines that hold Ukrainian in TomTom (TomTomTooltip, GameTooltip from TomTom's code or over ours,
-- SettingsTooltip): UADD's font object on, its own when it clears. Split out of Fonts.lua (F.Install hooks the
-- tooltips through F.HookTip, F.Restore gives every line back through F.TipBack).
--   * Read back: F.Count counts only the FontStrings whose font file really is ours now (lesson 2).

local _, ns = ...
local U = UADD
local F = ns.Fonts

local APP = "TomTom"
local tipFonts = {}                            -- tooltip line FontString -> its own font (U.SaveFont)
local CYR = "[\208-\210]"                      -- the first byte of a Cyrillic letter in UTF-8
local hooked = {}                              -- tooltips hooked so far
local tipBusy = false

local function Cyr(s) s = U.Plain(s) return s ~= nil and s:find(CYR) ~= nil end

local SIDES = { "Left", "Right" }

-- The lines of a tooltip that show Ukrainian in a font without our letters (nil: none). Cheap, so it
-- comes first: most of the game's tooltips have none (English, or UALL Forever's in its own font).
local function Needs(tip)
    local name, list = tip.GetName and tip:GetName(), nil
    if not name then return nil end
    for i = 1, tip:NumLines() do
        for _, side in ipairs(SIDES) do
            local fs = _G[name .. "Text" .. side .. i]
            if fs and fs:IsShown() and Cyr(fs:GetText()) and not U.IsCyrFont((fs:GetFont())) and not tipFonts[fs] then
                list = list or {}
                list[#list + 1] = fs
            end
        end
    end
    return list
end

-- A game tooltip line gets UADD's font object, never a file by hand (lessons 18, 44); U.FontBack gives its own
-- back (TipBack). One that keeps a file set by hand before us over our object (lesson 44; the core takes our
-- object off again then) gets ours by hand: U.CyrOnOwn proves it (our object on, its file stayed) first.
local function FixTip(tip, list)
    for _, fs in ipairs(list) do
        local was = U.SaveFont(fs)                        -- saved before ours goes on (lesson 32)
        tipFonts[fs] = was
        if not (U.CyrOnLocked(fs) or U.CyrOnOwn(fs, was)) then   -- ours did not take: its own font
            pcall(U.FontsForced, U.FontBack, fs, was)   -- no font took: its own font, also while held
            tipFonts[fs] = nil
        end
    end
    tipBusy = true
    pcall(tip.Show, tip)                                  -- laid out again in the new font
    tipBusy = false
end

-- Each GameTooltip:Show comes here: the cheap tests first, debugstack last, only with a line to fix (lesson 12).
local function OnTip(tip, always)
    if tipBusy or not ns.On() or type(tip) ~= "table" or not tip.NumLines then return end
    if not always and tip.GetItem and tip:GetItem() then return end   -- an item's tooltip: never ours
    local list = Needs(tip)
    if not list then return end
    if not always and not F.Ours(tip.GetOwner and tip:GetOwner()) and not F.FromTomTom() then return end
    FixTip(tip, list)
end
F.OnTip = OnTip

-- A cleared or hidden tooltip's lines are the game's again (U.FontsKept is false there, also while held). A line
-- that keeps ours (still Cyrillic, or held on a shown tooltip) keeps its record until ours is off the line.
local function TipBack()
    if next(tipFonts) == nil then return end
    local list = {}
    for fs in pairs(tipFonts) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do
        local was = tipFonts[fs]
        pcall(U.FontBack, fs, was)
        local ok, p = pcall(fs.GetFont, fs)
        if not (ok and U.IsCyrFont(p) and not U.IsCyrFont(was.path)) then tipFonts[fs] = nil end
    end
end
F.TipBack = TipBack

local function HookTip(tip, always)
    if type(tip) ~= "table" or hooked[tip] then return end
    hooked[tip] = true
    hooksecurefunc(tip, "Show", function(t) U.SafeCall(OnTip, t, always) end)
    tip:HookScript("OnTooltipCleared", function(t) U.SafeCall(TipBack, t) end)
    tip:HookScript("OnHide", function(t) U.SafeCall(TipBack, t) end)
end
F.HookTip = HookTip

-- For the checks: does fs still have a record of its own font (ours on it, its own kept for later)?
function F.Has(fs) return tipFonts[fs] ~= nil or UADD.AceFont.Original(fs) ~= nil end

function F.Count()                             -- FontStrings in our font now, read back from the game
    local n = UADD.AceFont.Count(APP)
    for fs in pairs(tipFonts) do if U.IsCyrFont((fs:GetFont())) then n = n + 1 end end
    return n
end
