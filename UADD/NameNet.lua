-- UADD.NameNet: the name net. While "/uadd missed on" is on, it reads the texts on screen in each translated
-- addon's windows and notes every game name (an item, an NPC, a zone, a spell, a quest) still shown in English,
-- so the owner's first check catches them all. tools/missed.py lists them as "game names shown English".
--   * Off (the default) it installs nothing: no frame, no hook, no timer. The one thing done at load is a wrap
--     of U.Walk that notes each walk's spec (its roots), so the net knows where a module's windows are.
--   * On: a timer reads the shown FontStrings under each module's roots, out of combat (lesson 36) and outside
--     instances (lesson 35), at most BUDGET_MS a frame by clock, and stops a pass at MAX_FRAMES (lesson 48).
--     The budget is checked after each text and each text part too, not only between frames: a step stops inside
--     a frame, even inside a text, and the next step goes on there (one frame of 60 new texts took 58 ms at once).
--     Roots: the `roots` a module gave U.MissedModule, else the ones it gave U.Walk, else the target addon's top
--     frames whose name starts with its folder name (that last one may take a sibling's frame: lesson 66;
--     fine for a detector, never used to change a text). Secure frames, text boxes and tooltips are skipped
--     in the walk (lesson 57); GameTooltip's lines are read on their own when its owner is in such a window.
--   * Reading a text on screen sees what any setter drew (Button:SetText, SetFormattedText, another addon's
--     code: lesson 70), which no SetText hook does. The net only reads; it never changes a text or a font.
--   * Each text, and each part of it (split at " - ", ", ", ": ", " · ", line breaks, brackets; a count off its
--     ends), asks the name routes (UADD.UALL Item, Npc, Zone, Spell, Text). A part that comes back Ukrainian is
--     a game name shown in English: U.MissedName (Missed.lua) notes it with the module key and a frame path.
--     Parts with Ukrainian letters are not asked, so a half line "Вбити: Defias Thug" is caught too.
--   * A "wait" answer (combat, the key held, not logged in) notes nothing and the text is read again later.
--     Each text is asked once per session (a memo of at most MEMO texts, wiped when full).
--   * Lesson 73: each call on another addon's frame or text runs under its own pcall; one that throws (a "stack
--     overflow" from a method an addon hooked, an odd table) is skipped for the session and the walk goes on. A
--     frame holding over MAX_KIDS regions or children (count read first) is never listed: past about 8000 values
--     the client's C call overflows. A step never runs inside another (a call leading back to it returns at once).
--   * Any other error, or over MAX_ODD skipped ones, turns the net off for the session (reported once); the game
--     and the modules go on as before. Asking a text and noting its names: NameNetText.lua.
--   * Lent frames (popups, lists and the game menu a module's window opened): NameNetLent.lua fills `lent` each pass.

local U = UADD
local F = U.WalkFrames
local N = {}
U.NameNet = N

N.BUDGET_MS = 2          -- per frame, by clock (Collector's way)
N.IDLE = 0.5             -- seconds between steps while no pass runs (the tooltip is read each step)
N.PASS = 2               -- seconds between passes over the windows
N.WAIT = 3               -- seconds to wait in combat, in an instance, or while the key shows the English
N.ROOTS_EVERY = 10       -- seconds between looks for roots by name
N.MAX_FRAMES = 4000      -- frames in one pass (lesson 48)
N.DEPTH = 12
N.MAX_TEXT, N.MAX_PART, N.MAX_PARTS = 300, 120, 8
N.MEMO = 3000
N.TIP_LINES = 30
N.MAX_KIDS = 4000        -- regions or children of one frame listed at most (lesson 73); a frame with more: not listed
N.MAX_ODD = 100          -- frames and texts skipped for an error, a session; one more turns the net off (reported)
N.KINDS = { "Item", "Npc", "Zone", "Spell", "Text" }   -- ask order; "Text" also holds quest titles
N.MAX_LENT = 8           -- StaticPopups and DropDownLists looked at a pass, at most each

local sub, gsub, lower = string.sub, string.gsub, string.lower
local SIDES, NONE = { "Left", "Right" }, {}         -- NONE: an empty list, never written

local running, broken, busy = false, false, false   -- busy: a step runs now
local odd, failed = setmetatable({}, { __mode = "k" }), nil   -- frame or text -> true: a call on it threw
local walks = {}                                    -- key -> the spec its module gave U.Walk
local rootOf = setmetatable({}, { __mode = "k" })   -- root frame -> module key (for the tooltip's owner)
local byName, byNameAt = {}, nil                    -- key -> roots found by name; when (GetTime)
local qf, qk, qd, qi, qn = {}, {}, {}, {}, 0        -- the walk's stack: frame, key, depth, region to go on from
local frames, nextPass, from = 0, 0, nil            -- from: the region the frame Visit reads now goes on from
local stats = { steps = 0, passes = 0, frames = 0, strings = 0, texts = 0, asks = 0, hits = 0, ms = 0, odd = 0 }
N.stats = stats                                     -- stats.why: the last error a skipped frame or text gave

local function Text(v)
    local ok, s = pcall(tostring, v)
    return ok and type(s) == "string" and s or "?"
end

-- A call on `o` threw: `o` is skipped for the session (its text stays unread). Past MAX_ODD the step fails.
local function Skip(o, err)
    stats.why = Text(err)
    if type(o) ~= "table" or odd[o] then return end
    odd[o], stats.odd = true, stats.odd + 1
    if stats.odd > N.MAX_ODD then failed = stats.why end
end

-- A frame's regions or children (U.Regions, U.Children), its count read first (GetNumRegions, GetNumChildren): a
-- frame holding more than MAX_KIDS is not listed (lesson 73: a C call that returns thousands of values overflows the
-- client's stack). A call that throws skips the frame from the next pass on; this one goes on without the list.
local function ListOf(f, count, read)
    local how = f[count]
    local n = how and how(f)
    if type(n) == "number" and n > N.MAX_KIDS then return nil end
    return read(f)
end
local function List(f, count, read)
    local ok, list = pcall(ListOf, f, count, read)
    if not ok then Skip(f, list) return NONE end
    return type(list) == "table" and list or NONE
end

-- ── Roots ─────────────────────────────────────────────────────────────────────────────────────

-- The walk's spec is noted, then the real U.Walk runs as before (Walk.lua). Nothing else is done at load.
local walk = U.Walk
if type(walk) == "function" then
    U.Walk = function(spec, ...)
        if type(spec) == "table" and type(spec.key) == "string" then walks[spec.key] = spec end
        return walk(spec, ...)
    end
end

local function Now() return type(GetTime) == "function" and GetTime() or 0 end

local function Prefix(spec)
    local p = type(spec) == "table" and type(spec.addon) == "string" and gsub(lower(spec.addon), "[^%w]", "") or ""
    return #p >= 4 and p or nil
end

-- Top frames (UIParent's children) named after the target addon's folder: for modules that gave no roots.
-- (A module's roots= function returns global frame NAMES: Each resolves them.)
local function ByName(specs)
    byName, byNameAt = {}, Now()
    local want, any = {}, false
    for key, spec in pairs(specs) do
        if type(spec) == "table" and not spec.roots and not walks[key] then
            local p = Prefix(spec)
            if p then want[key], any = p, true end
        end
    end
    local top = any and rawget(_G, "UIParent")
    if type(top) ~= "table" or not U.Children then return end
    for _, f in ipairs(List(top, "GetNumChildren", U.Children)) do
        local name = F.Name(f)
        if name then
            local low = gsub(lower(name), "[^%w]", "")
            for key, p in pairs(want) do
                if sub(low, 1, #p) == p then
                    local list = byName[key] or {}
                    list[#list + 1] = f
                    byName[key] = list
                end
            end
        end
    end
end

local function Each(list, key, out)
    for _, f in ipairs(list) do
        if type(f) == "string" then f = rawget(_G, f) end
        if type(f) == "table" then out[#out + 1] = f rootOf[f] = rootOf[f] or key end
    end
end

local function RootsOf(key, spec)
    local out = {}
    if type(spec) == "table" and spec.roots then Each(F.Roots(spec), key, out) end
    if walks[key] then Each(F.Roots(walks[key]), key, out) end
    if #out == 0 then Each(byName[key] or {}, key, out) end
    return out
end

local lent = setmetatable({}, { __mode = "k" })     -- popup, list or menu frame -> module key, this pass (N.Lent)
local Visible = F.Visible                           -- IsVisible under pcall (WalkFrames.lua: no closure per call)

-- ── The walk (N.Look, asking a text and noting its names: NameNetText.lua) ──────────────────────
-- A pass: each module's roots (module on), then the lent frames (NameNetLent.lua), at depth 0. Visit reads a frame's
-- shown regions, pushes its children; Visible (above, under pcall) goes before any other call.

local function Push(f, key, d, at) qn = qn + 1 qf[qn], qk[qn], qd[qn], qi[qn] = f, key, d, at end

-- One region (or tooltip line): under pcall in its caller, so a text whose call throws skips only itself.
local function Region(key, r, tip)
    if not odd[r] and r.GetText and r.IsShown and r:IsShown() then N.Look(key, r, tip) end
end

local function Visit(f, key, d)
    local at = from                                 -- a frame a spent budget stopped in: the region to go on from
    if not at then frames, stats.frames = frames + 1, stats.frames + 1 end
    if frames > N.MAX_FRAMES then qn = 0 return end
    if odd[f] or F.Forbidden(f) or not Visible(f) or F.Protected(f) then return end
    if f.AddLine or F.Kind(f) == "EditBox" then return end        -- a tooltip (read below), typed text
    local spec = walks[key]
    if spec and spec.skip and F.Skip(spec, f, F.Name(f)) then return end
    local regions = List(f, "GetNumRegions", U.Regions)
    for i = at and N.Resume(regions, at) or 1, #regions do   -- the list may have changed since (NameNetText.lua)
        local r = regions[i]
        local ok, err = pcall(Region, key, r)
        if not ok then Skip(r, err) end
        local go = N.Cut(r) and i or i < #regions and debugprofilestop() >= N.stopAt and i + 1
        if go then return Push(f, key, d, N.Mark(regions, go)) end   -- budget spent: this frame next step (a cut text asked on)
    end
    if d < N.DEPTH then
        local kids = List(f, "GetNumChildren", U.Children)
        for i = #kids, 1, -1 do Push(kids[i], key, d + 1) end
    end
end

local function Fill()
    frames, nextPass = 0, Now() + N.PASS
    stats.passes = stats.passes + 1
    local specs = U.MissedSpecs and U.MissedSpecs() or {}
    if not byNameAt or Now() - byNameAt >= N.ROOTS_EVERY then ByName(specs) end
    for key, spec in pairs(specs) do
        if not (U.IsTurnedOff and U.IsTurnedOff(key)) then
            local roots = RootsOf(key, spec)
            for i = #roots, 1, -1 do Push(roots[i], key, 0) end
        end
    end
    if N.Lent then N.Lent() end
    for f, key in pairs(lent) do Push(f, key, 0) end
end

-- The module whose window owns `o` (it, or a parent of it, is a root or a lent frame this pass), or nil.
local function OwnerKey(o)
    for _ = 1, 10 do
        if type(o) ~= "table" then return nil end
        if rootOf[o] then return rootOf[o] end
        if lent[o] then return lent[o] end
        o = N.Parent(o)
    end
end

-- For NameNetLent.lua (loaded right after this file): the pass's lent table and the walk's guards.
N.lentIn = { lent = lent, odd = odd, stats = stats, Skip = Skip, Text = Text, Visible = Visible, OwnerKey = OwnerKey,
             RootsOf = RootsOf, ByName = ByName }      -- the last two: /uadd selftest's sweep (SelfTestSweep.lua)

-- The module key, the owner and the lines to read (each call under the pcall in Tip).
local function TipHead(tip)
    local owner = tip:GetOwner()
    local key = OwnerKey(owner)
    if not key then return nil end
    return key, owner, math.min(tonumber(tip.NumLines and tip:NumLines()) or 0, N.TIP_LINES)
end

local function Tip()
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or odd[tip] or F.Forbidden(tip) or not Visible(tip) or not tip.GetOwner then return end
    local ok, key, owner, n = pcall(TipHead, tip)
    if not ok then return Skip(tip, key) end
    if not key then return end
    for i = 1, n do
        for s = 1, 2 do
            local fs = rawget(_G, "GameTooltipText" .. SIDES[s] .. i)
            if type(fs) == "table" then
                local fine, err = pcall(Region, key, fs, owner)
                if not fine then Skip(fs, err) end
            end
        end
    end
end

-- One step: the seconds until the next one (0: the next frame, the pass goes on).
local function Work()
    if InCombatLockdown and InCombatLockdown() then return N.WAIT end
    if IsInInstance and IsInInstance() then qn = 0 return N.WAIT end
    if U.originalShown or (U.SelfTestBusy and U.SelfTestBusy()) then return N.WAIT end   -- English on purpose: the key, selftest's off
    local start = debugprofilestop()
    local stop = start + N.BUDGET_MS
    stats.steps = stats.steps + 1
    Tip()
    N.stopAt = stop                                 -- the walk's budget, for Visit and a text's parts (never a tip's)
    if qn == 0 and Now() >= nextPass then Fill() end
    while qn > 0 and debugprofilestop() < stop do
        local f, key, d = qf[qn], qk[qn], qd[qn]
        from, qf[qn], qk[qn], qi[qn], qn = qi[qn], nil, nil, nil, qn - 1
        local ok, err = pcall(Visit, f, key, d)
        if not ok then Skip(f, err) end
    end
    if failed then error(failed, 0) end
    stats.ms = stats.ms + (debugprofilestop() - start) if U.PerfNote then U.PerfNote("netMs", debugprofilestop() - start, "NameNet step") end   -- Perf.lua, recorder on
    return qn > 0 and 0 or N.IDLE
end

local Step
local function Stop(err)
    broken, running, qn = true, false, 0
    wipe(qf) wipe(qk) wipe(qd) wipe(qi)
    if U.ReportError then pcall(U.ReportError, "UADD NameNet: " .. Text(err)) end
end

Step = function()
    if busy then return end            -- called from inside a step (a frame call that led back here): never nested
    if broken or not (U.MissedOn and U.MissedOn()) then running, qn = false, 0 return end
    busy = true
    local ok, wait = pcall(Work)
    busy, N.stopAt = false, math.huge  -- out of a step no text is cut (NameNetText.lua)
    if not ok then return Stop(wait) end
    C_Timer.After(wait, Step)
end

-- ── Public ────────────────────────────────────────────────────────────────────────────────────

-- Missed.lua calls this when the recorder may have turned on (a module start, /uadd missed on|off|clear).
function N.Sync()
    if running or broken or not (U.MissedOn and U.MissedOn()) then return end
    if not (C_Timer and C_Timer.After and type(debugprofilestop) == "function") then return end
    if N.HookMenu then pcall(N.HookMenu) end        -- the game menu's owner (NameNetLent.lua)
    running = true
    C_Timer.After(1, Step)
end

-- "/uadd missed clear" and "on": every text is read and asked again.
function N.Reset()
    if N.Forget then N.Forget() end                 -- the texts asked and names noted (NameNetText.lua)
    byNameAt, nextPass = nil, 0
end

-- For the checks and /uadd: running, turned off by an error, texts in the memo.
function N.State() return running, broken, N.Kept and N.Kept() or 0 end
