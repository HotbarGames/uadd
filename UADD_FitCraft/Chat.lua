-- UADD - FitCraft: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: FitCraft writes to the main chat window with its coloured prefix (DEFAULT_CHAT_FRAME:AddMessage), so
--     the one shared chat wrap (U.ChatHook, lesson 35; off in an instance): a line that starts with its prefix keeps
--     the prefix, the rest is ours when it is one whole text of ours; else the line is left as it is. Chat it sends
--     to other players (SendChatMessage) is never touched: it goes out English, whole (the lead's decision).
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when a hash says it may be ours (the
--     whole text, or a count's shape: Words.Maybe, kept by text: lessons 12, 53), and only when FitCraft's files
--     wrote it (the stack). The Inform button's tooltip mirrors the chat line it would send: that line stays English.
--     A tooltip is filled once, on enter: the hold key and off give a shown one its English back (lesson 88).
--   * Popups: U.Popups for its six dialogs (the text and the buttons), both ways. The game formats a dialog's text
--     itself (a workout's or a player's name in its %s), so the text is read against the dialog's own template.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "fcr"
local PREFIX = "|cff33ff99FitCraft|r: "
local FROM = "AddOns[/\\]FitCraft[/\\]"
local POPUPS = { FITCRAFT_DELETE_WORKOUT = true, FITCRAFT_SHARE_OFFER = true, FITCRAFT_RESET = true,
    FITCRAFT_CLEAR_ALL = true, FITCRAFT_REMOVE_EXERCISE = true, FITCRAFT_DISCORD = true }
local TIPS = { "GameTooltip" }

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Translate(sub(s, #PREFIX + 1))
        return uk and (PREFIX .. uk) or nil
    end
    return nil
end
local prints = U.ChatHook({ marks = { PREFIX }, line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

-- The Inform button's tooltip (its owner): after its title it may show the very line the button sends to the party
-- (counts of the exercises, so a number), or, past its second line, that line in any case. Such a line stays English:
-- the party reads it English. Told by its owner and place, never by its words (lesson 13).
local function Mirror(s)
    local tip = rawget(_G, "GameTooltip")
    local p = rawget(_G, "FitCraftPopup")
    if type(tip) ~= "table" or type(p) ~= "table" then return false end
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or type(owner) ~= "table" then return false end
    local links = rawget(p, "link")
    if owner ~= rawget(p, "inform") and not (type(links) == "table" and owner == rawget(links, "inform")) then return false end
    local okN, n = pcall(tip.NumLines, tip)
    if not okN or type(n) ~= "number" or n < 2 then return false end
    return n >= 3 or find(s, "%d") ~= nil
end

local asked, nasked = {}, 0                       -- ours -> the English it came from (a shown tooltip flips back)
local TW = {
    Maybe = W.Maybe,
    Translate = function(s)
        if Mirror(s) then return nil end
        local uk = W.Translate(s)
        if uk then
            if nasked >= 200 then asked, nasked = {}, 0 end
            if asked[uk] == nil then nasked = nasked + 1 end
            asked[uk] = U.Plain(s)
        end
        return uk
    end,
    Waited = W.Waited,
}

local tips = U.TipLines({
    tips = TIPS, from = FROM, words = TW, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,
})

-- Off or the hold key over a shown tooltip: each line that still shows ours gets its English back now; on release
-- ours comes back only on a line that still shows that English in a Cyrillic font (else English until shown again).
local backed = setmetatable({}, { __mode = "k" })       -- line -> { en, uk } we put English on
local function EachLine(fn)
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        local ok, shown = pcall(function() return tip and tip:IsShown() and tip:NumLines() end)
        if ok and type(shown) == "number" then
            local any = false
            for i = 1, shown do
                for _, side in ipairs({ "Left", "Right" }) do
                    local fs = rawget(_G, name .. "Text" .. side .. i)
                    if type(fs) == "table" and fn(fs, U.Plain(fs:GetText())) then any = true end
                end
            end
            if any then pcall(tip.Show, tip) end                 -- its size again
        end
    end
end
local function TipBack(fs, t)
    local en = t and asked[t]
    if not en then return false end
    fs:SetText(en) backed[fs] = { en, t }
    return true
end
local function TipAgain(fs, t)
    local r = backed[fs]
    if not r then return false end
    backed[fs] = nil
    if t ~= r[1] or not U.IsCyrFont((fs:GetFont())) then return false end
    fs:SetText(r[2])
    return true
end

-- ── Popups ───────────────────────────────────────────────────────────────────────────────────

-- The dialogs' own English templates, read where the addon keeps them (StaticPopupDialogs; never written).
local function Templates()
    local D, out = rawget(_G, "StaticPopupDialogs"), {}
    if type(D) ~= "table" then return out end
    for name in pairs(POPUPS) do
        local d = rawget(D, name)
        local t = type(d) == "table" and rawget(d, "text")
        if type(t) == "string" and find(t, "%", 1, true) then out[#out + 1] = t end
    end
    return out
end

local back, nback = {}, 0                       -- ours -> the English it came from (so a shown popup flips back)
local function PopText(en)
    local s = U.Plain(en)
    if not s then return nil end
    local uk = W.Field(s) or W.Translate(s) or W.Popup(s, Templates())
    if uk then
        if nback >= 50 then back, nback = {}, 0 end
        if back[uk] == nil then nback = nback + 1 end
        back[uk] = s
    end
    return uk
end
local function PopEnglish(uk)
    local s = U.Plain(uk)
    return s and back[s] or nil
end

-- The popup's fonts only through the core (lesson 46 again): U.CyrFix says false when no Cyrillic font took, so
-- U.Popups puts the English back. Held, U.CyrUnfix leaves ours and keeps the record until ours is off.
local saved = setmetatable({}, { __mode = "k" })
local function Fix(fs)
    if type(fs) == "table" then return U.CyrFix(fs, saved) end
end
local function Back(fs)
    if type(fs) == "table" then U.CyrUnfix(fs, saved) end
end

local popupsOk = type(U.Popups) == "table" and type(U.Popups.Register) == "function"
if popupsOk then
    U.Popups.Register(KEY, {
        names = POPUPS, text = PopText, english = PopEnglish, wanted = function() return ns.WordsWanted() end,
        fix = Fix, back = Back,
    })
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(tips.Install)
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Sync()                                -- the hold key and on (Module.lua): a shown tooltip follows it
    if ns.WordsWanted() then
        if next(backed) then U.SafeCall(EachLine, TipAgain) wipe(backed) end
    else
        U.SafeCall(EachLine, TipBack)
    end
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(EachLine, TipBack) wipe(backed)   -- English first: then U.TipLines gives each line its font back
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
