-- UADD - Road to Sixty: its prints, its tooltip lines and its three popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). A print of one
--     text that starts with Road to Sixty's coloured prefix: the prefix stays, the rest is ours when it is a whole
--     text of ours (a /rts help line: its command kept, what it does ours); else the line is left as it is. Its level-up
--     summary (its own prefix, a map link, then two lines indented by four spaces) goes to Ding.lua: the link's
--     payload is kept byte for byte, and a four-space print is read only right after such a head.
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     or has a shape Tips.lua reads (Words.Maybe, hashes: lesson 12), or is a game name alone in its map window's
--     tooltip (MapName: by the owner, not kept by text), and only when Road to Sixty's files wrote it (the stack).
--   * Popups: U.Popups for its three dialogs (the text and both buttons); the dialog's fields go back to its
--     English off and on the hold key, only where ours still shows.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "rts"
local PREFIX = "|cff33ff99RoadToSixty|r: "
local FROM = "AddOns[/\\]RoadToSixty[/\\]"
local POPUPS = { ROADTOSIXTY_RESET = true, ROADTOSIXTY_DELETE_CHARACTER = true, ROADTOSIXTY_REMOVE_FRIEND = true }

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

-- Its prints start with its name in colour, written two ways: in one word (most files) and with spaces (the
-- level-up summary). The prefix stays as it is; the rest must be one whole text of ours. A link in the rest is
-- kept byte for byte: a link whose text has no Ukrainian keeps the whole line English (no half lines).
local SPACED = "|cff33ff99Road to Sixty|r: "
local PREFIXES = { PREFIX, SPACED }

-- Its /rts help lines: "  /rts <command> - <what it does>", one format for all. The command stays as typed; the
-- line is ours only when what it does is a whole text of ours, else it stays English whole (lessons 6, 7).
local HELP = "  /rts "
local function Help(rest)
    if sub(rest, 1, #HELP) ~= HELP then return nil end
    local dash = find(rest, " - ", #HELP + 1, true)
    if not dash then return nil end
    local name = sub(rest, #HELP + 1, dash - 1)
    if name == "" or #name > 24 or find(name, "[^%w_]") then return nil end
    local uk = W.Translate(sub(rest, dash + 3))
    return uk and (HELP .. name .. " - " .. uk) or nil
end

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then
        if ns.Ding then ns.Ding.Reset() end
        return nil
    end
    local D = ns.Ding
    if sub(s, 1, 4) == "    " then return D and D.Next(s) or nil end    -- the level-up summary's next lines only
    if D then D.Reset() end
    for i = 1, #PREFIXES do
        local p = PREFIXES[i]
        if #s > #p and sub(s, 1, #p) == p then
            local rest = sub(s, #p + 1)
            local uk = (p == SPACED and D and D.First(rest)) or Help(rest) or W.Translate(rest)
            return uk and (p .. uk) or nil
        end
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

-- Its map window's tooltips also show a game name alone: a dungeon marker's title, the zone under a path, the scrub
-- bar or another character's marker. Such a line goes to the Zone route only by its source (lesson 13: a name is
-- never told by its words): GameTooltip's owner is a frame of the map window, and the line is not the first one
-- (a character's name heads its marker's tooltip) unless it is the owner's own title (a marker's). Cheap first
-- (lesson 12): our words' gate, kept by text; then the shape; then the owner, its window kept per frame.
local JOURNEY, BARE = "RoadToSixtyJourneyFrame", "^%u[%a' :%-]*%a$"
local Kept = U.MemoMaybe(W, W.Maybe)
local under = setmetatable({}, { __mode = "k" })     -- owner frame -> it sits in the map window
local function InMap(owner)
    local v = under[owner]
    if v ~= nil then return v end
    local root, f = rawget(_G, JOURNEY), owner
    v = false
    for _ = 1, 10 do
        if type(f) ~= "table" or type(f.GetParent) ~= "function" then break end
        if f == root then v = true break end
        local ok, p = pcall(f.GetParent, f)
        f = ok and p or nil
    end
    if root ~= nil then under[owner] = v end
    return v
end
local function MapName(s)
    if type(s) ~= "string" or #s > 60 or not find(s, BARE) then return false end
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" then return false end
    local ok, owner = pcall(tip.GetOwner, tip)
    if not ok or type(owner) ~= "table" then return false end
    local okN, n = pcall(tip.NumLines, tip)
    if not okN or type(n) ~= "number" or (n < 2 and rawget(owner, "title") ~= s) then return false end
    return InMap(owner)
end
local zoneWait = false
local TW = {
    Maybe = function(s) return Kept(s) or MapName(U.Plain(s)) end,
    Translate = function(s)
        zoneWait = false
        local uk = W.Translate(s)
        if uk or W.Waited() then return uk end
        local p = U.Plain(s)
        if not MapName(p) then return nil end
        local JP = ns.JournalParts
        local n = JP.Waits()
        uk = JP.Zone(p)
        zoneWait = uk == nil and JP.Waits() ~= n
        return uk
    end,
    Waited = function() return zoneWait or W.Waited() end,
}

local tips = U.TipLines({ tips = { "GameTooltip" }, from = FROM, words = TW,
    wanted = function() return ns.WordsWanted() end, missed = KEY })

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

-- The popup's fonts only through the core (docs/LESSONS5.md "Lesson 46 again, a popup font that did not take"):
-- U.CyrFix tries our object, then the Cyrillic file by hand (a label that keeps a file set by hand, as a button's
-- label after its file went back by path), and says false when none took, so U.Popups puts the English back. Held,
-- U.CyrUnfix leaves ours and keeps the record until ours is off (owner, 2026-11-27: only the text changes).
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
function C.Sync()
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    if ns.Ding then ns.Ding.Reset() end
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
function C.Popups() return popupsOk and type(U.Popups.Count) == "function" and U.Popups.Count(KEY) or 0 end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
