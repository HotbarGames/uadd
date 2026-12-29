-- UADD: what an addon prints from its OWN word table that a module filled with ours, while the chat's font surely has no
-- Ukrainian letters (docs/LESSONS18.md lesson 114).
--
-- Such a line is built by the addon (print(L["..."])), so neither U.ChatHook nor U.PrintHook sees it, and a printed line
-- is boxes for good. So its source is asked: the keys the addon prints (ns.chatKeys, each module's ChatKeys.lua, made by
-- tools/make_chat_keys.py) hold the addon's English while U.ChatBad(), ours again when the font can draw them. No line
-- in the chat is touched, nothing is written to a chat window, every other key stays ours.
--   * U.ChatTable(ns, o) wraps the module's own functions that put ours in and out (o.wrap). Around each one ours goes
--     back first, so the module finds its table as it left it; after it, a printed key that has ours now is noted with
--     the value that was there before. Off, the hold key and the addon's own language are the module's, as ever.
--   * A value is changed only while it is still ours (or still the English we put): what the addon wrote stays.
--   * The font is looked at when a chat window gets one, and when the font OBJECT it follows gets one, or an object that
--     one follows (that calls nothing on the window): a post-hook on their setters, it only looks. Twice a second, as
--     the net, for a client that does not run the hook on an object: only there a line can be the old one that long.
--   * Plain table writes: safe in combat and in an instance.
-- A word already inside a text the addon keeps for later (a queue) is the module's: UADD_TellMeWhen/ChatLines.lua.
-- A text an addon SENDS never depends on this player's font (lesson 113): such a key is not switched ("sent").

local U = UADD
local CYR, POLL = "[\208\209\210][\128-\191]", 0.5
local tables, ticker = {}, nil

local function Lacks(frame) return type(frame) == "table" and not U.ChatDraws(frame, "ґ") end

-- true: the main chat window surely cannot draw Ukrainian (one answer for all parts of a line). all: or any other chat
-- window, for an addon that prints to the picked one or to several.
function U.ChatBad(all)
    if Lacks(rawget(_G, "DEFAULT_CHAT_FRAME")) then return true end
    if not all then return false end
    for i = 1, tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10 do
        if Lacks(rawget(_G, "ChatFrame" .. i)) then return true end
    end
    return Lacks(rawget(_G, "SELECTED_CHAT_FRAME"))
end

local function Look(C, bad)
    if not C.Any() then return end                       -- nothing of ours in it: no look at a font
    local all = C.all and 2 or 1
    if bad[all] == nil then bad[all] = U.ChatBad(C.all) end
    if bad[all] ~= C.bad then C.Show(bad[all]) end
end
local function Looks(bad)
    while bad.at < #tables do
        bad.at = bad.at + 1
        Look(tables[bad.at], bad)
    end
end
local function Tick()                                    -- one that fails stops no other: the rest go on under a new guard
    local bad = { at = 0 }
    while bad.at < #tables do U.SafeCall(Looks, bad) end
end
U.ChatTableTick = Tick                                   -- a font sweep (FontObject.lua) and the checks

-- After a setter of a window, or of a font object it follows, in the same call. Never a write to either (the game's own
-- objects are among them, lessons 19 and 47): a post-hook only looks. Each window and object is hooked once.
local SETTERS, DEEP = { "SetFont", "SetFontObject", "CopyFontObject" }, 5
local hooked, looking = setmetatable({}, { __mode = "k" }), false
local follows = setmetatable({}, { __mode = "kv" })      -- window -> the object it followed at the last look
local Chain
local function OnFont(o)
    if looking then return end
    looking = true
    pcall(Chain, o)                                      -- it may follow another object now
    U.SafeCall(Tick)
    looking = false
end
local function Hook(o)
    if hooked[o] then return end
    hooked[o] = true
    for _, m in ipairs(SETTERS) do
        if type(o[m]) == "function" then hooksecurefunc(o, m, OnFont) end
    end
end
local function Up(o)
    local up = o.GetFontObject and o:GetFontObject()
    if type(up) == "string" then up = rawget(_G, up) end
    return type(up) == "table" and up or nil
end
function Chain(o)                                        -- the objects above it; DEEP ends a chain that loops, too
    for _ = 1, DEEP do
        o = Up(o)
        if not o then return end
        Hook(o)
    end
end
local function Window(frame)
    if type(frame) ~= "table" then return end
    Hook(frame)
    local o = Up(frame)
    if o ~= follows[frame] then follows[frame] = o Chain(frame) end
end
local function HookMain()                                -- cheap: another addon can put its own window there any time
    local main, picked = rawget(_G, "DEFAULT_CHAT_FRAME"), rawget(_G, "SELECTED_CHAT_FRAME")
    pcall(Window, main)
    if picked ~= main then pcall(Window, picked) end
end
local function HookAll()
    HookMain()
    for i = 1, tonumber(rawget(_G, "NUM_CHAT_WINDOWS")) or 10 do pcall(Window, rawget(_G, "ChatFrame" .. i)) end
end

local function Watch()
    if ticker or not (C_Timer and C_Timer.NewTicker) then return end
    HookAll()
    ticker = C_Timer.NewTicker(POLL, function() HookMain() Tick() end)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("UPDATE_CHAT_WINDOWS")
    ev:SetScript("OnEvent", function() HookAll() Tick() end)
end

-- o.table() -> the addon's word table; o.wrap = { { t, "SwapIn", "SwapOut" }, .. }; o.hash: ns.chatKeys holds hashes of
-- the keys; o.through: a word of ours may come from the table's metatable; o.all: see U.ChatBad; o.changed(): after a turn.
-- o.known = { ours = key -> our word, english(key), count() }: the module can say what it put in, so in a chat that draws
-- ours nothing is noted at each swap (the hold key's release: one look at the fonts); the keys are read at a turn.
function U.ChatTable(ns, o)
    local keys = ns.chatKeys or {}
    local C, live, id, list = { all = o.all, bad = false }, {}, {}, {}   -- live: key -> { table, ours, its English }
    local busy, before, known, unread = false, nil, o.known, false       -- unread: `live` is made at the next turn
    ns.ChatTable = C

    if not o.hash then
        for k, how in pairs(keys) do if how == true then list[#list + 1] = k end end
    end
    local function Learn(L)
        if not o.hash then return end
        for k in pairs(L) do
            if id[k] == nil then
                id[k] = type(k) == "string" and keys[U.Hash(k)] == true
                if id[k] then list[#list + 1] = k end
            end
        end
    end
    local function Cyr(v) return type(v) == "string" and v:find(CYR) ~= nil end
    -- Ours for a key, in the table or through its metatable.
    local function Ours(L, k)
        local v = rawget(L, k)
        if v == nil and o.through then v = L[k] end
        return Cyr(v)
    end

    local function Read()                                -- o.known: the printed keys that hold the module's word now
        if not unread then return end
        unread = false
        local L = o.table()
        for i = 1, type(L) == "table" and #list or 0 do
            local k = list[i]
            local now, en = rawget(L, k), known.english(k)
            if en and Cyr(now) and now == known.ours[k] then live[k] = { L, now, en } end
        end
    end

    -- bad: the printed keys show the English, else ours. Not while the module's own function runs: After asks anew.
    function C.Show(bad)
        if busy then return end
        Read()
        local turned = bad ~= C.bad
        C.bad = bad
        for k, e in pairs(live) do
            local L, from, to = e[1], e[3], e[2]             -- e[2] is nil for a word from the metatable
            if bad then from, to = to, from end
            if rawget(L, k) == from then rawset(L, k, to) end
        end
        if turned and o.changed then U.SafeCall(o.changed) end
    end
    function C.Any()
        if unread then return known.count() > 0 end
        return next(live) ~= nil
    end
    function C.Count() Read() local n = 0 for _ in pairs(live) do n = n + 1 end return n end

    local function Before()
        for k, e in pairs(live) do if rawget(e[1], k) == e[3] then rawset(e[1], k, e[2]) end end
        local L = o.table()
        before = nil
        if known or type(L) ~= "table" then return end
        Learn(L)
        before = { L = L }
        for i = 1, #list do before[i] = rawget(L, list[i]) end
    end
    local function After()
        if known then
            wipe(live)
            unread = true
            local bad = U.ChatBad(o.all)
            if bad or C.bad then C.Show(bad) end
            return
        end
        local was, L = before, o.table()
        before = nil
        if type(L) ~= "table" then wipe(live) return end
        Learn(L)
        for i = 1, #list do
            local k = list[i]
            local e, now, had = live[k], rawget(L, k), was and was.L == L and was[i]
            if not Ours(L, k) then live[k] = nil
            elseif not (e and e[1] == L and e[2] == now) then
                live[k] = nil
                if had == nil then had = k end           -- nothing there: the table gives the key itself
                if had then live[k] = { L, now, had } end
            end
        end
        C.Show(U.ChatBad(o.all))
    end
    local function Done(ok, ...)
        busy = false
        U.SafeCall(After)
        if not ok then error((...), 0) end               -- the module's own error, as without us
        return ...
    end
    for _, w in ipairs(o.wrap) do
        for i = 2, #w do
            local t, name = w[1], w[i]
            local fn = t[name]
            t[name] = function(...)
                if busy then return fn(...) end
                busy = true
                U.SafeCall(Before)
                return Done(pcall(fn, ...))
            end
        end
    end
    tables[#tables + 1] = C
    Watch()
    return C
end

-- One function of an addon's own that prints a text the table cannot switch (a title it also sends, a word its windows
-- show in their lines): while the chat is bad it runs as around(the addon's function, ...). get() -> the addon's table.
-- Stop gives the function back; under another addon's wrap ours stays and passes through, and is not put on again
-- (lesson 85).
function U.ChatCall(get, name, around)
    local P, theirs, on, under = {}, nil, false, false
    local function ours(...)
        if on and U.ChatBad() then return around(theirs, ...) end
        return theirs(...)
    end
    function P.Start()
        local t = get()
        if type(t) ~= "table" then return end
        on = true
        if t[name] == ours or under or type(t[name]) ~= "function" then return end
        theirs = t[name]
        t[name] = ours
    end
    function P.Stop()
        if not on then return end                        -- a second Stop: ours is off already, nobody's wrap is over it
        local t = get()
        on = false
        if type(t) ~= "table" or not theirs then return end
        if t[name] == ours then t[name], under = theirs, false else under = true end
    end
    return P
end
