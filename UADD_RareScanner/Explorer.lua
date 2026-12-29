-- RareScanner's Explorer window: its search box's hint and the names in its lists (lessons 9, 13, 20, 44, 56).
--   * The loot list's search box shows the game's SEARCH as its grey hint. Ours is «Пошук» (glossary ui.search)
--     while our words are wanted; held and off, the game's English, only while ours still shows (lesson 23). Only
--     the hint, never what the player types (lesson 44); the global is never written (lesson 1); a SEARCH already
--     Cyrillic (another addon's) is left as it is. The notice's Back button (BACK) and the settings window's Accept
--     button (ACCEPT, Settings.lua) go the same way.
--   * An NPC row is "[done icon ][level - ]<name>", a loot row the item's name in its quality's colour, the detail
--     panel's title the name alone. Each is read by the row's own entry (isNpc, itemID), never by its words, and
--     the name is asked from UADD.UALL.Npc / UADD.UALL.Item (ClassicUA first). Unknown: English; "not now": English,
--     asked again up to 3 times, a second apart (lesson 34). Containers (no route names objects, lesson 9) and the
--     player's own custom NPCs (lesson 13) stay English. The name in RareScanner's data is never changed.
--   * RareScanner takes each list's OnElementInitialize (and the NPC list's OnElementSelectionChanged) into a
--     closure when the Explorer first opens, so they are post-hooked at login, before that (lesson 49: under
--     U.SafeCall). A row those hooks missed (the module turned on later) is read by its button's element data when
--     Fonts.lua's walk or SetText hook sees it.
--   * Fonts.lua's Decide swaps in the same SetText call and puts our font on; no Cyrillic font took: the English
--     back (lesson 46). Held and off (Fonts.lua Sync): the English back where ours still shows.

local _, ns = ...
local U = UADD
local E = {}
ns.Explorer = E

local CYR = "[\208-\210]"
local MAX = 200                                   -- a longer name is no name
local rows = setmetatable({}, { __mode = "k" })   -- FontString -> { data = its row's entry, info = the detail title }
local lines = setmetatable({}, { __mode = "k" })  -- FontString -> { its English, ours }
local refused = setmetatable({}, { __mode = "k" })   -- FontString -> its English, when no Cyrillic font took
local tries = setmetatable({}, { __mode = "k" })     -- FontString -> { the English asked, retries left }
local pending = setmetatable({}, { __mode = "k" })
local words = setmetatable({}, { __mode = "k" })     -- FontString -> { global, glossary id, on = ours went in }
local hooked = false

local function Frame() return rawget(_G, "RSExplorerFrame") end

-- A name we may ask (lesson 25): plain, no link or colour marks, brackets, line breaks or edge spaces, no Cyrillic.
local function Askable(name)
    return type(name) == "string" and name ~= "" and #name <= MAX and not name:find("[|%[%(\n]")
        and not name:find(CYR) and not name:find("^%s") and not name:find("%s$")
end

-- (head, name, tail, is an item) of text t, read by the row's entry; nil when t is not such a row's line.
local function Split(rec, t)
    local d = rec.data
    local name = type(d) == "table" and d.name
    if not Askable(name) or #t > MAX + 40 then return nil end
    if d.isNpc and not d.custom and not d.isContainer then
        if rec.info then
            if t == name then return "", name, "", false end
            return nil
        end
        if #t < #name or t:sub(-#name) ~= name then return nil end
        local head = t:sub(1, #t - #name)
        if head == "" or head:find("^|T[^|]*|t $") or head:find("^[%d%?]+ %- $")
            or head:find("^|T[^|]*|t [%d%?]+ %- $") then
            return head, name, "", false
        end
    elseif not rec.info and d.itemID ~= nil and not d.isNpc and not d.isContainer then
        if #t == #name + 12 and t:sub(1, 10):find("^|c%x%x%x%x%x%x%x%x$") and t:sub(11, -3) == name
            and t:sub(-2) == "|r" then
            return t:sub(1, 10), name, "|r", true
        end
    end
end

-- The sources' name, or nil and "not now" (lessons 20, 25).
local function Ask(item, name)
    local uall = U.UALL
    local route = uall and (item and uall.Item or uall.Npc)
    if type(route) ~= "function" then return nil end
    local uk, wait = route(name)
    if type(uk) == "string" and uk ~= "" and uk:find(CYR) and not uk:find("|", 1, true) then return uk end
    return nil, wait == true
end

-- The entry of fs's row: kept from our hooks, else its button's element data (a row our hooks missed).
local function Rec(fs)
    local rec = rows[fs]
    if rec then return rec end
    local p = U.ParentOf(fs)
    if not p or rawget(p, "Name") ~= fs or type(p.GetElementData) ~= "function" then
        return nil
    end
    local okd, d = pcall(p.GetElementData, p)
    if okd and type(d) == "table" then return { data = d } end
end

-- "Not now": Decide again in a second while the same English shows, at most 3 times (never kept, lesson 34).
local function Later(fs, t)
    local try = tries[fs]
    if not try or try[1] ~= t then try = { t, 3 } tries[fs] = try end
    if try[2] <= 0 or pending[fs] then return end
    C_Timer.After(1, function()
        pending[fs] = nil
        local ok, now = pcall(fs.GetText, fs)
        if ok and U.Plain(now) == t and ns.WordsWanted() then U.SafeCall(ns.Fonts.Decide, fs) end
    end)
    pending[fs] = true                            -- only once After took it
    try[2] = try[2] - 1
end

-- fs just got text t: when it is a row's name we have, ours goes in (true: its SetText ran Decide again).
local function Swap(fs, t)
    local line = lines[fs]
    if line and t == line[2] then return false end           -- ours, just set
    if line and t ~= line[1] then lines[fs] = nil end         -- the row shows another entry now
    if refused[fs] == t or not ns.WordsWanted() then return false end
    if #t > MAX + 40 or t:find(CYR) then return false end      -- no row line (Split): before Rec's GetParent (lesson 12)
    local rec = Rec(fs)
    if not rec then return false end
    local head, name, tail, item = Split(rec, t)
    if not head then return false end
    local uk, wait = Ask(item, name)
    if not uk then
        if wait then Later(fs, t) end
        return false
    end
    lines[fs], refused[fs], tries[fs] = { t, head .. uk .. tail }, nil, nil
    fs:SetText(lines[fs][2])
    if not U.IsCyrFont((fs:GetFont())) then                  -- no Cyrillic font took: its English (lesson 46)
        lines[fs], refused[fs] = nil, t
        fs:SetText(t)
    end
    return true
end

-- Never throws: an error of ours leaves the line as RareScanner drew it (a plain pcall, lesson 19). A SetText under
-- ours may draw our line, then throw (lesson 26): what shows decides, so our line gets our font.
function E.Swap(fs, t)
    local ok, done = pcall(Swap, fs, t)
    if ok then return done == true end
    U.ReportError(done) U.Fault("rarescanner", done)
    local line, okr, now = lines[fs], pcall(fs.GetText, fs)
    now = okr and U.Plain(now)
    if not (line and now == line[2]) then return false end
    U.SafeCall(ns.Fonts.Decide, fs)
    return true
end

-- Held or off: RareScanner's English back, only where ours still shows.
function E.Back()
    if ns.WordsWanted() then return end
    for fs, line in pairs(lines) do
        if fs:GetText() == line[2] then fs:SetText(line[1]) end
    end
end

-- A label of the game's own word (the search box's hint, a Back or Accept button): ours while wanted, the game's
-- English held and off (only while ours shows). Its English comes from the global it was drawn from, never from ours:
-- RareScanner has other words with the same Ukrainian (lesson 23).
local function Word(fs, w, wanted)
    local en, uk = rawget(_G, w.global), U.Glossary and U.Glossary.Text and U.Glossary.Text(w.id)
    if type(en) ~= "string" or en == "" or en:find(CYR) or type(uk) ~= "string" or uk == "" then return end
    local t = U.Plain(fs:GetText())
    if wanted and t == en then
        w.on = true
        ns.Fonts.Hook(fs)                                    -- its SetText decides our font from now on
        fs:SetText(uk)
        if not U.IsCyrFont((fs:GetFont())) then fs:SetText(en) end   -- no Cyrillic font took (lesson 46)
    elseif not wanted and t == uk and w.on then
        fs:SetText(en)
    end
end

-- Label fs shows the game's `global` (glossary word `id`): kept, and as it should be now. Settings.lua calls it too.
function E.Game(fs, global, id)
    if type(fs) ~= "table" or not fs.GetText then return end
    words[fs] = words[fs] or { global = global, id = id }
    Word(fs, words[fs], ns.WordsWanted())
end

local function At(...)                                       -- the Explorer's part by its names, or nil
    local f = Frame()
    for i = 1, select("#", ...) do f = type(f) == "table" and rawget(f, (select(i, ...))) or nil end
    return type(f) == "table" and f or nil
end
local function Hint() E.Game(At("RareLoot", "SearchBox", "Instructions"), "SEARCH", "ui.search") end

-- The notice's Back button gets its word at each scan started again (a button's SetText runs no setter of its label).
local function BackButton()
    local b = At("ScanRequired", "BackButton")
    if not b or type(b.SetText) ~= "function" then return end
    hooksecurefunc(b, "SetText", function(self)                -- off too: only noted, for the next on
        U.SafeCall(function() E.Game(self:GetFontString(), "BACK", "ui.back") end)
    end)
end

-- Fonts.lua Sync: after the words changed (hold key, on, off).
function E.Sync()
    U.SafeCall(E.Back)
    U.SafeCall(Hint)
    for fs, w in pairs(words) do U.SafeCall(Word, fs, w, ns.WordsWanted()) end
end

local function Row(fs, info, data)
    if type(fs) ~= "table" or not fs.GetText or type(data) ~= "table" then return end
    rows[fs] = { data = data, info = info }
    ns.Fonts.Hook(fs)                                        -- hooked once; decides now (Fonts.lua Decide)
end

local function Info(data)
    local f = Frame()
    local info = type(f) == "table" and rawget(f, "RareInfo")
    Row(type(info) == "table" and rawget(info, "Name"), true, data)
end

-- Post-hooks on its lists, at login (install only while on, lesson 37). Each body under U.SafeCall (lesson 49).
function E.Install()
    local f = Frame()
    if hooked or type(f) ~= "table" then return end
    hooked = true
    U.SafeCall(BackButton)
    for _, key in ipairs({ "RareNPCList", "RareLoot" }) do
        local list = rawget(f, key)
        if type(list) == "table" and type(list.OnElementInitialize) == "function" then
            hooksecurefunc(list, "OnElementInitialize", function(_, element, data)
                U.SafeCall(Row, type(element) == "table" and rawget(element, "Name"), false, data)
            end)
        end
    end
    local list = rawget(f, "RareNPCList")
    if type(list) == "table" and type(list.OnElementSelectionChanged) == "function" then
        hooksecurefunc(list, "OnElementSelectionChanged", function(_, data, selected)
            if selected then U.SafeCall(Info, data) end
        end)
    end
end
