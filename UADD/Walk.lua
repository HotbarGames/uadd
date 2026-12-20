-- UADD.Walk(spec): a module's windows, walked from their roots, each text of theirs swapped for ours by a SetText
-- hook. Made from the DeleteCheapestItem Reloaded and BugSack modules' screens, for any module whose addon builds
-- its texts in code and keeps them private (one walker per module; the module gives the roots and the words).
--   * Each FontString met gets SetText and SetFormattedText hooks once (and SetFontObject, for the font). They do
--     nothing while off or held unless ours shows on it now. A Button gets SetText hooks too (it draws into its
--     label without the label's SetText). The fonts of its states are the core's (ButtonFont.lua, lesson 46).
--   * Each FontString keeps its last English and our answer for it: the same text asks no lookup (lesson 12).
--   * Off and the hold key put the English back only where ours still shows (lesson 23); off, then the font (held: ours stays).
--   * Hooks go on only while the module is on (lesson 37): off only gives things back.
--   * Our font: UADD's Cyrillic font object (U.CyrOnLocked), read back (lesson 2); the label's own font is saved
--     first (U.SaveFont, never while ours is on: lesson 32) and put back with U.FontBack (lesson 18). A text whose
--     font cannot be made Cyrillic keeps its English.
--   * A walk from the roots is spread over frames, shown frames first (WalkJob.lua, lesson 84 again). "On" gives
--     each known text ours at once first. New frames: one shared handler for all walkers (Fan below, lesson 89).
--   * No walk in combat (lesson 36); none into text boxes, tooltips, forbidden or protected frames, menu rows
--     (U.Locked, lesson 38). Hooks run under a pcall that reports and counts (U.Fault: lesson 19), so they work
--     again after an "on". Any error leaves the English as it was.
-- spec fields:
--   key       the module's key for U.Fault (its /uadd name)
--   On()      true while the module is on; Wanted() (optional) true while ours should show (default: on, not held)
--   roots     a list of global frame names, or a function giving a list of frames
--   Lookup(en, fs)   our Ukrainian for a whole English text (U.Plain'd), or nil; a second value false: not kept
--   skip      a set of frame names not walked (the player's own names: lesson 13), or a function(frame, name)
--   prefix    a frame name prefix (or a list; read once, at the first Install): a new frame so named, or under a known frame, starts a walk
--   font      true: put UADD's Cyrillic font on each text of ours (false: the addon's font draws Cyrillic)
--   hints     true: in a text box, its hint FontStrings only (a placeholder the addon sets), never the typed text
--   depth, maxFrames, title   walk depth (12), frames one walk visits at most (4000), the name for /uadd perf
--   perFrame  units all the walker's walks do a frame (WalkJob.lua: 200)

local U = UADD
local find, C, Timed = string.find, U.PerfN or {}, U.Timed or function(_, fn) fn() end   -- counts: UADD/Perf.lua
local F = U.WalkFrames                       -- WalkFrames.lua: the frame questions, each under a pcall
local CYR, Forbidden, Label = F.CYR, F.Forbidden, F.Label

-- One new-frame handler for all walkers (lesson 89; was 15 handlers, 171,500 steps on 1000 frames). A named frame asks
-- the walkers whose prefix starts with its first byte; a nameless one, all, if a walker knows its parent (anyKnown).
-- Each runs its own test under a pcall (errors to U.SafeCall). A walker joins by FanJoin, never its own U.OnNewFrame.
local byte, fanAll, fanByByte, fanEmpty, joined, fanHooked = string.byte, {}, {}, {}, {}, false
local anyKnown = setmetatable({}, { __mode = "k" })   -- every frame some walker met on a walk
local KNOWN = { __mode = "k", __newindex = function(t, k, v) rawset(t, k, v) if v then anyKnown[k] = true end end }
local function FanThrow(err) error(err, 0) end
local function FanRun(list, kind, name, parent)
    for i = 1, #list do
        local ok, err = pcall(list[i], kind, name, parent)
        if not ok then U.SafeCall(FanThrow, err) end
    end
end
local function Fan(kind, name, parent)
    local pn = name ~= nil and U.Plain(name) or nil
    if pn then
        local list = fanByByte[byte(pn, 1) or -1]
        if list then FanRun(list, kind, name, parent) end
        if fanEmpty[1] then FanRun(fanEmpty, kind, name, parent) end
    elseif anyKnown[parent] then       -- keys are frames: nil, a name or a number reads nil (no type() call: busy path)
        FanRun(fanAll, kind, name, parent)
    end
end
local function FanJoin(fn, prefix)
    if not joined[fn] then
        joined[fn], fanAll[#fanAll + 1] = true, fn
        local bytes = {}
        for _, p in ipairs(type(prefix) == "table" and prefix or { prefix }) do
            if type(p) == "string" then bytes[byte(p, 1) or "any"] = true end
        end
        if bytes.any then fanEmpty[#fanEmpty + 1] = fn end      -- an empty prefix: every name may match
        for b in pairs(bytes.any and {} or bytes) do
            fanByByte[b] = fanByByte[b] or {}
            fanByByte[b][#fanByByte[b] + 1] = fn
        end
    end
    if not fanHooked then fanHooked = U.OnNewFrame(Fan) end
    return fanHooked
end

function U.Walk(spec)
    local W = {}
    local key, On = spec.key, spec.On
    local Wanted = spec.Wanted or function() return On() and not U.originalShown end
    local GL = U.Glue or { Real = function(_, t) return t end, Busy = function() end, Watch = function() end }   -- Glue.lua
    local LABEL = tostring(spec.title or key or "?")   -- /uadd perf: whose walk was the slowest (Perf.lua)
    local weak = { __mode = "k" }
    local rec = setmetatable({}, weak)       -- FontString -> { en, uk } while it shows ours
    local last = setmetatable({}, weak)      -- FontString -> { en, uk or false }: its last lookup
    local hooked = setmetatable({}, weak)    -- FontStrings with our hooks
    local buttons = setmetatable({}, weak)   -- Buttons with our hooks
    local known = setmetatable({}, KNOWN)    -- frames met on a walk (each also in anyKnown, the shared fan's test)
    local saved = setmetatable({}, weak)     -- FontString -> its own font (U.SaveFont)
    local fonted = setmetatable({}, weak)    -- FontStrings with our font on
    local busy, fixing, pending, frameHook, origHook, count = false, false, false, false, false, 0

    local function Fault(err) pcall(U.ReportError, tostring(err)) if key then pcall(U.Fault, key, err) end end
    local function Guard(fn) return function(...) local ok, err = pcall(fn, ...) if not ok then Fault(err) end end end
    local function Cyr(fs) local ok, path = pcall(fs.GetFont, fs) return ok and U.IsCyrFont(path) end
    local English
    local function Took(fs, ok, on)
        if not (ok and on and Cyr(fs)) then return false end
        fonted[fs] = true
        U.BoxWatch(fs, English)
        GL.Watch(fs, key)   -- the addon's glue our file lacks (" · "), held or off too: swapped (U.Glue, lesson 51)
        return true
    end
    -- Our font on fs, read back; true when it can draw Cyrillic now (and in every state of its button).
    local function Font(fs)
        if not spec.font then return true end
        local okH, holds = pcall(U.CyrHolds, fs)
        if okH and holds then
            if saved[fs] then fonted[fs] = true end   -- ours, still on (or put on again by a hover)
            return true
        end
        if not (saved[fs] and Cyr(fs)) then            -- fresh: the label's font now is not ours (lesson 32)
            local ok, was = pcall(U.SaveFont, fs)
            if ok and type(was) == "table" then saved[fs] = was end
        end
        fixing = true
        local yes = Took(fs, pcall(U.CyrOnLocked, fs))
        if not yes and saved[fs] then                  -- a file set by hand keeps over the object: ours by hand (44)
            yes = Took(fs, pcall(U.CyrOnOwn, fs, saved[fs]))
            if not yes then pcall(U.FontBack, fs, saved[fs]) end
        end
        fixing = false
        if not yes then saved[fs], fonted[fs] = nil, nil end
        return yes
    end
    local function Unfont(fs)
        if not fonted[fs] then return end
        fixing = true
        local ok, err = pcall(U.FontBack, fs, saved[fs])
        fixing = false
        if ok and saved[fs] and U.FontOursOn(fs) and not U.IsCyrFont(saved[fs].path) then return end   -- held: kept
        fonted[fs], saved[fs] = nil, nil
        if not ok then Fault(err) end
    end
    local function Text(fs)
        local ok, t = pcall(fs.GetText, fs)
        if not ok then return nil, false end
        return GL.Real(fs, U.Plain(t)), true   -- the addon's text, not our glue swap of it
    end
    -- SetText through pcall; what shows counts, not whether it threw (lesson 26).
    local function Put(fs, t)
        busy = true
        local ok, err = pcall(fs.SetText, fs, t)
        busy = false
        if not ok then Fault(err) end
        return Text(fs) == t
    end
    -- The core's box guard found boxes our font could not put right (BoxGuard.lua): the English again.
    local function Lost(en, why, fs) if U.Lost then U.Lost(key, en, why, fs) end end   -- ours ends EN: why (Lost.lua)
    English = function(fs)
        local r = rec[fs]
        rec[fs] = nil
        if r and Text(fs) == r.uk then Put(fs, r.en) Lost(r.en, "box", fs) end
        Unfont(fs)
    end
    local function Look(fs, t)
        local l = last[fs]
        if l and l.en == t then return l.uk or nil end
        local ok, uk, keep = pcall(spec.Lookup, t, fs)
        if not ok then Fault(uk) return nil end
        if type(uk) ~= "string" or uk == "" or uk == t then uk = nil end
        if keep ~= false then last[fs] = { en = t, uk = uk or false } end
        return uk
    end

    -- One text as it should be now: ours (font read back) or the addon's English.
    local function Apply(fs)
        if busy then return end
        local t, ok = Text(fs)
        if not ok then return end
        local r = rec[fs]
        if Wanted() then
            if r and t == r.uk then
                if Font(fs) then return end
                Lost(r.en, nil, fs) Put(fs, r.en)       -- the font cannot draw it now: the English, no boxes
                rec[fs] = nil
                Unfont(fs)
                return
            end
            rec[fs] = nil
            if not t or t == "" then Unfont(fs) return end
            if find(t, CYR) then return end             -- another addon's Ukrainian, or a name: left as it is
            local uk = Look(fs, t)
            if not uk then Unfont(fs) return end
            if Put(fs, uk) and Font(fs) then
                rec[fs] = { en = t, uk = uk }
                count = count + 1
                return
            end
            Lost(t, Text(fs) ~= uk and "back" or nil, fs) if Text(fs) ~= t then Put(fs, t) end   -- nil: the font's why
            Unfont(fs)
        else
            if r and t == r.uk then Put(fs, r.en) end   -- only while it is still ours (lesson 23)
            rec[fs] = nil
            Unfont(fs)                                  -- the English first, then its font
        end
    end

    local OnSet = Guard(function(fs)
        if C.on then C.set = (C.set or 0) + 1 end
        if busy or GL.Busy() or (not rec[fs] and not fonted[fs] and not Wanted()) then return end
        Apply(fs)
    end)
    -- The addon set a font again while ours shows: that font is its own now; ours goes on over it.
    local function Refix(fs)
        if fixing or busy or not rec[fs] or not spec.font then return end
        if Wanted() and not Font(fs) then Apply(fs) end
    end
    local OnFont = Guard(Refix)
    local function Hook(fs)
        if type(fs) ~= "table" or Forbidden(fs) or U.Locked(fs) then return end
        if not hooked[fs] and On() then
            hooked[fs] = true
            hooksecurefunc(fs, "SetText", OnSet)
            if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", OnSet) end
            if spec.font and fs.SetFontObject then hooksecurefunc(fs, "SetFontObject", OnFont) end
        end
        if hooked[fs] then Apply(fs) end
    end
    local OnButton = Guard(function(b)
        local fs = Label(b)
        if not fs then return end
        if On() then Hook(fs) elseif hooked[fs] then Apply(fs) end
    end)
    local function HookButton(b)
        if buttons[b] or not On() or type(b.GetFontString) ~= "function" then return end
        buttons[b] = true
        hooksecurefunc(b, "SetText", OnButton)
        if b.SetFormattedText then hooksecurefunc(b, "SetFormattedText", OnButton) end
    end

    -- The frames a walk visits, the roots' walk a slice a frame (WalkJob.lua).
    local J = U.WalkJob({ spec = spec, label = LABEL, known = known, On = On, Fault = Fault, Text = Hook,
        Button = function(b) HookButton(b) OnButton(b) end,
        Hints = function(box) local n = 0 for _, r in ipairs(F.Hints(box, hooked)) do Hook(r) n = n + 1 end return n end,
        OnShow = Guard(function() if On() then W.Later() end end), Again = function() W.Later() end,
        Slice = function(fn) return Guard(function() Timed("walkMs", fn, LABEL) end) end,
        PartSlice = function(fn) return Guard(function() Timed("walkMs", fn, LABEL .. " part") end) end })
    -- Off walks only the texts it already knows: it never hooks anything new.
    local function WalkAll()
        if not On() then J.Drop() for fs in pairs(hooked) do Apply(fs) end return end
        J.Start()
    end
    local OFF = LABEL .. " off"                         -- built once: no string per walk (Perf.lua)
    local SafeWalk = Guard(function() Timed("walkMs", WalkAll, On() and LABEL or OFF) end)
    local function Run()
        if U.AfterCombat(Run) then return end
        pending = false
        if On() then SafeWalk() end
    end
    -- One walk on the next frame, after combat.
    function W.Later()
        if pending then return end
        pending = true
        if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
    end
    -- The game made a frame (asked by Fan above): a part of the windows? (its name, or a parent we know; no lookup).
    -- The cheap tests first, On() last (it may ask the client): off still walks nothing (busy path, lesson 84).
    local function OnNewFrame(_, name, parent)
        name = name ~= nil and U.Plain(name) or nil
        if name then
            if not F.Starts(spec, name) then return end   -- no prefix: never asked (FanJoin), never starts
        elseif type(parent) ~= "table" or not known[parent] then
            return
        end
        if On() then W.Later() end
    end

    -- The hold key: the English where ours shows; ours again on release.
    local Original = Guard(function(show)
        if show then for fs in pairs(rec) do Apply(fs) end elseif On() then for fs in pairs(hooked) do Apply(fs) end end
    end)
    function W.Install()
        if not On() then return end
        if not origHook then origHook = true U.OnOriginal(Original, spec.title) end
        if not frameHook then frameHook = FanJoin(OnNewFrame, spec.prefix) end
        pending = true
        Run()
    end
    -- On: each text already known gets ours at once (as the hold key's release), after combat, so a spread walk only
    -- adds new ones; then a walk again. Off: the English back where ours shows, then the fonts.
    local Known
    Known = Guard(function()
        if U.AfterCombat(Known) then return end
        for fs in pairs(hooked) do Apply(fs) end
    end)
    function W.Sync() if On() then Known() W.Install() else SafeWalk() end end
    function W.Remove()
        for fs in pairs(rec) do U.SafeCall(Apply, fs) end
        for fs in pairs(fonted) do U.SafeCall(Unfont, fs) end
    end
    -- A module's own walk of one frame's subtree (a page shown): the frame's share now (shown first), the rest
    -- sliced (WalkJob.lua J.Part; 19.5M steps in one frame before, lesson 84 again).
    function W.Walk(f) if On() and type(f) == "table" then J.Part(f) end end
    function W.Forget() for fs in pairs(last) do last[fs] = nil end end
    function W.Count() return count end
    function W.Shown() local n = 0 for _ in pairs(rec) do n = n + 1 end return n end
    function W.Known(f) return known[f] == true end
    function W.Ours(fs) return rec[fs] end
    W.Apply, W.Hook, W.Original = Guard(Apply), Guard(Hook), Original
    return W
end
