-- UADD - Wuber: what leaves the screen stays English: whispers, group lines, shared lines, the alert character, the
-- saved block reasons and the reports the player copies out.
--
-- These wraps are guards. They go in before any word of ours, all of them or none (ns.SendsMissing: with one missing in
-- a new Wuber the module stays out). Once in, they stay until the /reload: Wuber keeps texts it read while we were on
-- (the month's name in an open story, the big button's title) and may send one after off.
--
-- A player's name or typed text may be equal to a word of ours («Тінь»), so nothing here is judged by its words. A line
-- is made by Wuber in English; the values it may have kept in our words are turned first, each by the field or slot it
-- stands in. What is Cyrillic after that is a player's and goes as it is. No line is dropped.

local _, ns = ...

local type, pcall, tostring, ipairs, setmetatable = type, pcall, tostring, ipairs, setmetatable
local select, unpack = select, unpack
local sub, gsub, match = string.sub, string.gsub, string.match

-- A text that is ours for sure (its caller took it from our words), in English.
local function English(text)
    if type(text) ~= "string" or not ns.Cyr(text) then return text end
    return ns.English(text, nil, true)
end

-- Is this whole text one we made? (A line made on hold is remembered too, but it is English.)
local function Made(text)
    local s = ns.Source(text)
    return s ~= nil and not (type(s) == "table" and s.field)
end

-- ── The alert character ───────────────────────────────────────────────────────────────────────
--
-- Drive/Bell.lua puts "Name: " before the text and cuts it by bytes (100 of our letters) before it calls DR.Ring, so
-- there is no way back from what Ring gets. The whole text is in the event that rings, or on the big button: W.Fire
-- notes it, and the line is made again from its English. The driver's own window gets the event as it was.

local depth, events, texts, notes = 0, {}, {}, {}

local function Told(ok, ...)
    texts[depth], notes[depth] = nil, nil
    depth = depth - 1
    if not ok then error((...), 0) end
    return true, ...
end

local function Fire(orig, name, ...)
    local a, b, _, d = ...
    depth = depth + 1
    events[depth] = name
    if name == "DRIVE_ALERT" then
        texts[depth], notes[depth] = a, "Wuber alert (" .. tostring(b or "info") .. ")"
    elseif name == "DRIVE_BALLER" then
        texts[depth], notes[depth] = d, tostring(a) .. " went BALLER: +5g"      -- Bell's own words without a line
    end
    return Told(pcall(orig, name, ...))
end

-- The English of an alert or a title, or nil: some Cyrillic in it is neither a name in its slot nor known to us.
local function Sent(text)
    if ns.Named(text) then return text end                        -- made on hold or after off: English already
    local en = ns.English(text, nil, true)
    return en and ns.Named(en) and en or nil
end

-- What Bell puts before the text: the driver's own name.
local function Head(line)
    local me = ns.W.Full(ns.W.Me()) .. ": "
    return sub(line, 1, #me) == me and me or match(line, "^[^:]-: ") or ""
end

local TITLE = 120                         -- Bell's planRing cuts the title so before it rings
local function Rung(line)
    if type(line) ~= "string" or not ns.Cyr(line) then return line end
    local event = depth > 0 and events[depth] or nil
    if event == "DRIVE" then              -- Bell's planRing: a click waits on the big button
        local button = ns.W.Drive.button
        local plan = type(button) == "table" and button.plan
        local title = type(plan) == "table" and plan.title
        if type(title) ~= "string" or not ns.Cyr(title) then return line end
        title = Sent(title) or "the big button has a click for you"
        title = gsub(gsub(title, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
        return Head(line) .. ns.W.Clean(title, TITLE)
    end
    if event == "DRIVE_ALERT" or event == "DRIVE_BALLER" then
        local text = texts[depth]
        if type(text) ~= "string" or not ns.Cyr(text) then return line end
        return Head(line) .. (Sent(text) or notes[depth])
    end
    -- Bell's other lines are English in its code, with players' names and words in them
    if Made(line) then return Sent(line) or "Wuber alert" end
    return line
end

local function Ring(orig, line, ...)
    local ok, en = pcall(Rung, line)
    if not ok then
        ns.Fail(en)
        en = "Wuber alert"
    end
    return true, orig(en, ...)
end

-- ── Names the player hides while streaming ────────────────────────────────────────────────────

-- "Водій 1": Wuber makes it once and keeps it for the session. In a line for others, and after off, it is English.
local function ShowName(orig, ...)
    local text = orig(...)
    if type(text) == "string" and (ns.state.deep > 0 or not ns.state.on) and ns.Cyr(text) then
        local en = ns.Alias(text)
        if en then
            ns.W.streamAlias.shown[en] = true      -- Wuber may ask for the name of what it drew
            text = en
        end
    end
    return true, text
end

-- ── Whispers and group lines ──────────────────────────────────────────────────────────────────

local function Yes() return true, true end                       -- DR.WritesEnglish: all of Wuber's own guards

-- Every line DR.SaidLf is asked for in Wuber 2.9.29. Their slots hold a rider's name, a place by its English name, or
-- money: nothing of ours.
local SAID = {
    ["Summoning the next rider, please click the portal!"] = true,            -- Drive/Cast.lua:222
    ["Summoning %s, please click the portal!"] = true,                        -- Drive/Cast.lua:228: the rider
    ["Summoning"] = true,                                                     -- Drive/Cast.lua:237: short line
    ["Summoning %s"] = true,                                                  -- Drive/Cast.lua:241: the rider
    ["%s and %s"] = true,                                                     -- Drive/Chat.lua:426: the crew's places
    ["I'm in %s and can summon you here. Whisper me \"summon %s\"."] = true,  -- Drive/AutoReply.lua:236: places
    ["Deal: I'm in %s and can summon you here for %s. Whisper me \"summon %s\"."] = true,   -- :246: places, money
}

local function Back(was, ok, ...)
    ns.asis = was
    if not ok then error((...), 0) end
    return true, ...
end

local function Said(orig, key, ...)
    if SAID[key] then
        local was = ns.asis
        ns.asis = key
        return Back(was, pcall(ns.InEnglish, orig, key, ...))
    end
    -- a line of a newer Wuber: a value that is a text of ours is turned
    local n, args = select("#", ...), { ... }
    for i = 1, n do args[i] = English(args[i]) or args[i] end
    return true, ns.InEnglish(orig, key, unpack(args, 1, n))
end

-- ── Saved block reasons ───────────────────────────────────────────────────────────────────────

-- The reason is saved, told to the crew and compared. Ours comes only from Wuber's own scroll blocks (Drive/ScrollHop
-- .lua:259, 282; UI/Driver/Draw.lua:826, 851), and only they pass auto = false. A typed one comes with no auto at all.
local function Block(orig, name, reason, remote, at, auto, ...)
    if auto == false then reason = English(reason) or reason end
    return true, orig(name, reason, remote, at, auto, ...)
end

-- ── Shared lines ──────────────────────────────────────────────────────────────────────────────

-- The ride as the page has it (UI/Kit.lua rideView): with no place or driver known it holds Wuber's words for them.
local function Flex(orig, rv, ...)
    if type(rv) == "table" then
        local T, raw, own = ns.T, type(rv.raw) == "table" and rv.raw or {}, nil
        local function Put(field, en)
            if not en then return end
            own = own or setmetatable({}, { __index = rv })
            own[field] = en
        end
        if raw.dest == nil and rv.dest == T["your destination"] then Put("dest", "your destination") end
        if type(rv.summoner) == "string" then Put("summoner", ns.Alias(rv.summoner)) end
        if type(rv.short) == "string" then
            Put("short", ns.Alias(rv.short))
            if raw.driver == nil and ns.Cyr(rv.short) and rv.short == ns.W.Short(T["your driver"]) then
                Put("short", ns.W.Short("your driver"))
            end
        end
        rv = own or rv
    end
    return true, (ns.InEnglish(orig, rv, ...))
end

-- "My October on Wuber": the month's name was kept in our words. With no English for it Wuber writes "My month".
local function Month(orig, r, ...)
    if type(r) == "table" and type(r.name) == "string" and ns.Cyr(r.name) then
        local copy = {}
        for k, v in pairs(r) do copy[k] = v end
        copy.name = English(r.name)
        r = copy
    end
    return true, (ns.InEnglish(orig, r, ...))
end

-- The share button's macro: the line function of any page runs here, in English. Pages keep their lines made by the two
-- functions above; a line of ours that a page kept whole is turned.
local function Macro(orig, ...)
    local macro, line = ns.InEnglish(orig, ...)
    if type(macro) == "string" and type(line) == "string" and ns.Cyr(line) and Made(line)
        and sub(macro, -#line) == line then
        local en = English(line)
        if not en then return true, nil end   -- nothing to share, as Wuber says it
        return true, sub(macro, 1, #macro - #line) .. en, en
    end
    return true, macro, line
end

local function Report(orig, ...) return true, ns.InFullEnglish(orig, ...) end

-- ── All of them, or none ──────────────────────────────────────────────────────────────────────

-- where the function lives, its name, ours, how (Fields.lua)
local GUARDS = {
    { "W", "Fire", Fire },
    { "W", "ShowName", ShowName },
    { "W.Drive", "WritesEnglish", Yes },
    { "W.Drive", "SaidLf", Said, "many" },
    { "W.Drive", "Ring", Ring },
    { "W.Drive", "Blacklist", Block, "many" },
    { "W.UI", "FlexText", Flex },
    { "W.UI.Share", "Macro", Macro, "many" },
    { "W.UI.Bug", "ImproveReport", Report },
    { "W.UI.Bug", "NetReport", Report },
    { "UI.Rider.Wrapped", "ShareText", Month },
}

local function Owner(where)
    local W = ns.W
    local UI = type(W.UI) == "table" and W.UI or {}
    if where == "W" then return W end
    if where == "W.Drive" then return W.Drive end
    if where == "W.UI" then return W.UI end
    if where == "W.UI.Share" then return UI.Share end
    if where == "W.UI.Bug" then return UI.Bug end
    return ns.Mod(where)
end

-- The first send function this Wuber does not have where we know it ("W.Drive.Ring"), or nil: all are there.
function ns.SendsMissing()
    for _, g in ipairs(GUARDS) do
        local owner = Owner(g[1])
        if type(owner) ~= "table" or type(owner[g[2]]) ~= "function" then return g[1] .. "." .. g[2] end
    end
    return nil
end

-- Before any word of ours. An error takes everything out again (Module.lua Enter).
function ns.SendsIn()
    for _, g in ipairs(GUARDS) do
        if not ns.Field(Owner(g[1]), g[2], g[3], g[4], "guard") then
            error("Wuber has no " .. g[1] .. "." .. g[2] .. " to guard", 0)
        end
    end
end
