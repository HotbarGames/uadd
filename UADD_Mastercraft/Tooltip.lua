-- UADD - Mastercraft: our words on the tooltip lines Mastercraft adds (its own tooltips and the lines it
-- adds to item tooltips), each line whole, the same way as on screen (Words.lua).
--   * Post-hooks on AddLine, AddDoubleLine and SetText of the game's tooltips. A line changes only when
--     we have Ukrainian for it and the call came from Mastercraft's own code (debugstack, looked at
--     only then), so a line of the game or another addon that reads the same stays as it is.
--   * That line gets UADD's Cyrillic font at its size; the tooltip's own font object comes back when
--     the tooltip is cleared (U.FontBack: never a pinned file, docs/LESSONS2.md lesson 18).
--   * The hold key on a shown tooltip (TooltipHold.lua T.Sync, from Module.lua's hold listener): each line of
--     ours goes to the English it was added with, in UADD's font (U.FontsKept: only the text changes); on release
--     it gets our Ukrainian again, only while our font is still on it. A line of Mastercraft's added while the key
--     was held stays English and gets ours on release (pending). Off (T.Restore): the English, then its own font.
--     Only text and the tooltip's own Show (its size): nothing protected, so the same in combat.
--     A line cleared or filled again is the game's (TooltipHold.lua Settle): its font goes back also while held.

local _, ns = ...
local U = UADD
local W = ns.Words
local P = ns.Split
local T = {}
ns.Tooltip = T

local CYR = "[\208-\210]"
-- LibDBIconTooltip: the minimap button's tooltip (LibDBIcon makes it when it loads, before us).
local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "LibDBIconTooltip" }
local changed = {}            -- tooltip -> { [fontString] = its font before ours (U.SaveFont), or NOFONT }
local NOFONT = {}             -- a line of ours with no Cyrillic: its text only, no font work
local said = setmetatable({}, { __mode = "k" })   -- line -> the Ukrainian we put on it
local english = setmetatable({}, { __mode = "k" })   -- line -> the English Mastercraft added it with
local mate = setmetatable({}, { __mode = "kv" })     -- a pickpocket row's side -> its other side (one row)
local pending = {}            -- tooltip -> { [fontString] = { en, uk } }: ours, added while the key was held
local hookedTip, count = {}, 0

-- Whose code added the line: the first addon file up the stack that is not UADD's decides. Never a fixed short
-- depth: each tooltip hook another module or addon adds after ours puts its frames between Mastercraft's call and
-- this hook (an item tooltip's lines stayed English, 2026-12-02). A line another addon adds under a Mastercraft
-- frame (its tooltip refresh) is that addon's, not ours.
local function FromMastercraft()
    local ok, st = pcall(debugstack, 2, 80, 0)
    if not ok or type(st) ~= "string" then return false end
    for name in st:gmatch("AddOns[/\\]([^/\\\n]+)[/\\]") do
        if name:sub(1, 4) ~= "UADD" then return name == "Mastercraft" end
    end
    return false
end

-- A trade chat post's tooltip (TradeWatch.lua, a row with these fields owns it): line 1 is the player's name,
-- line 3 what the player wrote. Both stay as typed (docs/LESSONS2.md lesson 13), told apart by where they come
-- from, never by their words; they are not texts of Mastercraft's we missed either. Line 2 (when) is ours.
local POST = { "msg", "head", "when", "info", "whisper" }
-- A secret owner or line count (lesson 98 again): taken as a post, so the line stays as it is.
local function Typed(tip)
    local owner = tip.GetOwner and tip:GetOwner()
    if U.Secret(owner) then return true end
    if not U.CanRead(owner) then return type(owner) == "table" end   -- one we may not read: as typed, left as it is
    for _, k in ipairs(POST) do
        if rawget(owner, k) == nil then return false end
    end
    local n = tip:NumLines()
    if U.Secret(n) then return true end
    return n == 1 or n == 3
end
T.Typed = Typed

-- The line by its number; none for a secret number or name (lesson 98 again): the line stays as it is.
local function Line(tip, side, i)
    local name = U.Plain(tip.GetName and tip:GetName())
    if not name or type(i) ~= "number" or U.Secret(i) then return nil end
    return _G[name .. "Text" .. side .. i] or nil
end

local function Put(tip, fs, uk, en)
    if not fs or not U.Plain(uk) then return end
    mate[fs] = nil                     -- one row again only once both its sides took ours (Redo)
    if U.originalShown then            -- held: the line stays English; ours on release (T.Sync)
        if type(en) ~= "string" then return end
        pending[tip] = pending[tip] or {}
        pending[tip][fs] = { en = en, uk = uk }
        return true
    end
    changed[tip] = changed[tip] or {}
    local had = changed[tip][fs] ~= NOFONT and changed[tip][fs] or nil
    if not uk:find(CYR) then           -- any font draws it; kept for the hold key and off all the same
        fs:SetText(uk)
        if type(en) == "string" and en ~= uk then
            changed[tip][fs], said[fs], english[fs] = had or NOFONT, uk, en
        end
        return true
    end
    -- A game line: UADD's Cyrillic font OBJECT, never a file by hand (it pins the line, lesson 18). Saved before
    -- ours goes on, read back (lesson 2); no Cyrillic font or no take: the line stays English (no boxes).
    -- A line that keeps a file set by hand over any object gets ours by hand (U.CyrOnOwn, lesson 44).
    -- Then CharFix in the file drawn (" · ", lesson 76: TipChar.lua); a letter it cannot draw: English too.
    local was = had or U.SaveFont(fs)
    local took = U.OwnCyr(fs) or U.CyrOnLocked(fs) or U.CyrOnOwn(fs, was)
    local s = took and ns.TipChar(fs, uk)
    if not s then if not had then pcall(U.FontBack, fs, was) end return end
    changed[tip][fs] = was
    fs:SetText(s)
    said[fs], english[fs] = s, en
    count = count + 1
    return true
end

-- A line's own font back by its record (U.CyrUnfix); a line we never gave our font just loses its record.
local function Unfix(fs, list)
    if list[fs] == NOFONT then list[fs] = nil else U.CyrUnfix(fs, list) end
end

-- One side of a row that must stay whole English: while it still shows the Ukrainian we put, its English goes
-- back first, then its own font (lesson 45).
local function Back(tip, fs, uk, en)
    if not fs then return end
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t)                  -- ours as Put showed it (said: after CharFix), or as asked
    if not t or t ~= uk and t ~= said[fs] then return end
    pcall(fs.SetText, fs, en or "")
    local list = changed[tip]
    if list and list[fs] then Unfix(fs, list) end
    if not (list and list[fs]) then said[fs], english[fs], mate[fs] = nil, nil, nil end
end

-- Could s be one of Mastercraft's texts? Every line of every game tooltip passes here, so this cheap test
-- comes first (docs/LESSONS2.md lesson 12): no slot is filled, nothing is cached. It follows the shapes
-- W.Translate knows (Words.lua, steps 1-10); false means Translate(s) would surely give nothing.
-- No pattern with two lazy runs here (Split.lua: by plain find, docs/LESSONS2.md lesson 22).
local DOT = " \194\183 "
local NET = "Mastercraft" .. DOT        -- its player line's head (Glue.lua NetTip); 15 bytes, the dot is 2
local function Maybe(s, d)
    if type(s) ~= "string" or s == "" or d > 6 or not s:find("%a") then return false end
    if d == 0 and s:sub(1, #NET) == NET then return true end   -- its player line (Glue.lua NetTip)
    local ix = W.Index()
    if ix:Exact(s) or ix:Match(s, 0) then return true end
    if s:find("\n", 1, true) then
        for line in s:gmatch("[^\n]+") do if Maybe(line, d + 1) then return true end end
        return false
    end
    local _, body = P.Trim(s)
    if body ~= s then return Maybe(body, d + 1) end
    local inner = s:match("^|c%x%x%x%x%x%x%x%x(.*)|r$")
    if inner and Maybe(inner, d + 1) then return true end
    local rest = s:match("^|T.-|t%s*(.+)$")
    if rest and Maybe(rest, d + 1) then return true end
    local head = s:match("^(.-%S) %d+%%$")
    if head and Maybe(head, d + 1) then return true end
    if s:find(DOT, 1, true) then
        for part in (s .. DOT):gmatch("(.-)" .. DOT) do if Maybe(part, d + 1) then return true end end
    end
    local text = s:match("^(.-%S) |c%x%x%x%x%x%x%x%x%d+|r$")
    if text and Maybe(text, d + 1) then return true end
    -- parts glued with two spaces (Glue.lua Chip: the Codex's blueprint line in a recipe's tooltip): one may be ours
    if #s <= 400 and s:find("  ", 1, true) and not s:find("   ", 1, true) then
        for part in (s .. "  "):gmatch("(.-)  ") do
            if part ~= "" and part ~= s and Maybe(part, d + 1) then return true end
        end
    end
    -- parts glued with " / " (Glue.lua Slash: its guide modes on one line): one may be ours. At most 8, by plain find
    if #s <= 400 and s:find(" / ", 1, true) then
        local from = 1
        for _ = 1, 8 do
            local a = s:find(" / ", from, true)
            if Maybe(s:sub(from, (a or 0) - 1), d + 1) then return true end
            if not a then break end from = a + 3
        end
    end
    if ns.Rows.Could(s) then return true end
    local words = P.Quoted(s)
    return words ~= nil and Maybe(words, d + 1)
end
T.Maybe = function(s) return Maybe(s, 0) end

-- Maybe's answer kept by the line's text (lesson 53): a bag tooltip is filled again about 5 times a second
-- while hovered, and a full match on every line of four tooltips cost ~3 ms each time. Maybe depends only on
-- the text and our index: a new W.Index() or W.Forget empties it; bounded (U.TextMemo). A secret text never
-- gets here (U.Plain in Redo); a text U.TextMemo will not keep is matched each time, as before.
local memo, memoIx = U.TextMemo(), nil
local function Could(s)
    local ix = W.Index()
    if ix ~= memoIx then memo.Wipe() memoIx = ix end
    local v = memo.Get(s)
    if v ~= nil then return v end
    return memo.Put(s, Maybe(s, 0) and true or false)
end
do
    local forget = W.Forget
    W.Forget = function(...) memo.Wipe() return forget(...) end
end
T.Memo = memo                                           -- for the checks
-- The stack's answer for a missed text, kept while /uadd missed is on (U.SourceMemo, lesson 53).
local source = U.SourceMemo()

-- A game name through one UADD.UALL route (lesson 20; ClassicUA first, lesson 25: no [ ( | or edge spaces
-- asked): the Ukrainian, or nil and whether the source said "not now".
local function Ask(en, route)
    if en == "" or en:find("[|%[%(\n]") or en:find("^%s") or en:find("%s$") then return nil, false end
    local A = U.UALL
    local look = type(A) == "table" and A[route]
    if type(look) ~= "function" then return nil, false end
    local ok, ua, wait = pcall(look, en)
    if ok and type(ua) == "string" and ua ~= en and ua:find(CYR) then return ua end
    return nil, ok and wait and true or false
end

-- Its pickpocket source row: the label is a spell, a game name (lesson 9: the Spell route only); the right side
-- is "<NPC> <percent>", the NPC through the Npc route. nil for any other label; both sides; or false and whether
-- a source said "not now". Never one side alone (lesson 6), never kept: a wait is asked again on the next fill.
-- One table look first: every line of every tooltip passes here.
local SPELL_ROW = { ["Pick Pocket"] = true }
local function SpellRow(label, text)
    if not SPELL_ROW[label] then return nil end
    if type(text) ~= "string" or text == "" then return nil end    -- the label alone: the words, as any line
    if #text > 120 then return false, false end
    local l, wait = Ask(label, "Spell")
    if not l then return false, wait end
    local who, pct = text:match("^(.-%S)( [%d%.]+%%)$")    -- one lazy run, anchored at both ends
    if not who then who, pct = text, "" end
    local r
    r, wait = Ask(who, "Npc")
    if not r then return false, wait end
    return l, r .. pct
end

-- The line just added: each side alone; nothing unless both checks pass. Cheapest first: could it be
-- Mastercraft's at all, then our words, then the stack (only for a line we have Ukrainian for).
local function Redo(tip, left, right)
    -- held: looked up too, put on the key's release (Put: pending); a "wait" then is no missed text
    if not ns.On() then return end
    left, right = U.Plain(left), U.Plain(right)     -- nil for a secret text: left as it is
    local missed = left and not U.originalShown and U.MissedOn() and left:find("%a%a%a")
    -- its pickpocket source row (a spell for a label): both sides, or the whole row English (Words.lua)
    local sl, sr = SpellRow(left, right)
    if sl ~= nil then
        if sl and FromMastercraft() then
            -- both sides take our font, or neither: a side that did not (or a throw) gives the left its English
            local i = tip:NumLines()
            local lf, rf = Line(tip, "Left", i), Line(tip, "Right", i)
            local ok, both = pcall(function() return Put(tip, lf, sl, left) and Put(tip, rf, sr, right) end)
            if ok and both then mate[lf], mate[rf] = rf, lf end   -- one row: switched together (also pending)
            if not (ok and both) then
                local wait = pending[tip]
                if wait and lf then wait[lf] = nil end
                if wait and rf then wait[rf] = nil end
                Back(tip, lf, sl, left)
                Back(tip, rf, sr, right)
                if not ok then error(both, 0) end     -- counted by U.SafeCall, as before
            end
        elseif not sl and not sr and missed then
            -- not on a "wait": it may be ours on the next fill
            local from = source.Get(left)
            if from == nil then from = FromMastercraft() source.Put(left, from) end
            if from then U.Missed("mastercraft", left) end
        end
        return
    end
    local maybeL, maybeR = left and Could(left), right and Could(right)
    local lone = not maybeL and ns.TipLoneFill[tip] ~= false and ns.TipLone(tip, left, Ask) or nil  -- TipLone.lua
    if not missed and not maybeL and not maybeR and not lone then return end
    if Typed(tip) then return end     -- a trade post's player and words: as typed, and never a missed text
    local l = lone or maybeL and W.Translate(left) or nil
    local r = maybeR and W.Translate(right) or nil
    if not l and not r then
        -- the stack walk only while /uadd missed is on, its answer kept by text (U.SourceMemo)
        if missed then
            local from = source.Get(left)
            if from == nil then from = FromMastercraft() source.Put(left, from) end
            if from then U.Missed("mastercraft", left) end
        end
        return
    end
    if not FromMastercraft() then return end
    local i = tip:NumLines()
    if l then Put(tip, Line(tip, "Left", i), l, left) end
    if r then Put(tip, Line(tip, "Right", i), r, right) end
end

-- For TooltipHold.lua: the records, and Settle back (a tooltip cleared, filled again or off), T.Sync, T.Restore.
local I = { changed = changed, said = said, english = english, mate = mate, pending = pending, NOFONT = NOFONT,
    CYR = CYR, Put = Put, Back = Back, Unfix = Unfix, From = FromMastercraft }
T.inner = I

-- A kept line (above) first, also with our words off: one table look for the game's other lines.
local function Add(self, a, b)
    if changed[self] then U.SafeCall(U.FontsForced, I.Settle, self, "add") end
    U.SafeCall(Redo, self, a, b)
end
local function Cleared(self) ns.TipLoneFill[self] = nil U.SafeCall(U.FontsForced, I.Settle, self, "clear") end

local function HookTip(tip)
    if type(tip) ~= "table" or hookedTip[tip] or not tip.AddLine then return end
    hookedTip[tip] = true
    hooksecurefunc(tip, "AddLine", function(self, text) Add(self, text) end)
    hooksecurefunc(tip, "AddDoubleLine", function(self, a, b) Add(self, a, b) end)
    hooksecurefunc(tip, "SetText", function(self, text) Add(self, text) end)
    if tip.HookScript then tip:HookScript("OnTooltipCleared", Cleared) end
end

function T.Install()
    for _, name in ipairs(TIPS) do HookTip(rawget(_G, name)) end
end

function T.Count() return count end
