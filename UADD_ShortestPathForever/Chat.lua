-- UADD - Shortest Path Forever: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). A print of one
--     text that starts with its prefix: the prefix stays, the rest is ours when it is a whole text of ours; else the
--     line is left as it is. It writes the chat only through print (ns.Print, Core/Core.lua): no AddMessage of its
--     own, so no U.ChatLines. Its ns.Notice goes to the game's UIErrorsFrame and stays English (Screen.lua).
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), a dock's title, or a game name alone on one of its map pins (by the owner), and
--     only when the addon's files wrote it (the stack).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "spf"
-- Its prefix as ns.Print (Core/Core.lua) builds it: NORMAL_FONT_COLOR around "Shortest Path Forever:", a space.
-- The literal first; the game's own colour code too, if it builds another one.
local PREFIX = "|cffffd100Shortest Path Forever:|r "
local PREFIXES = { PREFIX }
do
    local c = rawget(_G, "NORMAL_FONT_COLOR")
    local ok, p = pcall(function() return c:WrapTextInColorCode("Shortest Path Forever:") .. " " end)
    if ok and type(p) == "string" and p ~= "" and p ~= PREFIX then PREFIXES[2] = p end
end
local FROM = "AddOns[/\\]ShortestPathForever[/\\]"
local POPUPS = {}                                 -- none: it has no StaticPopupDialogs of its own (1.51.5)

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    for _, p in ipairs(PREFIXES) do
        if #s > #p and sub(s, 1, #p) == p then
            local uk = W.Translate(sub(s, #p + 1))
            return uk and (p .. uk) or nil
        end
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

-- Its map pins' tooltips also show a game name alone: a town services pin's town, a flight point and where it flies, a
-- portal's name (the owner's «Orgrimmar», 2026-12-29: our words hold no game names, so the gate let none in). Such a
-- line is asked only by its source (lesson 13): GameTooltip's owner is one of its pins, told by the field each keeps
-- (.cluster, .poiInfo, .portal; on the minimap in .entry). Not its goal and stop pins: the player's titles stand there.
-- And a dock's title (Docks.lua W.Docky, by the text alone). The text's part of the gate is kept by text (lesson 53).
local BARE, WHOLE = "^%u[%a' ,:%-]*%a$", { whole = true }
local FIELDS = { "cluster", "poiInfo", "portal" }
local PLACES, ANYONE = { "zone" }, { "zone", "npc" }
local Kept = U.MemoMaybe(W, function(s) return W.Maybe(s) or W.Docky(s) end)
local function KindsOf(owner)
    if type(owner) ~= "table" or not U.CanRead(owner) then return nil end
    local entry = rawget(owner, "entry")
    if not (entry or rawget(owner, "cluster") or rawget(owner, "poiInfo") or rawget(owner, "portal")) then return nil end
    if type(entry) == "table" and type(rawget(entry, "service")) == "table" then return ANYONE end
    for _, k in ipairs(FIELDS) do
        local v = rawget(owner, k)
        if type(v) ~= "table" and type(entry) == "table" then v = rawget(entry, k) end
        if type(v) == "table" then return k == "cluster" and rawget(v, "services") ~= nil and ANYONE or PLACES end
    end
    return nil
end
-- The owner is asked once a fill, at its SetOwner, not on each line of each tooltip of the game (lesson 84: an item
-- filled 20 times cost 28k steps more). An error: not a pin (English).
local kinds, hooked = nil, false
local function OwnerHook()
    local tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or type(tip.SetOwner) ~= "function" then return end
    hooked = true
    hooksecurefunc(tip, "SetOwner", function(_, owner)
        kinds = nil
        local ok, k = pcall(KindsOf, owner)
        if ok then kinds = k end
    end)
end
local function Pin(s)
    return kinds and type(s) == "string" and #s <= 60 and find(s, BARE) and kinds or nil
end
-- A line it capitalised in code on such a pin (UI/Map.lua: gsub("^%l", string.upper) over a dock's status), any text of
-- ours that starts with a small letter: the gate asks for that text. Only on its own pins: a player's title is on others.
local Capped = U.MemoMaybe(W, function(s)
    return find(s, "^%u") ~= nil and W.Maybe(string.lower(sub(s, 1, 1)) .. sub(s, 2))
end)
local nameWait = false
local TW = {
    Maybe = function(s)
        if kinds then
            local p = U.Plain(s)
            if p and (Pin(p) or Capped(p)) then return true end
        end
        return Kept(s)                            -- a tail call: one step more a line of the game's other tooltips
    end,
    Translate = function(en)
        nameWait = false
        local uk = W.Translate(en)
        local s = U.Plain(en)
        if uk or not s then return uk end
        nameWait = W.Waited()
        if nameWait then return nil end
        uk = kinds and W.Capital(s)
        if uk then return uk end
        if W.Docky(s) then uk, nameWait = W.DockLine(s) return uk end
        local pin, wait = Pin(s), nil
        if not pin then return nil end
        uk, wait = U.NameText(s, pin, WHOLE)
        nameWait = uk == nil and wait == true
        return uk
    end,
    Waited = function() return nameWait end,
}

local tips = U.TipLines({ tips = { "GameTooltip" }, from = FROM,
    words = TW, wanted = function() return not U.originalShown and ns.On() end, missed = KEY })   -- ns.WordsWanted, one call less a line

-- ── Popups ───────────────────────────────────────────────────────────────────────────────────

local back, nback = {}, 0                       -- ours -> the English it came from (so a shown popup flips back)
local function PopText(en)
    local s = U.Plain(en)
    if not s then return nil end
    local uk = W.Field(s) or W.Translate(s)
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

local saved = setmetatable({}, { __mode = "k" })
local function Fix(fs)
    if type(fs) ~= "table" then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then U.OwnCyr(fs) return end
    if not saved[fs] then
        local okS, was = pcall(U.SaveFont, fs)
        if okS and type(was) == "table" then saved[fs] = was end
    end
    pcall(U.CyrOnLocked, fs)
end
local function Back(fs)
    local was = type(fs) == "table" and saved[fs]
    if not was then return end
    saved[fs] = nil
    pcall(U.FontBack, fs, was)
end

local popupsOk = next(POPUPS) ~= nil and type(U.Popups) == "table" and type(U.Popups.Register) == "function"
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
    U.SafeCall(OwnerHook)
    U.SafeCall(tips.Install)
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Sync()
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
