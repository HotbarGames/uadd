-- UADD.NameNet: the name net. While "/uadd missed on" is on, it reads the texts on screen in each translated
-- addon's windows and notes every game name (an item, an NPC, a zone, a spell, a quest) still shown in English,
-- so the owner's first check catches them all. tools/missed.py lists them as "game names shown English".
--   * Off (the default) it installs nothing: no frame, no hook, no timer. The one thing done at load is a wrap
--     of U.Walk that notes each walk's spec (its roots), so the net knows where a module's windows are.
--   * On: a timer reads the shown FontStrings under each module's roots, out of combat (lesson 36) and outside
--     instances (lesson 35), at most BUDGET_MS a frame by clock, and stops a pass at MAX_FRAMES (lesson 48).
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
--   * Any error turns the net off for the session (reported once); the game and the modules go on as before.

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
N.KINDS = { "Item", "Npc", "Zone", "Spell", "Text" }   -- ask order; "Text" also holds quest titles

local find, sub, gsub, lower = string.find, string.sub, string.gsub, string.lower

local running, broken = false, false
local walks = {}                                    -- key -> the spec its module gave U.Walk
local checked, checkedN = {}, 0                     -- text -> true: asked, nothing more to note
local last = setmetatable({}, { __mode = "k" })     -- FontString -> its last text looked at
local rootOf = setmetatable({}, { __mode = "k" })   -- root frame -> module key (for the tooltip's owner)
local byName, byNameAt = {}, nil                    -- key -> roots found by name; when (GetTime)
local qf, qk, qd, qn = {}, {}, {}, 0                -- the walk's stack: frame, key, depth
local frames, nextPass = 0, 0
local stats = { steps = 0, passes = 0, frames = 0, strings = 0, texts = 0, asks = 0, hits = 0, ms = 0 }
N.stats = stats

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
    if not top then return end
    for _, f in ipairs(U.Children and U.Children(top) or {}) do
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

-- ── Asking a text (Strip, Parts, Ask, Parent, N.Path: NameNetText.lua) ──────────────────────────

local function Memo(t)
    if checkedN >= N.MEMO then wipe(checked) checkedN = 0 end
    checked[t], checkedN = true, checkedN + 1
    return true
end

-- A name noted for a module this session: not noted again (its frame path is worked out once).
local noted, notedN = {}, 0
local function Note(key, name, kind, plain, fs, tip)
    local k = key .. "\1" .. name
    if noted[k] then return end
    if notedN >= N.MEMO then wipe(noted) notedN = 0 end
    noted[k], notedN = true, notedN + 1
    stats.hits = stats.hits + 1
    if not U.MissedName then return end
    local path = N.Path(fs)
    U.MissedName(key, name, { k = kind, w = name ~= plain and plain or nil,
        p = tip and (path .. " < " .. N.Path(tip)) or path })
end

-- Asks each part of text `t` (module `key`, shown on `fs`); true when done, false when a route said "wait".
local function Check(key, t, fs, tip)
    if checked[t] then return true end
    stats.texts = stats.texts + 1
    if #t > N.MAX_TEXT or not find(t, "%a%a") then return Memo(t) end
    local plain = N.Strip(t)
    local parts, waited = N.Parts(plain), false
    for i = 1, #parts do
        local kind, wait = N.Ask(parts[i])
        if kind then Note(key, parts[i], kind, plain, fs, tip)
        elseif wait then waited = true end
    end
    if waited then return false end
    return Memo(t)
end
N.Check = Check

local function Look(key, fs, tip)
    local t = U.Plain(fs:GetText())
    if not t or t == "" or last[fs] == t then return end
    stats.strings = stats.strings + 1
    if Check(key, t, fs, tip) then last[fs] = t end
end

-- ── The walk ──────────────────────────────────────────────────────────────────────────────────

local function Visible(f)
    local ok, yes = pcall(function() return f.IsVisible and f:IsVisible() end)
    return ok and yes and true or false
end

local function Push(f, key, d)
    qn = qn + 1
    qf[qn], qk[qn], qd[qn] = f, key, d
end

local function Visit(f, key, d)
    frames = frames + 1
    stats.frames = stats.frames + 1
    if frames > N.MAX_FRAMES then qn = 0 return end
    if F.Forbidden(f) or not Visible(f) or F.Protected(f) then return end
    if f.AddLine or F.Kind(f) == "EditBox" then return end        -- a tooltip (read below), typed text
    local spec = walks[key]
    if spec and spec.skip and F.Skip(spec, f, F.Name(f)) then return end
    local regions = U.Regions(f)
    for i = 1, #regions do
        local r = regions[i]
        if r.GetText and r.IsShown and r:IsShown() then Look(key, r) end
    end
    if d < N.DEPTH then
        local kids = U.Children(f)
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
end

-- The module whose window owns the tooltip (its owner or a parent of it is a root), or nil.
local function OwnerKey(o)
    for _ = 1, 10 do
        if type(o) ~= "table" then return nil end
        if rootOf[o] then return rootOf[o] end
        o = N.Parent(o)
    end
end

local function Tip()
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or F.Forbidden(tip) or not Visible(tip) or not tip.GetOwner then return end
    local owner = tip:GetOwner()
    local key = OwnerKey(owner)
    if not key then return end
    local n = math.min(tonumber(tip.NumLines and tip:NumLines()) or 0, N.TIP_LINES)
    for i = 1, n do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, "GameTooltipText" .. side .. i)
            if type(fs) == "table" and fs.GetText and fs:IsShown() then Look(key, fs, owner) end
        end
    end
end

-- One step: the seconds until the next one (0: the next frame, the pass goes on).
local function Work()
    if InCombatLockdown and InCombatLockdown() then return N.WAIT end
    if IsInInstance and IsInInstance() then qn = 0 return N.WAIT end
    if U.originalShown then return N.WAIT end                     -- the key shows the English on purpose
    local start = debugprofilestop()
    local stop = start + N.BUDGET_MS
    stats.steps = stats.steps + 1
    Tip()
    if qn == 0 and Now() >= nextPass then Fill() end
    while qn > 0 and debugprofilestop() < stop do
        local f, key, d = qf[qn], qk[qn], qd[qn]
        qf[qn], qk[qn], qn = nil, nil, qn - 1
        Visit(f, key, d)
    end
    stats.ms = stats.ms + (debugprofilestop() - start)
    return qn > 0 and 0 or N.IDLE
end

local Step
local function Stop(err)
    broken, running, qn = true, false, 0
    wipe(qf) wipe(qk) wipe(qd)
    if U.ReportError then pcall(U.ReportError, "UADD NameNet: " .. tostring(err)) end
end

Step = function()
    if broken or not (U.MissedOn and U.MissedOn()) then running, qn = false, 0 return end
    local ok, wait = pcall(Work)
    if not ok then return Stop(wait) end
    C_Timer.After(wait, Step)
end

-- ── Public ────────────────────────────────────────────────────────────────────────────────────

-- Missed.lua calls this when the recorder may have turned on (a module start, /uadd missed on|off|clear).
function N.Sync()
    if running or broken or not (U.MissedOn and U.MissedOn()) then return end
    if not (C_Timer and C_Timer.After and type(debugprofilestop) == "function") then return end
    running = true
    C_Timer.After(1, Step)
end

-- "/uadd missed clear" and "on": every text is read and asked again.
function N.Reset()
    wipe(checked) checkedN = 0
    wipe(noted) notedN = 0
    for fs in pairs(last) do last[fs] = nil end
    byNameAt, nextPass = nil, 0
end

-- For the checks and /uadd: running, turned off by an error, texts in the memo.
function N.State() return running, broken, checkedN end
