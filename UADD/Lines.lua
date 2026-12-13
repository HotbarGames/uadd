-- UADD: our words on the tooltip lines and chat lines one addon adds, each line whole (UADD/Words.lua).
-- Shared by the modules that find whole lines (UADD_WhatsTraining; UADD_Mastercraft keeps its own copy).
--
-- U.TipLines(o) -> { Install, Restore, Count }. o.tips: the game's tooltips (by name) the addon adds
-- lines to; o.own: the addon's own tooltip frames (by name), where every line is the addon's; o.from: a
-- pattern its files match in debugstack ("AddOns[/\\]WhatsTraining[/\\]"); o.words (U.NewWords);
-- o.wanted(): our words now?; o.missed: the U.Missed key; o.memo: the module's words table when
-- o.words.Maybe(s) depends only on s and those words: its answers are kept (U.MemoMaybe, UADD/Memo.lua).
--   * Post-hooks on AddLine, AddDoubleLine and SetText. A line changes only when we have Ukrainian for
--     it and (on the game's tooltips) the call came from the addon's code: the stack is looked at only
--     then, so a line of the game or another addon that reads the same stays as it is.
--   * That line gets UADD's Cyrillic font at its size (read back, lesson 2); the tooltip's own font object
--     comes back when it is cleared (U.FontBack, lesson 18). No Cyrillic font: the line stays English.
--   * Off or the hold key: new lines stay English (a tooltip already shown changes when shown again).
--
-- U.ChatHook(o): the one wrap of the main chat window's AddMessage, shared by every module (below).
-- U.ChatLines(o) -> { Install, Restore, Count, Active }, on U.ChatHook. A line changes when it starts with
-- o.prefix (kept, the rest translated) or, with no prefix, when the call came from o.from and we have
-- Ukrainian for the whole line. The cheap tests come first: the game's and other addons' lines never reach
-- Translate or its cache (lesson 12).

local U = UADD
local CYR, C = "[\208-\210]", U.PerfN or {}  -- C: call counts for /uadd cpu (UADD/Perf.lua)

function U.TipLines(o)
    local T, W, WHO, spent = {}, o.words, "tip line " .. tostring(type(o.missed) == "string" and o.missed or o.from), 0   -- Perf.lua tipMs
    local changed, hookedTip, own, count = {}, {}, {}, 0
    local said = setmetatable({}, { __mode = "k" })     -- line -> the Ukrainian we put on it

    local function Line(tip, side, i)
        local name = tip.GetName and tip:GetName()
        return name and _G[name .. "Text" .. side .. i] or nil
    end

    local function Put(tip, fs, uk)
        if not fs or not U.Plain(uk) then return end
        if not uk:find(CYR) then fs:SetText(uk) return end
        -- A game line: our Cyrillic font OBJECT, never a file by hand (it pins the line, lesson 18). Saved
        -- before ours goes on (lesson 32), read back (lesson 2); no take: its object back, the line stays English.
        -- A line that keeps a file set by hand over any object (an addon's own tooltip) gets ours by hand
        -- (U.CyrOnOwn, lesson 44), and U.FontBack puts that file back.
        changed[tip] = changed[tip] or {}
        local was = changed[tip][fs] or U.SaveFont(fs)
        if not U.IsCyrFont((fs:GetFont())) and not U.CyrOnLocked(fs) and not U.CyrOnOwn(fs, was) then
            if not changed[tip][fs] then pcall(U.FontBack, fs, was) end
            return
        end
        changed[tip][fs], uk = was, U.TipFix and U.TipFix(fs, uk, o.missed) or uk   -- (a)+(c), no switch (Hooks.lua)
        fs:SetText(uk) said[fs] = uk
        count = count + 1
    end

    -- On the game's tooltips every line of the game passes here: the source comes before any translate
    -- work (lesson 12). Cheapest first: could it be ours at all (no lookup, no cache growth), then our
    -- words, then the stack (a template can match a unit's name that has no Ukrainian: no stack look then).
    -- Words with no Maybe: no line of the game's tooltips is tried (the worst is an English line; never
    -- every line of the game sent to Translate). The addon's own tooltips are tried as they are.
    local Maybe = W.Maybe or function() return false end
    if o.memo then Maybe, T.Memo = U.MemoMaybe(o.memo, Maybe) end     -- kept by text (lesson 53)
    local source, Miss = U.SourceMemo(), U.TipMissed(o)    -- Miss: the missed note (UADD/TipMissed.lua)
    -- the stack's answer for this text, kept (U.SourceMemo): no debugstack per line on each refill. sure: a write of
    -- ours follows (a wait asked again), so only a kept "not the addon's" counts; else the stack now (lesson 53).
    local function Addons(st, left, mine, sure)         -- st: the call's shared stack read (U.TipStack, TipWait.lua)
        local from = mine or source.Get(left)
        if from == nil or (sure and from and not mine) then from = st.CalledFrom(o.from) source.Put(left, from) end
        return from
    end
    -- A side that waited for a game name (W.Waited) is no miss: asked again later (U.TipWait, UADD/TipWait.lua).
    local Waited = W.Waited or function() return false end
    local wait = U.TipWait(o, W, Line, Put, Waited)
    local Later = wait.Later

    local function Redo(tip, left, right, st)
        if not o.wanted() then return end
        left, right = U.Plain(left), U.Plain(right)     -- nil for a secret text: left as it is
        local mine = own[tip]
        local missed = left and U.MissedOn() and left:find("%a%a%a")
        local tryL = left and (mine or Maybe(left))
        local tryR = right and (mine or Maybe(right))
        if not tryL and not tryR and not missed then return end
        local l = tryL and W.Translate(left) or nil
        local wl = tryL and not l and Waited()
        local r = tryR and W.Translate(right) or nil
        local wr = tryR and not r and Waited()
        if not l and not r then
            if (wl or wr) and Addons(st, left or right, mine, true) then
                Later(tip, tip:NumLines(), wl and left or nil, wr and right or nil)
            end
            if missed and not wl then Miss(tip, left, mine, st) end   -- a real miss, also beside a wait
            return
        end
        if not mine and not st.CalledFrom(o.from) then return end
        local i = tip:NumLines()
        if l then Put(tip, Line(tip, "Left", i), l) end
        if r then Put(tip, Line(tip, "Right", i), r) end
        if wl or wr then Later(tip, i, wl and left or nil, wr and right or nil) end
    end

    -- Its font object back (U.CyrUnfix: never a pinned file, lesson 18). The font follows the text: FontBack keeps
    -- ours on a shown line that still shows Cyrillic, and then the record stays until ours is off. how:
    -- "clear": the tooltip was cleared, so no line of it is drawn (the client hides them): a line that still
    -- holds our words is emptied first, and its object goes back whether the line is hidden yet or not.
    -- "add": a line added to the tooltip (filled again): a kept line that shows no Cyrillic now gets its own back.
    -- "off": every line; one that still shows our Ukrainian keeps ours until it is cleared or shows English.
    local function Settle(tip, how)
        local list = changed[tip]
        if not list then return end
        for fs in pairs(list) do
            local ok, t = pcall(fs.GetText, fs)
            t = ok and U.Plain(t) or nil
            if how == "clear" and t ~= nil and t == said[fs] then pcall(fs.SetText, fs, "") t = "" end
            if how ~= "add" or not (t and t:find(CYR)) then U.CyrUnfix(fs, list) end
            if not list[fs] then said[fs] = nil end
        end
        if next(list) == nil then changed[tip] = nil end
    end

    local function HookTip(tip, mine)
        if type(tip) ~= "table" or not tip.AddLine then return end
        if mine then own[tip] = true end
        if hookedTip[tip] then return end
        hookedTip[tip] = true
        U.SafeCall(U.TipFills, tip)                     -- the missed note's fill hooks (UADD/TipMissed.lua)
        local st, S = U.TipStack(tip)                   -- its numbering hooks go on before ours (UADD/TipWait.lua)
        -- A kept line (above) first, also with our words off: one table look for the game's other lines.
        -- "add" and "clear" are forced (FontObject.lua): also while the key is held the line is the game's again.
        local function Adder(m) return function(self, a, b)     -- the hook itself (one call a line); AddLine's b: r
            local clock, t0 if C.on then C.tip = (C.tip or 0) + 1 clock = rawget(_G, "debugprofilestop") t0 = clock and clock() end
            local s = S.on and st.Turn(m) or U          -- the shared read only while missed is on (S.on: TipWait.lua)
            if changed[self] then U.SafeCall(U.FontsForced, Settle, self, "add") end
            U.SafeCall(Redo, self, a, b, s)
            if t0 then spent = spent + (clock() - t0) end   -- summed: noted once a fill, at its clear (never per line)
        end end
        hooksecurefunc(tip, "AddLine", Adder("AddLine"))           -- AddLine, SetText: b is a colour (U.Plain: nil)
        hooksecurefunc(tip, "AddDoubleLine", Adder("AddDoubleLine"))
        hooksecurefunc(tip, "SetText", Adder("SetText"))
        if tip.HookScript then
            tip:HookScript("OnTooltipCleared", function(self)
                wait.Drop(self) if spent > 0 and U.PerfNote then U.PerfNote("tipMs", spent, WHO) spent = 0 end   -- one fill's time
                U.SafeCall(U.FontsForced, Settle, self, "clear")
            end)
        end
    end

    -- Again after login and when the addon's windows show: its own tooltips can be made late.
    function T.Install()
        for _, name in ipairs(o.tips or {}) do HookTip(rawget(_G, name), false) end
        for _, name in ipairs(o.own or {}) do HookTip(rawget(_G, name), true) end
    end
    function T.Restore()
        wait.Reset()
        for tip in pairs(changed) do Settle(tip, "off") end
    end
    function T.Count() return count end
    return T
end
-- U.ChatHook(o) -> { Start, Stop, Active, Count }: the one wrap of the main chat window's AddMessage that
-- every module shares (lesson 35). A chat line reaches o.line(msg) only when a cheap test says it may be
-- ours: one of o.marks (a string at byte 1, or { text, at }) is there, or o.maybe(msg) is true (no Translate
-- in it). o.line returns the new line, or nil / msg to leave it. Every chat line of the game passes here
-- (a BG floods it): a byte and a plain compare per mark, nothing else for a line that is not ours.
--   * Each o.line runs under U.SafeCall: an error is reported and counted (lesson 19), the line goes on as it
--     came. A line is passed on exactly once, also when our code fails; a line our own report prints is
--     passed through as it is.
--   * The wrap goes on with the first Start and comes off when no hook is on and nobody wrapped after us
--     (otherwise it stays in their chain and lets every line through as it is).
--   * In an instance (a BG) the wrap is off: the field we set taints the game's chat path, and there every
--     line is secret, so the game's own compares throw "tainted by UADD". Our lines stay English there. It
--     goes on again outside (PLAYER_ENTERING_WORLD, ZONE_CHANGED_NEW_AREA). Wrapped after us: we pass all.
local hooks, nLive = {}, 0
local chat, had, base, busy = nil, nil, nil, false     -- had: the frame's own field (nil: its method)
local inside = false                                     -- in an instance: no wrap, no line of ours
local byte, sub = string.byte, string.sub

local function InInstance()
    local f = rawget(_G, "IsInInstance")
    if type(f) ~= "function" then return false end
    local ok, yes = pcall(f)
    return ok and (yes == true or yes == 1)
end
U.InInstance = InInstance                                -- also the print handler's gate (UADD/Print.lua)

local function Could(h, msg)
    local m = h.marks
    for i = 1, #m do
        local k = m[i]
        if byte(msg, k.at) == k.b and sub(msg, k.at, k.to) == k.text then return true end
    end
    if not h.maybe then return false end
    local ok, yes = pcall(h.maybe, msg)
    return ok and yes == true
end

local function Pick(msg)
    if not U.Plain(msg) then return nil end
    for i = 1, #hooks do
        local h = hooks[i]
        if h.live and Could(h, msg) then
            local ok, out = U.SafeCall(h.line, msg)
            if ok and type(out) == "string" and out ~= msg then h.count = h.count + 1 return out end
        end
    end
end

local function Wrapped(self, msg, ...) if C.on then C.chat = (C.chat or 0) + 1 end
    if self == chat and nLive > 0 and not inside and not busy and type(msg) == "string" then
        busy = true
        local ok, out = pcall(Pick, msg)
        busy = false
        if ok and type(out) == "string" then msg = out end
    end
    return base(self, msg, ...)
end
U.ChatWrapped = Wrapped                                  -- for the checks

local function Wrap()
    if chat then return true end                         -- wrapped already (maybe under a later wrapper)
    inside = InInstance()
    if inside then return false end                      -- never in an instance (see above)
    local f = rawget(_G, "DEFAULT_CHAT_FRAME")
    if type(f) ~= "table" or type(f.AddMessage) ~= "function" then return false end
    chat, had, base = f, rawget(f, "AddMessage"), f.AddMessage
    f.AddMessage = Wrapped   -- taints this one field: so it is off in instances, where lines are secret
    return true
end

-- force: off while hooks are on (an instance). Wrapped after us: we stay in their chain, passing all.
local function Unwrap(force)
    if (nLive > 0 and not force) or not chat or rawget(chat, "AddMessage") ~= Wrapped then return end
    chat.AddMessage = had                                -- had nil: the field is gone, the method shows
    chat, had, base = nil, nil, nil
end

-- In an instance: off. Outside, with a hook on: on again.
local function Sync()
    inside = InInstance()
    if inside then Unwrap(true) elseif nLive > 0 then Wrap() end
end
U.ChatSync = Sync                                        -- for the checks
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:SetScript("OnEvent", function() pcall(Sync) end)
end

function U.ChatHook(o)
    local h = { marks = {}, maybe = o.maybe, line = o.line, live = false, count = 0 }
    for _, m in ipairs(o.marks or {}) do
        local text, at = m, 1
        if type(m) == "table" then text, at = m[1], m[2] or 1 end
        if type(text) == "string" and #text > 0 then
            h.marks[#h.marks + 1] = { text = text, at = at, to = at + #text - 1, b = byte(text, 1) }
        end
    end
    hooks[#hooks + 1] = h
    local H = {}
    function H.Start()
        if h.live then Wrap() return end
        if not Wrap() and not inside then return end    -- in an instance: on, wrapped when we leave it
        h.live, nLive = true, nLive + 1
    end
    function H.Stop()
        if h.live then h.live, nLive = false, nLive - 1 end
        Unwrap()
    end
    function H.Active() return h.live and chat ~= nil end
    function H.Count() return h.count end
    return H
end

-- U.ChatLines(o) -> { Install, Restore, Count }, on U.ChatHook. With o.prefix: the line starts with it (and
-- holds o.mark at byte o.markAt, when given); the rest goes to Translate and the prefix stays. With no prefix:
-- the line has no player or channel link and no Cyrillic, W.Maybe says it may be one of ours (a hash, no
-- cache), then the stack says o.from wrote it; only then Translate.
function U.ChatLines(o)
    local W, prefix = o.words, o.prefix
    local N = prefix and #prefix or 0
    local function Line(msg)
        if not o.wanted() then return nil end
        if prefix then
            if sub(msg, 1, N) ~= prefix then return nil end
            local uk = W.Translate(sub(msg, N + 1))
            return uk and prefix .. uk or nil
        end
        if not U.CalledFrom(o.from) then return nil end      -- UADD/TipWait.lua: the first addon file up the stack
        return W.Translate(msg)
    end
    local marks, maybe = {}, nil
    if prefix then
        marks[1] = o.mark and { o.mark, o.markAt or 1 } or prefix
    elseif W.Maybe then                                  -- no Maybe: no line without a prefix is tried
        maybe = function(msg)
            if msg:find("|Hplayer", 1, true) or msg:find("|Hchannel", 1, true) or msg:find(CYR) then return false end
            return W.Maybe(msg) and true or false
        end
    end
    local hook = U.ChatHook({ marks = marks, maybe = maybe, line = Line })
    return { Install = hook.Start, Restore = hook.Stop, Count = hook.Count, Active = hook.Active }
end
