-- UADD - BigWigs: its prints, its tooltip lines and its chat copy of messages, each through a core helper.
--   * Prints: BigWigs prints with its own prefix (an icon, its name in colour), through the game's print. Its print
--     function lives in a private table, so it cannot be wrapped: the shared print handler (U.PrintHook,
--     UADD/Print.lua) is the one way, and it is off in an instance (lesson 35: there a print handler or chat field of
--     ours taints the game's chat path, and every line may be secret). So its prints inside a raid stay English;
--     outside (/pull, /break, /bw lines in a city) a line with its prefix keeps the prefix, the rest is ours when it
--     is a whole text of ours (its yellow colour kept); else the line is left as it is.
--   * Its chat copy of a message (an option, off by default): U.ChatLines on the shared chat wrap (off in an
--     instance too), only when BigWigs_Plugins' files wrote it (the stack) and the hash says it may be ours, or it
--     is a message its frame just drew ours (then the copy is the drawn words, see CW).
--   * Tooltips: U.TipLines on GameTooltip and LibDBIconTooltip (its minimap button's) and on its own BigWigsTooltip (the bars'
--     anchors, its combat timer). A line is tried only when its whole text is a key of ours (Words.Maybe, a hash:
--     lesson 12), and on GameTooltip only when its files wrote it (the stack).
--   * Its popups are its own nameless frames (no game dialog), mostly update news: they stay English (lesson 43).
-- What it sends to other players never passes here (it sends with SendChatMessage, not the chat window).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "bw"
-- Its prefix, as its core and its loader print it (an icon of its own, then its name).
local PREFIX = "|TInterface\\AddOns\\BigWigs\\Media\\Icons\\minimap_raid:0:0|t|cFF33FF99BigWigs|r: "
local FROM = "AddOns[/\\]BigWigs[%w_]*[/\\]"
local FROM_PLUGINS = "AddOns[/\\]BigWigs_Plugins[/\\]"

local W = ns.Words
-- The core helpers ask Translate and Waited: here they get the text as the addon wraps it (W.Text). The tooltip's
-- answers are noted (Ukrainian -> English, bounded; one Ukrainian of two Englishes: false, never put back) for Back.
local TIPS, asked, nAsked = { "GameTooltip", "LibDBIconTooltip", "BigWigsTooltip" }, {}, 0
local function TipText(en)
    local uk = W.Text(en)
    if uk and #uk <= 512 and asked[uk] ~= en then
        if nAsked >= 200 then asked, nAsked = {}, 0 end
        if asked[uk] == nil then nAsked = nAsked + 1 asked[uk] = en else asked[uk] = false end
    end
    return uk
end
local TW = { Maybe = W.Maybe, Translate = TipText, Waited = W.Waited }

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Text(sub(s, #PREFIX + 1))
        return uk and (PREFIX .. uk) or nil
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- The chat copy of a message: what its frame drew (Words.Copy: a template's slots filled by U.Shapes, the names by
-- the routes, capitals too), else a whole text of ours. The gate: the whole-text hash or one of the last 8 drawn
-- texts, two table look-ups (lesson 12). A message drawn English (a slot unknown) has no record: its copy stays
-- whole English.
local CW = {
    Maybe = function(s) return W.Maybe(s) or W.Copy(s) ~= nil end,
    Translate = function(s) return W.Copy(s) or W.Text(s) end,
    Waited = W.Waited,
}
local copies = U.ChatLines({ words = CW, from = FROM_PLUGINS, wanted = function() return ns.WordsWanted() end })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip", "LibDBIconTooltip" }, own = { "BigWigsTooltip" }, from = FROM, words = TW,
    wanted = function() return ns.WordsWanted() end, missed = KEY, memo = W,
})

-- A tooltip is filled once, when the mouse comes (its minimap button's: on enter only). Off or the hold key over a
-- shown one: each line that still shows a Ukrainian of ours gets its English back now (lessons 15, 23); on release
-- ours comes back only on a line that still shows that English in a Cyrillic font (a refill gave the font back:
-- it stays English until shown again, never boxes). U.TipLines gives the fonts back after (Remove).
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
local function Back(fs, t)
    local en = t and asked[t]
    if not en then return false end
    fs:SetText(en) backed[fs] = { en, t }
    return true
end
local function Again(fs, t)
    local r = backed[fs]
    if not r then return false end
    backed[fs] = nil
    if t ~= r[1] or not U.IsCyrFont((fs:GetFont())) then return false end
    fs:SetText(r[2])
    return true
end
C.Backed = function() local n = 0 for _ in pairs(backed) do n = n + 1 end return n end   -- for the checks

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(copies.Install)
    U.SafeCall(tips.Install)
end
function C.Sync()                                -- the hold key (Module.lua): a shown tooltip follows it
    if ns.WordsWanted() then
        if next(backed) then EachLine(Again) wipe(backed) end
    else
        EachLine(Back)
    end
end
function C.Remove()
    U.SafeCall(EachLine, Back) wipe(backed)      -- English first: then U.TipLines gives each line its font back
    U.SafeCall(prints.Stop)
    U.SafeCall(copies.Restore)
    U.SafeCall(tips.Restore)
end

function C.Prints() return prints.Count() + copies.Count() end
function C.Tips() return tips.Count() end
C.Line = Line                                    -- for the checks
C.Active = function() return copies.Active() end
